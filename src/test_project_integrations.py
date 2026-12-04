"""Offline regression checks for Nexa's project integrations."""
import json
import unittest
from urllib.parse import parse_qs, urlsplit
from unittest.mock import patch

import project_services as services
import project_tools


class IntegrationTests(unittest.TestCase):
    def test_all_five_manifests_exist(self):
        self.assertEqual(len(services.PROJECTS), 5)
        for name in services.PROJECTS:
            self.assertIn("name", json.loads((services.folder(name)/"package.json").read_text("utf-8")))

    def view(self, module, **params):
        with patch.object(services, "ensure", return_value="http://127.0.0.1:43103"), patch.object(services.webbrowser, "open") as opened:
            services.project_view(module, **params)
            return urlsplit(opened.call_args.args[0])

    def test_globe_layer_and_camera(self):
        with patch.object(services, "earth_tool", return_value=("", {
                "url":"http://127.0.0.1:43103/#lat=17.38&lon=78.48&l=f"})) as tool:
            view=self.view("earth",latitude=17.38,longitude=78.48,layer="flights")
        tool.assert_called_once_with("show_in_gods_eye_view", {
            "camera":{"lat":17.38,"lon":78.48,"altitude_m":100000,"pitch_deg":-90},
            "layers":["flights"]})
        self.assertEqual(parse_qs(view.fragment)["l"],["f"])
        self.assertEqual(parse_qs(view.fragment)["lat"],["17.38"])

    def test_geography_preserves_route_order(self):
        route=[[73.85,18.52],[72.88,19.08]]
        view=self.view("geography",route=route)
        self.assertEqual(json.loads(parse_qs(view.fragment)["route"][0]),route)
        self.assertEqual(view.path,"/Apps/Nexa/index.html")

    def test_atmos_and_news_region(self):
        for module in ("weather","news"):
            view=self.view(module,latitude=18.52,longitude=73.85)
            self.assertEqual(view.path, "/dashboard")
            self.assertEqual(parse_qs(view.query)["lat"],["18.52"])

    def test_private_trip_opens_through_session_handoff(self):
        import trek_integration
        with patch.object(trek_integration, "browser_url", return_value="http://127.0.0.1:43103/nexa-launch/temporary") as ticket:
            self.assertEqual(self.view("travel",trip_id=42).path,"/nexa-launch/temporary")
        ticket.assert_called_once_with("http://127.0.0.1:43103", "/trips/42")

    def test_trek_ticket_keeps_session_out_of_redirect_url(self):
        import tempfile
        from pathlib import Path
        import trek_integration
        with tempfile.TemporaryDirectory() as tmp, patch.object(trek_integration, "ROOT", Path(tmp)), patch.object(
            trek_integration, "_account", return_value="private-session"
        ):
            target = trek_integration.browser_url("http://127.0.0.1:43101", "/trips/42")
            self.assertNotIn("private-session", target)
            ticket = Path(tmp) / "memory" / ".trek-launch" / target.rsplit("/", 1)[-1]
            self.assertEqual(json.loads(ticket.read_text("utf-8"))["next"], "/trips/42")
            with self.assertRaises(trek_integration.TrekError):
                trek_integration.browser_url("https://example.com", "/trips/42")

    def test_trek_refreshes_session_on_nested_unauthorized_response(self):
        import httpx
        import trek_integration as trek

        base = "http://127.0.0.1:43101"
        request = httpx.Request("POST", base + "/mcp")
        response = httpx.Response(401, request=request)
        unauthorized = httpx.HTTPStatusError("Unauthorized", request=request, response=response)
        error = ExceptionGroup("MCP task failed", [ExceptionGroup("transport", [unauthorized])])
        with patch.dict("os.environ", {"TREK_API_TOKEN": ""}), patch.object(
            trek, "ensure", return_value=base
        ), patch.object(trek, "_account", side_effect=["expired", "fresh"]) as account, patch.object(
            trek, "_mcp_once", side_effect=[error, ('{"trip_id": 42}', False)]
        ) as wire:
            self.assertEqual(trek.mcp_call("get_trip", {"trip_id": 42}), {"trip_id": 42})
        self.assertEqual(account.call_count, 2)
        account.assert_called_with(base, refresh=True)
        wire.assert_called_with(base, "fresh", "get_trip", {"trip_id": 42})

    def test_share_token_is_path_segment(self):
        self.assertEqual(self.view("travel",share_token="x y/z").path,"/shared/x%20y%2Fz")

    def test_trip_workflow_tools_are_exposed(self):
        names={item["function"]["name"] for item in project_tools.SCHEMAS}
        self.assertIn("plan_trip",names)
        self.assertIn("world_monitor_news",names)
        schema=next(item for item in project_tools.SCHEMAS if item["function"]["name"]=="plan_trip")
        self.assertEqual(set(schema["function"]["parameters"]["required"]),{"origin","destination"})

    def test_invalid_coordinates_rejected(self):
        with self.assertRaises(ValueError):
            self.view("earth",longitude=180,latitude=200)

    def test_missing_news_key_uses_public_news(self):
        with patch.dict("os.environ", {}, clear=True), patch.object(
            project_tools, "_keyless_news", return_value=("DuckDuckGo News", [
                {"title": "A headline", "source": "Publisher", "date": "2026-12-01", "url": "https://example.com/story"}
            ])
        ) as news, patch.object(project_tools, "project_view") as view:
            result = project_tools.dispatch("world_brief", {"country": "IN"}, open_view=False)
            self.assertIn("DuckDuckGo News", result)
            self.assertIn("Publisher", result)
            self.assertIn("https://example.com/story", result)
            news.assert_called_once_with("India news", 8)
            view.assert_not_called()


class SessionTests(unittest.TestCase):
    def test_telegram_chat_uses_independent_state(self):
        import tempfile
        import threading
        from unittest.mock import Mock
        from telegram_session import TelegramSession
        app=Mock()
        app.cfg={}
        app.telegram.owner="42"
        app.telegram.closed=threading.Event()
        app.telegram.closed.set()  # exercise commands without network polling
        app.busy_lock=threading.Lock()
        with tempfile.TemporaryDirectory() as tmp:
            first=TelegramSession(app,tmp)
            first.command("/model provider/one")
            first.command("/voice off")
            first.memory.save_chat_message(first.chat,"user","Remember Pune")
            original=first.chat
            first.command("/new")
            self.assertNotEqual(first.chat,original)
            first.command("/resume "+original)
            self.assertEqual(first.brain.history[-1]["content"],"Remember Pune")
            restored=TelegramSession(app,tmp)
            self.assertEqual(restored.chat,original)
            self.assertEqual(restored.brain.model,"provider/one")
            self.assertFalse(restored.gateway.voice_enabled)
            app.busy_lock.acquire()
            restored.submit("Get the weather")
            self.assertEqual(restored.inbox.get_nowait(),"Get the weather")
            restored.submit("/stop")
            self.assertTrue(restored.abort.is_set())
            self.assertTrue(app.busy_lock.locked())
            app.busy_lock.release()

    def test_guard_f12_releases_both_listeners(self):
        from types import SimpleNamespace
        from unittest.mock import Mock
        import automation_guard
        cancel=Mock()
        guard=automation_guard.AutomationGuard(cancel)
        with patch.object(automation_guard.keyboard,"Listener") as keys, patch.object(automation_guard.mouse,"Listener") as mouse, patch.object(automation_guard.threading,"Timer") as timer:
            guard.start()
            callback=keys.call_args.kwargs["win32_event_filter"]
            callback(0x100,SimpleNamespace(vkCode=0x7B,flags=0))
            keys.return_value.stop.assert_called_once()
            mouse.return_value.stop.assert_called_once()
            timer.return_value.cancel.assert_called_once()
            cancel.assert_called_once()


if __name__=="__main__":
    unittest.main()
