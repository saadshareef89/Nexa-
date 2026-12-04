"""Offline smoke check for the installed Windows distribution."""
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory


def check_installation(root):
    from zoneinfo import ZoneInfo

    ZoneInfo("Asia/Kolkata")
    os.environ["QT_QPA_PLATFORM"] = "offscreen"
    import imageio_ffmpeg
    import riva.client
    import sherpa_onnx
    from PySide6.QtCore import QRect
    from PySide6.QtWidgets import QApplication
    from telegram_gateway import COMMANDS, command_help
    from ui_panel import ChatPanel
    from ui_widgets import FloatingVisualStage
    from skills_manager import SkillsManager
    import uiautomation
    from nexa_app import NexaApp
    from voice_engine import VoiceEngine
    from project_tools import direct_request
    import project_tools
    from unittest.mock import patch

    app = QApplication.instance() or QApplication([])
    panel = ChatPanel(lambda: [], lambda: "")
    panel.add_nexa_message("| A | B |\n|---|---|\n| 1 | 2 |")
    assert not panel.isVisible()
    panel.show()
    app.processEvents()
    assert "A" in panel.browser.toPlainText()
    panel.hide()
    assert all("/" + name in command_help() for name in COMMANDS)
    assert direct_request("news")[0] in project_tools.NAMES
    skills = SkillsManager(root)
    assert "F2" in skills.load_skill("automation-mode")
    assert "ACTIVE SKILL" in skills.get_active_skills_block("plan a trip")
    assert (root / "models" / "keywords.txt").is_file()
    assert list((root / "models" / "kws").glob("encoder*.onnx"))
    assert (Path(getattr(sys, "_MEIPASS", root)) / "src" / "web_stt_bridge.html").is_file()
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), "-version"], capture_output=True, check=True,
                   timeout=10, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    with TemporaryDirectory() as tmp:
        stage = FloatingVisualStage(Path(tmp))
        stage.show_stage(dict(mode="gallery", images=[dict(local_path=str(root/"assets"/"nexa_logo.png"))]), QRect(10,10,80,80))
        assert stage.isVisible() and not panel.isVisible()
        stage.close()
        with patch.object(project_tools, "project_view", return_value="native Cesium view") as project:
            assert project_tools.dispatch("place_globe", {}) == "native Cesium view"
            project.assert_called_once_with(module="geography")

    if getattr(sys, "frozen", False):
        assert list((Path(sys._MEIPASS)/"uiautomation"/"bin").glob("*X64.dll"))
    assert json.loads((root / "config.json").read_text("utf-8"))["assistant_name"] == "Nexa"
