"""
NEXA v5.1 Master Orchestrator:
- Dynamic User Name (displays "You" / generic greeting when USER.md is Unknown; never assumes user is Saad Shareef!)
- Instant 80ms launch of 100% Hidden Stealth Background Voice Bridge (0 taskbar icon, sub-second connect!)
- Active Skills + 3-Layer PC Control (Win32 UIA + Desktop + RapidOCR) + Direct Win32 SendInput Mouse
"""
import atexit, ctypes, json, os, re, signal, socket, subprocess, sys, threading
from pathlib import Path
from typing import Optional

ROOT_DIR = Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

if "--aop-daemon" in sys.argv:
    from nexa_aop_daemon import NexaAOPDaemon
    NexaAOPDaemon().run()
    sys.exit(0)

from win_utils import (
    dwm_flush,
    enable_dpi_awareness,
    ensure_squishy_cursor_file,
    kill_nexa_bridge_processes,
    kill_orphaned_aop_daemons,
    kill_process_tree,
    media_action,
    restore_system_cursor,
    set_system_volume,
)
enable_dpi_awareness()

from dotenv import load_dotenv
load_dotenv(ROOT_DIR / ".env")

from PIL import Image
from PySide6.QtCore import QObject, QPoint, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QColor, QIcon, QPainter, QPixmap, QRadialGradient
from PySide6.QtWidgets import QApplication, QFileDialog, QInputDialog, QLineEdit, QMenu, QMessageBox, QSystemTrayIcon

from brain_nemotron import NemotronBrain
from pc_bridge import PCBridgeServer
from rag_memory import RAGMemorySystem
from scheduler import CronScheduler
from skills_manager import SkillsManager
from telegram_gateway import TelegramGateway
from subagents import SwarmEngine
from tools_pc import PCTools
from ui_flame import BorderFlameOverlay
from ui_panel import ChatPanel
from ui_slime import SlimeOverlay
from ui_widgets import FloatingTimerBox, FloatingVisualStage, LiveSpeakingCaption, ScreenSnipOverlay
from voice_engine import VoiceEngine

BARE_WAKE_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello|ay|ey)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)[,.\s!?]*$", re.IGNORECASE)
WAKE_PREFIX_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello|ay|ey)\s+)(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)\b[,.\s!?]*", re.IGNORECASE)
AUTOMATION_ENTRY = re.compile(
    r"^(?:please\s+)?(?:(?:can|could|would)\s+you\s+)?"
    r"(?:(?:enter|start|enable|activate|turn on|(?:go|switch)\s+(?:to|in|into))\s+)?"
    r"(?:the\s+)?automation\s+mode\b[,.!?;:\s-]*(?:and\s+)?(.*?)\s*$", re.I | re.S,
)
SET_VOL_RE = re.compile(r"^(?:please\s+)?(?:set|change|make|put|turn)?\s*(?:the\s+|system\s+)?volume\s*(?:to|at)?\s*(\d{1,3})\s*(?:%|percent)?$", re.IGNORECASE)


class Signals(QObject):
    telegram_activity = Signal(str)
    telegram_request = Signal(str)
    wake_triggered = Signal()
    remote_shutdown = Signal()
    one_breath_wake = Signal(str)
    one_breath_toggled = Signal(bool)
    stt_interim = Signal(str)
    stt_final = Signal(str)
    stt_state = Signal(bool, str)
    bridge_status = Signal(bool)
    mouth_level = Signal(float)
    tts_state = Signal(bool)
    speaking_chunk = Signal(str, float)
    flame_mode = Signal(bool, str, str)
    click_effect = Signal(int, int, str)
    drag_line = Signal(bool, int, int, int, int)
    capture_flash = Signal()
    thinking_delta = Signal(str)
    tool_log = Signal(str, str)
    turn_complete = Signal(dict)
    prepare_capture = Signal(bool)
    request_approval = Signal(str)
    spawn_timer = Signal(int, str)
    reminder_due = Signal(dict)
    dock_slime = Signal(str)
    hotkey_listen = Signal()
    hotkey_snip = Signal()
    hotkey_hide = Signal()
    hotkey_abort = Signal()
    visual_stage = Signal(dict)
    swarm_progress = Signal(list, bool)
    api_key_needed = Signal(str)
    pc_bridge_status = Signal(dict)


class NexaApp:
    def __init__(self):
        self.cfg_path = ROOT_DIR / "config.json"
        self.cfg = json.loads(self.cfg_path.read_text(encoding="utf-8"))
        self.qt_app = QApplication(sys.argv)
        self.qt_app.setQuitOnLastWindowClosed(False)
        logo_ico = ROOT_DIR / "assets" / "nexa_logo.ico"
        if logo_ico.exists():
            self.qt_app.setWindowIcon(QIcon(str(logo_ico)))

        ensure_squishy_cursor_file(ROOT_DIR / "assets" / "nexa_squishy.cur")

        self.sig = Signals()
        self.telegram = TelegramGateway(self.sig.telegram_request.emit)
        self.sig.telegram_request.connect(self._telegram_turn)
        self.worker_pets = []
        self.automation_origin = None
        self.abort_event = threading.Event()
        self.busy_lock = threading.Lock()
        self._capture_sync_ev = threading.Event()
        self._running = True
        self._cleanup_done = False
        self._aop_proc = None
        self._ctrl_handler_ref = None
        self._hidden_for_capture = []
        self._active_timers = []

        self.memory = RAGMemorySystem(ROOT_DIR)
        self.skills = SkillsManager(ROOT_DIR)
        self.scheduler = CronScheduler(self.memory.db_path, on_due=lambda job: self.sig.reminder_due.emit(job))
        self.current_chat_id = self.memory.create_chat("New Chat")

        self.slime = SlimeOverlay(initial_scale=float(self.cfg.get("slime_scale", 1.0)))
        self.slime.relocated.connect(self._position_workers)
        self.caption = LiveSpeakingCaption()
        self.automation_banner = LiveSpeakingCaption()
        self.visual_stage = FloatingVisualStage(ROOT_DIR / self.cfg.get("workspace_dir", "NexaWorkspace"))
        self.flame = BorderFlameOverlay()
        self.snip_overlay = ScreenSnipOverlay()
        self.panel = ChatPanel(get_chats_fn=self.memory.list_chats, get_inspector_fn=self._build_inspector_md)
        self.panel.sync_settings(self.cfg)

        self.voice = VoiceEngine(
            cfg=self.cfg,
            on_stt_interim=lambda t: self.sig.stt_interim.emit(t),
            on_stt_final=lambda t: self.sig.stt_final.emit(t),
            on_stt_state=lambda a, r: self.sig.stt_state.emit(a, r),
            on_bridge_status=lambda ok: self.sig.bridge_status.emit(ok),
            on_mouth_level=lambda l: self.sig.mouth_level.emit(l),
            on_tts_state=lambda s: self.sig.tts_state.emit(s),
            on_speaking_chunk=lambda txt, dur: self.sig.speaking_chunk.emit(txt, dur),
            on_one_breath_wake=lambda t: self.sig.one_breath_wake.emit(t),
            on_one_breath_toggled=lambda e: self.sig.one_breath_toggled.emit(e),
        )
        self.tools = PCTools(
            root_dir=ROOT_DIR, memory_sys=self.memory, skills_mgr=self.skills, scheduler=self.scheduler,
            on_status=lambda m, t: self.sig.flame_mode.emit(True, m, t),
            on_click_effect=lambda x, y, k: self.sig.click_effect.emit(x, y, k),
            on_drag_line=lambda a, x1, y1, x2, y2: self.sig.drag_line.emit(a, x1, y1, x2, y2),
            on_capture_flash=lambda: self.sig.capture_flash.emit(),
            on_sfx=lambda k: self.voice.play_sfx(k),
            on_prepare_capture=self._sync_prepare_capture,
            on_request_approval=self._sync_request_approval,
            on_spawn_timer=lambda sec, lbl: self.sig.spawn_timer.emit(sec, lbl),
            on_dock_slime=lambda edge: self.sig.dock_slime.emit(edge),
            abort_event=self.abort_event,
            on_visual_stage=lambda p: self.sig.visual_stage.emit(p),
        )
        self.brain = NemotronBrain(cfg=self.cfg, tools=self.tools, memory_sys=self.memory, skills_mgr=self.skills, abort_event=self.abort_event)
        self.swarm = SwarmEngine(
            brain_ref=self.brain, tools_ref=self.tools, abort_event=self.abort_event,
            on_status=lambda m, t: self.sig.flame_mode.emit(True, m, t),
            on_swarm_progress=lambda ag, act: self.sig.swarm_progress.emit(ag, act),
        )
        self.tools.attach_brain_and_swarm(self.brain, self.swarm)
        self.pc_bridge = PCBridgeServer(
            cfg=self.cfg,
            on_command=self._execute_mobile_command,
            on_status_change=lambda st: self.sig.pc_bridge_status.emit(st),
        )
        self.tools.attach_pc_bridge(self.pc_bridge)

        self.qt_app.clipboard().dataChanged.connect(self._on_clipboard_changed)
        self._on_clipboard_changed()
        self._wire_signals(); self._setup_tray(); self._start_aop_udp_listener(); self._start_global_hotkeys()
        self._install_exit_hooks()

    def _install_exit_hooks(self) -> None:
        atexit.register(self._emergency_cleanup)
        self.qt_app.aboutToQuit.connect(self._emergency_cleanup)
        for sig_name in ("SIGINT", "SIGTERM"):
            sig = getattr(signal, sig_name, None)
            if sig is not None:
                try:
                    signal.signal(sig, lambda _s, _f: self.quit_app())
                except Exception:
                    pass
        if os.name == "nt":
            try:
                @ctypes.WINFUNCTYPE(ctypes.c_bool, ctypes.c_uint)
                def _win_ctrl_handler(ctrl_type):
                    # Handle Ctrl+C (0), Ctrl+Break (1), Console Close (2), Logoff (5), Shutdown (6)
                    if ctrl_type in (0, 1, 2, 5, 6):
                        self._emergency_cleanup()
                    return False
                self._ctrl_handler_ref = _win_ctrl_handler
                ctypes.windll.kernel32.SetConsoleCtrlHandler(_win_ctrl_handler, True)
            except Exception:
                pass

    def _emergency_cleanup(self) -> None:
        if getattr(self, "_cleanup_done", False):
            return
        self.telegram.closed.set()
        self.end_automation()
        self._cleanup_done = True
        if hasattr(self, "hotkeys"): self.hotkeys.stop()
        self._running = False
        try: self.abort_event.set()
        except Exception: pass
        try: restore_system_cursor()
        except Exception: pass
        try: self.scheduler.stop()
        except Exception: pass
        try: self.voice.notify_aop("shutdown")
        except Exception: pass
        try: self.voice.stop()
        except Exception: pass
        try: self.pc_bridge.stop()
        except Exception: pass
        if getattr(self, "_aop_proc", None):
            try:
                kill_process_tree(self._aop_proc.pid)
                if self._aop_proc.poll() is None:
                    self._aop_proc.terminate()
            except Exception:
                pass
        try: kill_orphaned_aop_daemons()
        except Exception: pass
        try: kill_nexa_bridge_processes(".voice_profile")
        except Exception: pass

    def _build_inspector_md(self) -> str:
        sk = self.skills.list_skills(); rt = self.memory.list_routines(); rm = self.scheduler.list_reminders()
        uname = self.memory.get_user_name() or "Unknown (will ask)"
        sk_md = "\n".join(f"- **`{s['slug']}`** — {s['description']}" for s in sk) or "_None_"
        rt_md = "\n".join(f"- **`{v['name']}`** ({len(v['steps'])} steps)" for v in rt.values()) or "_None_"
        rm_md = "\n".join(f"- **[#{r['id']}]** `{r['time_label']}` ({r['repeat']}): {r['label']}" for r in rm) or "_None_"
        mem_txt = self.memory.read_memory_file("MEMORY.md")[:900]
        return f"### Profile & Vector RAG\nUser: **{uname}** • Creator: **Saad Shareef**\nBackend: `{self.memory.backend_label()}`\n\n### Installed Skills ({len(sk)})\n{sk_md}\n\n### Voice Macro Routines ({len(rt)})\n{rt_md}\n\n### Active AM/PM Reminders ({len(rm)})\n{rm_md}\n\n### MEMORY.md\n```markdown\n{mem_txt}\n```"

    def _on_clipboard_changed(self) -> None:
        try:
            txt = self.qt_app.clipboard().text()
            if txt: self.tools.record_clipboard_snapshot(txt)
        except Exception: pass

    def _save_cfg(self) -> None:
        try: self.cfg_path.write_text(json.dumps(self.cfg, indent=2) + "\n", encoding="utf-8")
        except Exception: pass

    def _wire_signals(self) -> None:
        self.sig.wake_triggered.connect(self._on_aop_wake)
        self.sig.remote_shutdown.connect(self.quit_app)
        self.sig.one_breath_wake.connect(self._on_one_breath_wake)
        self.sig.one_breath_toggled.connect(self._on_one_breath_from_bridge)
        self.sig.stt_interim.connect(self._on_stt_interim)
        self.sig.stt_final.connect(self.handle_user_input)
        self.sig.stt_state.connect(self._on_stt_state)
        self.sig.bridge_status.connect(self.panel.set_bridge_status)
        self.sig.mouth_level.connect(self.slime.set_mouth_level)
        self.sig.tts_state.connect(self._on_tts_state)
        self.sig.speaking_chunk.connect(self._on_speaking_chunk)
        self.sig.flame_mode.connect(self._on_flame_mode)
        self.sig.click_effect.connect(self.flame.add_click_effect)
        self.sig.drag_line.connect(self.flame.set_drag_line)
        self.sig.capture_flash.connect(self.flame.trigger_capture_flash)
        self.sig.thinking_delta.connect(self.panel.append_thinking_delta)
        self.sig.tool_log.connect(self.panel.add_tool_log)
        self.sig.turn_complete.connect(self._on_turn_complete)
        self.sig.prepare_capture.connect(self._on_prepare_capture_ui)
        self.sig.request_approval.connect(self.panel.prompt_approval_ui)
        self.sig.spawn_timer.connect(self._spawn_timer_ui)
        self.sig.reminder_due.connect(self._on_reminder_due)
        self.sig.dock_slime.connect(self.slime.dock_to_edge)

        self.sig.hotkey_listen.connect(self._on_aop_wake)
        self.sig.hotkey_snip.connect(self.start_screen_snip)
        self.sig.hotkey_hide.connect(self.toggle_hide_slime)
        self.sig.hotkey_abort.connect(self.emergency_stop)

        self.slime.clicked_toggle_panel.connect(self.toggle_panel)
        self.slime.clicked_listen.connect(self.start_listening)
        self.slime.clicked_snip.connect(self.start_screen_snip)
        self.slime.clicked_hide.connect(self.hide_slime)
        self.slime.clicked_open_workspace.connect(self.open_workspace)
        self.slime.clicked_toggle_bridge.connect(self.voice.toggle_bridge_window)
        self.slime.clicked_quit.connect(self.quit_app)
        self.slime.scale_changed.connect(self._on_slime_scale_from_wheel)
        self.slime.docked_to_edge.connect(lambda edge: self.voice.play_sfx("dock"))
        self.slime.file_dropped.connect(self.handle_dropped_file)

        self.snip_overlay.snipped.connect(self._on_snip_ready)

        self.panel.send_message.connect(self.handle_user_input)
        self.panel.request_listen.connect(self.start_listening)
        self.panel.request_stop.connect(self.emergency_stop)
        self.panel.request_new_chat.connect(self._on_new_chat)
        self.panel.request_load_chat.connect(self._on_load_chat)
        self.panel.request_delete_chat.connect(self.memory.delete_chat)
        self.panel.request_open_workspace.connect(self.open_workspace)
        self.panel.request_toggle_bridge.connect(self.voice.toggle_bridge_window)
        self.panel.request_hide_slime.connect(self.hide_slime)
        self.panel.request_api_key.connect(lambda: self._prompt_api_key("Enter or update your NVIDIA API key (saved to .env):"))
        self.panel.file_dropped.connect(self.handle_dropped_file)

        self.panel.setting_fast_mode_changed.connect(self._on_setting_fast_mode)
        self.panel.setting_behavior_changed.connect(self._on_setting_behavior)
        self.panel.setting_one_breath_changed.connect(self._on_setting_one_breath)
        self.panel.setting_floating_images_changed.connect(self._on_setting_floating_images)
        self.panel.setting_barge_in_changed.connect(self._on_setting_barge_in)
        self.panel.setting_sfx_changed.connect(self._on_setting_sfx)
        self.panel.setting_silence_changed.connect(self._on_setting_silence)
        self.panel.setting_wake_sens_changed.connect(self._on_setting_wake_sens)
        self.panel.setting_slime_scale_changed.connect(self._on_setting_slime_scale)
        self.sig.visual_stage.connect(self._on_visual_stage)
        self.sig.swarm_progress.connect(self._on_swarm_progress)
        self.sig.api_key_needed.connect(self._prompt_api_key)
        self.sig.pc_bridge_status.connect(self.panel.set_pc_bridge_status)
        self.panel.setting_pc_gateway_url_changed.connect(self._on_setting_pc_gateway_url)
        self.panel.setting_pc_bridge_auto_connect_changed.connect(self._on_setting_pc_bridge_auto_connect)
        self.panel.request_pc_bridge_reconnect.connect(self._on_pc_bridge_reconnect)

    def _prompt_api_key(self, reason: str = "") -> None:
        msg = reason or "Paste your NVIDIA API key (nvapi-...) to connect Nexa:"
        key, ok = QInputDialog.getText(self.panel if self.panel.isVisible() else None, "NEXA V1 — API Key Setup", msg, QLineEdit.Password, os.getenv("NVIDIA_API_KEY", "") if "PASTE_YOUR_KEY" not in os.getenv("NVIDIA_API_KEY", "") else "")
        if ok and key.strip():
            clean_key = key.strip()
            env_path = ROOT_DIR / ".env"
            lines = env_path.read_text(encoding="utf-8").splitlines() if env_path.exists() else []
            new_lines, replaced = [], False
            for ln in lines:
                if ln.strip().startswith("NVIDIA_API_KEY="):
                    new_lines.append(f"NVIDIA_API_KEY={clean_key}"); replaced = True
                else:
                    new_lines.append(ln)
            if not replaced:
                new_lines.append(f"NVIDIA_API_KEY={clean_key}")
            env_path.write_text("\n".join(new_lines) + "\n", encoding="utf-8")
            os.environ["NVIDIA_API_KEY"] = clean_key
            self.brain.reload_api_key(clean_key)
            if hasattr(self, "telegram_session"):
                self.telegram_session.brain.reload_api_key(clean_key)
            self.panel.set_live_caption("API Key saved to .env — Nexa is connected!")
            self.voice.speak("API key saved! I'm ready.")

    def _on_visual_stage(self, payload: dict) -> None:
        if not self.cfg.get("floating_images_enabled", True):
            return
        self.slime.summon_show()
        self.visual_stage.show_stage(payload, self.slime.geometry())

    def _position_workers(self):
        if not self.worker_pets: return
        screen = self.slime.screen().availableGeometry()
        near = self.slime.geometry()
        w, h = self.worker_pets[0].width(), self.worker_pets[0].height()
        right = screen.right()-near.right() >= near.left()-screen.left()
        cols = max(1, ((screen.right()-near.right()) if right else (near.left()-screen.left()))//w)
        for i, pet in enumerate(self.worker_pets):
            row,col = divmod(i,cols)
            x = near.right()+col*w if right else near.left()-(col+1)*w
            y = near.top()+row*h if near.top()+2*h < screen.bottom() else near.top()-row*h
            pet.move(max(screen.left(),min(x,screen.right()-w+1)),max(screen.top(),min(y,screen.bottom()-h+1)))

    def _on_swarm_progress(self, agents: list, active: bool) -> None:
        while len(self.worker_pets) < len(agents) and active:
            pet = SlimeOverlay(initial_scale=0.72)
            pet.clicked_toggle_panel.connect(lambda p=pet: self.caption.show_static(p.toolTip(), p.geometry(), auto_hide_ms=5000))
            self.worker_pets.append(pet)
        screen = self.slime.screen().availableGeometry()
        for i, pet in enumerate(self.worker_pets):
            if active and i < len(agents):
                agent = agents[i]
                pet.setToolTip(f"{agent['role']} · {agent['status']}\n{agent.get('task', '')}")
                pet.move(screen.right() - (i+1)*pet.width(), screen.bottom()-pet.height()-20)
                pet.set_state("working" if agent["status"] == "working" else "idle")
                pet.show()
            else:
                pet.hide()
                pet.timer.stop()
        if not active:
            for pet in self.worker_pets: pet.deleteLater()
            self.worker_pets.clear()
        self._position_workers()
        self.panel.set_swarm_status(agents, active)

    def _on_setting_fast_mode(self, e: bool) -> None: self.cfg["fast_mode"] = bool(e); self.brain.set_fast_mode(e); self._save_cfg()
    def _on_setting_behavior(self, mode: str) -> None:
        self.cfg["behavior_mode"] = mode
        session = getattr(self, "telegram_session", None)
        if session:
            session.brain.cfg["behavior_mode"] = mode
        self._save_cfg()
    def _on_setting_one_breath(self, e: bool) -> None: self.cfg["one_breath_mode"] = bool(e); self.voice.update_bridge_config(one_breath=bool(e)); self._save_cfg()
    def _on_one_breath_from_bridge(self, e: bool) -> None: self.cfg["one_breath_mode"] = bool(e); self.panel.sync_settings(self.cfg); self._save_cfg()
    def _on_setting_floating_images(self, e: bool) -> None:
        self.cfg["floating_images_enabled"] = bool(e); self._save_cfg()
        if not e: self.visual_stage.dismiss_animated()
    def _on_setting_barge_in(self, e: bool) -> None:
        self.cfg["barge_in_enabled"] = bool(e); self.voice.notify_aop("barge_in", {"enabled": bool(e)}); self._save_cfg()
    def _on_setting_sfx(self, e: bool) -> None: self.cfg["sfx_enabled"] = bool(e); self.voice.set_sfx_enabled(e); self._save_cfg()
    def _on_setting_silence(self, ms: int) -> None: self.cfg["stt_silence_ms"] = int(ms); self.voice.update_bridge_config(silence_ms=int(ms)); self._save_cfg()
    def _on_setting_wake_sens(self, v: float) -> None: self.cfg["wake_sensitivity"] = round(float(v), 2); self.voice.notify_aop("set_sensitivity", {"value": float(v)}); self._save_cfg()
    def _on_setting_slime_scale(self, f: float) -> None: self.cfg["slime_scale"] = round(float(f), 2); self.slime.set_scale_factor(f); self._save_cfg()
    def _on_slime_scale_from_wheel(self, f: float) -> None: self.cfg["slime_scale"] = round(float(f), 2); self.panel.sync_settings(self.cfg); self._save_cfg()
    def _on_setting_pc_gateway_url(self, url: str) -> None:
        self.cfg["pc_gateway_url"] = url.strip(); self._save_cfg()
        self.pc_bridge.update_config(gateway_url=self.cfg["pc_gateway_url"])
    def _on_setting_pc_bridge_auto_connect(self, enabled: bool) -> None:
        self.cfg["pc_bridge_auto_connect"] = bool(enabled); self._save_cfg()
        self.pc_bridge.update_config(auto_connect=bool(enabled))
    def _on_pc_bridge_reconnect(self) -> None:
        self.pc_bridge.manual_reconnect()

    def _on_new_chat(self) -> None:
        self.brain.consolidate_session_async(); self.brain.clear_history()
        self.current_chat_id = self.memory.create_chat("New Chat")
        self.panel.set_live_caption("Started fresh chat (previous chat saved).")

    def _on_load_chat(self, chat_id: str) -> None:
        msgs = self.memory.load_chat(chat_id); self.current_chat_id = chat_id
        self.brain.load_saved_history(msgs); self.panel.load_entries(msgs)
        self.panel.set_live_caption(f"Resumed saved chat ({len(msgs)} messages).")

    def _make_tray_icon(self) -> QIcon:
        pm = QPixmap(64, 64); pm.fill(Qt.transparent); p = QPainter(pm); p.setRenderHint(QPainter.Antialiasing, True)
        g = QRadialGradient(24, 22, 32); g.setColorAt(0.0, QColor(242, 255, 255)); g.setColorAt(0.6, QColor(156, 232, 246)); g.setColorAt(1.0, QColor(102, 194, 228))
        p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(6, 10, 52, 44); p.setBrush(QColor(42, 40, 66)); p.drawEllipse(20, 26, 7, 9); p.drawEllipse(37, 26, 7, 9); p.end()
        return QIcon(pm)

    def _setup_tray(self) -> None:
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app)
        self.tray.setToolTip("Nexa V1 — Say 'Hey Nexa'")
        menu = QMenu()
        for lbl, cb in [
            ("Show / Summon Nexa", self._summon_with_sfx),
            ("Open Nexa Panel", self.show_panel_near_slime),
            ("Automation mode", lambda: self.handle_user_input("automation mode")),
            ("Set up Telegram", self._setup_telegram),
            ("Locate original projects…", self._locate_original_projects),
            ("Listen Now (Ctrl+Alt+Space)", self.start_listening),
            ("Quick Screen Snip (Alt+S)", self.start_screen_snip),
            (None, None),
            ("Show / Hide Voice Bridge", self.voice.toggle_bridge_window),
            ("Open NexaWorkspace", self.open_workspace),
            (None, None),
            ("Quit Nexa", self.quit_app),
        ]:
            if lbl is None: menu.addSeparator()
            else: a = QAction(lbl, menu); a.triggered.connect(cb); menu.addAction(a)
        self.tray_menu = menu
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(lambda r: self._summon_with_sfx() if r == QSystemTrayIcon.Trigger else None)
        self.tray.show()

    def _summon_with_sfx(self) -> None: self.voice.play_sfx("show"); self.slime.summon_show()

    def _locate_original_projects(self):
        from dotenv import set_key
        from project_services import PROJECTS, folder

        initial = os.getenv("NEXA_PROJECTS_PATH") or str(ROOT_DIR / "Github_projects")
        selected = QFileDialog.getExistingDirectory(None, "Locate Github_projects", initial)
        if not selected:
            return
        try:
            for module in PROJECTS:
                folder(module, root=selected)
        except FileNotFoundError as exc:
            QMessageBox.warning(None, "Original projects folder", str(exc))
            return
        set_key(str(ROOT_DIR / ".env"), "NEXA_PROJECTS_PATH", str(Path(selected).resolve()))
        self.tray.showMessage("Original projects located", "Restart Nexa to use the selected checkouts.")

    def _setup_telegram(self):
        from dotenv import set_key
        token, ok = QInputDialog.getText(None, "Telegram setup", "BotFather bot token", QLineEdit.Password)
        if not ok or not token.strip(): return
        owner, ok = QInputDialog.getText(None, "Telegram setup", "Your numeric Telegram user ID")
        if not ok or not owner.strip().isdecimal(): return
        path = str(ROOT_DIR / ".env")
        set_key(path, "TELEGRAM_BOT_TOKEN", token.strip())
        set_key(path, "TELEGRAM_OWNER_ID", owner.strip())
        self.tray.showMessage("Telegram configured", "Restart Nexa and open the bot’s private chat.")

    def _spawn_aop_daemon(self) -> None:
        if not self.cfg.get("enable_aop_daemon", True): return
        flags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        try:
            cmd = [sys.executable, "--aop-daemon"] if getattr(sys, "frozen", False) else [sys.executable, str(ROOT_DIR / "src" / "nexa_aop_daemon.py")]
            self._aop_proc = subprocess.Popen(cmd, cwd=str(ROOT_DIR), creationflags=flags)
            print(f"[NEXA V1] Wake-word listener spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e: print(f"[NEXA V1] AOP daemon warning: {e}", flush=True)

    def _start_aop_udp_listener(self) -> None:
        port = int(self.cfg.get("aop_udp_wake_port", 8767))
        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try: sock.bind(("127.0.0.1", port)); sock.settimeout(1.0)
            except Exception: return
            while self._running:
                try:
                    data, _ = sock.recvfrom(2048)
                    ev = json.loads(data.decode("utf-8", errors="ignore")).get("event")
                    if ev == "wake": self.sig.wake_triggered.emit()
                    elif ev == "shutdown": self.sig.remote_shutdown.emit(); break
                except socket.timeout: continue
                except Exception: continue
            sock.close()
        threading.Thread(target=loop, daemon=True).start()

    def _start_global_hotkeys(self) -> None:
        try:
            from pynput import keyboard
            hk = keyboard.GlobalHotKeys({"<ctrl>+<alt>+<space>": lambda: self.sig.hotkey_listen.emit(), "<alt>+s": lambda: self.sig.hotkey_snip.emit(), "<alt>+h": lambda: self.sig.hotkey_hide.emit(), "<f12>": lambda: self.sig.hotkey_abort.emit()})
            self.hotkeys = hk
            hk.daemon = True; hk.start()
        except Exception as e: print(f"[NEXA v5.1] Hotkey warning: {e}", flush=True)

    def _sync_prepare_capture(self, hiding: bool) -> None:
        if threading.current_thread() is threading.main_thread():
            self._on_prepare_capture_ui(hiding); return
        self._capture_sync_ev.clear(); self.sig.prepare_capture.emit(hiding); self._capture_sync_ev.wait(timeout=0.35)

    def _on_prepare_capture_ui(self, hiding: bool) -> None:
        try:
            if hiding:
                self._hidden_for_capture = []
                for w in [self.flame, self.slime, self.automation_banner, self.caption, self.visual_stage, self.panel] + list(self._active_timers):
                    if w and w.isVisible(): w.hide(); self._hidden_for_capture.append(w)
                QApplication.processEvents(); dwm_flush(); dwm_flush()
            else:
                for w in self._hidden_for_capture:
                    if w is self.panel:
                        w.setAttribute(Qt.WA_ShowWithoutActivating, True); w.show(); w.setAttribute(Qt.WA_ShowWithoutActivating, False)
                    else: w.show()
                self._hidden_for_capture = []; QApplication.processEvents()
        finally:
            self._capture_sync_ev.set()

    def _sync_request_approval(self, command: str) -> bool:
        self.panel.reset_approval()
        self.sig.request_approval.emit(command)
        return self.panel.wait_for_approval(timeout=60.0)

    def _spawn_timer_ui(self, seconds: int, label: str) -> None:
        box = FloatingTimerBox(seconds=seconds, label=label, stack_index=len(self._active_timers))
        box.finished.connect(self._on_timer_finished); box.closed.connect(self._on_timer_closed)
        self._active_timers.append(box); self.voice.play_sfx("click"); box.show()

    def _on_timer_finished(self, label: str) -> None:
        self.voice.play_sfx("alarm"); self.slime.summon_show()
        msg = f"Time's up! Your {label} timer is finished!"
        self.panel.add_nexa_message(f"⏰ **{msg}**"); self.voice.speak(msg)

    def _on_timer_closed(self, box) -> None:
        if box in self._active_timers: self._active_timers.remove(box)

    def _on_reminder_due(self, job: dict) -> None:
        lbl = job.get("label", "Reminder"); uname = self.memory.get_user_name()
        self.voice.play_sfx("alarm"); self.slime.summon_show()
        greet = f"Hey {uname}!" if uname else "Hey!"
        msg = f"{greet} Reminder: {lbl}."
        self.panel.add_nexa_message(f"🔔 **Reminder ({job.get('time_label', '')}):** {lbl}"); self.voice.speak(msg)

    def start_screen_snip(self) -> None:
        self.voice.play_sfx("capture")
        try: self.snip_overlay.start_snip(self.tools.capture_clean_pil())
        except Exception as e: print(f"[Snip] Error: {e}", flush=True)

    def _on_snip_ready(self, pil_img, prompt: str) -> None:
        b64 = self.tools.encode_pil_b64(pil_img, max_width=1400, quality=90)
        self.slime.summon_show(); self.handle_user_input(f"[Screen Snip] {prompt}", attached_image_b64=b64)

    def handle_dropped_file(self, file_path: str) -> None:
        p = Path(file_path)
        if not p.exists() or not p.is_file(): return
        ext = p.suffix.lower(); self.slime.summon_show()
        if ext in (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif"):
            try:
                b64 = self.tools.encode_pil_b64(Image.open(p).convert("RGB"), max_width=1400, quality=88)
                self.handle_user_input(
                    f"[Dropped Image: {p.name}] Analyze this image and tell me how I can help.",
                    attached_image_b64=b64,
                    display_text=f"📎 Image: {p.name}",
                )
            except Exception as e: self.panel.add_nexa_message(f"Image read error: `{e}`")
        elif ext == ".pdf":
            try:
                from pypdf import PdfReader
                txt = "\n\n".join((pg.extract_text() or "") for pg in PdfReader(str(p)).pages[:20])[:12000]
                self.handle_user_input(
                    f"[Dropped PDF: {p.name} | path: {p}]\nSummarize/analyze (if asked to make a skill, call install_skill_from_source(source='{p}')):\n\n{txt}",
                    display_text=f"📎 PDF: {p.name} ({len(txt):,} chars)",
                )
            except Exception as e: self.panel.add_nexa_message(f"PDF read error: `{e}`")
        else:
            try:
                txt = p.read_text("utf-8", errors="ignore")[:12000]
                self.handle_user_input(
                    f"[Dropped File: {p.name} | path: {p}]\nReview this file (if asked to make a skill, call install_skill_from_source(source='{p}')):\n\n```\n{txt}\n```",
                    display_text=f"📎 File: {p.name} ({len(txt):,} chars)",
                )
            except Exception as e: self.panel.add_nexa_message(f"File read error: `{e}`")

    def _on_aop_wake(self) -> None:
        self.voice.play_sfx("wake")
        self.start_listening()

    def _on_one_breath_wake(self, text_so_far: str) -> None:
        self.voice.stop_speaking(); self.voice.play_sfx("wake"); self.slime.summon_show(); self.slime.set_state("listening")
        if not self.panel.isVisible(): self.caption.show_static(text_so_far or "Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def start_listening(self) -> None:
        self.slime.summon_show()
        self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.caption.show_static("Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)
        if self.voice.trigger_listen():
            self.panel.set_live_caption("Listening... speak freely!")
        else:
            self.panel.set_live_caption("Connecting stealth Voice Bridge...")

    def _on_stt_interim(self, text: str) -> None:
        self.panel.set_live_caption(f"Listening: {text}")
        if not self.panel.isVisible() and self.slime.isVisible(): self.caption.show_static(f"🎙 {text}", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active: self.slime.set_state("listening")
        else:
            if self.slime.state == "listening": self.slime.set_state("idle")
            if reason == "mic_permission_denied": self.panel.set_live_caption("Click Test Mic once in Voice Bridge."); self.caption.hide()
            elif not reason or reason == "silence":
                self.panel.set_live_caption("Say 'Hey Nexa', press Alt+S to snip, or type below...")
                if reason == "silence": self.caption.hide()
            else:
                self.panel.set_live_caption(reason)
                if not self.panel.isVisible() and self.slime.isVisible():
                    self.caption.show_static(reason, self.slime.geometry(), auto_hide_ms=7000)

    def _on_speaking_chunk(self, text: str, duration_sec: float) -> None:
        if self.slime.isVisible() and not self.panel.isVisible():
            self.caption.stream_spoken_chunk(text, duration_sec, self.slime.geometry())

    def _on_tts_state(self, speaking: bool) -> None:
        if speaking: self.slime.set_state("speaking")
        else:
            if self.slime.state == "speaking": self.slime.set_state("idle")
            self.caption.finish_speaking()

    def _on_flame_mode(self, active: bool, mode: str, status_text: str) -> None:
        if self.automation_origin is not None:
            self.flame.set_active(True, "control", "Automation mode · F2 to stop")
            return
        self.flame.set_active(active, mode, status_text)
        if active: self.slime.set_state("mapping" if mode == "mapping" else "working"); self.panel.set_live_caption(f"Working: {status_text}"); self.caption.hide()
        elif self.slime.state in ("working", "mapping"): self.slime.set_state("idle")

    def toggle_panel(self) -> None:
        if self.panel.isVisible(): self.panel.hide()
        else: self.caption.hide(); self.show_panel_near_slime()

    def show_panel_near_slime(self) -> None:
        self.caption.hide(); scr = self.qt_app.primaryScreen().availableGeometry(); sx, sy = self.slime.x(), self.slime.y()
        px = sx - self.panel.width() - 8
        if px < scr.left() + 10: px = sx + self.slime.width() + 8
        py = max(scr.top() + 14, min(scr.bottom() - self.panel.height() - 14, sy - self.panel.height() + self.slime.height()))
        self.panel.show_squishy(QPoint(px, py))

    def hide_slime(self) -> None:
        self.voice.play_sfx("hide"); self.panel.hide(); self.caption.hide(); self.slime.hide_animated()

    def toggle_hide_slime(self) -> None:
        if self.slime.isVisible(): self.hide_slime()
        else: self._summon_with_sfx()

    def open_workspace(self) -> None: self.tools.open_folder("workspace")

    def begin_automation(self):
        if self.busy_lock.locked():
            self.voice.speak("Please let the current task finish first.")
            return False
        if self.automation_origin is not None:
            return True
        self.abort_event.clear()
        self.automation_origin = self.slime.pos(), self.slime.dock_edge, self.slime.isVisible()
        self.panel.hide()
        self.slime.dock_edge = None
        self.slime.vx = self.slime.vy = 0
        self.slime.summon_show()
        self.slime.move(self.slime.screen().availableGeometry().center() - self.slime.rect().center())
        self.flame.set_active(True, "control", "Automation mode · F2 to stop")
        self.slime.show()
        self.slime.raise_()
        try:
            self.input_guard.start()
        except Exception:
            self.end_automation()
            self.tray.showMessage("Automation unavailable", "Windows could not start the input guard.")
            return False
        self._automation_message("Nexa is in automation mode. Tell me what you’d like done. Press F2 to stop.")
        return True

    def _automation_message(self, text):
        self.automation_banner.show_static(text, self.slime.geometry())
        self.automation_banner.move(self.slime.geometry().center().x() - self.automation_banner.width() // 2,
                                    self.slime.geometry().bottom() + 8)
        self.automation_banner.raise_()
        self.slime.raise_()

    def end_automation(self):
        if hasattr(self, "input_guard"): self.input_guard.stop()
        if self.automation_origin is not None:
            position, dock_edge, was_visible = self.automation_origin
            self.slime.move(position)
            self.slime.dock_edge = dock_edge
            if not was_visible:
                self.slime.hide()
            self.automation_origin = None
            self.automation_banner.hide()
            self.flame.set_active(False)
            self.caption.hide()

    def emergency_stop(self) -> None:
        remote = getattr(self, "telegram_session", None)
        if remote and remote.brain.tools.has_gui: remote.abort.set()
        self.end_automation()
        self.abort_event.set(); restore_system_cursor()
        self.voice.stop_speaking(); self.voice.stop_listen(); self.flame.set_active(False); self.caption.hide()
        self.slime.set_state("idle"); self.panel.set_live_caption("Stopped. Ready!")

    def _try_local_fast_path(self, text: str) -> bool:
        low = text.lower().strip().rstrip(".!?")
        routine = self.memory.match_routine(low)
        if routine:
            rname = routine["name"]; self.voice.speak(f"Activating {rname}!")
            def _run_r():
                out = self.tools.run_routine(rname); self.voice.play_sfx("done")
                self.memory.save_chat_message(self.current_chat_id, "assistant", f"Activated {rname}!", display_md=out)
            threading.Thread(target=_run_r, daemon=True).start()
            self.panel.add_nexa_message(f"⚡ Activated routine **{rname}**."); return True

        vm = SET_VOL_RE.match(low)
        if vm:
            lvl = max(0, min(100, int(vm.group(1)))); set_system_volume(lvl); msg = f"Volume set to {lvl}%!"
            self.panel.add_nexa_message(msg); self.voice.speak(msg); return True
        if low in ("dock left", "stick to left", "stick left"): self.slime.dock_to_edge("left"); self.voice.speak("Docked on the left!"); return True
        if low in ("dock right", "stick to right", "stick right"): self.slime.dock_to_edge("right"); self.voice.speak("Docked on the right!"); return True
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Hiding away! Just say Hey Nexa when you need me."); QTimer.singleShot(1300, self.hide_slime); return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"): self.emergency_stop(); return True
        if low in ("mute", "mute volume", "unmute"): media_action(low.split()[0]); self.voice.speak("Done!"); return True
        if low in ("volume up", "louder", "turn up volume", "increase volume"): media_action("volume_up"); self.voice.speak("Volume up!"); return True
        if low in ("volume down", "quieter", "turn down volume", "decrease volume"): media_action("volume_down"); self.voice.speak("Volume down!"); return True
        if low in ("pause music", "play music", "pause", "resume music"): media_action("play_pause"); self.voice.speak("Done!"); return True
        if low in ("next song", "next track", "skip song"): media_action("next"); self.voice.speak("Next track!"); return True
        if low in ("previous song", "previous track"): media_action("previous"); self.voice.speak("Previous track!"); return True
        if low in ("open workspace", "open my workspace", "show workspace"): self.open_workspace(); self.voice.speak("Opened your workspace!"); return True
        return False

    def _execute_mobile_command(self, text: str, context: dict) -> dict:
        clean = WAKE_PREFIX_RE.sub("", (text or "").strip()).strip()
        if not clean:
            return {"ok": False, "speak": "", "display": "", "used_tools": False, "error": "Empty command"}
        if self.automation_origin is not None or not self.busy_lock.acquire(timeout=5.0):
            return {"ok": False, "speak": "PC Nexa is busy with another task.", "display": "PC Nexa is currently busy.", "used_tools": False, "error": "busy"}
        try:
            self.abort_event.clear()
            res = self.brain.run_turn(
                clean,
                on_thinking_delta=lambda d: self.sig.thinking_delta.emit(d),
                on_speak_chunk=lambda _c: None,
                on_tool_log=lambda n, a: self.sig.tool_log.emit(n, a),
                on_flame_mode=lambda act, m, s: self.sig.flame_mode.emit(act, m, s),
            )
            return {
                "ok": True,
                "speak": res.get("speak", ""),
                "display": res.get("display", ""),
                "used_tools": bool(res.get("used_tools", False)),
                "error": None,
            }
        except Exception as exc:
            return {"ok": False, "speak": "Hit an error on PC.", "display": f"**Error:** `{exc}`", "used_tools": False, "error": str(exc)}
        finally:
            restore_system_cursor()
            self.busy_lock.release()

    def _telegram_turn(self, text):
        self.telegram_session.submit(text)

    def _telegram_activity(self, text):
        self.slime.telegram_activity = text
        self.slime.setToolTip("Telegram · "+text if text else "Nexa")
        self.slime.update()

    def handle_user_input(self, text: str, attached_image_b64: Optional[str] = None, display_text: Optional[str] = None, telegram: bool = False) -> None:
        clean = (text or "").strip()
        if not clean or BARE_WAKE_RE.match(clean): return
        clean = WAKE_PREFIX_RE.sub("", clean).strip()
        if not clean or BARE_WAKE_RE.match(clean): return

        if clean.casefold().strip(".!?") in {"show workspace overview"}:
            notes = [pet.toolTip() for pet in self.worker_pets] or ["No specialist tasks running."]
            notes.append("Desktop task in progress." if self.busy_lock.locked() else "Desktop ready.")
            notes.append("Telegram configured." if self.telegram.token and self.telegram.owner else "Choose Set up Telegram in the tray menu.")
            self._on_visual_stage({"mode":"research", "title":"Workspace overview", "bullets":notes})
            if telegram: self.telegram.reply("\n".join(notes))
            return
        mode = AUTOMATION_ENTRY.fullmatch(clean)
        if mode:
            if not self.begin_automation(): return
            clean = re.sub(r"\s+please[.!?]*$", "", mode.group(1).strip(), flags=re.I)
            if clean.casefold().strip(".!?") == "please":
                clean = ""
            if not clean:
                self.start_listening()
                return
        shown = (display_text or clean).strip()
        self.voice.stop_speaking(); self.panel.add_user_message(shown)
        self.memory.save_chat_message(self.current_chat_id, "user", shown)
        if self.automation_origin is None and not telegram and not attached_image_b64 and self._try_local_fast_path(clean): return

        if not self.busy_lock.acquire(blocking=False):
            self.voice.speak("One sec, wrapping up the last task!"); return

        automation = self.automation_origin is not None
        if automation:
            self._automation_message("Working on your task. Leave the keyboard and mouse to Nexa. Press F2 to stop.")
        if not automation: self.abort_event.clear()
        self.panel.reset_live_thinking(); self.slime.set_state("thinking"); self.panel.set_live_caption("Thinking...")
        if not automation and not self.panel.isVisible() and self.slime.isVisible():
            self.caption.show_static("Thinking...", self.slime.geometry(), accent="#d2b8ff", auto_hide_ms=0)
        stream_sid = self.voice.begin_stream_session()

        def worker():
            try:
                res = self.brain.run_turn(clean, lambda d: self.sig.thinking_delta.emit(d), lambda c: self.voice.enqueue_stream_chunk(c, stream_sid), lambda n, a: self.sig.tool_log.emit(n, a), lambda act, m, s: self.sig.flame_mode.emit(act, m, s), attached_image_b64=attached_image_b64, automation=automation)
                if self.abort_event.is_set(): res = {"display":"Stopped.", "speak":""}
                if res.get("streamed_chunks", 0) == 0 and res.get("speak"):
                    self.voice.enqueue_stream_chunk(res["speak"], stream_sid)
                    res["_tts_enqueued"] = True
                if telegram: self.telegram.reply(res.get("display") or res.get("speak") or "Finished.")
                self.voice.end_stream_session(stream_sid); self.sig.turn_complete.emit(res)
            except Exception as e:
                self.voice.end_stream_session(stream_sid)
                if telegram: self.telegram.reply("Nexa could not complete this request.", False)
                es = str(e).lower()
                if any(w in es for w in ("401", "403", "unauthorized", "invalid api", "api key", "authentication")):
                    self.sig.api_key_needed.emit("Your NVIDIA API key failed or expired. Please enter a valid key:")
                self.sig.turn_complete.emit({"speak": "Oops, hit a tiny snag—check the panel.", "display": f"**Error:** `{e}`", "thinking": "", "streamed_chunks": 0, "used_tools": False})
            finally:
                restore_system_cursor()

        threading.Thread(target=worker, daemon=True).start()

    def _on_turn_complete(self, res: dict) -> None:
        self.end_automation()
        self.busy_lock.release()
        disp, spk, th = res.get("display", ""), res.get("speak", ""), res.get("thinking", "")
        self.panel.add_nexa_message(disp, thinking=th)
        self.memory.save_chat_message(self.current_chat_id, "assistant", spk or disp, display_md=disp, thinking=th)
        if len(self.brain.history) <= 2:
            cid = self.current_chat_id
            last_u = next((m.get("content", "") for m in self.brain.history if m.get("role") == "user" and isinstance(m.get("content"), str)), "")
            if last_u:
                threading.Thread(target=lambda: self.memory.rename_chat(cid, self.brain.generate_chat_title(last_u)), daemon=True).start()
        self.panel.set_live_caption("Ready • Say 'Hey Nexa', press Alt+S to snip, or type below")
        if not self.voice.is_speaking(): self.slime.set_state("idle")
        if res.get("used_tools"): self.voice.play_sfx("done")
        if res.get("streamed_chunks", 0) == 0 and not res.get("_tts_enqueued") and spk and not self.voice.is_speaking():
            self.voice.speak(spk)

    def quit_app(self) -> None:
        try: self.brain.consolidate_session_async()
        except Exception: pass
        for box in list(self._active_timers):
            try: box.close()
            except Exception: pass
        self._emergency_cleanup()
        try: self.tray.hide()
        except Exception: pass
        self.qt_app.quit()

    def run(self) -> None:
        kill_nexa_bridge_processes(".voice_profile")
        kill_orphaned_aop_daemons()
        self.voice.start()
        from automation_guard import AutomationGuard
        def cancel_guard():
            self.abort_event.set()
            self.sig.hotkey_abort.emit()
        self.input_guard = AutomationGuard(cancel_guard)
        self.sig.telegram_activity.connect(self._telegram_activity)
        self.tools.telegram = self.telegram
        if self.telegram.token and self.telegram.owner.isdecimal():
            from telegram_session import TelegramSession
            self.telegram_session = TelegramSession(self, ROOT_DIR)
        self.telegram.start()
        self.scheduler.start()
        if self.cfg.get("pc_bridge_enabled", True):
            self.pc_bridge.start(wait=False)
        self._spawn_aop_daemon()
        self.voice.play_sfx("show"); self.slime.summon_show()
        # Launch stealth hidden Voice Bridge immediately (80ms) for sub-second connection!
        if self.cfg.get("auto_open_stt_bridge", True) and (self.voice.one_breath_mode or not os.getenv("NVIDIA_API_KEY", "").startswith("nvapi-")):
            QTimer.singleShot(80, lambda: self.voice.open_browser_bridge(hidden=True))
        uname = self.memory.get_user_name()
        greeting = f"Hey {uname}! Nexa is ready." if uname else "Hey there! Nexa is ready. Say Hey Nexa anytime!"
        QTimer.singleShot(950, lambda: self.voice.speak(greeting))
        if not self.brain.has_valid_api_key():
            QTimer.singleShot(1400, lambda: self.sig.api_key_needed.emit("No NVIDIA API key found in .env. Please enter your NVIDIA API key:"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    if "--self-test" in sys.argv:
        # Exercise frozen imports and UI without starting listeners, audio or accounts.
        from release_check import check_installation
        try:
            check_installation(ROOT_DIR)
        except Exception:
            import traceback
            (ROOT_DIR / "self-test-error.log").write_text(traceback.format_exc(), encoding="utf-8")
            sys.exit(1)
    else:
        NexaApp().run()

