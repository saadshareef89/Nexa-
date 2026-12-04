"""
NEXA v5.0 Ground-Up Redesigned Modern Raycast/macOS Glass Panel!
- Crisp CUSTOM-DRAWN VECTOR QPainter icons (ZERO blurry/clipped Windows emojis!):
    [+] New Chat | [History] Saved Chats | [Folder] Workspace | [Brain] Skills & Memory | [Sliders] Settings | [X] Close
- Full Saved Chat History drawer (browse, search, 1-click resume, delete!)
- Skills & Memory Inspector drawer (view SOUL.md, USER.md, MEMORY.md, skills, routines, reminders!)
- Drag-and-Drop files/images + Esc to close cleanly + smooth 8-edge resizing
"""
import datetime, html, re, threading
from typing import Callable, Dict, List

import markdown as md_lib
from PySide6.QtCore import QEasingCurve, QPoint, QPointF, QPropertyAnimation, QRect, QRectF, QSize, Qt, QUrl, Signal
from PySide6.QtGui import QColor, QIcon, QPainter, QPainterPath, QPen, QPixmap
from PySide6.QtWidgets import (
    QApplication,
    QCheckBox,
    QComboBox,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QListWidget,
    QListWidgetItem,
    QPushButton,
    QSizeGrip,
    QSlider,
    QStackedWidget,
    QTextBrowser,
    QVBoxLayout,
    QWidget,
)

from win_utils import exclude_from_capture


def _make_vector_icon(kind: str, color: str = "#dbeafe") -> QIcon:
    """Crisp 20x20 anti-aliased custom vector toolbar icons (never clipped or blurry!)."""
    pm = QPixmap(20, 20); pm.fill(Qt.transparent)
    p = QPainter(pm); p.setRenderHint(QPainter.Antialiasing, True)
    pen = QPen(QColor(color), 1.75, Qt.SolidLine, Qt.RoundCap, Qt.RoundJoin)
    p.setPen(pen); p.setBrush(Qt.NoBrush)

    if kind == "new":  # Clean Plus (+)
        p.drawLine(10, 4, 10, 16); p.drawLine(4, 10, 16, 10)
    elif kind == "chats":  # Clean Chat History Lines / Clock
        p.drawRoundedRect(QRectF(3, 4, 14, 11), 3, 3)
        p.drawLine(6, 8, 14, 8); p.drawLine(6, 11.5, 11, 11.5)
    elif kind == "folder":  # Clean Workspace Folder Outline
        path = QPainterPath()
        path.moveTo(2.5, 6); path.lineTo(7.5, 6); path.lineTo(9.2, 8); path.lineTo(17.5, 8)
        path.lineTo(17.5, 15.5); path.lineTo(2.5, 15.5); path.closeSubpath()
        p.drawPath(path)
    elif kind == "skills":  # Crisp 4-Point AI Spark / Skills Star
        path = QPainterPath()
        path.moveTo(10, 2.5); path.quadTo(10.8, 9.2, 17.5, 10); path.quadTo(10.8, 10.8, 10, 17.5)
        path.quadTo(9.2, 10.8, 2.5, 10); path.quadTo(9.2, 9.2, 10, 2.5)
        p.drawPath(path)
    elif kind == "settings":  # Clean 3-Slider Equalizer Icon (100% recognizable!)
        p.drawLine(3, 5.5, 17, 5.5); p.drawLine(3, 10, 17, 10); p.drawLine(3, 14.5, 17, 14.5)
        p.setBrush(QColor("#181b2a"))
        p.drawEllipse(QPointF(7, 5.5), 2.1, 2.1); p.drawEllipse(QPointF(13, 10), 2.1, 2.1); p.drawEllipse(QPointF(8.5, 14.5), 2.1, 2.1)
    elif kind == "close":
        p.drawLine(5.5, 5.5, 14.5, 14.5); p.drawLine(14.5, 5.5, 5.5, 14.5)
    elif kind == "mic":
        p.drawRoundedRect(QRectF(7.2, 3, 5.6, 8.5), 2.8, 2.8)
        p.drawArc(QRectF(5, 6.5, 10, 7.5), 190 * 16, 160 * 16)
        p.drawLine(10, 14, 10, 17); p.drawLine(7.5, 17, 12.5, 17)
    elif kind == "stop":
        p.setBrush(QColor(color)); p.drawRoundedRect(QRectF(5.5, 5.5, 9, 9), 2, 2)
    elif kind == "send":
        p.drawLine(10, 15.5, 10, 4.5); p.drawLine(5.5, 8.8, 10, 4.3); p.drawLine(14.5, 8.8, 10, 4.3)
    p.end()
    return QIcon(pm)


PANEL_CSS = """
body { font-family: 'Segoe UI', system-ui, sans-serif; font-size: 12.6px; color: #edf2ff; margin: 4px; }
.msg { margin: 8px 0; padding: 9px 12px; border-radius: 15px; line-height: 1.46; }
.user { background: #263154; border: 1px solid #42548a; margin-left: 34px; }
.nexa { background: #191d2e; border: 1px solid #2a314c; margin-right: 10px; }
.tool { background: #151a28; border-left: 2.5px solid #7dd3fc; color: #93d5f5; font-size: 11px; padding: 4px 9px; margin: 4px 6px; border-radius: 7px; }
.sender { font-size: 10px; font-weight: 700; letter-spacing: 0.4px; text-transform: uppercase; color: #7dd3fc; margin-bottom: 4px; }
.user .sender { color: #c4b5fd; }
.think-link { display: inline-block; font-size: 10.5px; color: #c4b5fd; text-decoration: none; margin-bottom: 5px; }
.think-box { background: #1e1933; border: 1px solid #4c3b85; border-radius: 10px; padding: 6px 9px; margin-bottom: 7px; font-size: 11px; color: #e2d9ff; white-space: pre-wrap; }
table { border-collapse: collapse; width: 100%; margin: 8px 0; font-size: 11.5px; }
th { background: #24304d; color: #e0f2fe; padding: 6px 8px; border: 1px solid #3c4f7a; text-align: left; }
td { background: #131724; padding: 5px 8px; border: 1px solid #262f47; }
pre, code { font-family: 'Cascadia Code', Consolas, monospace; background: #0e111c; color: #bae6fd; border-radius: 6px; padding: 2px 4px; font-size: 11.5px; }
pre { padding: 8px; border: 1px solid #262f47; }
.copy-link { display: inline-block; font-size: 10px; color: #8ef0c0; text-decoration: none; margin-bottom: 2px; }
"""


class ChatPanel(QWidget):
    send_message = Signal(str)
    request_listen = Signal()
    request_stop = Signal()
    request_new_chat = Signal()
    request_load_chat = Signal(str)
    request_delete_chat = Signal(str)
    request_open_workspace = Signal()
    request_toggle_bridge = Signal()
    request_hide_slime = Signal()
    request_api_key = Signal()
    file_dropped = Signal(str)

    setting_sfx_changed = Signal(bool)
    setting_fast_mode_changed = Signal(bool)
    setting_behavior_changed = Signal(str)
    setting_one_breath_changed = Signal(bool)
    setting_auto_tables_changed = Signal(bool)
    setting_floating_images_changed = Signal(bool)
    setting_barge_in_changed = Signal(bool)
    setting_silence_changed = Signal(int)
    setting_wake_sens_changed = Signal(float)
    setting_slime_scale_changed = Signal(float)
    setting_pc_gateway_url_changed = Signal(str)
    setting_pc_bridge_auto_connect_changed = Signal(bool)
    request_pc_bridge_reconnect = Signal()

    def __init__(self, get_chats_fn: Callable, get_inspector_fn: Callable):
        super().__init__()
        self.get_chats_fn = get_chats_fn
        self.get_inspector_fn = get_inspector_fn
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setMouseTracking(True)
        self.setAcceptDrops(True)
        self.setMinimumSize(290, 280)
        self.resize(355, 440)
        self.capture_excluded = False

        self._dragging = False; self._resizing_edge = ""; self._drag_offset = QPoint()
        self._resize_start_geo = QRect(); self._resize_start_pos = QPoint()
        self._entries: List[Dict] = []; self._expanded_thinks = set(); self._live_think_buf = ""
        self._approval_event = threading.Event(); self._approval_result = False
        self._build_ui()

    def showEvent(self, event):
        super().showEvent(event); self.capture_excluded = exclude_from_capture(int(self.winId()))
        self._render_all()

    def keyPressEvent(self, event):
        if event.key() == Qt.Key_Escape:
            if self.pages.currentIndex() != 0: self.pages.setCurrentIndex(0)
            else: self.hide()
            return
        super().keyPressEvent(event)

    def dragEnterEvent(self, event):
        if event.mimeData().hasUrls(): event.acceptProposedAction()

    def dropEvent(self, event):
        for url in event.mimeData().urls():
            p = url.toLocalFile()
            if p: self.file_dropped.emit(p); break

    def _icon_btn(self, kind: str, tip: str, cb, color: str = "#dbeafe", size: int = 28) -> QPushButton:
        b = QPushButton()
        b.setIcon(_make_vector_icon(kind, color))
        b.setIconSize(QSize(15, 15))
        b.setFixedSize(size, size)
        b.setToolTip(tip)
        b.clicked.connect(cb)
        return b

    def _build_ui(self) -> None:
        outer = QVBoxLayout(self); outer.setContentsMargins(7, 7, 7, 7)
        card = QWidget(self); card.setObjectName("nexaGlass")
        card.setStyleSheet(
            """
            #nexaGlass { background: rgba(16, 18, 28, 244); border: 1.3px solid rgba(155, 224, 255, 88); border-radius: 20px; }
            QPushButton { background: rgba(38, 43, 66, 175); color: #eef4ff; border: 1px solid rgba(155, 224, 255, 40); border-radius: 10px; font-size: 11px; font-weight: 600; }
            QPushButton:hover { background: rgba(58, 70, 108, 235); border-color: rgba(155, 224, 255, 120); }
            QLineEdit { background: rgba(24, 27, 42, 238); color: #f8fafc; border: 1px solid rgba(155, 224, 255, 72); border-radius: 14px; padding: 7px 12px; font-size: 12px; }
            QLineEdit:focus { border-color: #7dd3fc; }
            QCheckBox { color: #dbeafe; font-size: 11.2px; spacing: 6px; }
            QListWidget { background: rgba(12, 14, 22, 220); color: #e2e8f0; border: 1px solid rgba(155,224,255,40); border-radius: 12px; padding: 4px; font-size: 11.8px; }
            QListWidget::item { padding: 7px 9px; border-radius: 8px; margin: 2px 0; }
            QListWidget::item:selected, QListWidget::item:hover { background: rgba(56, 74, 118, 190); }
            """
        )
        outer.addWidget(card)
        lay = QVBoxLayout(card); lay.setContentsMargins(12, 10, 12, 10); lay.setSpacing(7)

        # Crisp Minimal Header Bar (100% Recognizable Custom Vector Icons!)
        hdr = QHBoxLayout(); hdr.setSpacing(5)
        dot = QLabel("●"); dot.setStyleSheet("color:#8ef0c0; font-size:11px;")
        title = QLabel("Nexa"); title.setStyleSheet("color:#f8fafc; font-weight:800; font-size:13.5px; letter-spacing:0.3px;")
        self.lbl_bridge = QLabel("Mic"); self.lbl_bridge.setStyleSheet("color:#fbbf24; font-size:10px; font-weight:700; padding:1px 6px; background:rgba(255,255,255,0.06); border-radius:7px;")

        hdr.addWidget(dot); hdr.addWidget(title); hdr.addWidget(self.lbl_bridge); hdr.addStretch()
        hdr.addWidget(self._icon_btn("new", "New Chat (saves current chat)", self._on_new_chat, "#9be8f5"))
        hdr.addWidget(self._icon_btn("chats", "Saved Chat History", lambda: self._switch_page(1), "#c4b5fd"))
        hdr.addWidget(self._icon_btn("folder", "Open NexaWorkspace Folder", self.request_open_workspace.emit, "#fde68a"))
        hdr.addWidget(self._icon_btn("skills", "Skills, Memory & Routines", lambda: self._switch_page(2), "#8ef0c0"))
        hdr.addWidget(self._icon_btn("settings", "Settings", lambda: self._switch_page(3), "#e2e8f0"))
        hdr.addWidget(self._icon_btn("close", "Close Panel (Esc)", self.hide, "#fda4af"))
        lay.addLayout(hdr)

        # Multi-Page Stack: 0=Chat | 1=Saved Chats | 2=Skills & Memory | 3=Settings
        self.pages = QStackedWidget()
        lay.addWidget(self.pages, stretch=1)

        # --- PAGE 0: LIVE CHAT ---
        pg_chat = QWidget(); cl = QVBoxLayout(pg_chat); cl.setContentsMargins(0, 0, 0, 0); cl.setSpacing(6)
        self.lbl_live = QLabel("Say 'Hey Nexa', press Alt+S to snip, or type below...")
        self.lbl_live.setStyleSheet("background: rgba(26, 30, 48, 175); color:#a5d8ff; border-radius:9px; padding:4px 9px; font-size:11px;")
        self.lbl_live.setWordWrap(True); cl.addWidget(self.lbl_live)

        self.swarm_strip = QLabel("")
        self.swarm_strip.setStyleSheet("background: rgba(34, 28, 62, 210); color:#d8b4fe; border: 1px solid rgba(196, 181, 253, 95); border-radius: 10px; padding: 4px 9px; font-size: 10.5px; font-weight: 600;")
        self.swarm_strip.setWordWrap(True); self.swarm_strip.hide(); cl.addWidget(self.swarm_strip)
        self._code_snippets: List[str] = []
        self._anim_pop = None
        self._anim_op = None

        self.approval_box = QWidget()
        self.approval_box.setStyleSheet("background: rgba(127, 29, 29, 225); border: 1px solid #fda4af; border-radius: 12px; padding: 6px;")
        abl = QVBoxLayout(self.approval_box)
        self.lbl_approval = QLabel("Approve command?"); self.lbl_approval.setStyleSheet("color:#fff1f2; font-size:11.5px; font-weight:600;"); self.lbl_approval.setWordWrap(True)
        ab_row = QHBoxLayout()
        b_ok = QPushButton("Approve"); b_ok.setStyleSheet("background:#15803d; border:none; padding:5px;"); b_ok.clicked.connect(lambda: self._resolve_approval(True))
        b_no = QPushButton("Deny"); b_no.setStyleSheet("background:#be123c; border:none; padding:5px;"); b_no.clicked.connect(lambda: self._resolve_approval(False))
        ab_row.addWidget(b_ok); ab_row.addWidget(b_no); abl.addWidget(self.lbl_approval); abl.addLayout(ab_row)
        self.approval_box.hide(); cl.addWidget(self.approval_box)

        self.browser = QTextBrowser(); self.browser.setOpenExternalLinks(False); self.browser.setOpenLinks(False)
        self.browser.anchorClicked.connect(self._on_anchor_clicked)
        self.browser.setStyleSheet("QTextBrowser { background: rgba(11, 13, 21, 215); border: 1px solid rgba(155, 224, 255, 36); border-radius: 14px; padding: 4px; }")
        cl.addWidget(self.browser, stretch=1)

        row = QHBoxLayout(); row.setSpacing(5)
        self.input_box = QLineEdit(); self.input_box.setPlaceholderText("Message Nexa or drop a file...")
        self.input_box.returnPressed.connect(self._submit)
        b_mic = self._icon_btn("mic", "Listen Now", self.request_listen.emit, "#8ef0c0", 31)
        b_stp = self._icon_btn("stop", "Stop (F2 in automation)", self.request_stop.emit, "#fda4af", 31)
        b_snd = self._icon_btn("send", "Send", self._submit, "#0f172a", 31)
        b_snd.setStyleSheet("QPushButton { background: qlineargradient(x1:0,y1:0,x2:1,y2:1, stop:0 #7dd3fc, stop:1 #a5b4fc); border:none; border-radius:11px; }")
        grip = QSizeGrip(self); grip.setFixedSize(13, 13)
        row.addWidget(self.input_box, 1); row.addWidget(b_mic); row.addWidget(b_stp); row.addWidget(b_snd); row.addWidget(grip, 0, Qt.AlignBottom | Qt.AlignRight)
        cl.addLayout(row)
        self.pages.addWidget(pg_chat)

        # --- PAGE 1: SAVED CHAT HISTORY ---
        pg_hist = QWidget(); hl = QVBoxLayout(pg_hist); hl.setContentsMargins(0, 0, 0, 0); hl.setSpacing(6)
        hh = QHBoxLayout()
        hlbl = QLabel("Saved Chats"); hlbl.setStyleSheet("color:#c4b5fd; font-weight:700; font-size:12.5px;")
        b_back1 = QPushButton("Back"); b_back1.setFixedHeight(24); b_back1.clicked.connect(lambda: self.pages.setCurrentIndex(0))
        hh.addWidget(hlbl); hh.addStretch(); hh.addWidget(b_back1); hl.addLayout(hh)

        self.chat_search = QLineEdit(); self.chat_search.setPlaceholderText("Filter saved chats...")
        self.chat_search.textChanged.connect(self._refresh_chat_list); hl.addWidget(self.chat_search)
        self.chat_list = QListWidget(); self.chat_list.itemDoubleClicked.connect(self._open_selected_chat); hl.addWidget(self.chat_list, 1)

        hb = QHBoxLayout()
        b_open = QPushButton("Resume Chat"); b_open.setFixedHeight(28); b_open.clicked.connect(self._open_selected_chat)
        b_del = QPushButton("Delete"); b_del.setFixedHeight(28); b_del.setStyleSheet("background:rgba(185,28,28,180);")
        b_del.clicked.connect(self._delete_selected_chat)
        hb.addWidget(b_open, 1); hb.addWidget(b_del); hl.addLayout(hb)
        self.pages.addWidget(pg_hist)

        # --- PAGE 2: SKILLS, MEMORY & ROUTINES INSPECTOR ---
        pg_sk = QWidget(); sl = QVBoxLayout(pg_sk); sl.setContentsMargins(0, 0, 0, 0); sl.setSpacing(6)
        sh = QHBoxLayout()
        slbl = QLabel("Skills, RAG Memory & Routines"); slbl.setStyleSheet("color:#8ef0c0; font-weight:700; font-size:12.5px;")
        b_back2 = QPushButton("Back"); b_back2.setFixedHeight(24); b_back2.clicked.connect(lambda: self.pages.setCurrentIndex(0))
        sh.addWidget(slbl); sh.addStretch(); sh.addWidget(b_back2); sl.addLayout(sh)
        self.inspector_view = QTextBrowser()
        self.inspector_view.setStyleSheet("QTextBrowser { background: rgba(11, 13, 21, 220); border: 1px solid rgba(155, 224, 255, 36); border-radius: 12px; padding: 6px; }")
        sl.addWidget(self.inspector_view, 1)
        self.pages.addWidget(pg_sk)

        # --- PAGE 3: CLEAN SETTINGS VIEW ---
        pg_set = QWidget(); tl = QVBoxLayout(pg_set); tl.setContentsMargins(4, 2, 4, 2); tl.setSpacing(7)
        th = QHBoxLayout()
        tlbl = QLabel("Settings"); tlbl.setStyleSheet("color:#9be8f5; font-weight:700; font-size:12.5px;")
        b_back3 = QPushButton("Done"); b_back3.setFixedHeight(24); b_back3.clicked.connect(lambda: self.pages.setCurrentIndex(0))
        th.addWidget(tlbl); th.addStretch(); th.addWidget(b_back3); tl.addLayout(th)

        behavior_row = QHBoxLayout()
        behavior_label = QLabel("Response style")
        self.behavior = QComboBox()
        self.behavior.setAccessibleName("Response style")
        for mode in ("Normal", "Sweet", "Professional"):
            self.behavior.addItem(mode, mode.casefold())
        self.behavior.currentIndexChanged.connect(
            lambda _: self.setting_behavior_changed.emit(self.behavior.currentData())
        )
        behavior_label.setBuddy(self.behavior)
        behavior_row.addWidget(behavior_label)
        behavior_row.addWidget(self.behavior, 1)
        tl.addLayout(behavior_row)
        self.chk_fast = QCheckBox("Ultra-Fast Mode (lowest latency)"); self.chk_fast.toggled.connect(self.setting_fast_mode_changed.emit); tl.addWidget(self.chk_fast)
        self.chk_floating_imgs = QCheckBox("Show Floating Right-Side Visuals / Images"); self.chk_floating_imgs.toggled.connect(self.setting_floating_images_changed.emit); tl.addWidget(self.chk_floating_imgs)
        self.chk_barge_in = QCheckBox("Voice Barge-In ('Hey Nexa' interrupts speech)"); self.chk_barge_in.toggled.connect(self.setting_barge_in_changed.emit); tl.addWidget(self.chk_barge_in)
        self.chk_onebreath = QCheckBox("One-Breath Mode ('Hey Nexa click...' non-stop)"); self.chk_onebreath.toggled.connect(self.setting_one_breath_changed.emit); tl.addWidget(self.chk_onebreath)
        self.chk_sfx = QCheckBox("Cozy Sound Effects (clicks, capture, wake)"); self.chk_sfx.toggled.connect(self.setting_sfx_changed.emit); tl.addWidget(self.chk_sfx)

        for lbl_attr, sld_attr, txt, lo, hi, val, slot in [
            ("lbl_sil", "sld_sil", "Silence Wait: 1.8s", 10, 38, 18, self._on_sil_change),
            ("lbl_wk",  "sld_wk",  "Far-Field Wake: 72%", 30, 98, 72, self._on_wk_change),
            ("lbl_sz",  "sld_sz",  "Slime Size: 100%", 72, 138, 100, self._on_sz_change),
        ]:
            r = QHBoxLayout()
            l = QLabel(txt); l.setStyleSheet("color:#cbd5e1; font-size:11px; min-width:118px;")
            s = QSlider(Qt.Horizontal); s.setRange(lo, hi); s.setValue(val); s.valueChanged.connect(slot)
            setattr(self, lbl_attr, l); setattr(self, sld_attr, s)
            r.addWidget(l); r.addWidget(s); tl.addLayout(r)

        qb = QHBoxLayout()
        b_br = QPushButton("Show / Hide Voice Bridge"); b_br.setFixedHeight(28); b_br.clicked.connect(self.request_toggle_bridge.emit)
        b_hd = QPushButton("Hide Slime"); b_hd.setFixedHeight(28); b_hd.clicked.connect(self.request_hide_slime.emit)
        b_api = QPushButton("API Key"); b_api.setFixedHeight(28); b_api.clicked.connect(self.request_api_key.emit)
        qb.addWidget(b_br); qb.addWidget(b_hd); qb.addWidget(b_api); tl.addLayout(qb)

        # Mobile & Cloudflare PC Bridge settings
        gw_hdr = QLabel("Mobile & Cloudflare PC Bridge"); gw_hdr.setStyleSheet("color:#9be8f5; font-weight:700; font-size:11.5px; margin-top:4px;")
        tl.addWidget(gw_hdr)
        gw_row = QHBoxLayout()
        self.txt_pc_gateway = QLineEdit()
        self.txt_pc_gateway.setPlaceholderText("Cloudflare Gateway URL (wss://...trycloudflare.com)")
        self.txt_pc_gateway.editingFinished.connect(lambda: self.setting_pc_gateway_url_changed.emit(self.txt_pc_gateway.text().strip()))
        b_pc_reconn = QPushButton("Reconnect"); b_pc_reconn.setFixedHeight(26); b_pc_reconn.clicked.connect(self.request_pc_bridge_reconnect.emit)
        gw_row.addWidget(self.txt_pc_gateway, 1); gw_row.addWidget(b_pc_reconn); tl.addLayout(gw_row)

        self.chk_pc_bridge_auto = QCheckBox("Auto-Connect Bridge (1m retry / 30m offline backoff)")
        self.chk_pc_bridge_auto.toggled.connect(self.setting_pc_bridge_auto_connect_changed.emit)
        tl.addWidget(self.chk_pc_bridge_auto)
        self.lbl_pc_bridge_status = QLabel("Bridge: Starting on :8770...")
        self.lbl_pc_bridge_status.setStyleSheet("color:#94a3b8; font-size:10.5px;")
        tl.addWidget(self.lbl_pc_bridge_status)

        tl.addStretch()
        foot = QLabel("NEXA V1  •  Developed by Saad Shareef"); foot.setStyleSheet("color:#64748b; font-size:10px;"); foot.setAlignment(Qt.AlignCenter)
        tl.addWidget(foot)
        self.pages.addWidget(pg_set)
        self._render_all()

    def _switch_page(self, idx: int) -> None:
        if self.pages.currentIndex() == idx:
            self.pages.setCurrentIndex(0); return
        if idx == 1: self._refresh_chat_list()
        elif idx == 2:
            md_txt = self.get_inspector_fn()
            h = md_lib.markdown(md_txt, extensions=["tables", "fenced_code", "nl2br"])
            self.inspector_view.setHtml(f"<html><head><style>{PANEL_CSS}</style></head><body>{h}</body></html>")
        self.pages.setCurrentIndex(idx)

    def _refresh_chat_list(self) -> None:
        q = self.chat_search.text().strip().lower()
        self.chat_list.clear()
        for c in self.get_chats_fn():
            if q and q not in c["title"].lower(): continue
            dt = datetime.datetime.fromtimestamp(c["updated_at"]).strftime("%b %d %I:%M %p")
            it = QListWidgetItem(f"{c['title']}\n{dt}  •  {c['count']} msgs")
            it.setData(Qt.UserRole, c["id"])
            self.chat_list.addItem(it)

    def _open_selected_chat(self) -> None:
        it = self.chat_list.currentItem()
        if not it: return
        self.request_load_chat.emit(it.data(Qt.UserRole))
        self.pages.setCurrentIndex(0)

    def _delete_selected_chat(self) -> None:
        it = self.chat_list.currentItem()
        if not it: return
        self.request_delete_chat.emit(it.data(Qt.UserRole))
        self._refresh_chat_list()

    def _on_new_chat(self) -> None:
        self._entries.clear(); self._expanded_thinks.clear(); self.pages.setCurrentIndex(0)
        self.request_new_chat.emit(); self._render_all()

    def load_entries(self, msgs: List[Dict]) -> None:
        self._entries.clear(); self._expanded_thinks.clear()
        for m in msgs:
            if m["role"] == "user": self._entries.append({"role": "user", "text": m["content"]})
            elif m["role"] == "assistant": self._entries.append({"role": "nexa", "md": m.get("display_md") or m["content"], "thinking": m.get("thinking", "")})
        self._render_all()

    def sync_settings(self, cfg: dict) -> None:
        blocked = self.behavior.blockSignals(True)
        self.behavior.setCurrentIndex(max(0, self.behavior.findData(cfg.get("behavior_mode", "normal"))))
        self.behavior.blockSignals(blocked)
        for w, v in (
            (self.chk_fast, cfg.get("fast_mode", True)),
            (self.chk_floating_imgs, cfg.get("floating_images_enabled", True)),
            (self.chk_barge_in, cfg.get("barge_in_enabled", True)),
            (self.chk_onebreath, cfg.get("one_breath_mode", False)),
            (self.chk_sfx, cfg.get("sfx_enabled", True)),
            (self.chk_pc_bridge_auto, cfg.get("pc_bridge_auto_connect", True)),
        ):
            w.blockSignals(True); w.setChecked(bool(v)); w.blockSignals(False)
        self.txt_pc_gateway.blockSignals(True)
        self.txt_pc_gateway.setText(str(cfg.get("pc_gateway_url", "") or ""))
        self.txt_pc_gateway.blockSignals(False)
        for sld, lbl, v, fmt in [
            (self.sld_sil, self.lbl_sil, max(10, min(38, int(round(int(cfg.get("stt_silence_ms", 1800)) / 100.0)))), lambda x: f"Silence Wait: {x/10:.1f}s"),
            (self.sld_wk,  self.lbl_wk,  max(30, min(98, int(round(float(cfg.get("wake_sensitivity", 0.72)) * 100)))), lambda x: f"Far-Field Wake: {x}%"),
            (self.sld_sz,  self.lbl_sz,  max(72, min(138, int(round(float(cfg.get("slime_scale", 1.0)) * 100)))), lambda x: f"Slime Size: {x}%"),
        ]:
            sld.blockSignals(True); sld.setValue(v); lbl.setText(fmt(v)); sld.blockSignals(False)

    def _on_sil_change(self, v: int) -> None: self.lbl_sil.setText(f"Silence Wait: {v/10:.1f}s"); self.setting_silence_changed.emit(v * 100)
    def _on_wk_change(self, v: int) -> None: self.lbl_wk.setText(f"Far-Field Wake: {v}%"); self.setting_wake_sens_changed.emit(v / 100.0)
    def _on_sz_change(self, v: int) -> None: self.lbl_sz.setText(f"Slime Size: {v}%"); self.setting_slime_scale_changed.emit(v / 100.0)

    def set_bridge_status(self, ok: bool) -> None:
        self.lbl_bridge.setText("Mic OK" if ok else "Mic...")
        self.lbl_bridge.setStyleSheet(f"color:{'#8ef0c0' if ok else '#fbbf24'}; font-size:10px; font-weight:700; padding:1px 6px; background:rgba(255,255,255,0.06); border-radius:7px;")

    def set_pc_bridge_status(self, status: dict) -> None:
        running = bool(status.get("running", False))
        port = status.get("port", 8770)
        clients = int(status.get("connected_clients", 0))
        backoff = status.get("backoff") or {}
        b_state = backoff.get("state", "IDLE")
        retry_in = backoff.get("retry_in_sec", 0)
        gw = status.get("gateway_url", "")
        if status.get("starting"):
            txt = "Bridge: Starting…"
            col = "#fbbf24"
        elif not running:
            txt = status.get("error") or "Bridge: Offline"
            col = "#f87171"
        elif clients > 0:
            txt = f"Bridge: Connected ({clients} mobile) • :{port}"
            col = "#8ef0c0"
        elif b_state in ("RETRY_1M", "BACKOFF_30M"):
            txt = f"Bridge: :{port} • Tunnel {b_state} (retry in {int(retry_in)}s)"
            col = "#fbbf24"
        else:
            gw_part = f" • {gw}" if gw else ""
            txt = f"Bridge: Listening :{port} • 0 mobile{gw_part}"
            col = "#9be8f5"
        self.lbl_pc_bridge_status.setText(txt)
        self.lbl_pc_bridge_status.setStyleSheet(f"color:{col}; font-size:10.5px;")

    def set_live_caption(self, text: str) -> None: self.lbl_live.setText(text or "Say 'Hey Nexa' or type below...")
    def append_thinking_delta(self, d: str) -> None:
        self._live_think_buf += d; self.lbl_live.setText(f"Thinking silently: ...{self._live_think_buf[-80:].replace(chr(10), ' ')}")
    def reset_live_thinking(self) -> None: self._live_think_buf = ""
    def add_user_message(self, text: str) -> None: self._entries.append({"role": "user", "text": text}); self._render_all()
    def add_tool_log(self, fn: str, args: str) -> None: self._entries.append({"role": "tool", "text": f"{fn}: {args}"}); self._render_all()
    def add_nexa_message(self, md: str, thinking: str = "") -> None: self._entries.append({"role": "nexa", "md": md, "thinking": thinking}); self._render_all()

    def reset_approval(self) -> None:
        self._approval_event.clear(); self._approval_result = False

    def prompt_approval_ui(self, cmd: str) -> None:
        self.lbl_approval.setText(f"⚠ Allow terminal command?\n{cmd}")
        self.pages.setCurrentIndex(0); self.approval_box.show(); self.show(); self.raise_()

    def wait_for_approval(self, timeout: float = 60.0) -> bool:
        return self._approval_event.wait(timeout) and self._approval_result

    def _resolve_approval(self, allow: bool) -> None:
        self._approval_result = allow; self.approval_box.hide(); self._approval_event.set()

    def _submit(self) -> None:
        txt = self.input_box.text().strip()
        if not txt: return
        self.input_box.clear(); self.send_message.emit(txt)

    def show_squishy(self, target_pos: QPoint) -> None:
        start_pos = QPoint(target_pos.x(), target_pos.y() + 18)
        self.move(start_pos); self.setWindowOpacity(0.0); self.show(); self.raise_()
        self._anim_op = QPropertyAnimation(self, b"windowOpacity")
        self._anim_op.setDuration(220); self._anim_op.setStartValue(0.0); self._anim_op.setEndValue(1.0)
        self._anim_op.setEasingCurve(QEasingCurve.OutCubic); self._anim_op.start()
        self._anim_pop = QPropertyAnimation(self, b"pos")
        self._anim_pop.setDuration(290); self._anim_pop.setStartValue(start_pos); self._anim_pop.setEndValue(target_pos)
        self._anim_pop.setEasingCurve(QEasingCurve.OutBack); self._anim_pop.start()

    def set_swarm_status(self, agents: List[Dict[str, str]], active: bool) -> None:
        if not agents:
            self.swarm_strip.hide(); return
        parts = [f"{a.get('role', 'Agent')} {'✓' if a.get('status') == 'done' else '⟳'}" for a in agents]
        prefix = "Project team · " if active else "Project team complete · "
        self.swarm_strip.setText(prefix + "  ·  ".join(parts))
        self.swarm_strip.show()

    def _on_anchor_clicked(self, url: QUrl) -> None:
        s = url.toString()
        if s.startswith("think://"):
            self._expanded_thinks.symmetric_difference_update({int(s.split("think://")[1])}); self._render_all()
        elif s.startswith("copy://"):
            idx = int(s.split("copy://")[1])
            if 0 <= idx < len(self._code_snippets):
                QApplication.clipboard().setText(self._code_snippets[idx])
                self.lbl_live.setText("✓ Code snippet copied to clipboard!")

    def _render_all(self) -> None:
        if not self.isVisible():
            return
        blocks = []
        self._code_snippets = []
        def _inject_copy(m):
            raw_code = html.unescape(re.sub(r"<[^>]+>", "", m.group(1)))
            cidx = len(self._code_snippets)
            self._code_snippets.append(raw_code)
            return f'<a class="copy-link" href="copy://{cidx}">📋 Copy Code</a><pre>{m.group(1)}</pre>'
        for idx, e in enumerate(self._entries[-90:]):
            r = e["role"]
            if r == "user": blocks.append(f'<div class="msg user"><div class="sender">You</div>{html.escape(e["text"]).replace(chr(10), "<br>")}</div>')
            elif r == "tool": blocks.append(f'<div class="tool">✦ {html.escape(e["text"])}</div>')
            elif r == "nexa":
                th_h = ""
                th = e.get("thinking", "").strip()
                if th:
                    th_h = (f'<a class="think-link" href="think://{idx}">▾ Hide thoughts</a><div class="think-box">{html.escape(th)}</div>'
                            if idx in self._expanded_thinks else f'<a class="think-link" href="think://{idx}">▸ Thoughts ({len(th)} chars)</a><br>')
                body = md_lib.markdown(e.get("md", ""), extensions=["tables", "fenced_code", "nl2br"])
                body = re.sub(r"<pre>(.*?)</pre>", _inject_copy, body, flags=re.DOTALL)
                blocks.append(f'<div class="msg nexa"><div class="sender">Nexa</div>{th_h}{body}</div>')
        self.browser.setHtml(f"<html><head><style>{PANEL_CSS}</style></head><body>{''.join(blocks)}</body></html>")
        sb = self.browser.verticalScrollBar(); sb.setValue(sb.maximum())

    def _detect_edge(self, pos) -> str:
        m, e = 10, ""
        if pos.y() <= m: e += "T"
        elif pos.y() >= self.height() - m: e += "B"
        if pos.x() <= m: e += "L"
        elif pos.x() >= self.width() - m: e += "R"
        return e

    def mousePressEvent(self, ev):
        if ev.button() == Qt.LeftButton:
            pos = ev.position(); edge = self._detect_edge(pos)
            if edge: self._resizing_edge = edge; self._resize_start_geo = self.geometry(); self._resize_start_pos = ev.globalPosition().toPoint()
            elif pos.y() < 42: self._dragging = True; self._drag_offset = ev.globalPosition().toPoint() - self.frameGeometry().topLeft()

    def mouseMoveEvent(self, ev):
        if self._resizing_edge:
            d = ev.globalPosition().toPoint() - self._resize_start_pos; g = QRect(self._resize_start_geo)
            if "R" in self._resizing_edge: g.setRight(max(g.left() + self.minimumWidth(), g.right() + d.x()))
            if "B" in self._resizing_edge: g.setBottom(max(g.top() + self.minimumHeight(), g.bottom() + d.y()))
            if "L" in self._resizing_edge: g.setLeft(min(g.right() - self.minimumWidth(), g.left() + d.x()))
            if "T" in self._resizing_edge: g.setTop(min(g.bottom() - self.minimumHeight(), g.top() + d.y()))
            self.setGeometry(g); return
        if self._dragging: self.move(ev.globalPosition().toPoint() - self._drag_offset); return
        edge = self._detect_edge(ev.position())
        self.setCursor(Qt.SizeFDiagCursor if edge in ("TL", "BR") else (Qt.SizeBDiagCursor if edge in ("TR", "BL") else (Qt.SizeHorCursor if edge in ("L", "R") else (Qt.SizeVerCursor if edge in ("T", "B") else Qt.ArrowCursor))))

    def mouseReleaseEvent(self, ev):
        self._dragging = False; self._resizing_edge = ""

