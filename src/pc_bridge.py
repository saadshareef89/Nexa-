"""PC-side Cloudflare Tunnel + WebSocket bridge for NexaMobile.

Provides:
1. Local WebSocket server on port 8770 (configurable) that receives mobile
   commands (e.g. 'open Chrome', 'what is going on my PC?') and executes them
   via Nexa's brain/tools, returning the response/summary.
2. Optional ``cloudflared`` tunnel launcher/status + auto-reconnect/heartbeat
   monitor with 1-minute retry (60s) and 30-minute backoff (1800s) when the
   tunnel is offline.
3. PC -> Mobile task forwarding hook (``send_task_to_mobile``).
"""

from __future__ import annotations

import asyncio
import json
import re
import shutil
import subprocess
import threading
import time
import uuid
from typing import Any, Callable, Dict, Optional, Set, Tuple

import websockets
from websockets.exceptions import ConnectionClosed

DEFAULT_BRIDGE_HOST = "0.0.0.0"
DEFAULT_BRIDGE_PORT = 8770
RETRY_INTERVAL_SEC = 60.0
BACKOFF_INTERVAL_SEC = 1800.0
HEARTBEAT_INTERVAL_SEC = 25.0

_TRYCLOUDFLARE_RE = re.compile(r"https://[a-zA-Z0-9-]+\.trycloudflare\.com")


class TunnelBackoffStateMachine:
    """Deterministic 1-minute retry / 30-minute backoff state machine.

    - Initial state: ``IDLE``
    - On first failure (``consecutive_failures <= short_retry_limit``): enters
      ``RETRY_1M`` and schedules the next attempt after ``retry_interval_sec`` (60s).
    - If still offline/failing after ``short_retry_limit`` retries: enters
      ``BACKOFF_30M`` and schedules the next attempt after ``backoff_interval_sec`` (1800s).
    - On success: resets ``consecutive_failures`` to 0 and enters ``CONNECTED``.
    - ``manual_reconnect()`` resets backoff immediately and returns to ``IDLE``.
    """

    def __init__(
        self,
        retry_interval_sec: float = RETRY_INTERVAL_SEC,
        backoff_interval_sec: float = BACKOFF_INTERVAL_SEC,
        short_retry_limit: int = 1,
        time_fn: Callable[[], float] = time.monotonic,
    ) -> None:
        self.retry_interval_sec = float(retry_interval_sec)
        self.backoff_interval_sec = float(backoff_interval_sec)
        self.short_retry_limit = max(1, int(short_retry_limit))
        self._time_fn = time_fn

        self.state: str = "IDLE"
        self.consecutive_failures: int = 0
        self.next_retry_at: Optional[float] = None
        self.last_error: str = ""
        self.last_connected_at: Optional[float] = None

    def on_attempt_start(self) -> None:
        self.state = "CONNECTING"

    def on_success(self) -> None:
        self.state = "CONNECTED"
        self.consecutive_failures = 0
        self.next_retry_at = None
        self.last_error = ""
        self.last_connected_at = self._time_fn()

    def on_failure(self, reason: str = "offline") -> float:
        self.consecutive_failures += 1
        self.last_error = reason or "offline"
        if self.consecutive_failures <= self.short_retry_limit:
            self.state = "RETRY_1M"
            delay = self.retry_interval_sec
        else:
            self.state = "BACKOFF_30M"
            delay = self.backoff_interval_sec
        self.next_retry_at = self._time_fn() + delay
        return delay

    def should_retry_now(self) -> bool:
        if self.state in ("IDLE", "DISCONNECTED"):
            return True
        if self.state in ("RETRY_1M", "BACKOFF_30M") and self.next_retry_at is not None:
            return self._time_fn() >= self.next_retry_at
        return False

    def seconds_until_retry(self) -> float:
        if self.next_retry_at is None:
            return 0.0
        return max(0.0, self.next_retry_at - self._time_fn())

    def manual_reconnect(self) -> None:
        self.state = "IDLE"
        self.consecutive_failures = 0
        self.next_retry_at = None
        self.last_error = ""

    def status_summary(self) -> Dict[str, Any]:
        return {
            "state": self.state,
            "consecutive_failures": self.consecutive_failures,
            "retry_in_sec": round(self.seconds_until_retry(), 1),
            "last_error": self.last_error,
        }


class CloudflaredManager:
    """Optional ``cloudflared`` subprocess launcher and status tracker."""

    def __init__(self, on_url_discovered: Optional[Callable[[str], None]] = None) -> None:
        self._on_url_discovered = on_url_discovered
        self._proc: Optional[subprocess.Popen] = None
        self._reader_thread: Optional[threading.Thread] = None
        self._lock = threading.Lock()
        self.public_url: str = ""
        self.last_error: str = ""

    @staticmethod
    def is_available() -> bool:
        return shutil.which("cloudflared") is not None

    def is_running(self) -> bool:
        with self._lock:
            return self._proc is not None and self._proc.poll() is None

    def start(self, local_port: int = DEFAULT_BRIDGE_PORT, tunnel_name: str = "") -> Tuple[bool, str]:
        with self._lock:
            if self._proc is not None and self._proc.poll() is None:
                return True, self.public_url or "cloudflared already running"
            exe = shutil.which("cloudflared")
            if not exe:
                self.last_error = "cloudflared binary not found on PATH"
                return False, self.last_error

            if tunnel_name.strip():
                cmd = [exe, "tunnel", "--no-autoupdate", "run", tunnel_name.strip()]
            else:
                cmd = [exe, "tunnel", "--no-autoupdate", "--url", f"http://127.0.0.1:{int(local_port)}"]

            creationflags = getattr(subprocess, "CREATE_NO_WINDOW", 0)
            try:
                self._proc = subprocess.Popen(
                    cmd,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.STDOUT,
                    text=True,
                    encoding="utf-8",
                    errors="replace",
                    creationflags=creationflags,
                )
                self.last_error = ""
            except Exception as exc:
                self._proc = None
                self.last_error = str(exc)
                return False, self.last_error

            proc_ref = self._proc
            self._reader_thread = threading.Thread(
                target=self._read_output, args=(proc_ref,), daemon=True, name="CloudflaredReader"
            )
            self._reader_thread.start()
            return True, "cloudflared started"

    def _read_output(self, proc: subprocess.Popen) -> None:
        if proc.stdout is None:
            return
        try:
            for line in proc.stdout:
                m = _TRYCLOUDFLARE_RE.search(line)
                if m:
                    wss_url = m.group(0).replace("https://", "wss://", 1)
                    self.public_url = wss_url
                    if self._on_url_discovered:
                        try:
                            self._on_url_discovered(wss_url)
                        except Exception:
                            pass
        except Exception:
            pass

    def stop(self) -> None:
        with self._lock:
            proc = self._proc
            self._proc = None
        if proc is not None:
            try:
                if proc.poll() is None:
                    proc.terminate()
                    proc.wait(timeout=3.0)
            except Exception:
                try:
                    proc.kill()
                except Exception:
                    pass

    def status(self) -> Dict[str, Any]:
        with self._lock:
            running = self._proc is not None and self._proc.poll() is None
            pid = self._proc.pid if running and self._proc is not None else None
        return {
            "available": self.is_available(),
            "running": running,
            "pid": pid,
            "public_url": self.public_url,
            "error": self.last_error,
        }


class PCBridgeServer:
    """Async WebSocket server + tunnel/heartbeat supervisor for Nexa PC <-> Mobile."""

    def __init__(
        self,
        cfg: Optional[Dict[str, Any]] = None,
        on_command: Optional[Callable[[str, Dict[str, Any]], Dict[str, Any]]] = None,
        on_status_change: Optional[Callable[[Dict[str, Any]], None]] = None,
        backoff: Optional[TunnelBackoffStateMachine] = None,
    ) -> None:
        self.cfg = cfg if cfg is not None else {}
        self.on_command = on_command
        self.on_status_change = on_status_change
        self.backoff = backoff or TunnelBackoffStateMachine()

        self.host: str = str(self.cfg.get("pc_bridge_host", DEFAULT_BRIDGE_HOST))
        self.port: int = int(self.cfg.get("pc_bridge_port", DEFAULT_BRIDGE_PORT))
        self.gateway_url: str = str(self.cfg.get("pc_gateway_url", "") or "").strip()
        self.auto_connect: bool = bool(self.cfg.get("pc_bridge_auto_connect", True))
        self.cloudflared_enabled: bool = bool(self.cfg.get("pc_bridge_cloudflared_enabled", False))
        self.cloudflared_tunnel: str = str(self.cfg.get("pc_bridge_cloudflared_tunnel", "") or "").strip()
        self.auth_token: str = str(self.cfg.get("pc_bridge_token", "") or "").strip()

        if not self.auth_token:
            self.host = "127.0.0.1"
            self.cloudflared_enabled = False
        self.cloudflared = CloudflaredManager(on_url_discovered=self._on_tunnel_url_discovered)

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._thread: Optional[threading.Thread] = None
        self._server = None
        self._stop_event: Optional[asyncio.Event] = None
        self._wake_event: Optional[asyncio.Event] = None
        self._ready_event = threading.Event()
        self._running = False
        self._startup_error = ""

        self._clients: Set[Any] = set()
        self._pending_tasks: Dict[str, asyncio.Future] = {}
        self._last_heartbeat_at: Optional[float] = None
        self._bound_port: int = self.port

    def _on_tunnel_url_discovered(self, wss_url: str) -> None:
        self.gateway_url = wss_url
        self.cfg["pc_gateway_url"] = wss_url
        self.backoff.on_success()
        self._emit_status()

    def _emit_status(self) -> None:
        if self.on_status_change:
            try:
                self.on_status_change(self.get_status())
            except Exception:
                pass

    def start(self, *, wait: bool = True) -> None:
        if self._thread is not None and self._thread.is_alive():
            return
        self._ready_event.clear()
        self._startup_error = ""
        self._running = True
        self._thread = threading.Thread(target=self._run_loop, daemon=True, name="NexaPCBridge")
        self._thread.start()
        if wait and not self._ready_event.wait(timeout=20):
            raise TimeoutError("Nexa PC Bridge did not bind within 20 seconds.")
        if wait and self._startup_error:
            raise RuntimeError(self._startup_error)

    def stop(self) -> None:
        self._running = False
        try:
            self.cloudflared.stop()
        except Exception:
            pass
        if self._loop and self._stop_event:
            try:
                self._loop.call_soon_threadsafe(self._stop_event.set)
            except Exception:
                pass
        if self._thread and self._thread.is_alive():
            self._thread.join(timeout=3.0)
        self._thread = None
        self._emit_status()

    def update_config(
        self,
        gateway_url: Optional[str] = None,
        auto_connect: Optional[bool] = None,
        cloudflared_enabled: Optional[bool] = None,
    ) -> None:
        if gateway_url is not None:
            self.gateway_url = gateway_url.strip()
        if auto_connect is not None:
            self.auto_connect = bool(auto_connect)
        if cloudflared_enabled is not None:
            self.cloudflared_enabled = bool(cloudflared_enabled)
            if not self.cloudflared_enabled:
                self.cloudflared.stop()
        if self.auto_connect:
            self.manual_reconnect()
        else:
            self._emit_status()

    def manual_reconnect(self) -> None:
        self.backoff.manual_reconnect()
        if self._loop and self._wake_event:
            try:
                self._loop.call_soon_threadsafe(self._wake_event.set)
            except Exception:
                pass
        self._emit_status()

    def get_status(self) -> Dict[str, Any]:
        return {
            "running": self._running and self._server is not None,
            "starting": self._running and not self._ready_event.is_set(),
            "error": self._startup_error,
            "host": self.host,
            "port": self._bound_port,
            "connected_clients": len(self._clients),
            "gateway_url": self.gateway_url,
            "auto_connect": self.auto_connect,
            "backoff": self.backoff.status_summary(),
            "cloudflared": self.cloudflared.status(),
            "last_heartbeat_at": self._last_heartbeat_at,
        }

    def send_task_to_mobile(
        self,
        task: str,
        tool: Optional[str] = None,
        args: Optional[Dict[str, Any]] = None,
        wait_for_result: bool = True,
        timeout: float = 25.0,
    ) -> Dict[str, Any]:
        if not self._loop or not self._running:
            return {"ok": False, "result": "", "error": "PC Bridge server is not running."}
        if not self._clients:
            return {"ok": False, "result": "", "error": "No mobile device is currently connected."}

        fut = asyncio.run_coroutine_threadsafe(
            self._dispatch_task_to_mobile(task=task, tool=tool, args=args or {}, wait_for_result=wait_for_result, timeout=timeout),
            self._loop,
        )
        try:
            return fut.result(timeout=timeout + 2.0 if wait_for_result else 5.0)
        except Exception as exc:
            return {"ok": False, "result": "", "error": f"Failed to forward task to mobile: {exc}"}

    async def _dispatch_task_to_mobile(
        self,
        task: str,
        tool: Optional[str],
        args: Dict[str, Any],
        wait_for_result: bool,
        timeout: float,
    ) -> Dict[str, Any]:
        if not self._clients:
            return {"ok": False, "result": "", "error": "No mobile device connected."}

        task_id = f"task-{uuid.uuid4().hex[:10]}"
        payload = json.dumps({
            "type": "pc_task",
            "id": task_id,
            "task": task,
            "tool": tool,
            "args": args,
            "ts": int(time.time() * 1000),
        })

        loop = asyncio.get_running_loop()
        pending_fut: Optional[asyncio.Future] = None
        if wait_for_result:
            pending_fut = loop.create_future()
            self._pending_tasks[task_id] = pending_fut

        sent = 0
        for ws in list(self._clients):
            try:
                await ws.send(payload)
                sent += 1
            except Exception:
                self._clients.discard(ws)

        if sent == 0:
            self._pending_tasks.pop(task_id, None)
            return {"ok": False, "result": "", "error": "Mobile client disconnected before send."}

        if not wait_for_result or pending_fut is None:
            return {"ok": True, "result": f"Forwarded task {task_id} to {sent} mobile client(s).", "error": None}

        try:
            resp = await asyncio.wait_for(pending_fut, timeout=timeout)
            return resp
        except asyncio.TimeoutError:
            return {"ok": False, "result": "", "error": f"Timed out waiting for mobile response ({timeout}s)."}
        finally:
            self._pending_tasks.pop(task_id, None)

    def _run_loop(self) -> None:
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        self._loop = loop
        self._stop_event = asyncio.Event()
        self._wake_event = asyncio.Event()
        try:
            loop.run_until_complete(self._serve_forever())
        except Exception as exc:
            self._startup_error = f"Could not start PC Bridge on {self.host}:{self.port} ({type(exc).__name__})."
        finally:
            self._running = False
            self._ready_event.set()
            self._emit_status()
            try:
                loop.close()
            except Exception:
                pass

    async def _serve_forever(self) -> None:
        self._server = await websockets.serve(self._handle_client, self.host, self.port)
        if self._server.sockets:
            self._bound_port = int(self._server.sockets[0].getsockname()[1])
        self._ready_event.set()
        self._emit_status()

        monitor_task = asyncio.create_task(self._monitor_loop())
        assert self._stop_event is not None
        await self._stop_event.wait()

        monitor_task.cancel()
        try:
            await monitor_task
        except asyncio.CancelledError:
            pass

        for ws in list(self._clients):
            try:
                await ws.close()
            except Exception:
                pass
        self._clients.clear()

        self._server.close()
        await self._server.wait_closed()
        self._server = None

    async def _monitor_loop(self) -> None:
        assert self._stop_event is not None and self._wake_event is not None
        while not self._stop_event.is_set():
            # 1. Heartbeat connected clients
            if self._clients:
                ping_msg = json.dumps({"type": "ping", "ts": int(time.time() * 1000)})
                for ws in list(self._clients):
                    try:
                        await ws.send(ping_msg)
                    except Exception:
                        self._clients.discard(ws)
                if self._clients and self.backoff.state != "CONNECTED":
                    self.backoff.on_success()
                    self._emit_status()

            # 2. Optional cloudflared / gateway auto-connect check with 1m/30m backoff
            if self.auto_connect and (self.cloudflared_enabled or self.gateway_url):
                if self.backoff.should_retry_now():
                    await self._attempt_tunnel_check()

            self._wake_event.clear()
            try:
                await asyncio.wait_for(self._wake_event.wait(), timeout=HEARTBEAT_INTERVAL_SEC)
            except asyncio.TimeoutError:
                pass

    async def _attempt_tunnel_check(self) -> None:
        self.backoff.on_attempt_start()
        self._emit_status()

        if self.cloudflared_enabled and not self.cloudflared.is_running():
            ok, reason = self.cloudflared.start(local_port=self._bound_port, tunnel_name=self.cloudflared_tunnel)
            if not ok:
                self.backoff.on_failure(reason)
                self._emit_status()
                return

        if self._clients:
            self.backoff.on_success()
            self._emit_status()
            return

        if self.gateway_url:
            ok, reason = await self._probe_gateway(self.gateway_url)
            if ok:
                self.backoff.on_success()
            else:
                self.backoff.on_failure(reason)
            self._emit_status()
            return

        if self.cloudflared.is_running():
            self.backoff.on_success()
            self._emit_status()

    async def _probe_gateway(self, url: str) -> Tuple[bool, str]:
        try:
            async with websockets.connect(url, open_timeout=5.0, close_timeout=2.0) as ws:
                await ws.send(json.dumps({"type": "ping", "id": "pc-probe", "ts": int(time.time() * 1000)}))
                await asyncio.wait_for(ws.recv(), timeout=4.0)
            return True, ""
        except Exception as exc:
            return False, str(exc) or "tunnel offline"

    async def _handle_client(self, websocket: Any) -> None:
        self._clients.add(websocket)
        self.backoff.on_success()
        self._emit_status()
        try:
            async for raw in websocket:
                await self._process_message(websocket, raw)
        except ConnectionClosed:
            pass
        except Exception:
            pass
        finally:
            self._clients.discard(websocket)
            self._emit_status()

    async def _process_message(self, websocket: Any, raw: Any) -> None:
        if not isinstance(raw, str):
            return
        try:
            msg = json.loads(raw)
        except json.JSONDecodeError:
            await websocket.send(json.dumps({"type": "error", "error": "Invalid JSON"}))
            return

        mtype = str(msg.get("type", "")).lower()
        req_id = msg.get("id")

        if mtype == "ping":
            self._last_heartbeat_at = time.time()
            await websocket.send(
                json.dumps({
                    "type": "pong",
                    "id": req_id,
                    "ts": int(time.time() * 1000),
                    "pc_status": "ready",
                })
            )
            return

        if mtype == "pong":
            self._last_heartbeat_at = time.time()
            return

        if mtype == "hello":
            token = str(msg.get("token", "") or "")
            if self.auth_token and token != self.auth_token:
                await websocket.send(json.dumps({"type": "hello_ack", "ok": False, "error": "unauthorized"}))
                await websocket.close(code=4001, reason="unauthorized")
                return
            await websocket.send(json.dumps({"type": "hello_ack", "ok": True, "assistant": "Nexa"}))
            return

        if mtype == "pc_task_result":
            task_id = str(req_id or "")
            fut = self._pending_tasks.get(task_id)
            if fut and not fut.done():
                fut.set_result({
                    "ok": bool(msg.get("ok", True)),
                    "result": str(msg.get("result", "")),
                    "error": msg.get("error"),
                })
            return

        if mtype == "command":
            text = str(msg.get("text", "") or "").strip()
            ctx = msg.get("context") if isinstance(msg.get("context"), dict) else {}
            cmd_id = str(req_id or uuid.uuid4().hex[:10])
            if not text:
                await websocket.send(json.dumps({
                    "type": "command_result",
                    "id": cmd_id,
                    "ok": False,
                    "speak": "",
                    "display": "",
                    "used_tools": False,
                    "error": "Empty command text",
                }))
                return

            await websocket.send(json.dumps({
                "type": "status",
                "id": cmd_id,
                "state": "thinking",
                "detail": "Executing on PC...",
            }))

            loop = asyncio.get_running_loop()
            try:
                if self.on_command is not None:
                    res = await loop.run_in_executor(None, self.on_command, text, ctx)
                else:
                    res = {"ok": False, "speak": "", "display": "", "used_tools": False, "error": "No command handler"}
            except Exception as exc:
                res = {"ok": False, "speak": "Error running command on PC.", "display": f"**Error:** `{exc}`", "used_tools": False, "error": str(exc)}

            await websocket.send(json.dumps({
                "type": "command_result",
                "id": cmd_id,
                "ok": bool(res.get("ok", True)),
                "speak": str(res.get("speak", "")),
                "display": str(res.get("display", "")),
                "used_tools": bool(res.get("used_tools", False)),
                "error": res.get("error"),
            }))
            return

        await websocket.send(json.dumps({"type": "error", "id": req_id, "error": f"Unknown message type: {mtype}"}))
