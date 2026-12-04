"""Unit tests for PCBridgeServer, TunnelBackoffStateMachine, and PC->Mobile forwarding."""

import asyncio
import json
import sys
import unittest
from pathlib import Path

import websockets

SRC_DIR = Path(__file__).resolve().parent
if str(SRC_DIR) not in sys.path:
    sys.path.insert(0, str(SRC_DIR))

from pc_bridge import (
    BACKOFF_INTERVAL_SEC,
    DEFAULT_BRIDGE_PORT,
    RETRY_INTERVAL_SEC,
    PCBridgeServer,
    TunnelBackoffStateMachine,
)


class FakeClock:
    def __init__(self, start: float = 1000.0) -> None:
        self.now = start

    def __call__(self) -> float:
        return self.now

    def advance(self, seconds: float) -> None:
        self.now += seconds


class TestTunnelBackoffStateMachine(unittest.TestCase):
    def test_1m_retry_then_30m_backoff_and_manual_reset(self) -> None:
        clock = FakeClock()
        sm = TunnelBackoffStateMachine(time_fn=clock)

        self.assertEqual(sm.state, "IDLE")
        self.assertTrue(sm.should_retry_now())

        # First failure -> 1 minute retry (60s)
        sm.on_attempt_start()
        delay1 = sm.on_failure("connection refused")
        self.assertEqual(delay1, RETRY_INTERVAL_SEC)
        self.assertEqual(sm.state, "RETRY_1M")
        self.assertEqual(sm.consecutive_failures, 1)
        self.assertFalse(sm.should_retry_now())

        clock.advance(59.0)
        self.assertFalse(sm.should_retry_now())
        clock.advance(1.0)
        self.assertTrue(sm.should_retry_now())

        # Second failure -> 30 minute backoff (1800s)
        sm.on_attempt_start()
        delay2 = sm.on_failure("tunnel offline")
        self.assertEqual(delay2, BACKOFF_INTERVAL_SEC)
        self.assertEqual(sm.state, "BACKOFF_30M")
        self.assertEqual(sm.consecutive_failures, 2)
        self.assertFalse(sm.should_retry_now())

        clock.advance(1799.0)
        self.assertFalse(sm.should_retry_now())
        clock.advance(1.0)
        self.assertTrue(sm.should_retry_now())

        # Manual reconnect resets immediately
        sm.manual_reconnect()
        self.assertEqual(sm.state, "IDLE")
        self.assertEqual(sm.consecutive_failures, 0)
        self.assertTrue(sm.should_retry_now())

        # Failure then success resets failures
        sm.on_failure("transient")
        self.assertEqual(sm.state, "RETRY_1M")
        sm.on_success()
        self.assertEqual(sm.state, "CONNECTED")
        self.assertEqual(sm.consecutive_failures, 0)


class TestPCBridgeWebSocket(unittest.TestCase):
    def test_ws_commands_heartbeat_and_pc_to_mobile_task(self) -> None:
        self.assertEqual(DEFAULT_BRIDGE_PORT, 8770)
        received_cmds = []

        def fake_on_command(text: str, ctx: dict) -> dict:
            received_cmds.append((text, ctx))
            if "chrome" in text.lower():
                return {"ok": True, "speak": "Opened Chrome!", "display": "Launched Google Chrome.", "used_tools": True, "error": None}
            return {"ok": True, "speak": "All good on PC.", "display": "Active window: VS Code.", "used_tools": True, "error": None}

        server = PCBridgeServer(
            cfg={"pc_bridge_host": "127.0.0.1", "pc_bridge_port": 0, "pc_bridge_auto_connect": False},
            on_command=fake_on_command,
        )
        server.start()
        try:
            port = server.get_status()["port"]
            self.assertGreater(port, 0)

            # No client connected -> graceful error
            no_client = server.send_task_to_mobile("Ring my phone", wait_for_result=True, timeout=1.0)
            self.assertFalse(no_client["ok"])

            async def run_client() -> None:
                uri = f"ws://127.0.0.1:{port}"
                async with websockets.connect(uri) as ws:
                    # 1. Hello
                    await ws.send(json.dumps({"type": "hello", "device": "android", "token": ""}))
                    hello_ack = json.loads(await ws.recv())
                    self.assertEqual(hello_ack["type"], "hello_ack")
                    self.assertTrue(hello_ack["ok"])

                    # 2. Ping / Pong
                    await ws.send(json.dumps({"type": "ping", "id": "p1", "ts": 12345}))
                    pong = json.loads(await ws.recv())
                    self.assertEqual(pong["type"], "pong")
                    self.assertEqual(pong["id"], "p1")
                    self.assertEqual(pong["pc_status"], "ready")

                    # 3. Mobile -> PC command
                    await ws.send(json.dumps({"type": "command", "id": "c1", "text": "open Chrome", "context": {"source": "mobile"}}))
                    status_msg = json.loads(await ws.recv())
                    self.assertEqual(status_msg["type"], "status")
                    self.assertEqual(status_msg["id"], "c1")
                    cmd_res = json.loads(await ws.recv())
                    self.assertEqual(cmd_res["type"], "command_result")
                    self.assertEqual(cmd_res["id"], "c1")
                    self.assertTrue(cmd_res["ok"])
                    self.assertEqual(cmd_res["speak"], "Opened Chrome!")

                    # 4. PC -> Mobile task forwarding
                    loop = asyncio.get_running_loop()
                    fwd_fut = loop.run_in_executor(
                        None,
                        lambda: server.send_task_to_mobile("Send WhatsApp to Alex", tool="send_whatsapp", args={"to": "Alex"}, wait_for_result=True, timeout=5.0),
                    )
                    pushed = json.loads(await ws.recv())
                    self.assertEqual(pushed["type"], "pc_task")
                    self.assertEqual(pushed["task"], "Send WhatsApp to Alex")
                    self.assertEqual(pushed["tool"], "send_whatsapp")

                    await ws.send(json.dumps({
                        "type": "pc_task_result",
                        "id": pushed["id"],
                        "ok": True,
                        "result": "WhatsApp sent to Alex",
                        "error": None,
                    }))
                    fwd_res = await fwd_fut
                    self.assertTrue(fwd_res["ok"])
                    self.assertEqual(fwd_res["result"], "WhatsApp sent to Alex")

            asyncio.run(run_client())
            self.assertEqual(len(received_cmds), 1)
            self.assertEqual(received_cmds[0][0], "open Chrome")
        finally:
            server.stop()


if __name__ == "__main__":
    unittest.main(verbosity=2)
