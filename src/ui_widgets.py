"""
NEXA v5.0 Specialized Floating Widgets:
1. LiveSpeakingCaption  : Sleek click-through word-by-word subtitle pill synced LIVE to Edge TTS!
2. FloatingTimerBox     : Cute compact glass countdown box (MM:SS + progress bar + Pause / +1m / Close)
3. ScreenSnipOverlay    : Alt+S quick screen-snip region selector -> sends native high-res crop straight to Nexa!
"""
import shutil, time
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional

from PIL import Image
from PySide6.QtCore import QEasingCurve, QPoint, QPropertyAnimation, QRect, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import QBrush, QColor, QImage, QPainter, QPen, QPixmap
from PySide6.QtWidgets import (
    QApplication,
    QFrame,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QProgressBar,
    QPushButton,
    QScrollArea,
    QSizeGrip,
    QVBoxLayout,
    QWidget,
)

from win_utils import exclude_from_capture


class LiveSpeakingCaption(QWidget):
    """Sleek live word-by-word caption pill beside Nexa while speaking or listening (ZERO stuck panel popup!)."""
    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.WindowTransparentForInput)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)

        lay = QVBoxLayout(self); lay.setContentsMargins(4, 4, 4, 4)
        self.lbl = QLabel(""); self.lbl.setWordWrap(True); self.lbl.setMaximumWidth(265)
        lay.addWidget(self.lbl)

        self._words = []
        self._word_idx = 0
        self._slime_geo = QRect()
        self._accent = "#9be8f5"
        self._word_timer = QTimer(self); self._word_timer.timeout.connect(self._step_word)
        self._hide_timer = QTimer(self); self._hide_timer.setSingleShot(True); self._hide_timer.timeout.connect(self.hide)

    def showEvent(self, event):
        super().showEvent(event); exclude_from_capture(int(self.winId()))

    def _apply_style(self, accent: str) -> None:
        self.lbl.setStyleSheet(
            f"QLabel {{ background: rgba(18, 20, 32, 232); color: #f8fafc; border: 1.2px solid {accent}; "
            f"border-radius: 14px; padding: 7px 12px; font-family: 'Segoe UI', system-ui, sans-serif; font-size: 11.8px; }}"
        )

    def _position_near(self, slime_geo: QRect) -> None:
        self.adjustSize()
        scr = QApplication.primaryScreen().availableGeometry()
        bx = slime_geo.left() - self.width() - 6
        if bx < scr.left() + 8: bx = slime_geo.right() + 6
        by = max(scr.top() + 8, min(scr.bottom() - self.height() - 8, slime_geo.top() + 14))
        self.move(bx, by)

    def show_static(self, text: str, slime_geo: QRect, accent: str = "#8ef0c0", auto_hide_ms: int = 0) -> None:
        self._word_timer.stop(); self._hide_timer.stop()
        clean = (text or "").strip()
        if not clean: self.hide(); return
        self._apply_style(accent); self.lbl.setText(clean[:160]); self._position_near(slime_geo); self.show()
        if auto_hide_ms > 0: self._hide_timer.start(auto_hide_ms)

    def stream_spoken_chunk(self, text: str, duration_sec: float, slime_geo: QRect) -> None:
        """Reveals the spoken chunk smoothly word-by-word in sync with Edge TTS playback!"""
        self._hide_timer.stop(); self._word_timer.stop()
        words = (text or "").strip().split()
        if not words: return
        self._words = words; self._word_idx = 1; self._slime_geo = slime_geo; self._accent = "#9be8f5"
        self._apply_style(self._accent)
        self.lbl.setText(self._words[0]); self._position_near(slime_geo); self.show()
        if len(words) > 1:
            ms_per_word = max(55, min(260, int((max(0.4, duration_sec) * 920) / len(words))))
            self._word_timer.start(ms_per_word)

    def _step_word(self) -> None:
        self._word_idx += 1
        if self._word_idx > len(self._words):
            self._word_timer.stop(); return
        # Keep caption crisp (show trailing ~18 words if sentence is long)
        shown = self._words[max(0, self._word_idx - 18) : self._word_idx]
        self.lbl.setText(" ".join(shown))
        self._position_near(self._slime_geo)

    def finish_speaking(self) -> None:
        self._word_timer.stop()
        if self._words: self.lbl.setText(" ".join(self._words[-18:])); self._position_near(self._slime_geo)
        self._hide_timer.start(1400)


class FloatingTimerBox(QWidget):
    """Compact cute glass countdown box specifically for Timers (15 min, 30 min, etc.)!"""
    finished = Signal(str)
    closed = Signal(object)

    def __init__(self, seconds: int, label: str = "Timer", stack_index: int = 0):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.resize(182, 78)

        self.total_sec = max(1, int(seconds))
        self.remaining = self.total_sec
        self.label_txt = (label or "Timer")[:22]
        self.paused = False
        self._dragging = False; self._drag_off = QPoint()

        scr = QApplication.primaryScreen().availableGeometry()
        self.move(scr.right() - self.width() - 18, scr.top() + 18 + stack_index * 86)

        outer = QVBoxLayout(self); outer.setContentsMargins(4, 4, 4, 4)
        card = QWidget(self); card.setObjectName("tmCard")
        card.setStyleSheet(
            "#tmCard { background: rgba(20, 23, 36, 238); border: 1.4px solid rgba(155, 232, 245, 130); border-radius: 16px; }"
            "QPushButton { background: rgba(48, 54, 80, 190); color: #eef4ff; border: none; border-radius: 7px; font-size: 10px; font-weight: 700; padding: 2px 6px; }"
            "QPushButton:hover { background: rgba(74, 88, 128, 230); }"
        )
        outer.addWidget(card)
        lay = QVBoxLayout(card); lay.setContentsMargins(10, 7, 10, 7); lay.setSpacing(4)

        top = QHBoxLayout(); top.setSpacing(4)
        self.lbl_name = QLabel(self.label_txt); self.lbl_name.setStyleSheet("color:#9be8f5; font-size:10.5px; font-weight:700;")
        self.btn_pause = QPushButton("❚❚"); self.btn_pause.setFixedSize(22, 18); self.btn_pause.clicked.connect(self._toggle_pause)
        btn_plus = QPushButton("+1m"); btn_plus.setFixedSize(28, 18); btn_plus.clicked.connect(self._add_min)
        btn_x = QPushButton("✕"); btn_x.setFixedSize(18, 18); btn_x.clicked.connect(self._close_self)
        top.addWidget(self.lbl_name); top.addStretch(); top.addWidget(self.btn_pause); top.addWidget(btn_plus); top.addWidget(btn_x)
        lay.addLayout(top)

        self.lbl_time = QLabel(self._fmt(self.remaining))
        self.lbl_time.setStyleSheet("color:#f8fafc; font-size:20px; font-weight:800; font-family:'Cascadia Code', Consolas, monospace;")
        self.lbl_time.setAlignment(Qt.AlignCenter)
        lay.addWidget(self.lbl_time)

        self.bar = QProgressBar(); self.bar.setRange(0, self.total_sec); self.bar.setValue(self.remaining); self.bar.setTextVisible(False); self.bar.setFixedHeight(4)
        self.bar.setStyleSheet("QProgressBar { background: rgba(255,255,255,0.08); border-radius: 2px; } QProgressBar::chunk { background: qlineargradient(x1:0,y1:0,x2:1,y2:0, stop:0 #8ef0c0, stop:1 #9be8f5); border-radius: 2px; }")
        lay.addWidget(self.bar)

        self.timer = QTimer(self); self.timer.timeout.connect(self._tick); self.timer.start(1000)

    def showEvent(self, event):
        super().showEvent(event); exclude_from_capture(int(self.winId()))

    def _fmt(self, s: int) -> str:
        h, r = divmod(max(0, s), 3600); m, sec = divmod(r, 60)
        return f"{h:02d}:{m:02d}:{sec:02d}" if h else f"{m:02d}:{sec:02d}"

    def _toggle_pause(self) -> None:
        self.paused = not self.paused
        self.btn_pause.setText("▶" if self.paused else "❚❚")

    def _add_min(self) -> None:
        self.remaining += 60; self.total_sec = max(self.total_sec, self.remaining)
        self.bar.setRange(0, self.total_sec); self.bar.setValue(self.remaining); self.lbl_time.setText(self._fmt(self.remaining))

    def _tick(self) -> None:
        if self.paused: return
        self.remaining -= 1
        self.lbl_time.setText(self._fmt(self.remaining)); self.bar.setValue(max(0, self.remaining))
        if self.remaining <= 0:
            self.timer.stop(); self.finished.emit(self.label_txt); self._close_self()

    def _close_self(self) -> None:
        self.timer.stop(); self.closed.emit(self); self.close()

    def mousePressEvent(self, e):
        if e.button() == Qt.LeftButton: self._dragging = True; self._drag_off = e.globalPosition().toPoint() - self.frameGeometry().topLeft()
    def mouseMoveEvent(self, e):
        if self._dragging: self.move(e.globalPosition().toPoint() - self._drag_off)
    def mouseReleaseEvent(self, e):
        self._dragging = False


class ScreenSnipOverlay(QWidget):
    """Alt+S Quick Screen Snip: freeze uncompressed screen -> drag glowing box -> ask Nexa instantly!"""
    snipped = Signal(object, str)  # (PIL.Image, prompt_text)

    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setCursor(Qt.CrossCursor)
        self._raw_pil: Optional[Image.Image] = None
        self._bg_pixmap: Optional[QPixmap] = None
        self._start = QPoint(); self._end = QPoint(); self._selecting = False; self._selection = QRect()

        # Tiny inline prompt bar shown right below your selection
        self.ask_bar = QWidget(self)
        self.ask_bar.setStyleSheet("background: rgba(18, 21, 34, 242); border: 1.4px solid #9be8f5; border-radius: 13px;")
        bl = QHBoxLayout(self.ask_bar); bl.setContentsMargins(8, 5, 8, 5); bl.setSpacing(6)
        self.ask_input = QLineEdit()
        self.ask_input.setPlaceholderText("Ask Nexa about this snip (Enter = Analyze)...")
        self.ask_input.setStyleSheet("background: transparent; color: #f8fafc; border: none; font-size: 12px;")
        self.ask_input.returnPressed.connect(self._confirm)
        b_go = QPushButton("Ask"); b_go.setStyleSheet("background: #7dd3fc; color: #0f172a; border: none; border-radius: 8px; padding: 4px 10px; font-weight: 700; font-size: 11px;")
        b_go.clicked.connect(self._confirm)
        b_no = QPushButton("Esc"); b_no.setStyleSheet("background: rgba(148,163,184,0.22); color: #cbd5e1; border: none; border-radius: 8px; padding: 4px 8px; font-size: 11px;")
        b_no.clicked.connect(self.hide)
        bl.addWidget(self.ask_input, 1); bl.addWidget(b_go); bl.addWidget(b_no)
        self.ask_bar.resize(340, 38); self.ask_bar.hide()

    def start_snip(self, pil_img: Image.Image) -> None:
        self._raw_pil = pil_img.convert("RGB")
        rgb = self._raw_pil.tobytes("raw", "RGB")
        qim = QImage(rgb, self._raw_pil.width, self._raw_pil.height, self._raw_pil.width * 3, QImage.Format_RGB888)
        self._bg_pixmap = QPixmap.fromImage(qim)
        geo = QApplication.primaryScreen().geometry()
        self.setGeometry(geo)
        self._selection = QRect(); self._selecting = False; self.ask_bar.hide(); self.ask_input.clear()
        self.show(); self.activateWindow(); self.raise_(); self.update()

    def keyPressEvent(self, e):
        if e.key() == Qt.Key_Escape: self.hide()

    def mousePressEvent(self, e):
        if e.button() == Qt.LeftButton and not self.ask_bar.geometry().contains(e.position().toPoint()):
            self.ask_bar.hide()
            self._selecting = True; self._start = e.position().toPoint(); self._end = self._start; self._selection = QRect(self._start, self._end)
            self.update()

    def mouseMoveEvent(self, e):
        if self._selecting:
            self._end = e.position().toPoint(); self._selection = QRect(self._start, self._end).normalized(); self.update()

    def mouseReleaseEvent(self, e):
        if e.button() == Qt.LeftButton and self._selecting:
            self._selecting = False; self._selection = QRect(self._start, e.position().toPoint()).normalized()
            if self._selection.width() > 14 and self._selection.height() > 14:
                bx = max(10, min(self.width() - self.ask_bar.width() - 10, self._selection.left()))
                by = self._selection.bottom() + 8
                if by + self.ask_bar.height() > self.height() - 10: by = max(10, self._selection.top() - self.ask_bar.height() - 8)
                self.ask_bar.move(bx, by); self.ask_bar.show(); self.ask_input.setFocus()
            self.update()

    def _confirm(self) -> None:
        if not self._raw_pil or self._selection.width() < 10: self.hide(); return
        sx = self._raw_pil.width / max(1, self.width())
        sy = self._raw_pil.height / max(1, self.height())
        box = (int(self._selection.left() * sx), int(self._selection.top() * sy), int(self._selection.right() * sx), int(self._selection.bottom() * sy))
        crop = self._raw_pil.crop(box)
        prompt = self.ask_input.text().strip() or "Analyze this cropped screen region carefully and help me with it."
        self.hide()
        self.snipped.emit(crop, prompt)

    def paintEvent(self, event):
        p = QPainter(self)
        if self._bg_pixmap:
            p.drawPixmap(self.rect(), self._bg_pixmap)
        p.fillRect(self.rect(), QColor(8, 10, 18, 125))
        if not self._selection.isNull() and self._selection.width() > 4:
            if self._bg_pixmap:
                # Reveal crystal-clear un-dimmed region inside selection!
                sx, sy = self._bg_pixmap.width() / max(1, self.width()), self._bg_pixmap.height() / max(1, self.height())
                src = QRectF(self._selection.left() * sx, self._selection.top() * sy, self._selection.width() * sx, self._selection.height() * sy)
                p.drawPixmap(QRectF(self._selection), self._bg_pixmap, src)
            p.setPen(QPen(QColor(142, 240, 220, 245), 2.0))
            p.setBrush(Qt.NoBrush); p.drawRect(self._selection)
        else:
            f = p.font(); f.setPointSize(11); f.setBold(True); p.setFont(f)
            r = QRectF((self.width() - 330) / 2, 22, 330, 32)
            p.setBrush(QColor(18, 20, 32, 225)); p.setPen(QPen(QColor(155, 232, 245, 160), 1.2)); p.drawRoundedRect(r, 16, 16)
            p.setPen(QColor(244, 248, 255)); p.drawText(r, Qt.AlignCenter, "Drag to snip region for Nexa  •  Esc to cancel")


class ImageLightbox(QWidget):
    """Full-size click-to-zoom lightbox overlay for inspecting any fetched photo clearly."""
    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        lay = QVBoxLayout(self); lay.setContentsMargins(24, 24, 24, 24)
        self.card = QFrame(); self.card.setStyleSheet("QFrame { background: rgba(14, 17, 29, 246); border: 1.5px solid rgba(155, 232, 245, 190); border-radius: 20px; }")
        cl = QVBoxLayout(self.card); cl.setContentsMargins(14, 12, 14, 14); cl.setSpacing(8)
        top = QHBoxLayout()
        self.lbl_title = QLabel("Image Preview"); self.lbl_title.setStyleSheet("color:#eef6ff; font-weight:700; font-size:13px; border:none;")
        b_close = QPushButton("✕"); b_close.setFixedSize(28, 28); b_close.setCursor(Qt.PointingHandCursor)
        b_close.setStyleSheet("QPushButton { background:rgba(255,120,140,45); color:#ffd4dc; border:none; border-radius:14px; font-weight:700; } QPushButton:hover { background:rgba(255,120,140,90); }")
        b_close.clicked.connect(self.hide)
        top.addWidget(self.lbl_title, 1); top.addWidget(b_close)
        cl.addLayout(top)
        self.lbl_img = QLabel(); self.lbl_img.setAlignment(Qt.AlignCenter); self.lbl_img.setStyleSheet("border:none;")
        cl.addWidget(self.lbl_img, 1)
        lay.addWidget(self.card)

    def show_image(self, path: str, title: str = "") -> None:
        pm = QPixmap(path)
        if pm.isNull(): return
        scr = QApplication.primaryScreen().availableGeometry()
        max_w, max_h = int(scr.width() * 0.72), int(scr.height() * 0.72)
        scaled = pm.scaled(max_w, max_h, Qt.KeepAspectRatio, Qt.SmoothTransformation)
        self.lbl_img.setPixmap(scaled)
        self.lbl_title.setText((title or Path(path).name)[:70])
        self.resize(scaled.width() + 76, scaled.height() + 92)
        self.move(scr.center().x() - self.width() // 2, scr.center().y() - self.height() // 2)
        self.show(); self.raise_()

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            self.hide()


class FloatingVisualStage(QWidget):
    """
    NEXA v6.0 Right-Side Floating Visual Stage (opposite left-side LiveSpeakingCaption):
    1. Single Photo Card      2. VS Comparison (2 photos + glowing VS badge + table)
    3. Multi-Image Carousel   4. Research / Stock Card (metrics + bullets, no panel popup!)
    5. Click-to-Zoom Lightbox 6. Save to Workspace & Copy Image actions
    7. Pin / Auto-Hide + Smooth Squishy Slide & Opacity Animations
    """
    def __init__(self, workspace_dir: Path):
        super().__init__()
        self.workspace_dir = Path(workspace_dir)
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)

        self._pinned = False
        self._images: List[Dict[str, Any]] = []
        self._cur_idx = 0
        self._slime_geo = QRect()
        self._lightbox = ImageLightbox()
        self._hide_timer = QTimer(self); self._hide_timer.setSingleShot(True); self._hide_timer.timeout.connect(self.dismiss_animated)
        self._anim_pos: Optional[QPropertyAnimation] = None
        self._anim_op: Optional[QPropertyAnimation] = None
        self._dragging = False; self._drag_offset = QPoint()
        self._resizing_edge = ""; self._resize_start_geo = QRect(); self._resize_start_pos = QPoint()
        self.setMouseTracking(True); self.setMinimumSize(290, 220)

        root = QVBoxLayout(self); root.setContentsMargins(6, 6, 6, 6)
        self.card = QFrame()
        self.card.setStyleSheet(
            "QFrame#visCard { background: rgba(16, 19, 33, 240); border: 1.4px solid rgba(155, 232, 245, 165); border-radius: 20px; }"
        )
        self.card.setObjectName("visCard")
        cl = QVBoxLayout(self.card); cl.setContentsMargins(12, 10, 12, 11); cl.setSpacing(8)

        # Header bar
        hdr = QHBoxLayout(); hdr.setSpacing(6)
        self.lbl_badge = QLabel("VISUAL"); self.lbl_badge.setStyleSheet("background:rgba(125,211,252,38); color:#8be9fd; border:1px solid rgba(125,211,252,110); border-radius:8px; padding:2px 7px; font-size:9.5px; font-weight:800;")
        self.lbl_title = QLabel("Nexa Visual"); self.lbl_title.setWordWrap(True); self.lbl_title.setStyleSheet("color:#f8fafc; font-size:12.5px; font-weight:700; border:none;")
        self.b_pin = QPushButton("📌"); self.b_pin.setFixedSize(24, 24); self.b_pin.setCheckable(True); self.b_pin.setToolTip("Pin / Keep Visible"); self.b_pin.setCursor(Qt.PointingHandCursor)
        self.b_pin.setStyleSheet("QPushButton { background:rgba(255,255,255,14); color:#cbd5e1; border:none; border-radius:12px; font-size:11px; } QPushButton:checked { background:rgba(142,240,192,70); color:#8ef0c0; }")
        self.b_pin.toggled.connect(self._toggle_pin)
        b_close = QPushButton("✕"); b_close.setFixedSize(24, 24); b_close.setCursor(Qt.PointingHandCursor)
        b_close.setStyleSheet("QPushButton { background:rgba(255,120,140,35); color:#ffd4dc; border:none; border-radius:12px; font-size:11px; font-weight:700; } QPushButton:hover { background:rgba(255,120,140,85); }")
        b_close.clicked.connect(self.dismiss_animated)
        hdr.addWidget(self.lbl_badge); hdr.addWidget(self.lbl_title, 1); hdr.addWidget(self.b_pin); hdr.addWidget(b_close)
        cl.addLayout(hdr)

        self.lbl_sub = QLabel(""); self.lbl_sub.setWordWrap(True); self.lbl_sub.setStyleSheet("color:#a5b4fc; font-size:11px; border:none;"); self.lbl_sub.hide()
        cl.addWidget(self.lbl_sub)

        # Dynamic body container
        self.body_widget = QWidget(); self.body_widget.setStyleSheet("border:none;")
        self.body_lay = QVBoxLayout(self.body_widget); self.body_lay.setContentsMargins(0, 0, 0, 0); self.body_lay.setSpacing(7)
        cl.addWidget(self.body_widget)

        # Action toolbar (Carousel + Zoom + Save + Copy)
        self.action_row = QHBoxLayout(); self.action_row.setSpacing(5)
        btn_css = "QPushButton { background:rgba(255,255,255,16); color:#e2e8f0; border:1px solid rgba(255,255,255,28); border-radius:10px; padding:4px 8px; font-size:10.5px; font-weight:600; } QPushButton:hover { background:rgba(125,211,252,48); color:#ffffff; }"
        self.b_prev = QPushButton("◀"); self.b_prev.setFixedWidth(28); self.b_prev.setStyleSheet(btn_css); self.b_prev.clicked.connect(lambda: self._step_image(-1))
        self.lbl_page = QLabel("1 / 1"); self.lbl_page.setStyleSheet("color:#94a3b8; font-size:10.5px; border:none;")
        self.b_next = QPushButton("▶"); self.b_next.setFixedWidth(28); self.b_next.setStyleSheet(btn_css); self.b_next.clicked.connect(lambda: self._step_image(1))
        self.b_zoom = QPushButton("🔍 Zoom"); self.b_zoom.setStyleSheet(btn_css); self.b_zoom.clicked.connect(self._zoom_current)
        self.b_save = QPushButton("💾 Save"); self.b_save.setStyleSheet(btn_css); self.b_save.clicked.connect(self._save_current)
        self.b_copy = QPushButton("📋 Copy"); self.b_copy.setStyleSheet(btn_css); self.b_copy.clicked.connect(self._copy_current)
        for b in (self.b_prev, self.lbl_page, self.b_next, self.b_zoom, self.b_save, self.b_copy):
            if isinstance(b, QPushButton): b.setCursor(Qt.PointingHandCursor)
            self.action_row.addWidget(b)
        self.action_row.addStretch(1)
        grip = QSizeGrip(self); grip.setFixedSize(13, 13)
        self.action_row.addWidget(grip, 0, Qt.AlignBottom | Qt.AlignRight)
        cl.addLayout(self.action_row)

        root.addWidget(self.card)

    def _detect_edge(self, pos) -> str:
        m, e = 10, ""
        if pos.y() <= m: e += "T"
        elif pos.y() >= self.height() - m: e += "B"
        if pos.x() <= m: e += "L"
        elif pos.x() >= self.width() - m: e += "R"
        return e

    def mousePressEvent(self, ev):
        if ev.button() == Qt.LeftButton:
            self._hide_timer.stop()
            pos = ev.position(); edge = self._detect_edge(pos)
            if edge:
                self._resizing_edge = edge; self._resize_start_geo = self.geometry(); self._resize_start_pos = ev.globalPosition().toPoint()
            else:
                self._dragging = True; self._drag_offset = ev.globalPosition().toPoint() - self.frameGeometry().topLeft()

    def mouseMoveEvent(self, ev):
        if self._resizing_edge:
            d = ev.globalPosition().toPoint() - self._resize_start_pos; g = QRect(self._resize_start_geo)
            if "R" in self._resizing_edge: g.setRight(max(g.left() + self.minimumWidth(), g.right() + d.x()))
            if "B" in self._resizing_edge: g.setBottom(max(g.top() + self.minimumHeight(), g.bottom() + d.y()))
            if "L" in self._resizing_edge: g.setLeft(min(g.right() - self.minimumWidth(), g.left() + d.x()))
            if "T" in self._resizing_edge: g.setTop(min(g.bottom() - self.minimumHeight(), g.top() + d.y()))
            self.setGeometry(g); return
        if self._dragging:
            self.move(ev.globalPosition().toPoint() - self._drag_offset); return
        edge = self._detect_edge(ev.position())
        self.setCursor(Qt.SizeFDiagCursor if edge in ("TL", "BR") else (Qt.SizeBDiagCursor if edge in ("TR", "BL") else (Qt.SizeHorCursor if edge in ("L", "R") else (Qt.SizeVerCursor if edge in ("T", "B") else Qt.ArrowCursor))))

    def mouseReleaseEvent(self, ev):
        self._dragging = False; self._resizing_edge = ""

    def showEvent(self, event):
        super().showEvent(event)
        exclude_from_capture(int(self.winId()))

    def _toggle_pin(self, checked: bool) -> None:
        self._pinned = checked
        if checked: self._hide_timer.stop()
        else: self._hide_timer.start(14000)

    def _clear_body(self) -> None:
        while self.body_lay.count():
            it = self.body_lay.takeAt(0)
            w = it.widget()
            if w: w.deleteLater()
            elif it.layout():
                self._clear_sublayout(it.layout())

    def _clear_sublayout(self, lay) -> None:
        while lay.count():
            it = lay.takeAt(0)
            if it.widget(): it.widget().deleteLater()
            elif it.layout(): self._clear_sublayout(it.layout())

    def _position_right_of_slime(self, slime_geo: QRect) -> QPoint:
        self.adjustSize()
        scr = (QApplication.screenAt(slime_geo.center()) or QApplication.primaryScreen()).availableGeometry()
        w, h = self.width(), self.height()
        if not slime_geo.isNull():
            rx = slime_geo.right() + 10
            if rx + w > scr.right() - 8:
                rx = max(scr.left() + 8, slime_geo.left() - w - 10)
            ry = max(scr.top() + 8, min(scr.bottom() - h - 8, slime_geo.top() - max(0, (h - slime_geo.height()) // 3)))
        else:
            rx, ry = scr.right() - w - 24, scr.center().y() - h // 2
        return QPoint(rx, ry)

    def _animate_in(self, target_pos: QPoint) -> None:
        start_pos = self._slime_geo.center() - self.rect().center()
        self.move(start_pos); self.setWindowOpacity(0.0); self.show(); self.raise_()
        self._anim_op = QPropertyAnimation(self, b"windowOpacity")
        self._anim_op.setDuration(260); self._anim_op.setStartValue(0.0); self._anim_op.setEndValue(1.0)
        self._anim_op.setEasingCurve(QEasingCurve.OutCubic); self._anim_op.start()

        self._anim_pos = QPropertyAnimation(self, b"pos")
        self._anim_pos.setDuration(320); self._anim_pos.setStartValue(start_pos); self._anim_pos.setEndValue(target_pos)
        self._anim_pos.setEasingCurve(QEasingCurve.OutBack); self._anim_pos.start()

    def dismiss_animated(self) -> None:
        self._hide_timer.stop()
        if not self.isVisible(): return
        cur = self.pos()
        end_pos = self._slime_geo.center() - self.rect().center()
        self._anim_op = QPropertyAnimation(self, b"windowOpacity")
        self._anim_op.setDuration(200); self._anim_op.setStartValue(self.windowOpacity()); self._anim_op.setEndValue(0.0)
        self._anim_op.setEasingCurve(QEasingCurve.InCubic)
        self._anim_op.finished.connect(self.hide); self._anim_op.start()

        self._anim_pos = QPropertyAnimation(self, b"pos")
        self._anim_pos.setDuration(200); self._anim_pos.setStartValue(cur); self._anim_pos.setEndValue(end_pos); self._anim_pos.start()

    def _make_clickable_img(self, path: str, title: str, max_w: int, max_h: int) -> QLabel:
        lbl = QLabel(); lbl.setAlignment(Qt.AlignCenter); lbl.setCursor(Qt.PointingHandCursor)
        pm = QPixmap(path)
        if not pm.isNull():
            lbl.setPixmap(pm.scaled(max_w, max_h, Qt.KeepAspectRatio, Qt.SmoothTransformation))
        lbl.setStyleSheet("background: rgba(10, 12, 22, 180); border: 1px solid rgba(255,255,255,24); border-radius: 12px; padding: 4px;")
        lbl.mousePressEvent = lambda ev: self._lightbox.show_image(path, title) if ev.button() == Qt.LeftButton else None
        return lbl

    def _set_actions_visible(self, has_images: bool, multi: bool) -> None:
        for w in (self.b_zoom, self.b_save, self.b_copy): w.setVisible(has_images)
        for w in (self.b_prev, self.lbl_page, self.b_next): w.setVisible(has_images and multi)

    def show_stage(self, payload: Dict[str, Any], slime_geo: QRect) -> None:
        self._slime_geo = slime_geo
        self._hide_timer.stop()
        self._clear_body()

        mode = (payload.get("mode") or "gallery").lower()
        title = payload.get("title") or "Nexa Visual"
        subtitle = payload.get("subtitle") or ""
        self.lbl_title.setText(title[:80])
        if subtitle: self.lbl_sub.setText(subtitle[:160]); self.lbl_sub.show()
        else: self.lbl_sub.hide()

        self._images = [im for im in (payload.get("images") or []) if im.get("local_path") and Path(im["local_path"]).exists()]
        self._cur_idx = 0

        if mode == "vs" and payload.get("vs_left") and payload.get("vs_right"):
            self._build_vs_ui(payload["vs_left"], payload["vs_right"], payload.get("rows") or [])
        elif mode == "research":
            self._build_research_ui(payload.get("metrics") or [], payload.get("bullets") or [], payload.get("rows") or [])
        else:
            self._build_gallery_ui()

        target = self._position_right_of_slime(slime_geo)
        self._animate_in(target)
        if not self._pinned:
            self._hide_timer.start(18000 if mode in ("vs", "research") else 8500)

    def _build_gallery_ui(self) -> None:
        n = len(self._images)
        self.lbl_badge.setText("PHOTO" if n <= 1 else f"GALLERY ({n})")
        self._set_actions_visible(n > 0, n > 1)
        if n == 0:
            empty = QLabel("No images available."); empty.setStyleSheet("color:#94a3b8; padding:18px;")
            self.body_lay.addWidget(empty); return

        self._main_img_lbl = self._make_clickable_img(self._images[0]["local_path"], self._images[0].get("title", ""), 340, 230)
        self.body_lay.addWidget(self._main_img_lbl)
        self._caption_lbl = QLabel(f"{self._images[0].get('title', '')[:65]}  •  {self._images[0].get('source', '')}")
        self._caption_lbl.setWordWrap(True); self._caption_lbl.setStyleSheet("color:#cbd5e1; font-size:10.5px;")
        self.body_lay.addWidget(self._caption_lbl)

        if n > 1:
            strip = QHBoxLayout(); strip.setSpacing(5)
            for idx, im in enumerate(self._images[:6]):
                tb = QPushButton(); tb.setFixedSize(52, 38); tb.setCursor(Qt.PointingHandCursor)
                pm = QPixmap(im["local_path"]).scaled(48, 34, Qt.KeepAspectRatio, Qt.SmoothTransformation)
                tb.setIcon(pm); tb.setIconSize(pm.size())
                tb.setStyleSheet("QPushButton { background:rgba(255,255,255,14); border:1px solid rgba(155,232,245,80); border-radius:8px; } QPushButton:hover { border-color:#7dd3fc; }")
                tb.clicked.connect(lambda _=False, i=idx: self._select_image(i))
                strip.addWidget(tb)
            strip.addStretch(1)
            self.body_lay.addLayout(strip)
        self.lbl_page.setText(f"1 / {n}")

    def _select_image(self, idx: int) -> None:
        if not self._images: return
        self._cur_idx = idx % len(self._images)
        im = self._images[self._cur_idx]
        pm = QPixmap(im["local_path"])
        if not pm.isNull():
            self._main_img_lbl.setPixmap(pm.scaled(340, 230, Qt.KeepAspectRatio, Qt.SmoothTransformation))
            self._main_img_lbl.mousePressEvent = lambda ev: self._lightbox.show_image(im["local_path"], im.get("title", "")) if ev.button() == Qt.LeftButton else None
        self._caption_lbl.setText(f"{im.get('title', '')[:65]}  •  {im.get('source', '')}")
        self.lbl_page.setText(f"{self._cur_idx + 1} / {len(self._images)}")

    def _step_image(self, delta: int) -> None:
        self._select_image(self._cur_idx + delta)

    def _build_vs_ui(self, left: Dict[str, Any], right: Dict[str, Any], rows: List[Dict[str, str]]) -> None:
        self.lbl_badge.setText("VS COMPARE")
        self._images = [x for x in (left.get("image"), right.get("image")) if x and x.get("local_path")]
        self._set_actions_visible(len(self._images) > 0, len(self._images) > 1)

        vs_row = QHBoxLayout(); vs_row.setSpacing(8)
        for side, col in ((left, "#7dd3fc"), (right, "#f9a8d4")):
            box = QVBoxLayout(); box.setSpacing(4)
            im = side.get("image") or {}
            if im.get("local_path") and Path(im["local_path"]).exists():
                box.addWidget(self._make_clickable_img(im["local_path"], side.get("name", ""), 152, 118))
            nm = QLabel(side.get("name", "Option")); nm.setAlignment(Qt.AlignCenter); nm.setWordWrap(True)
            nm.setStyleSheet(f"color:{col}; font-weight:700; font-size:11.5px;")
            box.addWidget(nm)
            vs_row.addLayout(box, 1)
            if side is left:
                vs_badge = QLabel("VS"); vs_badge.setAlignment(Qt.AlignCenter); vs_badge.setFixedSize(36, 36)
                vs_badge.setStyleSheet("background: qlineargradient(x1:0,y1:0,x2:1,y2:1, stop:0 #f472b6, stop:1 #60a5fa); color:#0b1020; font-weight:900; font-size:12.5px; border-radius:18px; border:2px solid #ffffff;")
                vs_row.addWidget(vs_badge, 0, Qt.AlignCenter)
        self.body_lay.addLayout(vs_row)

        for r in rows[:6]:
            row_f = QFrame(); row_f.setStyleSheet("background:rgba(255,255,255,10); border:1px solid rgba(255,255,255,18); border-radius:9px;")
            rl = QHBoxLayout(row_f); rl.setContentsMargins(8, 4, 8, 4); rl.setSpacing(6)
            k = QLabel(str(r.get("metric", ""))); k.setStyleSheet("color:#94a3b8; font-size:10.5px; font-weight:600; border:none;")
            lv = QLabel(str(r.get("left", ""))); lv.setStyleSheet("color:#bae6fd; font-size:10.5px; border:none;"); lv.setAlignment(Qt.AlignRight)
            rv = QLabel(str(r.get("right", ""))); rv.setStyleSheet("color:#fbcfe8; font-size:10.5px; border:none;"); rv.setAlignment(Qt.AlignRight)
            rl.addWidget(k, 1); rl.addWidget(lv, 1); rl.addWidget(rv, 1)
            self.body_lay.addWidget(row_f)

    def _build_research_ui(self, metrics: List[Dict[str, str]], bullets: List[str], rows: List[Dict[str, str]]) -> None:
        self.lbl_badge.setText("RESEARCH BRIEF")
        self._set_actions_visible(len(self._images) > 0, len(self._images) > 1)

        if self._images:
            self._main_img_lbl = self._make_clickable_img(self._images[0]["local_path"], self._images[0].get("title", ""), 320, 140)
            self.body_lay.addWidget(self._main_img_lbl)

        if metrics:
            m_row = QHBoxLayout(); m_row.setSpacing(6)
            for m in metrics[:3]:
                pill = QFrame()
                tone = (m.get("tone") or "").lower()
                col = "#8ef0c0" if tone == "up" else ("#fda4af" if tone == "down" else "#9be8f5")
                pill.setStyleSheet(f"background:rgba(255,255,255,12); border:1px solid {col}; border-radius:10px;")
                pl = QVBoxLayout(pill); pl.setContentsMargins(8, 5, 8, 5); pl.setSpacing(1)
                kl = QLabel(str(m.get("label", ""))); kl.setStyleSheet("color:#94a3b8; font-size:9.5px; border:none;")
                vl = QLabel(str(m.get("value", ""))); vl.setStyleSheet(f"color:{col}; font-size:12px; font-weight:800; border:none;")
                pl.addWidget(kl); pl.addWidget(vl)
                m_row.addWidget(pill, 1)
            self.body_lay.addLayout(m_row)

        for b in bullets[:5]:
            bl = QLabel(f"•  {b}"); bl.setWordWrap(True); bl.setStyleSheet("color:#e2e8f0; font-size:11.2px; padding:1px 2px;")
            self.body_lay.addWidget(bl)

        for r in rows[:4]:
            row_f = QFrame(); row_f.setStyleSheet("background:rgba(255,255,255,9); border-radius:8px;")
            rl = QHBoxLayout(row_f); rl.setContentsMargins(8, 4, 8, 4)
            k = QLabel(str(r.get("metric", ""))); k.setStyleSheet("color:#94a3b8; font-size:10.5px;")
            v = QLabel(str(r.get("value", r.get("left", "")))); v.setStyleSheet("color:#f8fafc; font-size:10.5px; font-weight:600;"); v.setAlignment(Qt.AlignRight)
            rl.addWidget(k, 1); rl.addWidget(v, 1)
            self.body_lay.addWidget(row_f)

    def _zoom_current(self) -> None:
        if not self._images: return
        im = self._images[self._cur_idx % len(self._images)]
        self._lightbox.show_image(im["local_path"], im.get("title", ""))

    def _save_current(self) -> None:
        if not self._images: return
        im = self._images[self._cur_idx % len(self._images)]
        dst_dir = self.workspace_dir / "images"; dst_dir.mkdir(parents=True, exist_ok=True)
        dst = dst_dir / f"nexa_{int(time.time())}_{Path(im['local_path']).name}"
        try:
            shutil.copy2(im["local_path"], dst)
            self.b_save.setText("✓ Saved")
            QTimer.singleShot(1600, lambda: self.b_save.setText("💾 Save"))
        except Exception:
            pass

    def _copy_current(self) -> None:
        if not self._images: return
        im = self._images[self._cur_idx % len(self._images)]
        pm = QPixmap(im["local_path"])
        if not pm.isNull():
            QApplication.clipboard().setPixmap(pm)
            self.b_copy.setText("✓ Copied")
            QTimer.singleShot(1600, lambda: self.b_copy.setText("📋 Copy"))


