"""Release regressions that can run without accounts, input hooks or a microphone."""
import queue
import threading
import unittest
import zipfile
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
from unittest.mock import MagicMock, Mock, patch

import numpy as np

import project_tools
import task_views as views
from automation_guard import AutomationGuard
from brain_nemotron import NemotronBrain
from telegram_gateway import COMMANDS, TelegramGateway, command_help
from voice_engine import VoiceEngine
from installer.payload import install_payload


class TaskViewTests(unittest.TestCase):
    def test_setup_preserves_user_data_on_upgrade(self):
        with TemporaryDirectory() as tmp:
            dest = Path(tmp) / "Nexa"
            dest.mkdir()
            (dest / "config.json").write_text('{"voice":"custom"}')
            (dest / ".env").write_text("EXAMPLE=test")
            archive = Path(tmp)/"release.zip"
            with zipfile.ZipFile(archive, "w") as z:
                for path, content in [("Nexa.exe","new"),("config.json","{}"),("skills/automation-mode/SKILL.md","v1")]:
                    z.writestr(path,content)
            exe = install_payload(archive,dest,lambda *_:None)
            self.assertEqual(exe.read_text(),"new")
            self.assertEqual((dest/"config.json").read_text(),'{"voice":"custom"}')
            self.assertEqual((dest/".env").read_text(),"EXAMPLE=test")

    def test_setup_rolls_back_if_a_file_is_locked(self):
        import os
        with TemporaryDirectory() as tmp:
            dest = Path(tmp) / "Nexa"
            dest.mkdir()
            exe = dest / "Nexa.exe"
            exe.write_bytes(b"prior release")
            archive = Path(tmp)/"release.zip"
            with zipfile.ZipFile(archive, "w") as z:
                for path in ("Nexa.exe","config.json","skills/automation-mode/SKILL.md"):
                    z.writestr(path,"updated")
            replace = os.replace
            def fail_once(src, target):
                if target == dest / "config.json":
                    raise PermissionError("File is in use")
                return replace(src,target)
            with patch("installer.payload.os.replace", side_effect=fail_once), self.assertRaises(PermissionError):
                install_payload(archive,dest,lambda *_:None)
            self.assertEqual(exe.read_bytes(),b"prior release")
            self.assertFalse((dest/"config.json").exists())

    def test_trip_request_reaches_native_trek_planner(self):
        args = {"origin":"Mumbai", "destination":"Pune", "days":2}
        with patch("trek_integration.plan_trip", return_value="TREK itinerary saved.") as plan:
            result = project_tools.dispatch("plan_trip", args, open_view=False)
        plan.assert_called_once_with(**args, open_view=False)
        self.assertIn("TREK itinerary saved", result)

    def test_named_original_project_gets_resolved_coordinates(self):
        request = project_tools.direct_request("Open God's Eye View, navigate to India, Hyderabad")
        city = dict(name="Hyderabad", latitude=17.38, longitude=78.48)
        with patch.object(views, "locate", return_value=city) as locate, patch.object(project_tools, "project_view") as open_view:
            project_tools.dispatch(*request)
        locate.assert_called_once_with("Hyderabad", country_code="IN")
        open_view.assert_called_once_with(module="earth", latitude=17.38, longitude=78.48)

    def test_atmos_tomorrow_selects_second_local_date(self):
        request = project_tools.direct_request("Open Atmos and show tomorrow's forecast for Hyderabad")
        city = dict(name="Hyderabad", latitude=17.38, longitude=78.48)
        with patch.object(project_tools,"resolve_place",return_value=city), \
             patch.object(project_tools,"weather_at",return_value="2026-12-01: today\n2026-12-02: tomorrow"), \
             patch.object(project_tools,"project_view",return_value="Opened original Atmos") as opened:
            result = project_tools.dispatch(*request)
        self.assertNotIn("2026-12-01", result)
        self.assertIn("2026-12-02", result)
        opened.assert_called_once_with("weather", latitude=17.38, longitude=78.48, location_name="Hyderabad")

    def test_native_earth_mcp_accepts_json_and_event_stream(self):
        import httpx
        import project_services

        payload = '{"jsonrpc":"2.0","id":1,"result":{"tools":[{"name":"search_places"}]}}'
        for content_type, body in (
            ("application/json", payload),
            ("text/event-stream", f"event: message\ndata: {payload}\n\n"),
        ):
            with self.subTest(content_type=content_type):
                def respond(request):
                    self.assertEqual(request.url.path, "/mcp")
                    self.assertIn(b'"method":"tools/list"', request.content)
                    return httpx.Response(200, text=body, headers={"Content-Type":content_type})
                client = httpx.Client(transport=httpx.MockTransport(respond))
                with patch.object(project_services, "ensure", return_value="http://127.0.0.1:43103"), \
                     patch.object(project_services.httpx, "Client", return_value=client):
                    result = project_services.earth_mcp("tools/list")
                self.assertEqual(result["tools"][0]["name"], "search_places")

    def test_scrolling_uses_one_wheel_notch_per_event_in_automation(self):
        from tools_pc import AUTOMATION_TOOLS, PCTools
        tools = PCTools.__new__(PCTools)
        tools.abort_event = threading.Event()
        tools.on_status = tools.on_sfx = Mock()
        self.assertIn("mouse_scroll", AUTOMATION_TOOLS)
        with patch("tools_pc.win32_mouse_scroll", return_value=True) as wheel:
            result = tools.mouse_scroll(amount=2, direction="down")
        self.assertEqual([call.args for call in wheel.call_args_list], [(-1,),(-1,)])
        self.assertIn("2 wheel events down", result)

    def test_cancel_before_any_project_side_effect(self):
        cancel = threading.Event()
        cancel.set()
        with patch.object(project_tools,"project_view") as present, self.assertRaises(InterruptedError):
            project_tools.dispatch("place_globe", {}, cancel=cancel)
        present.assert_not_called()

    def test_cancel_during_startup_leaves_native_process_for_next_turn(self):
        import project_services

        cancel = threading.Event()
        cancel.set()
        token = views.CANCEL.set(cancel)
        try:
            proc = Mock()
            proc.poll.return_value = None
            with patch.object(project_services, "stop") as stop, self.assertRaises(InterruptedError):
                project_services._wait_until_ready("news", proc, "http://127.0.0.1:43104", "/", Mock())
            stop.assert_not_called()
        finally:
            views.CANCEL.reset(token)

    def test_road_fallback_is_not_reported_as_routed(self):
        from trek_integration import _road_route
        import httpx
        with patch("trek_integration.httpx.get", side_effect=httpx.ReadTimeout("offline")):
            route = _road_route({"latitude":0,"longitude":0}, {"latitude":1,"longitude":1})
        self.assertFalse(route["routed"])

    def test_simple_request_can_run_without_model_key(self):
        brain = NemotronBrain.__new__(NemotronBrain)
        brain.history, brain.abort_event, brain.tools = [], threading.Event(), Mock()
        brain.client = None
        brain.tools.execute_tool.return_value = {"text":"Feed\n- Headline (Publisher) | https://example.org"}
        result = brain.run_turn("tell me the news", Mock(), Mock(), Mock(), Mock())
        self.assertEqual(result["speak"],"Headline")
        self.assertEqual(brain.history[-1]["content"],result["display"])

    def test_f2_releases_guard(self):
        with patch("automation_guard.keyboard.Listener") as keys, patch("automation_guard.mouse.Listener") as mouse, \
             patch("automation_guard.threading.Timer"):
            abort = Mock()
            guard = AutomationGuard(abort)
            guard.start()
            keys.call_args.kwargs["win32_event_filter"](0x100, SimpleNamespace(flags=0,vkCode=0x71))
            abort.assert_called_once()
            self.assertFalse(guard.listeners)
            keys.return_value.stop.assert_called_once()
            mouse.return_value.stop.assert_called_once()

    def test_automation_skill_is_present_for_followup(self):
        brain = NemotronBrain.__new__(NemotronBrain)
        brain.memory, brain.skills, brain.history = Mock(), Mock(), []
        brain.skills.get_active_skills_block.return_value = "Writing instructions"
        brain.skills.load_skill.return_value = "Automation follow-up instructions"
        prompt = brain._build_messages("Draft a letter", automation=True)[0]["content"]
        self.assertIn("Automation follow-up instructions",prompt)
        brain.skills.load_skill.assert_called_once_with("automation-mode")

    def test_help_and_telegram_menu_use_the_same_commands(self):
        gateway = TelegramGateway(None)
        gateway.owner = "42"
        def api(method, json):
            if method == "getUpdates":
                gateway.closed.set()
                return []
        gateway.api = Mock(side_effect=api)
        gateway.poll()
        commands, menu, _ = gateway.api.call_args_list
        self.assertEqual({c["command"] for c in commands.kwargs["json"]["commands"]}, set(COMMANDS))
        self.assertEqual(menu.args[0], "setChatMenuButton")
        self.assertEqual(menu.kwargs["json"]["menu_button"]["type"],"commands")
        for name in COMMANDS:
            self.assertIn("/"+name, command_help())

    def test_new_voice_session_can_start_while_playback_waits(self):
        voice = VoiceEngine.__new__(VoiceEngine)
        voice._running, voice._active_session = True, 1
        voice._stop_event, voice._pcm_q = threading.Event(), queue.Queue()
        for cb in ("on_mouth_level","on_tts_state","notify_aop","on_speaking_chunk"):
            setattr(voice, cb, Mock())
        pcm = np.ones(480, dtype=np.float32)
        events = iter([(1,pcm,"first"), (2,pcm,"second"), (2,None,""), None])
        def pull(**kwargs):
            item = next(events)
            if item: voice._active_session = item[0]
            return item
        voice._pcm_q.get = pull
        with patch("sounddevice.OutputStream", return_value=MagicMock()):
            voice._tts_playback_worker()
        self.assertEqual([c.args[0] for c in voice.on_speaking_chunk.call_args_list], ["first","second"])
