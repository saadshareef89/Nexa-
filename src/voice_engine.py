"""
Voice Engine v5.1 — Instant-Connect 100% Stealth Background Voice Bridge + Clean Asyncio Shutdown!
- Launches isolated Edge/Chrome off-screen (-2400,-2400) with renderer AWAKE (NO startup SW_HIDE stall!),
  and cloaks within 20ms via WS_EX_TOOLWINDOW + alpha=0 + WS_EX_TRANSPARENT + SW_SHOWNOACTIVATE (0 taskbar icon!).
- Clean aiohttp AppRunner.cleanup() on stop() -> ZERO 'Task was destroyed' warnings!
"""
import asyncio, json, math, os, queue, re, shutil, socket, subprocess, sys, threading, time
from pathlib import Path
from typing import Callable, Optional, Tuple

import numpy as np
from aiohttp import web

from win_utils import cloak_window_background, find_windows_by_title_or_pid, get_app_root, is_window_visible, kill_nexa_bridge_processes, kill_process_tree

ROOT_DIR = get_app_root()
BRIDGE_TITLES = ["Nexa Voice Bridge", "127.0.0.1:8765", "stt-bridge"]


def split_thinking_and_response(raw_text: str) -> Tuple[str, str]:
    if not raw_text: return "", ""
    thinks = re.findall(r"<\s*think\s*>(.*?)<\s*/\s*think\s*>", raw_text, flags=re.DOTALL | re.IGNORECASE)
    cleaned = re.sub(r"<\s*think\s*>.*?<\s*/\s*think\s*>", "", raw_text, flags=re.DOTALL | re.IGNORECASE).strip()
    return "\n\n".join(t.strip() for t in thinks if t.strip()), cleaned


def sanitize_spoken_chunk(text: str) -> str:
    if not text: return ""
    s = re.sub(r"<\s*/?\s*(?:speak|display|think|tool_call)\s*>?", " ", text, flags=re.IGNORECASE)
    s = re.sub(r"(?<!\w)/+\s*(?:speak|display|think|tool_call)\b", " ", s, flags=re.IGNORECASE)
    s = re.sub(r"```[\s\S]*?```", " ", s)
    s = re.sub(r"(?m)^\s*\|.*\|\s*$", " ", s)
    s = re.sub(r"!\[[^\]]*\]\([^\)]*\)", " ", s)
    s = re.sub(r"\[([^\]]+)\]\([^\)]+\)", r"\1", s)
    s = re.sub(r"https?://\S+", "the link in the panel", s)
    s = re.sub(r"[`*_~#>|]+", "", s)
    return re.sub(r"\s+", " ", s).strip()


def extract_speak_and_display(raw_text: str) -> Tuple[str, str]:
    _, cleaned = split_thinking_and_response(raw_text)
    if not cleaned: return "", ""
    sm = re.search(r"<\s*speak\s*>(.*?)(?:<\s*/\s*speak(?:\s*>|\s*$)|(?<![<\w])/\s*speak\b|(?=<\s*display\s*>)|$)", cleaned, flags=re.DOTALL | re.IGNORECASE)
    dm = re.search(r"<\s*display\s*>(.*?)(?:<\s*/\s*display(?:\s*>|\s*$)|$)", cleaned, flags=re.DOTALL | re.IGNORECASE)
    if sm:
        spoken_raw = sm.group(1).strip()
        if dm:
            db = dm.group(1).strip()
            display_md = f"{spoken_raw}\n\n{db}" if db else spoken_raw
        else:
            rem = re.sub(r"<\s*speak\s*>.*?(?:<\s*/\s*speak(?:\s*>|\s*$)|(?<![<\w])/\s*speak\b|(?=<\s*display\s*>)|$)", "", cleaned, flags=re.DOTALL | re.IGNORECASE).strip()
            display_md = f"{spoken_raw}\n\n{rem}" if rem else spoken_raw
    else:
        spoken_raw, display_md = cleaned, cleaned
    has_table = bool(re.search(r"(?m)^\s*\|.+\|\s*$", spoken_raw))
    has_code = "```" in spoken_raw
    s = sanitize_spoken_chunk(spoken_raw)
    if has_table and "table" not in s.lower(): s = (s + " Check out the table right here on your screen!").strip()
    elif has_code and "code" not in s.lower() and "panel" not in s.lower(): s = (s + " I've put the code in your panel!").strip()
    if not s and (has_table or has_code): s = "Here you go! Check out the details in the panel."
    return s, display_md


class VoiceEngine:
    def __init__(self, cfg: dict, on_stt_interim, on_stt_final, on_stt_state, on_bridge_status, on_mouth_level, on_tts_state, on_speaking_chunk, on_one_breath_wake, on_one_breath_toggled):
        self.cfg = cfg; self.port = int(cfg.get("stt_bridge_port", 8765)); self.aop_ctrl_port = int(cfg.get("aop_udp_ctrl_port", 8766))
        self.stt_lang = cfg.get("stt_lang", "en-US"); self.silence_ms = int(cfg.get("stt_silence_ms", 1800))
        self.one_breath_mode = bool(cfg.get("one_breath_mode", False)); self.sfx_enabled = bool(cfg.get("sfx_enabled", True))
        self.voice = cfg.get("tts_voice", "en-US-AvaNeural"); self.rate = cfg.get("tts_rate", "+6%"); self.pitch = cfg.get("tts_pitch", "+5Hz")

        self.on_stt_interim = on_stt_interim; self.on_stt_final = on_stt_final; self.on_stt_state = on_stt_state
        self.on_bridge_status = on_bridge_status; self.on_mouth_level = on_mouth_level; self.on_tts_state = on_tts_state
        self.on_speaking_chunk = on_speaking_chunk; self.on_one_breath_wake = on_one_breath_wake; self.on_one_breath_toggled = on_one_breath_toggled

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._runner: Optional[web.AppRunner] = None
        self._server_thread: Optional[threading.Thread] = None
        self._server_ready = threading.Event()
        self._ws_clients = set()
        self._bridge_proc = None
        self._bridge_pid: Optional[int] = None
        self._user_wants_bridge_visible = False
        self._pending_listen = False
        self._cloud_cancel = None
        self._cloud_thread = None
        self._running = True

        self._active_session = 0; self._stop_event = threading.Event(); self._speaking = False
        self._text_q: queue.Queue = queue.Queue(); self._pcm_q: queue.Queue = queue.Queue(maxsize=8)
        self._sfx_cache = self._build_sfx_bank(); self._last_glide_sfx = 0.0

    def start(self) -> None:
        self._server_thread = threading.Thread(target=self._run_server_thread, daemon=True)
        self._server_thread.start()
        threading.Thread(target=self._tts_prefetch_worker, daemon=True).start()
        threading.Thread(target=self._tts_playback_worker, daemon=True).start()
        self._server_ready.wait(timeout=2.5)

    def stop(self) -> None:
        self._running = False; self.stop_listen(); self.stop_speaking()
        try: self._text_q.put_nowait(None)
        except Exception: pass
        try: self._pcm_q.put_nowait(None)
        except Exception: pass
        self._kill_bridge_proc()
        if self._loop and self._loop.is_running():
            fut = asyncio.run_coroutine_threadsafe(self._shutdown_aiohttp(), self._loop)
            try: fut.result(timeout=2.0)
            except Exception: pass
            self._loop.call_soon_threadsafe(self._loop.stop)
        if self._server_thread and self._server_thread.is_alive():
            self._server_thread.join(timeout=1.5)

    async def _shutdown_aiohttp(self) -> None:
        for ws in list(self._ws_clients):
            try: await ws.close()
            except Exception: pass
        self._ws_clients.clear()
        if self._runner is not None:
            try: await self._runner.cleanup()
            except Exception: pass
            self._runner = None

    def _kill_bridge_proc(self) -> None:
        if self._bridge_pid:
            kill_process_tree(self._bridge_pid)
        if self._bridge_proc and self._bridge_proc.poll() is None:
            try: self._bridge_proc.terminate()
            except Exception: pass
        self._bridge_proc = None; self._bridge_pid = None
        kill_nexa_bridge_processes(".voice_profile")

    def set_sfx_enabled(self, enabled: bool) -> None: self.sfx_enabled = bool(enabled)

    def update_bridge_config(self, silence_ms: Optional[int] = None, one_breath: Optional[bool] = None) -> None:
        payload = {"cmd": "config"}
        if silence_ms is not None: self.silence_ms = max(1000, min(3800, int(silence_ms))); payload["silence_ms"] = self.silence_ms
        if one_breath is not None:
            self.one_breath_mode = bool(one_breath); payload["one_breath"] = self.one_breath_mode
            self.notify_aop("one_breath", {"enabled": self.one_breath_mode})
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps(payload)), self._loop)

    def notify_aop(self, cmd: str, extra: Optional[dict] = None) -> None:
        try:
            body = {"cmd": cmd}; body.update(extra or {})
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.sendto(json.dumps(body).encode("utf-8"), ("127.0.0.1", self.aop_ctrl_port)); s.close()
        except Exception: pass

    def _build_sfx_bank(self) -> dict:
        sr = 24000; bank = {}
        def es(f0, f1, dur, amp=0.13):
            n = int(sr * dur); t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
            ph = 2 * math.pi * np.cumsum(np.linspace(f0, f1, n, dtype=np.float32)) / sr
            return (amp * (np.sin(math.pi * t / dur) ** 1.3) * np.sin(ph)).astype(np.float32)
        bank["wake"] = np.concatenate([es(690, 770, 0.028, 0.13), es(1040, 1120, 0.036, 0.15)])
        bank["click"] = es(720, 340, 0.038, 0.13)
        bank["double_click"] = np.concatenate([es(700, 360, 0.034, 0.13), np.zeros(int(sr * 0.034), dtype=np.float32), es(860, 430, 0.038, 0.14)])
        bank["right_click"] = es(460, 230, 0.046, 0.14)
        rng = np.random.default_rng(42); n_sh = int(sr * 0.036); t_sh = np.linspace(0, 0.036, n_sh, endpoint=False, dtype=np.float32)
        hp = np.diff(rng.standard_normal(n_sh).astype(np.float32), prepend=0.0) * np.exp(-t_sh * 65.0) * 0.048
        bank["capture"] = np.concatenate([es(1480, 940, 0.022, 0.08), hp.astype(np.float32)])
        n_gl = int(sr * 0.080); t_gl = np.linspace(0, 0.080, n_gl, endpoint=False, dtype=np.float32)
        whoosh = np.convolve(rng.standard_normal(n_gl).astype(np.float32), np.ones(9, dtype=np.float32) / 9.0, mode="same")
        bank["glide"] = (whoosh * (np.sin(math.pi * t_gl / 0.080) ** 2) * 0.046).astype(np.float32)
        bank["type"] = es(580, 420, 0.024, 0.07)
        bank["done"] = np.concatenate([es(784, 784, 0.058, 0.11), es(1046, 1060, 0.082, 0.13)])
        bank["alarm"] = np.concatenate([es(880, 880, 0.09, 0.16), np.zeros(int(sr * 0.05), dtype=np.float32), es(1174, 1174, 0.12, 0.17), np.zeros(int(sr * 0.05), dtype=np.float32), es(1318, 1318, 0.15, 0.17)])
        bank["show"] = es(390, 760, 0.082, 0.12); bank["hide"] = es(640, 300, 0.078, 0.11); bank["dock"] = es(520, 740, 0.055, 0.10)
        return bank

    def play_sfx(self, kind: str) -> None:
        if not self.sfx_enabled: return
        if kind == "glide":
            now = time.time()
            if now - self._last_glide_sfx < 0.35: return
            self._last_glide_sfx = now
        sig = self._sfx_cache.get(kind)
        if sig is None: return
        def _play():
            try:
                import sounddevice as sd
                with sd.OutputStream(samplerate=24000, channels=1, dtype="float32") as st: st.write(sig.reshape(-1, 1))
            except Exception: pass
        threading.Thread(target=_play, daemon=True).start()

    def _run_server_thread(self) -> None:
        loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop); self._loop = loop
        try:
            loop.run_until_complete(self._start_aiohttp())
            self._server_ready.set()
            loop.run_forever()
        except Exception as e:
            print(f"[VoiceEngine] Bridge server error: {e}", flush=True)
            self._server_ready.set()
        finally:
            try:
                pending = asyncio.all_tasks(loop)
                for task in pending: task.cancel()
                if pending: loop.run_until_complete(asyncio.gather(*pending, return_exceptions=True))
                loop.close()
            except Exception: pass

    async def _start_aiohttp(self) -> None:
        app = web.Application()
        app.router.add_get("/stt-bridge", self._handle_bridge_page)
        app.router.add_get("/ws/stt", self._handle_ws)
        self._runner = web.AppRunner(app); await self._runner.setup()
        await web.TCPSite(self._runner, "127.0.0.1", self.port).start()

    async def _handle_bridge_page(self, request):
        p = ROOT_DIR / "src" / "web_stt_bridge.html"
        if not p.exists() and hasattr(sys, "_MEIPASS"):
            p = Path(sys._MEIPASS) / "src" / "web_stt_bridge.html"
        return web.Response(text=p.read_text("utf-8"), content_type="text/html", headers={"Cache-Control": "no-store, no-cache, must-revalidate, max-age=0"})

    async def _handle_ws(self, request):
        origin = request.headers.get("Origin")
        if origin != f"http://127.0.0.1:{self.port}":
            raise web.HTTPForbidden()
        ws = web.WebSocketResponse(); await ws.prepare(request)
        self._ws_clients.add(ws); self.on_bridge_status(True)
        if not self._user_wants_bridge_visible:
            threading.Thread(target=self._cloak_now, daemon=True).start()
        try:
            await ws.send_str(json.dumps({"cmd": "config", "silence_ms": self.silence_ms, "one_breath": self.one_breath_mode}))
            if self._pending_listen:
                self._pending_listen = False
                await ws.send_str(json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms}))
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try: data = json.loads(msg.data)
                    except Exception: continue
                    t = data.get("type")
                    if t == "hello" and data.get("engine") not in ("web_speech_v4", "web_speech_v5"):
                        await ws.send_str(json.dumps({"cmd": "reload"})); continue
                    if t == "stt_started": self.notify_aop("stt_start"); self.on_stt_state(True, "Listening...")
                    elif t == "interim": self.on_stt_interim(data.get("text", ""))
                    elif t == "final":
                        self.notify_aop("stt_stop"); self.on_stt_state(False, "")
                        txt = data.get("text", "").strip()
                        if txt: self.on_stt_final(txt)
                    elif t == "stt_ended": self.notify_aop("stt_stop"); self.on_stt_state(False, data.get("reason", ""))
                    elif t == "error":
                        self.notify_aop("stt_stop"); err = data.get("error", "error")
                        if err == "mic_permission_denied": self.show_bridge_window()
                        self.on_stt_state(False, err)
                    elif t == "one_breath_wake": self.on_one_breath_wake(data.get("text", ""))
                    elif t == "one_breath_changed":
                        en = bool(data.get("enabled", False)); self.one_breath_mode = en
                        self.notify_aop("one_breath", {"enabled": en}); self.on_one_breath_toggled(en)
        finally:
            self._ws_clients.discard(ws); self.notify_aop("stt_stop"); self.on_bridge_status(len(self._ws_clients) > 0)
        return ws

    def _preseed_mic(self, profile_dir: Path) -> None:
        try:
            dd = profile_dir / "Default"; dd.mkdir(parents=True, exist_ok=True); pp = dd / "Preferences"
            prefs = json.loads(pp.read_text("utf-8")) if pp.exists() else {}
            prefs.setdefault("profile", {}).setdefault("content_settings", {}).setdefault("exceptions", {}).setdefault("media_stream_mic", {})[f"http://127.0.0.1:{self.port},*"] = {"last_modified": "13380000000000000", "setting": 1}
            pp.write_text(json.dumps(prefs), encoding="utf-8")
        except Exception: pass

    def _cloak_now(self) -> int:
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        for h in hs: cloak_window_background(h, hide=True)
        return len(hs)

    def _stealth_watchdog_loop(self) -> None:
        deadline = time.time() + 5.0
        cloaked_set = set()
        while self._running and not self._user_wants_bridge_visible and time.time() < deadline:
            hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
            for h in hs:
                if h not in cloaked_set or is_window_visible(h):
                    cloak_window_background(h, hide=True)
                    cloaked_set.add(h)
            time.sleep(0.020)

    def show_bridge_window(self) -> None:
        self._user_wants_bridge_visible = True
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        if hs:
            for h in hs: cloak_window_background(h, hide=False, move_onscreen=True)
        else: self.open_browser_bridge(hidden=False)

    def toggle_bridge_window(self) -> None:
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        if not hs: self._user_wants_bridge_visible = True; self.open_browser_bridge(hidden=False); return
        any_vis = any(is_window_visible(h) for h in hs)
        self._user_wants_bridge_visible = not any_vis
        for h in hs: cloak_window_background(h, hide=any_vis, move_onscreen=(not any_vis))

    def open_browser_bridge(self, hidden: bool = True) -> None:
        """Launches Chromium/Edge off-screen with renderer AWAKE + instant WS_EX_TOOLWINDOW cloaking (0 taskbar icon!)."""
        self._user_wants_bridge_visible = not hidden
        if self._ws_clients:
            if not hidden: self.show_bridge_window()
            else: self._cloak_now()
            return
        url = f"http://127.0.0.1:{self.port}/stt-bridge"
        pdir = ROOT_DIR / ".voice_profile"; self._preseed_mic(pdir)
        for exe in [
            r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            shutil.which("msedge"), shutil.which("chrome"),
        ]:
            if exe and os.path.exists(exe):
                args = [
                    exe, f"--app={url}", f"--user-data-dir={pdir}",
                    "--use-fake-ui-for-media-stream", "--autoplay-policy=no-user-gesture-required",
                    "--disable-background-timer-throttling", "--disable-renderer-backgrounding",
                    "--disable-backgrounding-occluded-windows", "--disable-extensions", "--disable-sync",
                    "--no-first-run", "--no-default-browser-check", "--window-size=360,285",
                ]
                if hidden:
                    args.append("--window-position=-2400,-2400")
                try:
                    # Do NOT pass SW_HIDE in STARTUPINFO so Chromium connects WS instantaneously; cloak within 20ms!
                    self._bridge_proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    self._bridge_pid = self._bridge_proc.pid
                    if hidden:
                        threading.Thread(target=self._stealth_watchdog_loop, daemon=True).start()
                    return
                except Exception: pass
        try: os.startfile(url)
        except Exception: pass

    def trigger_listen(self) -> bool:
        self.stop_speaking()
        if not self.one_breath_mode and os.getenv("NVIDIA_API_KEY", "").startswith("nvapi-"):
            if self._cloud_thread and self._cloud_thread.is_alive() and not self._cloud_cancel.is_set():
                return True
            cancel = self._cloud_cancel = threading.Event()
            self._cloud_thread = threading.Thread(target=self._cloud_listen, args=(cancel,), daemon=True)
            self._cloud_thread.start()
            return True
        return self._browser_listen()

    def _cloud_listen(self, cancel):
        from desktop_stt import capture_command, transcribe_pcm
        self.notify_aop("stt_start")
        try:
            audio = capture_command(cancel, max(1.0, self.silence_ms / 1000), lambda: self.on_stt_state(True, "Listening · NVIDIA"))
            if cancel.is_set(): return
            if not audio:
                self.on_stt_state(False, "silence")
                return
            self.on_stt_interim("Transcribing with NVIDIA…")
            text = transcribe_pcm(audio, self.stt_lang if self.stt_lang else "multi")
            if not cancel.is_set():
                self.on_stt_state(False, "" if text else "No words recognized. Try speaking closer to the microphone.")
                if text: self.on_stt_final(text)
        except Exception as exc:
            if not cancel.is_set():
                code = getattr(exc, "code", None)
                detail = str(code()).split(".")[-1] if callable(code) else type(exc).__name__
                self.on_stt_state(False, f"NVIDIA speech failed ({detail}). Repeat your command in the browser microphone.")
                self._browser_listen()
        finally:
            if self._cloud_cancel is cancel and not self._pending_listen: self.notify_aop("stt_stop")

    def _browser_listen(self) -> bool:
        if not self._ws_clients:
            self._pending_listen = True; self.open_browser_bridge(hidden=True); return False
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms})), self._loop)
        return True

    def stop_listen(self) -> None:
        if self._cloud_cancel: self._cloud_cancel.set()
        self._pending_listen = False; self.notify_aop("stt_stop")
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "stop"})), self._loop)

    async def _broadcast(self, payload: str) -> None:
        for ws in list(self._ws_clients):
            try: await ws.send_str(payload)
            except Exception: self._ws_clients.discard(ws)

    def begin_stream_session(self) -> int:
        self.stop_speaking(); self._stop_event.clear(); return self._active_session
    def enqueue_stream_chunk(self, text: str, session_id: int) -> None:
        clean = sanitize_spoken_chunk(text)
        if clean and session_id == self._active_session: self._text_q.put((session_id, clean))
    def end_stream_session(self, session_id: int) -> None:
        if session_id == self._active_session: self._text_q.put((session_id, "__END__"))
    def speak(self, text: str) -> None:
        clean = sanitize_spoken_chunk(text)
        if not clean: return
        sid = self.begin_stream_session()
        for p in [x.strip() for x in re.split(r"(?<=[.!?])\s+", clean) if x.strip()]: self.enqueue_stream_chunk(p, sid)
        self.end_stream_session(sid)
    def stop_speaking(self) -> None:
        self._active_session += 1; self._stop_event.set()
        for q in (self._text_q, self._pcm_q):
            while True:
                try: q.get_nowait()
                except queue.Empty: break
        try: self._pcm_q.put_nowait((0, None, ""))
        except Exception: pass
        self.on_mouth_level(0.0)
    def is_speaking(self) -> bool: return self._speaking

    def _tts_prefetch_worker(self) -> None:
        loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop)
        while self._running:
            item = self._text_q.get()
            if item is None: break
            sid, chunk_text = item
            if sid != self._active_session: continue
            if chunk_text == "__END__": self._pcm_q.put((sid, None, "")); continue
            try:
                mp3 = loop.run_until_complete(self._synth_mp3(chunk_text, sid))
                if not mp3 or sid != self._active_session: continue
                import miniaudio
                dec = miniaudio.decode(mp3, output_format=miniaudio.SampleFormat.FLOAT32, nchannels=1, sample_rate=24000)
                pcm = np.frombuffer(dec.samples, dtype=np.float32).copy()
                nz = np.where(np.abs(pcm) > 0.004)[0]
                if len(nz) > 240: pcm = pcm[max(0, int(nz[0]) - 420) : min(len(pcm), int(nz[-1]) + 1000)]
                if sid == self._active_session: self._pcm_q.put((sid, pcm, chunk_text))
            except Exception as e: print(f"[VoiceEngine] Stream TTS warning: {e}", flush=True)

    async def _synth_mp3(self, text: str, sid: int) -> bytes:
        import edge_tts
        chunks = []
        async for ev in edge_tts.Communicate(text, voice=self.voice, rate=self.rate, pitch=self.pitch).stream():
            if sid != self._active_session or self._stop_event.is_set(): return b""
            if ev["type"] == "audio": chunks.append(ev["data"])
        return b"".join(chunks)

    def _tts_playback_worker(self) -> None:
        import sounddevice as sd
        sr, block = 24000, 480
        pending = None
        while self._running:
            item = pending if pending is not None else self._pcm_q.get()
            pending = None
            if item is None: break
            sid, pcm, chunk_text = item
            if sid != self._active_session or pcm is None: continue
            self._speaking = True; self.on_tts_state(True); self.notify_aop("tts_start")
            try:
                with sd.OutputStream(samplerate=sr, channels=1, dtype="float32", blocksize=block) as stream:
                    cur, cur_txt = pcm, chunk_text
                    while cur is not None and sid == self._active_session and not self._stop_event.is_set():
                        dur_sec = max(0.3, len(cur) / float(sr))
                        if cur_txt: self.on_speaking_chunk(cur_txt, dur_sec)
                        for i in range(0, len(cur), block):
                            if sid != self._active_session or self._stop_event.is_set(): break
                            f = cur[i : i + block]
                            if len(f) < block: pad = np.zeros(block, dtype=np.float32); pad[: len(f)] = f; f = pad
                            self.on_mouth_level(min(1.0, max(0.0, (float(np.sqrt(np.mean(f * f))) - 0.010) * 5.6)))
                            stream.write(f.reshape(-1, 1))
                        if sid != self._active_session or self._stop_event.is_set(): break
                        try:
                            nxt = self._pcm_q.get(timeout=4.0)
                            if nxt is None: return
                            if nxt[0] != sid:
                                pending = nxt
                                break
                            if nxt[1] is None: break
                            cur, cur_txt = nxt[1], nxt[2]
                        except queue.Empty: break
            except Exception as e: print(f"[VoiceEngine] Playback error: {e}", flush=True)
            finally:
                self._speaking = False; self.on_mouth_level(0.0); self.on_tts_state(False); self.notify_aop("tts_stop")

