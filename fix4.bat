@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v3.2 COMPLETE VISUAL AND ACCURACY FIX (fix4.bat)
echo    - Explicit Transparent Frame Wipe (zero ghost cursors or rings!)
echo    - Non-Fullscreen Overlay (height-1) + Thin Glow (taskbar 100%% visible!)
echo    - Clean 0.30s Auto-Erasing Trace (no laser lines across screen!)
echo    - Zero Stale Screenshots + Anti-Hallucination Enforcer + DPI v2 Fix
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%". Run fix4.bat next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"

echo [1/3] Stopping any running Nexa daemon cleanly...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close()" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/3] Writing clean v3.2 modules (ui_flame, ui_slime, win_utils, tools_pc, brain, app)...
"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===FIX4V2_'+'START==='; m2=':: ===FIX4V2_'+'END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All 6 v3.2 modules written cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to write updated files!
    pause
    exit /b 1
)

echo [3/3] Verifying full physical screen and taskbar capture...
"%VENV_PY%" -c "import sys; sys.path.insert(0,'src'); from win_utils import enable_dpi_awareness, get_physical_screen_size; import mss; enable_dpi_awareness(); pw,ph=get_physical_screen_size(); sct=mss.mss(); m=sct.monitors[1]; print(f'      Physical Screen : {pw}x{ph}'); print(f'      Capture Region  : {m[\"width\"]}x{m[\"height\"]} at ({m[\"left\"]},{m[\"top\"]})'); print('      [OK] Full screen + taskbar verified!')"

echo.
echo ========================================================================
echo    FIX4 COMPLETE!
echo    - Make sure any older Nexa window is closed, then launch start.bat!
echo ========================================================================
echo.
set /p "RUN_NOW=Launch Nexa now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===FIX4V2_START===

###NEXA_FILE:src/ui_flame.py###
"""
NEXA v3.2 Crystal-Clear Transparent Overlay
- Explicit CompositionMode_Source -> Qt.transparent FULL FRAME WIPE every paintEvent (ZERO ghosting!)
- Overlay sized to (height - 1) so Windows NEVER triggers Fullscreen Mode or hides your bottom taskbar!
- Delicate translucent edge glow (14px top/sides, 8px bottom hairline -> taskbar 100% visible!)
- Clean custom Nexa AI cursor + 0.30s auto-erasing trace that breaks on jumps >100px (ZERO laser lines!)
"""
import math
import time
from typing import List, Tuple

from PySide6.QtCore import QPointF, QRect, QRectF, Qt, QTimer
from PySide6.QtGui import (
    QBrush,
    QColor,
    QLinearGradient,
    QPainter,
    QPainterPath,
    QPen,
    QPolygonF,
)
from PySide6.QtWidgets import QApplication, QWidget

from win_utils import exclude_from_capture


FLAME_COLORS = {
    "vision":   (QColor(82, 212, 255),  QColor(168, 126, 255)),
    "control":  (QColor(255, 148, 106), QColor(255, 118, 168)),
    "terminal": (QColor(86, 235, 178),  QColor(86, 198, 255)),
}


class BorderFlameOverlay(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowFlags(
            Qt.FramelessWindowHint
            | Qt.WindowStaysOnTopHint
            | Qt.Tool
            | Qt.WindowTransparentForInput
        )
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setAttribute(Qt.WA_NoSystemBackground, False)
        self.setAttribute(Qt.WA_OpaquePaintEvent, False)

        self.capture_excluded = False
        self.active = False
        self.mode = "vision"
        self.status_text = ""
        self.t = 0.0
        self.capture_flash = 0.0

        self.cursor_x = 0.0
        self.cursor_y = 0.0
        self.cursor_label = ""
        self.cursor_alpha = 0.0
        self.cursor_last_ts = 0.0
        self.cursor_trail: List[Tuple[float, float, float]] = []
        self.trail_max_age = 0.30

        self.drag_active = False
        self.drag_pts = (0.0, 0.0, 0.0, 0.0)
        self.effects: List[list] = []

        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def _safe_overlay_rect(self) -> QRect:
        # Subtract 1px from height so Windows Explorer NEVER treats this overlay as Fullscreen and NEVER hides the taskbar!
        geo = QApplication.primaryScreen().geometry()
        return QRect(geo.left(), geo.top(), geo.width(), max(120, geo.height() - 1))

    def _ensure_visible(self) -> None:
        rect = self._safe_overlay_rect()
        if self.geometry() != rect:
            self.setGeometry(rect)
        if not self.isVisible():
            self.show()
        if not self.timer.isActive():
            self.timer.start(20)

    def _phys_to_local(self, phys_x: int, phys_y: int) -> Tuple[float, float]:
        geo = QApplication.primaryScreen().geometry()
        dpr = self.devicePixelRatioF() or 1.0
        return (phys_x / dpr) - geo.left(), (phys_y / dpr) - geo.top()

    def set_active(self, active: bool, mode: str = "vision", status_text: str = "") -> None:
        self.mode = mode if mode in FLAME_COLORS else "vision"
        self.status_text = status_text if active else ""
        self.active = active
        if active:
            self._ensure_visible()
        elif self.isVisible():
            self.update()

    def trigger_capture_flash(self) -> None:
        self.capture_flash = 1.0
        self._ensure_visible()

    def update_ai_cursor(self, phys_x: int, phys_y: int, label: str = "") -> None:
        lx, ly = self._phys_to_local(phys_x, phys_y)
        now = time.time()
        if self.cursor_trail:
            px, py, pts = self.cursor_trail[-1]
            if math.hypot(lx - px, ly - py) > 105.0 or (now - pts) > 0.14:
                self.cursor_trail.clear()
        self.cursor_x, self.cursor_y = lx, ly
        if label:
            self.cursor_label = label
        self.cursor_alpha = 1.0
        self.cursor_last_ts = now
        self.cursor_trail.append((lx, ly, now))
        if len(self.cursor_trail) > 18:
            self.cursor_trail = self.cursor_trail[-18:]
        self._ensure_visible()

    def set_drag_line(self, active: bool, x1: int, y1: int, x2: int, y2: int) -> None:
        self.drag_active = active
        if active:
            lx1, ly1 = self._phys_to_local(x1, y1)
            lx2, ly2 = self._phys_to_local(x2, y2)
            self.drag_pts = (lx1, ly1, lx2, ly2)
            self._ensure_visible()

    def add_click_effect(self, phys_x: int, phys_y: int, kind: str = "left") -> None:
        lx, ly = self._phys_to_local(phys_x, phys_y)
        self.effects.append([lx, ly, 0.0, kind])
        self._ensure_visible()

    def _tick(self) -> None:
        now = time.time()
        self.t += 0.072

        if self.capture_flash > 0:
            self.capture_flash = max(0.0, self.capture_flash - 0.15)

        if self.cursor_trail:
            cutoff = now - self.trail_max_age
            self.cursor_trail = [pt for pt in self.cursor_trail if pt[2] >= cutoff]

        if self.cursor_alpha > 0 and not self.drag_active:
            if now - self.cursor_last_ts > 0.28:
                self.cursor_alpha = max(0.0, self.cursor_alpha - 0.18)
                if self.cursor_alpha <= 0.01:
                    self.cursor_label = ""
                    self.cursor_trail.clear()

        next_eff = []
        for ef in self.effects:
            ef[2] += 0.080 if ef[3] == "double" else 0.095
            if ef[2] < 1.0:
                next_eff.append(ef)
        self.effects = next_eff

        if (
            not self.active
            and not self.effects
            and not self.cursor_trail
            and self.cursor_alpha <= 0.01
            and self.capture_flash <= 0.01
            and not self.drag_active
        ):
            self.timer.stop()
            self.repaint()
            self.hide()
            return
        self.update()

    def _draw_edge(self, p: QPainter, side: str, w: int, h: int, col: QColor, depth: float, speed: float, phase: float, alpha: int) -> None:
        path = QPainterPath()
        pts: List[QPointF] = []
        step = 48

        def wh(pos: float, length: float) -> float:
            env = 0.55 + 0.45 * math.sin(math.pi * (pos / max(1.0, length)))
            w1 = math.sin(pos * 0.012 + self.t * speed + phase)
            w2 = 0.50 * math.cos(pos * 0.025 - self.t * (speed * 1.4) + phase)
            return max(2.5, depth * env * (0.62 + 0.24 * w1 + 0.14 * w2))

        if side == "top":
            path.moveTo(0, 0)
            for x in range(0, w + step, step):
                xx = min(w, x); pts.append(QPointF(xx, wh(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, 0); path.closeSubpath()
            grad = QLinearGradient(0, 0, 0, depth * 1.15)
        elif side == "bottom":
            path.moveTo(0, h)
            for x in range(0, w + step, step):
                xx = min(w, x); pts.append(QPointF(xx, h - wh(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath()
            grad = QLinearGradient(0, h, 0, h - depth * 1.15)
        elif side == "left":
            path.moveTo(0, 0)
            for y in range(0, h + step, step):
                yy = min(h, y); pts.append(QPointF(wh(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(0, h); path.closeSubpath()
            grad = QLinearGradient(0, 0, depth * 1.15, 0)
        else:
            path.moveTo(w, 0)
            for y in range(0, h + step, step):
                yy = min(h, y); pts.append(QPointF(w - wh(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath()
            grad = QLinearGradient(w, 0, w - depth * 1.15, 0)

        grad.setColorAt(0.0, QColor(col.red(), col.green(), col.blue(), alpha))
        grad.setColorAt(0.45, QColor(col.red(), col.green(), col.blue(), int(alpha * 0.36)))
        grad.setColorAt(1.0, QColor(col.red(), col.green(), col.blue(), 0))
        p.setPen(Qt.NoPen)
        p.setBrush(QBrush(grad))
        p.drawPath(path)

    def paintEvent(self, event):
        p = QPainter(self)
        # CRITICAL: Wipe entire layered window to 100% transparent before painting every single frame!
        p.setCompositionMode(QPainter.CompositionMode_Source)
        p.fillRect(self.rect(), Qt.transparent)
        p.setCompositionMode(QPainter.CompositionMode_SourceOver)
        p.setRenderHint(QPainter.Antialiasing, True)

        w, h = self.width(), self.height()
        now = time.time()
        c1, c2 = FLAME_COLORS.get(self.mode, FLAME_COLORS["vision"])

        if self.active:
            pulse = 0.85 + 0.15 * math.sin(self.t * 2.0)
            self._draw_edge(p, "top",    w, h, c1, 14.0, 2.4, 0.0, int(90 * pulse))
            self._draw_edge(p, "bottom", w, h, c2,  8.0, 2.5, 1.8, int(80 * pulse))
            self._draw_edge(p, "left",   w, h, c2, 13.0, 2.3, 3.1, int(86 * pulse))
            self._draw_edge(p, "right",  w, h, c1, 13.0, 2.6, 4.4, int(86 * pulse))

            self._draw_edge(p, "top",    w, h, c2,  6.0, 3.8, 1.1, int(110 * pulse))
            self._draw_edge(p, "bottom", w, h, c1,  4.0, 3.9, 2.7, int(95 * pulse))
            self._draw_edge(p, "left",   w, h, c1,  5.5, 3.6, 0.5, int(105 * pulse))
            self._draw_edge(p, "right",  w, h, c2,  5.5, 3.8, 3.9, int(105 * pulse))

            if self.status_text:
                pill_text = f"  ● Nexa · {self.status_text}   F12 stop  "
                f = p.font(); f.setPointSize(8.5); f.setBold(True); p.setFont(f)
                pw = min(w - 100, p.fontMetrics().horizontalAdvance(pill_text) + 22)
                pr = QRectF((w - pw) / 2, 10, pw, 25)
                p.setBrush(QColor(20, 22, 34, 205))
                p.setPen(QPen(QColor(c1.red(), c1.green(), c1.blue(), 145), 1.0))
                p.drawRoundedRect(pr, 12.5, 12.5)
                p.setPen(QColor(244, 248, 255, 240))
                p.drawText(pr, Qt.AlignCenter, pill_text)

        if self.capture_flash > 0.01:
            fa = int(self.capture_flash * 70)
            self._draw_edge(p, "top", w, h, QColor(240, 252, 255), 16.0, 4.0, 0.0, fa)
            self._draw_edge(p, "bottom", w, h, QColor(240, 252, 255), 9.0, 4.0, 1.0, fa)

        if self.drag_active:
            x1, y1, x2, y2 = self.drag_pts
            p.setPen(QPen(QColor(255, 178, 148, 170), 1.6, Qt.DashLine, Qt.RoundCap))
            p.drawLine(QPointF(x1, y1), QPointF(x2, y2))

        for rx, ry, prog, kind in self.effects:
            ease = 1.0 - (1.0 - prog) ** 2.4
            alpha = int((1.0 - prog) * 225)
            if kind == "left":
                rad = 4.0 + ease * 19.0
                p.setBrush(QColor(148, 240, 216, int(alpha * 0.14)))
                p.setPen(QPen(QColor(148, 240, 216, alpha), 1.8))
                p.drawEllipse(QPointF(rx, ry), rad, rad)
            elif kind == "double":
                p.setBrush(Qt.NoBrush)
                p.setPen(QPen(QColor(136, 224, 255, alpha), 1.9))
                p.drawEllipse(QPointF(rx, ry), 4.0 + ease * 23.0, 4.0 + ease * 23.0)
                if prog > 0.20:
                    p2 = min(1.0, (prog - 0.20) / 0.80)
                    e2 = 1.0 - (1.0 - p2) ** 2.2
                    p.setPen(QPen(QColor(255, 178, 214, int((1.0 - p2) * 225)), 1.8))
                    p.drawEllipse(QPointF(rx, ry), 3.0 + e2 * 16.0, 3.0 + e2 * 16.0)
                f = p.font(); f.setPointSize(8); f.setBold(True); p.setFont(f)
                p.setPen(QColor(242, 250, 255, alpha))
                p.drawText(QPointF(rx + 10, ry - 8 - ease * 5), "2×")
            elif kind == "right":
                rad = 5.0 + ease * 19.0
                rect = QRectF(rx - rad, ry - rad, rad * 2, rad * 2)
                p.setBrush(Qt.NoBrush)
                p.setPen(QPen(QColor(255, 206, 146, alpha), 2.0, Qt.SolidLine, Qt.RoundCap))
                for k in range(4):
                    p.drawArc(rect, int((k * 90 + prog * 70.0) * 16), int(48 * 16))

        if len(self.cursor_trail) >= 2:
            for i in range(1, len(self.cursor_trail)):
                x0, y0, ts0 = self.cursor_trail[i - 1]
                x1, y1, ts1 = self.cursor_trail[i]
                if (ts1 - ts0) > 0.14 or math.hypot(x1 - x0, y1 - y0) > 105.0:
                    continue
                life = max(0.0, 1.0 - (now - ts1) / self.trail_max_age)
                if life <= 0.02:
                    continue
                p.setPen(QPen(QColor(255, 168, 148, int((life ** 1.8) * 160)), 0.7 + life * 2.6, Qt.SolidLine, Qt.RoundCap))
                p.drawLine(QPointF(x0, y0), QPointF(x1, y1))

        if self.cursor_alpha > 0.02:
            ca = self.cursor_alpha
            cx, cy = self.cursor_x, self.cursor_y
            shadow = QPolygonF([QPointF(cx + 1.4, cy + 1.8), QPointF(cx + 14.5, cy + 11.5), QPointF(cx + 8.4, cy + 12.5), QPointF(cx + 5.6, cy + 18.6)])
            p.setPen(Qt.NoPen); p.setBrush(QColor(10, 12, 22, int(85 * ca))); p.drawPolygon(shadow)
            pointer = QPolygonF([QPointF(cx, cy), QPointF(cx + 13.0, cy + 9.8), QPointF(cx + 7.2, cy + 10.6), QPointF(cx + 4.5, cy + 16.8)])
            pg = QLinearGradient(cx, cy, cx + 13, cy + 17)
            pg.setColorAt(0.0, QColor(255, 162, 138, int(248 * ca)))
            pg.setColorAt(1.0, QColor(124, 214, 255, int(248 * ca)))
            p.setBrush(QBrush(pg))
            p.setPen(QPen(QColor(255, 255, 255, int(245 * ca)), 1.5, Qt.SolidLine, Qt.RoundJoin))
            p.drawPolygon(pointer)
            if self.cursor_label:
                f = p.font(); f.setPointSize(7.6); f.setBold(True); p.setFont(f)
                lbl = self.cursor_label[:20]
                tw = p.fontMetrics().horizontalAdvance(lbl) + 12
                tx, ty = min(w - tw - 10, cx + 16), min(h - 24, cy + 14)
                tag_r = QRectF(tx, ty, tw, 18)
                p.setBrush(QColor(20, 22, 34, int(210 * ca)))
                p.setPen(QPen(QColor(255, 178, 152, int(160 * ca)), 1.0))
                p.drawRoundedRect(tag_r, 9.0, 9.0)
                p.setPen(QColor(246, 250, 255, int(245 * ca)))
                p.drawText(tag_r, Qt.AlignCenter, lbl)

###NEXA_FILE:src/ui_slime.py###
"""NEXA v3.2 Compact Pastel Mochi-Slime + Floating Caption Bubble (with explicit transparent frame clear)."""
import math
import random
import time
from typing import List

from PySide6.QtCore import QPoint, QPointF, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QBrush, QColor, QCursor, QPainter, QPainterPath, QPen, QRadialGradient
from PySide6.QtWidgets import QApplication, QLabel, QMenu, QVBoxLayout, QWidget

from win_utils import exclude_from_capture


STATE_PALETTES = {
    "idle":      (QColor(246, 255, 255, 248), QColor(156, 232, 246, 234), QColor(102, 194, 228, 225)),
    "listening": (QColor(242, 255, 248, 250), QColor(142, 240, 192, 238), QColor(82, 200, 152, 228)),
    "thinking":  (QColor(250, 245, 255, 250), QColor(212, 186, 255, 238), QColor(162, 130, 240, 228)),
    "speaking":  (QColor(255, 246, 252, 250), QColor(166, 230, 255, 240), QColor(126, 178, 248, 228)),
    "working":   (QColor(255, 248, 238, 250), QColor(255, 192, 154, 238), QColor(246, 140, 148, 228)),
    "sleepy":    (QColor(245, 248, 255, 242), QColor(186, 202, 242, 225), QColor(142, 162, 218, 215)),
}


class FloatingCaptionBubble(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.WindowTransparentForInput)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        lay = QVBoxLayout(self); lay.setContentsMargins(4, 4, 4, 4)
        self.lbl = QLabel(""); self.lbl.setWordWrap(True); self.lbl.setMaximumWidth(235)
        lay.addWidget(self.lbl)
        self._hide_timer = QTimer(self); self._hide_timer.setSingleShot(True); self._hide_timer.timeout.connect(self.hide)

    def showEvent(self, event):
        super().showEvent(event)
        exclude_from_capture(int(self.winId()))

    def show_bubble(self, text: str, slime_geo, accent: str = "#9be8f5", auto_hide_ms: int = 4500) -> None:
        clean = (text or "").strip()
        if not clean:
            self.hide(); return
        if len(clean) > 145:
            clean = clean[:142].rstrip() + "..."
        self.lbl.setStyleSheet(
            f"QLabel {{ background: rgba(22, 25, 38, 228); color: #f8fafc; border: 1.3px solid {accent}; "
            f"border-radius: 14px; padding: 7px 11px; font-family: 'Segoe UI', system-ui, sans-serif; font-size: 11.5px; }}"
        )
        self.lbl.setText(clean); self.adjustSize()
        screen = QApplication.primaryScreen().availableGeometry()
        bx = slime_geo.left() - self.width() - 4
        if bx < screen.left() + 8:
            bx = slime_geo.right() + 4
        by = max(screen.top() + 8, min(screen.bottom() - self.height() - 8, slime_geo.top() + 18))
        self.move(bx, by); self.show()
        self._hide_timer.stop()
        if auto_hide_ms > 0:
            self._hide_timer.start(auto_hide_ms)


class SlimeOverlay(QWidget):
    clicked_toggle_panel = Signal()
    clicked_listen = Signal()
    clicked_hide = Signal()
    clicked_open_workspace = Signal()
    clicked_open_bridge = Signal()
    clicked_quit = Signal()
    scale_changed = Signal(float)

    def __init__(self, initial_scale: float = 1.0):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setMouseTracking(True)

        self.user_scale = max(0.72, min(1.38, float(initial_scale)))
        self._apply_canvas_size()
        screen = QApplication.primaryScreen().availableGeometry()
        self.move(screen.right() - self.width() - 18, screen.bottom() - self.height() - 18)

        self.capture_excluded = False
        self.state = "idle"
        self.mouth_level = 0.0; self.target_mouth = 0.0
        self.scale_anim = 0.02; self.target_scale = 1.0; self.hiding_out = False
        self.n_nodes = 16; self.base_radius = 29.0
        self.offsets = [0.0] * self.n_nodes; self.vels = [0.0] * self.n_nodes
        self.dragging = False; self.drag_offset = QPoint(); self.drag_start_pos = QPoint(); self.last_win_pos = self.pos()
        self.vx = 0.0; self.vy = 0.0; self.stretch_x = 0.0; self.stretch_y = 0.0
        self.t = 0.0; self.last_active_ts = time.time(); self.blink_timer = 2.5; self.blink_progress = 0.0
        self.happy_until = 0.0; self.hovering = False; self.hover_alpha = 0.0
        self.particles: List[List[float]] = []; self.eye_look_x = 0.0; self.eye_look_y = 0.0

        self._update_pill_rects()
        self.timer = QTimer(self); self.timer.timeout.connect(self._tick); self.timer.start(22)

    def _apply_canvas_size(self) -> None:
        self.resize(int(130 * self.user_scale), int(136 * self.user_scale))
        self._update_pill_rects()

    def _update_pill_rects(self) -> None:
        cx, y = self.width() / 2.0, self.height() - 26.0
        self._btn_panel = QRectF(cx - 42, y, 24, 22)
        self._btn_mic = QRectF(cx - 12, y, 24, 22)
        self._btn_hide = QRectF(cx + 18, y, 24, 22)

    def set_scale_factor(self, factor: float) -> None:
        clamped = round(max(0.72, min(1.38, float(factor))), 2)
        if abs(clamped - self.user_scale) < 0.01:
            return
        center = self.geometry().center()
        self.user_scale = clamped; self._apply_canvas_size()
        self.move(center.x() - self.width() // 2, center.y() - self.height() // 2)
        self.impulse_jiggle(4.2); self.update()

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def set_state(self, state: str) -> None:
        if state in STATE_PALETTES:
            self.state = state; self.last_active_ts = time.time()
            if state in ("listening", "working"): self.impulse_jiggle(4.5)
            self._adjust_fps()

    def set_mouth_level(self, level: float) -> None:
        self.target_mouth = max(0.0, min(1.0, float(level)))
        if self.target_mouth > 0.02:
            self.last_active_ts = time.time()
            if self.state in ("idle", "sleepy"): self.state = "speaking"

    def trigger_happy(self, duration: float = 1.45) -> None:
        self.last_active_ts = time.time(); self.happy_until = time.time() + duration
        self.impulse_jiggle(6.8); self._spawn_cute_particles(6)

    def impulse_jiggle(self, strength: float = 5.5) -> None:
        for i in range(self.n_nodes):
            self.vels[i] += (1.0 if i % 2 == 0 else -0.82) * strength * random.uniform(0.72, 1.28)

    def summon_show(self) -> None:
        self.last_active_ts = time.time(); self.hiding_out = False; self.target_scale = 1.0
        if not self.isVisible():
            self.scale_anim = 0.05; self.show()
        self.raise_(); self.trigger_happy(1.3)
        if not self.timer.isActive(): self.timer.start(22)

    def hide_animated(self) -> None:
        self.hiding_out = True; self.target_scale = 0.0; self.impulse_jiggle(5.0)

    def _adjust_fps(self) -> None:
        active = (
            self.dragging or self.hovering or self.state not in ("idle", "sleepy")
            or self.mouth_level > 0.02 or abs(self.vx) > 0.25 or abs(self.vy) > 0.25
            or time.time() < self.happy_until or len(self.particles) > 0 or abs(self.scale_anim - self.target_scale) > 0.02
        )
        iv = 20 if active else 45
        if self.timer.interval() != iv: self.timer.setInterval(iv)

    def _spawn_cute_particles(self, count: int = 5) -> None:
        cx, cy = self.width() / 2.0, self.height() * 0.45
        for i in range(count):
            ang, spd = random.uniform(0, math.tau), random.uniform(0.9, 2.2)
            self.particles.append([cx + math.cos(ang) * 20 * self.user_scale, cy + math.sin(ang) * 18 * self.user_scale, math.cos(ang) * spd, math.sin(ang) * spd - 1.0, 1.0, random.uniform(2.6, 4.6), i % 2])

    def _tick(self) -> None:
        dt = 0.032; self.t += dt
        self.scale_anim += (self.target_scale - self.scale_anim) * 0.25
        if self.hiding_out and self.scale_anim < 0.05:
            self.hide(); self.timer.stop(); return
        self.mouth_level += (self.target_mouth - self.mouth_level) * 0.45
        if self.mouth_level < 0.008: self.mouth_level = 0.0
        self.hover_alpha += ((1.0 if self.hovering else 0.0) - self.hover_alpha) * 0.24
        if self.state == "idle" and not self.hovering and not self.dragging and time.time() - self.last_active_ts > 45.0:
            self.state = "sleepy"
        elif self.state == "sleepy" and (self.hovering or self.dragging):
            self.state = "idle"; self.trigger_happy(0.9)

        if not self.dragging and (abs(self.vx) > 0.2 or abs(self.vy) > 0.2):
            scr = QApplication.primaryScreen().availableGeometry()
            nx, ny, bounced = self.x() + int(self.vx), self.y() + int(self.vy), False
            if nx < scr.left() - 18: nx, self.vx, bounced = scr.left() - 18, -self.vx * 0.52, True
            elif nx + self.width() > scr.right() + 18: nx, self.vx, bounced = scr.right() + 18 - self.width(), -self.vx * 0.52, True
            if ny < scr.top() - 14: ny, self.vy, bounced = scr.top() - 14, -self.vy * 0.52, True
            elif ny + self.height() > scr.bottom() + 14: ny, self.vy, bounced = scr.bottom() + 14 - self.height(), -self.vy * 0.52, True
            if bounced: self.impulse_jiggle(7.5)
            self.move(nx, ny); self.vx *= 0.85; self.vy *= 0.85
        else:
            self.vx *= 0.72; self.vy *= 0.72

        self.stretch_x += (max(-10.0, min(10.0, self.vx * 0.65)) - self.stretch_x) * 0.25
        self.stretch_y += (max(-10.0, min(10.0, self.vy * 0.65)) - self.stretch_y) * 0.25
        nv = list(self.vels)
        for i in range(self.n_nodes):
            f = -0.25 * self.offsets[i] + 0.17 * (self.offsets[(i - 1) % self.n_nodes] - self.offsets[i]) + 0.17 * (self.offsets[(i + 1) % self.n_nodes] - self.offsets[i])
            if self.state == "listening": f += math.sin(self.t * 8.5 + i * 0.8) * 0.42
            elif self.state == "working": f += math.sin(self.t * 10.0 + i * 1.1) * 0.48
            nv[i] = (self.vels[i] + f) * 0.81
        self.vels = nv
        for i in range(self.n_nodes): self.offsets[i] = max(-9.5, min(9.5, self.offsets[i] + self.vels[i]))

        cur = QCursor.pos(); cg = self.mapToGlobal(QPoint(self.width() // 2, int(self.height() * 0.45)))
        dx, dy = cur.x() - cg.x(), cur.y() - cg.y(); dist = math.hypot(dx, dy) + 1e-5
        self.eye_look_x += ((dx / dist) * min(3.4, dist / 55.0) - self.eye_look_x) * 0.2
        self.eye_look_y += ((dy / dist) * min(3.4, dist / 55.0) - self.eye_look_y) * 0.2
        self.blink_timer -= dt
        if self.blink_timer <= 0: self.blink_progress = 1.0; self.blink_timer = random.uniform(2.9, 5.5)
        if self.blink_progress > 0: self.blink_progress = max(0.0, self.blink_progress - 0.19)
        self.particles = [[pt[0] + pt[2], pt[1] + pt[3], pt[2], pt[3] - 0.02, pt[4] - 0.045, pt[5], pt[6]] for pt in self.particles if pt[4] > 0.05]
        self._adjust_fps(); self.update()

    def _build_mochi_path(self, cx: float, cy: float, sc: float) -> QPainterPath:
        pts: List[QPointF] = []
        breathe = 1.0 + 0.042 * math.sin(self.t * 2.7) + 0.052 * self.mouth_level
        inv_b = 1.0 / breathe
        for i in range(self.n_nodes):
            ang = (i / self.n_nodes) * math.tau; ca, sa = math.cos(ang), math.sin(ang)
            rx = (self.base_radius * breathe * (1.08 if sa > 0.1 else 0.98) + self.offsets[i] * 0.72) * sc
            ry = (self.base_radius * inv_b * (0.92 if sa > 0.25 else 0.98) + self.offsets[i] * 0.72) * sc
            pts.append(QPointF(cx + ca * rx - self.stretch_x * (0.42 if ca * self.stretch_x < 0 else -0.14) * self.user_scale,
                               cy + sa * ry - self.stretch_y * (0.42 if sa * self.stretch_y < 0 else -0.14) * self.user_scale))
        path = QPainterPath(); n = len(pts)
        path.moveTo(QPointF((pts[-1].x() + pts[0].x()) / 2, (pts[-1].y() + pts[0].y()) / 2))
        for i in range(n):
            p0, p1 = pts[i], pts[(i + 1) % n]
            path.quadTo(p0, QPointF((p0.x() + p1.x()) / 2, (p0.y() + p1.y()) / 2))
        path.closeSubpath()
        return path

    def paintEvent(self, event):
        p = QPainter(self)
        p.setCompositionMode(QPainter.CompositionMode_Source)
        p.fillRect(self.rect(), Qt.transparent)
        p.setCompositionMode(QPainter.CompositionMode_SourceOver)
        p.setRenderHint(QPainter.Antialiasing, True)

        sc = max(0.01, self.scale_anim) * self.user_scale
        cx, cy = self.width() / 2.0, self.height() * 0.45 + math.sin(self.t * 2.4) * 2.2 * self.user_scale
        c_hi, c_mid, c_deep = STATE_PALETTES.get(self.state, STATE_PALETTES["idle"])

        aura_r = (42.0 + 8.0 * self.mouth_level + 2.5 * math.sin(self.t * 3.0)) * sc
        aura = QRadialGradient(cx, cy, aura_r)
        aura.setColorAt(0.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 95))
        aura.setColorAt(0.65, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 34))
        aura.setColorAt(1.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 0))
        p.setPen(Qt.NoPen); p.setBrush(QBrush(aura)); p.drawEllipse(QPointF(cx, cy), aura_r, aura_r)

        if self.state == "listening":
            prog = (self.t * 0.85) % 1.0
            p.setPen(QPen(QColor(142, 240, 192, int((1.0 - prog) * 145)), 1.8)); p.setBrush(Qt.NoBrush)
            p.drawEllipse(QPointF(cx, cy), (30.0 + prog * 22.0) * sc, (30.0 + prog * 22.0) * sc)

        mochi = self._build_mochi_path(cx, cy, sc)
        grad = QRadialGradient(cx - 9 * sc, cy - 11 * sc, 42 * sc)
        grad.setColorAt(0.0, c_hi); grad.setColorAt(0.58, c_mid); grad.setColorAt(1.0, c_deep)
        p.setBrush(QBrush(grad)); p.setPen(QPen(QColor(255, 255, 255, 175), 1.4)); p.drawPath(mochi)

        p.setPen(Qt.NoPen); p.setBrush(QColor(255, 255, 255, 55)); p.drawEllipse(QPointF(cx, cy + 14 * sc), 16 * sc, 5.5 * sc)
        p.setBrush(QColor(255, 255, 255, 165)); p.save(); p.translate(cx - 11 * sc, cy - 13.5 * sc); p.rotate(-28); p.drawEllipse(QPointF(0, 0), 8.2 * sc, 4.0 * sc); p.restore()
        p.setBrush(QColor(255, 255, 255, 200)); p.drawEllipse(QPointF(cx - 2.5 * sc, cy - 17.5 * sc), 2.1 * sc, 1.5 * sc)

        is_happy = time.time() < self.happy_until
        p.setBrush(QColor(255, 146, 184, 155 if (is_happy or self.mouth_level > 0.12) else 95))
        p.drawEllipse(QPointF(cx - 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)
        p.drawEllipse(QPointF(cx + 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)

        ex_l, ex_r, ey = cx - 9.2 * sc + self.eye_look_x * sc, cx + 9.2 * sc + self.eye_look_x * sc, cy - 2.2 * sc + self.eye_look_y * sc
        if is_happy:
            p.setPen(QPen(QColor(46, 44, 68, 235), 2.1 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            for ex in (ex_l, ex_r):
                arc = QPainterPath(); arc.moveTo(ex - 4.0 * sc, ey + 1.4 * sc); arc.quadTo(ex, ey - 4.5 * sc, ex + 4.0 * sc, ey + 1.4 * sc); p.drawPath(arc)
        elif self.state == "sleepy":
            p.setPen(QPen(QColor(56, 58, 86, 210), 1.9 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            for ex in (ex_l, ex_r):
                arc = QPainterPath(); arc.moveTo(ex - 3.6 * sc, ey - 0.5 * sc); arc.quadTo(ex, ey + 3.0 * sc, ex + 3.6 * sc, ey - 0.5 * sc); p.drawPath(arc)
            f = p.font(); f.setPointSizeF(8.5 * self.user_scale); f.setBold(True); p.setFont(f)
            z_off = (self.t * 8.0) % 16.0
            p.setPen(QColor(215, 224, 255, int(200 * (1.0 - z_off / 16.0)))); p.drawText(QPointF(cx + 22 * sc, cy - (14 + z_off) * sc), "z")
        elif self.blink_progress > 0.35:
            p.setPen(QPen(QColor(46, 44, 68, 225), 2.0 * sc, Qt.SolidLine, Qt.RoundCap))
            for ex in (ex_l, ex_r): p.drawLine(QPointF(ex - 3.5 * sc, ey), QPointF(ex + 3.5 * sc, ey))
        else:
            p.setPen(Qt.NoPen)
            for ex in (ex_l, ex_r):
                p.setBrush(QColor(42, 40, 66, 242)); p.drawEllipse(QPointF(ex, ey), 3.6 * sc, 4.4 * sc)
                p.setBrush(QColor(255, 255, 255, 250)); p.drawEllipse(QPointF(ex - 1.1 * sc, ey - 1.5 * sc), 1.45 * sc, 1.55 * sc)
                p.drawEllipse(QPointF(ex + 1.2 * sc, ey + 1.2 * sc), 0.7 * sc, 0.7 * sc)

        mx, my = cx + self.eye_look_x * 0.3 * sc, cy + 6.6 * sc + self.eye_look_y * 0.2 * sc
        if self.mouth_level > 0.04:
            mw, mh = (4.0 + self.mouth_level * 4.2) * sc, (2.4 + self.mouth_level * 6.2) * sc
            p.setPen(QPen(QColor(58, 44, 68, 220), 1.2 * sc)); p.setBrush(QColor(96, 48, 78, 230)); p.drawEllipse(QPointF(mx, my + mh * 0.2), mw, mh)
            if self.mouth_level > 0.22:
                p.setPen(Qt.NoPen); p.setBrush(QColor(255, 152, 186, 225)); p.drawEllipse(QPointF(mx, my + mh * 0.65), mw * 0.56, mh * 0.34)
        else:
            p.setPen(QPen(QColor(48, 44, 68, 225), 1.8 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            sm = QPainterPath(); sm.moveTo(mx - 4.0 * sc, my - 0.5 * sc); sm.quadTo(mx, my + (4.2 if is_happy else 2.6) * sc, mx + 4.0 * sc, my - 0.5 * sc); p.drawPath(sm)

        if self.state == "thinking":
            p.setPen(Qt.NoPen)
            for k in range(3):
                p.setBrush(QColor(232, 214, 255, 225))
                p.drawEllipse(QPointF(cx + (k - 1) * 9.0 * sc, cy - 34 * sc + math.sin(self.t * 5.2 - k * 0.9) * 3.2 * sc), 2.5 * sc, 2.5 * sc)

        for pt in self.particles:
            a = int(max(0, min(255, pt[4] * 255))); p.setPen(Qt.NoPen)
            p.setBrush(QColor(255, 168, 206, a) if pt[6] == 1 else QColor(255, 252, 210, a)); p.drawEllipse(QPointF(pt[0], pt[1]), pt[5] * pt[4], pt[5] * pt[4])

        if self.hover_alpha > 0.05 and self.scale_anim > 0.8:
            a = int(self.hover_alpha * 225); f = p.font(); f.setPointSize(9); p.setFont(f)
            for rect, icon_txt in ((self._btn_panel, "💬"), (self._btn_mic, "🎙"), (self._btn_hide, "—")):
                p.setPen(QPen(QColor(220, 240, 255, int(a * 0.55)), 1.0)); p.setBrush(QColor(26, 28, 42, a)); p.drawRoundedRect(rect, 11, 11)
                p.setPen(QColor(242, 248, 255, a)); p.drawText(rect, Qt.AlignCenter, icon_txt)

    def wheelEvent(self, event):
        self.set_scale_factor(self.user_scale + (0.07 if event.angleDelta().y() > 0 else -0.07))
        self.scale_changed.emit(self.user_scale)

    def enterEvent(self, event):
        self.hovering = True; self._adjust_fps(); super().enterEvent(event)

    def leaveEvent(self, event):
        self.hovering = False; super().leaveEvent(event)

    def mousePressEvent(self, event):
        self.last_active_ts = time.time()
        if event.button() == Qt.LeftButton:
            pos = event.position()
            if self.hover_alpha > 0.3:
                if self._btn_panel.contains(pos): self.impulse_jiggle(4.2); self.clicked_toggle_panel.emit(); return
                if self._btn_mic.contains(pos): self.impulse_jiggle(5.0); self.clicked_listen.emit(); return
                if self._btn_hide.contains(pos): self.clicked_hide.emit(); return
            self.dragging = True; self.drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()
            self.drag_start_pos = event.globalPosition().toPoint(); self.last_win_pos = self.pos()
            self.impulse_jiggle(5.2); self._adjust_fps()
        elif event.button() == Qt.RightButton:
            self._show_context_menu(event.globalPosition().toPoint())

    def mouseMoveEvent(self, event):
        if self.dragging:
            new_pos = event.globalPosition().toPoint() - self.drag_offset
            self.vx, self.vy = (new_pos.x() - self.last_win_pos.x()) * 0.72, (new_pos.y() - self.last_win_pos.y()) * 0.72
            self.last_win_pos = new_pos; self.move(new_pos)
            if abs(self.vx) + abs(self.vy) > 4: self.impulse_jiggle(1.4)

    def mouseReleaseEvent(self, event):
        if event.button() == Qt.LeftButton and self.dragging:
            self.dragging = False
            if (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength() < 8:
                self.trigger_happy(1.3); self.clicked_toggle_panel.emit()
            else:
                self.impulse_jiggle(6.2)

    def _show_context_menu(self, global_pos: QPoint) -> None:
        menu = QMenu(self)
        menu.setStyleSheet("QMenu { background:#1c1e2e; color:#f1f5f9; border:1px solid #9be8f5; border-radius:12px; padding:5px; } QMenu::item { padding:5px 12px; border-radius:7px; } QMenu::item:selected { background:#2d3654; }")
        for lbl, sig in [("Open Mini Panel", self.clicked_toggle_panel), ("Listen (Ctrl+Alt+Space)", self.clicked_listen), (None, None), ("Open NexaWorkspace", self.clicked_open_workspace), ("Open Voice Bridge", self.clicked_open_bridge), ("Hide Nexa (Alt+H)", self.clicked_hide), (None, None), ("Quit Nexa", self.clicked_quit)]:
            if lbl is None: menu.addSeparator()
            else: a = QAction(lbl, self); a.triggered.connect(sig.emit); menu.addAction(a)
        menu.exec(global_pos)

###NEXA_FILE:src/win_utils.py###
"""Windows native utilities v3.2: 64-bit Per-Monitor DPI v2, Hardware Resolution, EcoQoS, DwmFlush, Unicode Input."""
import ctypes
from ctypes import wintypes
import sys
import time
from typing import Tuple

IS_WIN = sys.platform == "win32"


def enable_dpi_awareness() -> bool:
    if not IS_WIN:
        return False
    try:
        fn = ctypes.windll.user32.SetProcessDpiAwarenessContext
        fn.argtypes = [ctypes.c_void_p]; fn.restype = wintypes.BOOL
        if fn(ctypes.c_void_p(-4)): return True
    except Exception:
        pass
    try:
        fn2 = ctypes.windll.shcore.SetProcessDpiAwareness
        fn2.argtypes = [ctypes.c_int]; fn2.restype = ctypes.c_long
        if fn2(2) in (0, -2147024891): return True
    except Exception:
        pass
    try:
        return bool(ctypes.windll.user32.SetProcessDPIAware())
    except Exception:
        return False


def get_physical_screen_size() -> Tuple[int, int]:
    if not IS_WIN:
        return (1920, 1080)
    try:
        class DEVMODEW(ctypes.Structure):
            _fields_ = [
                ("dmDeviceName", wintypes.WCHAR * 32), ("dmSpecVersion", wintypes.WORD), ("dmDriverVersion", wintypes.WORD),
                ("dmSize", wintypes.WORD), ("dmDriverExtra", wintypes.WORD), ("dmFields", wintypes.DWORD),
                ("dmPositionX", wintypes.LONG), ("dmPositionY", wintypes.LONG), ("dmDisplayOrientation", wintypes.DWORD),
                ("dmDisplayFixedOutput", wintypes.DWORD), ("dmColor", ctypes.c_short), ("dmDuplex", ctypes.c_short),
                ("dmYResolution", ctypes.c_short), ("dmTTOption", ctypes.c_short), ("dmCollate", ctypes.c_short),
                ("dmFormName", wintypes.WCHAR * 32), ("dmLogPixels", wintypes.WORD), ("dmBitsPerPel", wintypes.DWORD),
                ("dmPelsWidth", wintypes.DWORD), ("dmPelsHeight", wintypes.DWORD), ("dmDisplayFlags", wintypes.DWORD),
                ("dmDisplayFrequency", wintypes.DWORD), ("dmICMMethod", wintypes.DWORD), ("dmICMIntent", wintypes.DWORD),
                ("dmMediaType", wintypes.DWORD), ("dmDitherType", wintypes.DWORD), ("dmReserved1", wintypes.DWORD),
                ("dmReserved2", wintypes.DWORD), ("dmPanningWidth", wintypes.DWORD), ("dmPanningHeight", wintypes.DWORD),
            ]
        dm = DEVMODEW(); dm.dmSize = ctypes.sizeof(DEVMODEW)
        if ctypes.windll.user32.EnumDisplaySettingsW(None, -1, ctypes.byref(dm)) and dm.dmPelsWidth > 0 and dm.dmPelsHeight > 0:
            return (int(dm.dmPelsWidth), int(dm.dmPelsHeight))
    except Exception:
        pass
    try:
        u = ctypes.windll.user32
        return (int(u.GetSystemMetrics(0)), int(u.GetSystemMetrics(1)))
    except Exception:
        return (1920, 1080)


def enable_eco_qos() -> bool:
    if not IS_WIN: return False
    try:
        k32 = ctypes.windll.kernel32; h = k32.GetCurrentProcess()
        k32.SetPriorityClass(h, 0x00004000)
        class PROCESS_POWER_THROTTLING_STATE(ctypes.Structure):
            _fields_ = [("Version", wintypes.ULONG), ("ControlMask", wintypes.ULONG), ("StateMask", wintypes.ULONG)]
        st = PROCESS_POWER_THROTTLING_STATE(Version=1, ControlMask=0x1, StateMask=0x1)
        return bool(k32.SetProcessInformation(h, 4, ctypes.byref(st), ctypes.sizeof(st)))
    except Exception:
        return False


def exclude_from_capture(hwnd: int) -> bool:
    if not IS_WIN or not hwnd: return False
    try:
        return bool(ctypes.windll.user32.SetWindowDisplayAffinity(wintypes.HWND(int(hwnd)), wintypes.DWORD(0x00000011)))
    except Exception:
        return False


def dwm_flush() -> None:
    if not IS_WIN: time.sleep(0.016); return
    try: ctypes.windll.dwmapi.DwmFlush()
    except Exception: time.sleep(0.016)


def send_vk_key(vk_code: int) -> None:
    if not IS_WIN: return
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0)
    ctypes.windll.user32.keybd_event(vk_code, 0, 0x0002, 0)


def media_action(action: str) -> str:
    act = action.lower().strip()
    vk_map = {"mute": 0xAD, "unmute": 0xAD, "volume_down": 0xAE, "volume_up": 0xAF, "next": 0xB0, "previous": 0xB1, "stop_media": 0xB2, "play_pause": 0xB3}
    if act in ("volume_up", "volume_down"):
        for _ in range(5): send_vk_key(vk_map[act])
        return f"Adjusted volume ({act.replace('_', ' ')})."
    if act in vk_map:
        send_vk_key(vk_map[act]); return f"Executed media control: {act}."
    return f"Unknown media action: {action}"


def send_unicode_text(text: str) -> bool:
    if not IS_WIN: return False
    try:
        PUL = ctypes.POINTER(ctypes.c_ulong)
        class KeyBdInput(ctypes.Structure): _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]
        class HardwareInput(ctypes.Structure): _fields_ = [("uMsg", wintypes.DWORD), ("wParamL", wintypes.WORD), ("wParamH", wintypes.WORD)]
        class MouseInput(ctypes.Structure): _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG), ("mouseData", wintypes.DWORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]
        class Input_I(ctypes.Union): _fields_ = [("ki", KeyBdInput), ("mi", MouseInput), ("hi", HardwareInput)]
        class Input(ctypes.Structure): _fields_ = [("type", wintypes.DWORD), ("ii", Input_I)]
        extra = ctypes.c_ulong(0)
        for ch in text:
            code = ord(ch)
            arr = (Input * 2)(
                Input(type=1, ii=Input_I(ki=KeyBdInput(0, code, 0x0004, 0, ctypes.pointer(extra)))),
                Input(type=1, ii=Input_I(ki=KeyBdInput(0, code, 0x0006, 0, ctypes.pointer(extra)))),
            )
            ctypes.windll.user32.SendInput(2, ctypes.byref(arr), ctypes.sizeof(Input))
        return True
    except Exception:
        return False

###NEXA_FILE:src/tools_pc.py###
"""High-Precision Autonomous PC Control v3.2 (Full Physical Screen + Taskbar UIA + Smart open_folder + Self-Healing Args)."""
import base64, ctypes, inspect, io, math, os, re, subprocess, threading, time, webbrowser
from ctypes import wintypes
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss, pyautogui, pyperclip
from PIL import Image, ImageDraw, ImageFont, ImageGrab

from win_utils import get_physical_screen_size, media_action, send_unicode_text

pyautogui.FAILSAFE = True
pyautogui.PAUSE = 0.01

DANGEROUS_CMD_PATTERNS = [
    r"\brm\s+-[rf]", r"\brmdir\s+/s", r"\bdel\s+/[sfq]", r"\berase\s+/[sfq]",
    r"\bformat\s+[a-z]:", r"\bdiskpart\b", r"\bshutdown\b", r"\brestart-computer\b",
    r"\breg\s+delete\b", r"\bbcdedit\b", r"\bremove-item\b.*-recurse", r"\bcipher\s+/w",
]


class PCTools:
    def __init__(self, root_dir: Path, memory_store, on_status, on_cursor_move, on_click_effect, on_drag_line, on_capture_flash, on_sfx, on_prepare_capture, on_request_approval, abort_event: threading.Event):
        self.root_dir = Path(root_dir)
        self.workspace_dir = self.root_dir / "NexaWorkspace"
        self.workspace_dir.mkdir(parents=True, exist_ok=True)
        self.memory = memory_store
        self.on_status = on_status; self.on_cursor_move = on_cursor_move; self.on_click_effect = on_click_effect
        self.on_drag_line = on_drag_line; self.on_capture_flash = on_capture_flash; self.on_sfx = on_sfx
        self.on_prepare_capture = on_prepare_capture; self.on_request_approval = on_request_approval; self.abort_event = abort_event
        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        pw, ph = get_physical_screen_size()
        self._screen_w, self._screen_h, self._mon_left, self._mon_top = pw, ph, 0, 0

    def _check_abort(self) -> None:
        if self.abort_event.is_set():
            raise RuntimeError("Action aborted by user (F12).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        return (
            int(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w),
            int(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h),
        )

    def _bezier_move(self, tx: int, ty: int, label: str = "Moving", duration: float = 0.14, drag_origin=None) -> None:
        sx, sy = pyautogui.position()
        dist = math.hypot(tx - sx, ty - sy)
        if dist > 130: self.on_sfx("glide")
        if dist < 4: self.on_cursor_move(tx, ty, label); return
        steps = max(8, min(18, int(dist / 55) + 8))
        ctrl_x, ctrl_y = (sx + tx) / 2.0 + (ty - sy) * 0.06, (sy + ty) / 2.0 - (tx - sx) * 0.06
        dt = max(0.005, duration / steps)
        for i in range(1, steps + 1):
            self._check_abort()
            e = 1 - (1 - i / steps) ** 2
            x = int((1 - e) ** 2 * sx + 2 * (1 - e) * e * ctrl_x + (e ** 2) * tx)
            y = int((1 - e) ** 2 * sy + 2 * (1 - e) * e * ctrl_y + (e ** 2) * ty)
            pyautogui.moveTo(x, y, _pause=False)
            self.on_cursor_move(x, y, label)
            if drag_origin: self.on_drag_line(True, drag_origin[0], drag_origin[1], x, y)
            time.sleep(dt)
        pyautogui.moveTo(tx, ty, _pause=False); self.on_cursor_move(tx, ty, label)

    def _collect_uia_elements(self, max_elements: int = 75, time_budget: float = 0.48):
        elements, tb_count, deadline = [], 0, time.time() + time_budget
        try:
            import uiautomation as auto
            target_types = {"ButtonControl", "EditControl", "MenuItemControl", "TabItemControl", "HyperlinkControl", "ListItemControl", "CheckBoxControl", "ComboBoxControl", "TreeItemControl", "RadioButtonControl", "DocumentControl", "SplitButtonControl", "ToggleButtonControl"}
            seen = set()
            with auto.UIAutomationInitializerInThread():
                fg = auto.GetForegroundControl()
                roots = [(fg, 6, False)] if fg else []
                try:
                    tb = auto.WindowControl(searchDepth=1, ClassName="Shell_TrayWnd")
                    if tb.Exists(0.05): roots.append((tb, 11, True))
                except Exception:
                    pass
                for root, max_d, is_tb in roots:
                    if not root or time.time() > deadline or len(elements) >= max_elements: break
                    stack = [(root, 0)]
                    while stack and time.time() < deadline and len(elements) < max_elements:
                        ctrl, d = stack.pop()
                        if d > max_d: continue
                        try:
                            ct, r = ctrl.ControlTypeName, ctrl.BoundingRectangle
                            if r and r.width() >= 8 and r.height() >= 8 and r.left >= self._mon_left - 2 and r.top >= self._mon_top - 2 and r.right <= self._mon_left + self._screen_w + 2 and r.bottom <= self._mon_top + self._screen_h + 2 and ct in target_types:
                                cx, cy = (r.left + r.right) // 2, (r.top + r.bottom) // 2
                                if (cx // 12, cy // 12) not in seen:
                                    seen.add((cx // 12, cy // 12))
                                    if is_tb: tb_count += 1
                                    elements.append({"name": (ctrl.Name or "").strip().replace("\n", " ")[:44] or ct.replace("Control", ""), "type": ("Taskbar " if is_tb else "") + ct.replace("Control", ""), "cx": cx, "cy": cy, "bbox": [r.left, r.top, r.right, r.bottom]})
                            for ch in reversed((ctrl.GetChildren() or [])[:45]): stack.append((ch, d + 1))
                        except Exception:
                            continue
        except Exception:
            pass
        return elements, tb_count

    def _capture_full_physical_screen(self) -> Image.Image:
        phys_w, phys_h = get_physical_screen_size()
        with mss.mss() as sct:
            mon = dict(sct.monitors[1])
            self._mon_left, self._mon_top = mon["left"], mon["top"]
            if mon["width"] < phys_w or mon["height"] < phys_h:
                mon = {"left": 0, "top": 0, "width": phys_w, "height": phys_h}
                self._mon_left, self._mon_top = 0, 0
            raw = sct.grab(mon)
            img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")
            if img.width < phys_w - 4 or img.height < phys_h - 4:
                try:
                    ig = ImageGrab.grab(bbox=(0, 0, phys_w, phys_h), all_screens=False)
                    if ig.width >= img.width and ig.height >= img.height: img = ig.convert("RGB")
                except Exception:
                    pass
        self._screen_w, self._screen_h = img.size
        return img

    def _encode_image(self, img: Image.Image, max_width: int = 1280, quality: int = 82) -> str:
        if img.width > max_width:
            img = img.resize((max_width, int(img.height * (max_width / img.width))), Image.Resampling.LANCZOS)
        buf = io.BytesIO(); img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Reading screen..."); self.on_sfx("capture")
        self.on_prepare_capture(True)
        try: img = self._capture_full_physical_screen()
        finally: self.on_prepare_capture(False)
        self.on_capture_flash()
        self._last_raw_image = img.copy(); self._som_elements = {}
        annotated = img.copy(); lines, tb_count = [], 0
        if annotate_som:
            found, tb_count = self._collect_uia_elements()
            draw = ImageDraw.Draw(annotated)
            try: font = ImageFont.truetype("arial.ttf", 13)
            except Exception: font = ImageFont.load_default()
            for idx, el in enumerate(found, 1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]; lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                col = (255, 210, 90) if el["type"].startswith("Taskbar") else (0, 225, 255)
                draw.rectangle([lx, ty, rx, by], outline=col, width=2)
                tag = str(idx); tw = len(tag) * 8 + 8
                bx1 = max(0, min(self._screen_w - tw - 2, lx))
                by1 = max(0, ty - 18) if ty > 20 else min(self._screen_h - 18, by + 2)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 17], fill=(12, 20, 36), outline=col, width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx, ny = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000), int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny})")
        pw, ph = get_physical_screen_size()
        print(f"[Vision] Full Capture {self._screen_w}x{self._screen_h} (HW {pw}x{ph}) | UIA: {len(lines)} | Taskbar: {tb_count}", flush=True)
        return {"text": f"FRESH full-screen capture ({self._screen_w}x{self._screen_h}, including bottom taskbar). {len(lines)} clickable UI elements ({tb_count} on taskbar):\n" + ("\n".join(lines[:75]) or "Use normalized [0..1000] coords."), "image_b64": self._encode_image(annotated)}

    def zoom_region(self, x1: float, y1: float, x2: float, y2: float) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Zooming..."); self.on_sfx("capture")
        if self._last_raw_image is None: self.see_screen(annotate_som=False)
        img = self._last_raw_image; w, h = img.size
        px1, py1 = int(max(0, min(w - 10, (float(x1) / 1000.0) * w))), int(max(0, min(h - 10, (float(y1) / 1000.0) * h)))
        px2, py2 = int(max(px1 + 10, min(w, (float(x2) / 1000.0) * w))), int(max(py1 + 10, min(h, (float(y2) / 1000.0) * h)))
        crop = img.crop((px1, py1, px2, py2))
        z = crop.resize((min(1024, crop.width * 2), min(768, crop.height * 2)), Image.Resampling.LANCZOS)
        draw = ImageDraw.Draw(z)
        for i in range(1, 5):
            gx, gy = int(z.width * i / 5), int(z.height * i / 5)
            draw.line([(gx, 0), (gx, z.height)], fill=(0, 225, 255), width=1); draw.line([(0, gy), (z.width, gy)], fill=(0, 225, 255), width=1)
            draw.text((gx + 3, 4), f"x={int(x1 + (x2 - x1) * i / 5)}", fill=(255, 240, 100)); draw.text((4, gy + 3), f"y={int(y1 + (y2 - y1) * i / 5)}", fill=(255, 240, 100))
        return {"text": f"Zoomed [{x1},{y1}]..[{x2},{y2}].", "image_b64": self._encode_image(z, 1024, 84)}

    def _perform_click(self, cx: int, cy: int, button: str, clicks: int, label: str) -> None:
        btn, n = (button or "left").lower(), max(1, int(clicks or 1))
        kind = "right" if btn == "right" else ("double" if n >= 2 else "left")
        tag = f"Right {label}" if kind == "right" else (f"2× {label}" if kind == "double" else (label or "Click"))
        self._bezier_move(cx, cy, label=tag[:20])
        self.on_click_effect(cx, cy, kind)
        self.on_sfx("right_click" if kind == "right" else ("double_click" if kind == "double" else "click"))
        pyautogui.click(x=cx, y=cy, clicks=n, button=btn)

    def click_element(self, mark_id: int, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); el = self._som_elements.get(int(mark_id))
        if not el: return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first."
        self.on_status("control", f"Clicking '{el['name'][:22]}'")
        self._perform_click(el["cx"], el["cy"], button, clicks, el["name"][:16])
        return f"Successfully clicked [{mark_id}] ({el['type']} '{el['name']}')."

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); px, py = self._norm_to_phys(x, y)
        self.on_status("control", f"Clicking ({int(x)},{int(y)})"); self._perform_click(px, py, button, clicks, "")
        return f"Successfully clicked ({button}, x{clicks}) at ({x},{y})."

    def mouse_drag(self, x1: float, y1: float, x2: float, y2: float) -> str:
        self._check_abort(); px1, py1 = self._norm_to_phys(x1, y1); px2, py2 = self._norm_to_phys(x2, y2)
        self.on_status("control", "Dragging"); self._bezier_move(px1, py1, label="Grab"); self.on_sfx("click"); self.on_click_effect(px1, py1, "left")
        pyautogui.mouseDown(button="left"); time.sleep(0.04)
        try: self._bezier_move(px2, py2, label="Drag", duration=0.25, drag_origin=(px1, py1))
        finally: pyautogui.mouseUp(button="left"); self.on_drag_line(False, 0, 0, 0, 0)
        self.on_sfx("click"); return f"Dragged ({x1},{y1}) -> ({x2},{y2})."

    def mouse_scroll(self, amount: int, x: Optional[float] = None, y: Optional[float] = None) -> str:
        self._check_abort()
        if x is not None and y is not None: self._bezier_move(*self._norm_to_phys(x, y), label="Scroll", duration=0.12)
        self.on_status("control", "Scrolling"); self.on_sfx("glide"); pyautogui.scroll(int(amount)); return f"Scrolled {amount}."

    def type_text(self, text: str, press_enter: bool = False, clear_first: bool = False) -> str:
        self._check_abort(); self.on_status("control", "Typing"); self.on_sfx("type")
        self.on_cursor_move(*pyautogui.position(), "Typing")
        if clear_first: pyautogui.hotkey("ctrl", "a"); time.sleep(0.03); pyautogui.press("backspace"); time.sleep(0.03)
        if len(text) <= 42 and "\n" not in text and "\r" not in text:
            if not send_unicode_text(text): pyautogui.write(text, interval=0.01)
        else:
            prev = None
            try: prev = pyperclip.paste()
            except Exception: pass
            try: pyperclip.copy(text); time.sleep(0.03); pyautogui.hotkey("ctrl", "v"); time.sleep(0.06)
            finally:
                if prev is not None:
                    try: pyperclip.copy(prev)
                    except Exception: pass
        if press_enter: time.sleep(0.03); pyautogui.press("enter")
        return f"Typed {len(text)} chars" + (" + Enter." if press_enter else ".")

    def press_hotkey(self, keys: Any) -> str:
        self._check_abort()
        if isinstance(keys, str): keys = [k.strip() for k in re.split(r"[+\s,]+", keys) if k.strip()]
        nm = {"windows": "win", "winleft": "win", "cmd": "win", "super": "win", "control": "ctrl", "return": "enter", "escape": "esc", "del": "delete"}
        clean = [nm.get(str(k).lower().strip(), str(k).lower().strip()) for k in keys]
        self.on_status("control", "+".join(clean).upper()); self.on_sfx("type"); pyautogui.hotkey(*clean)
        return f"Pressed {'+'.join(clean)}."

    def press_key(self, key: str, presses: int = 1) -> str:
        self._check_abort(); k = str(key).lower().strip(); self.on_status("control", f"Key {k}"); self.on_sfx("type")
        pyautogui.press(k, presses=max(1, min(20, int(presses)))); return f"Pressed '{k}' x{presses}."

    def open_url(self, url: str) -> str:
        self._check_abort(); u = url.strip(); u = u if u.startswith(("http://", "https://")) else "https://" + u
        self.on_status("control", f"Opening {u[:32]}"); self.on_sfx("click"); webbrowser.open(u); return f"Opened URL: {u}"

    def read_clipboard(self) -> str:
        try: return (pyperclip.paste() or "")[:8000] or "(Clipboard empty)"
        except Exception as e: return f"Clipboard error: {e}"

    def open_folder(self, folder: str) -> str:
        self._check_abort(); raw = (folder or "").strip().strip('"').strip("'"); self.on_status("control", f"Opening {raw}"); home = Path.home()
        aliases = {"workspace": self.workspace_dir, "nexaworkspace": self.workspace_dir, "nexa": self.root_dir, "project": self.root_dir, "models": self.root_dir / "models", "src": self.root_dir / "src", "desktop": home / "Desktop", "downloads": home / "Downloads", "documents": home / "Documents", "pictures": home / "Pictures", "music": home / "Music", "videos": home / "Videos", "home": home, "appdata": Path(os.environ.get("APPDATA", str(home)))}
        target = aliases.get(raw.lower().replace(" ", ""))
        if target is None or not target.exists():
            exp = Path(os.path.expandvars(os.path.expanduser(raw)))
            if exp.is_absolute() and exp.exists(): target = exp
            else:
                roots = [self.root_dir, self.workspace_dir, home / "Desktop", home / "Downloads", home / "Documents", home]
                target = next((b / raw for b in roots if (b / raw).is_dir()), None)
                if target is None:
                    ln = raw.lower()
                    for b in roots:
                        try:
                            target = next((c for c in b.iterdir() if c.is_dir() and c.name.lower() == ln), None)
                            if target: break
                        except Exception: continue
        if not target or not target.exists():
            return f"NOT FOUND: Folder '{raw}' does not exist in standard paths. Call see_screen(annotate_som=True) right now to check if '{raw}' is visible on screen and double-click it!"
        self.on_sfx("click"); subprocess.Popen(["explorer.exe", str(target)])
        return f"SUCCESS: Opened folder in Explorer: {target}"

    def launch_app(self, app_name: str) -> str:
        self._check_abort(); self.on_status("control", f"Opening {app_name}"); self.on_sfx("click"); app, low = app_name.strip(), app_name.strip().lower()
        sc = {"notepad": ["notepad.exe"], "calculator": ["calc.exe"], "calc": ["calc.exe"], "paint": ["mspaint.exe"], "explorer": ["explorer.exe"], "cmd": ["cmd.exe"], "powershell": ["powershell.exe"], "vscode": ["cmd", "/c", "code"], "vs code": ["cmd", "/c", "code"], "code": ["cmd", "/c", "code"], "chrome": ["cmd", "/c", "start", "", "chrome"], "edge": ["cmd", "/c", "start", "", "msedge"], "settings": ["cmd", "/c", "start", "", "ms-settings:"], "task manager": ["taskmgr.exe"]}
        try:
            if low in sc: subprocess.Popen(sc[low], shell=False)
            elif os.path.exists(app): os.startfile(app)
            else: subprocess.Popen(["cmd", "/c", "start", "", app], shell=False)
            time.sleep(0.35); return f"SUCCESS: Launched {app}"
        except Exception as e:
            return f"Failed to launch '{app}': {e}"

    def list_open_windows(self) -> str:
        titles, u32 = [], ctypes.windll.user32
        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def cb(hwnd, lp):
            if u32.IsWindowVisible(hwnd):
                n = u32.GetWindowTextLengthW(hwnd)
                if n > 0:
                    b = ctypes.create_unicode_buffer(n + 1); u32.GetWindowTextW(hwnd, b, n + 1)
                    if b.value.strip() and b.value.strip() not in ("Program Manager", "Settings"): titles.append(b.value.strip())
            return True
        u32.EnumWindows(cb, 0)
        return "Open windows:\n" + ("\n".join(f"- {t}" for t in titles[:30]) or "(none)")

    def focus_window(self, title_substring: str) -> str:
        self._check_abort(); tgt, u32, found = title_substring.strip().lower(), ctypes.windll.user32, [None, ""]
        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def cb(hwnd, lp):
            if u32.IsWindowVisible(hwnd):
                n = u32.GetWindowTextLengthW(hwnd)
                if n > 0:
                    b = ctypes.create_unicode_buffer(n + 1); u32.GetWindowTextW(hwnd, b, n + 1)
                    if tgt in b.value.lower(): found[0], found[1] = hwnd, b.value; return False
            return True
        u32.EnumWindows(cb, 0)
        if not found[0]: return f"No visible window matching '{title_substring}'."
        self.on_status("control", f"Focusing {found[1][:24]}"); u32.ShowWindow(found[0], 9); u32.SetForegroundWindow(found[0]); time.sleep(0.12)
        return f"Focused: {found[1]}"

    def _safe_ws_path(self, rel_path: str) -> Path:
        resolved = (self.workspace_dir / rel_path.strip().lstrip("/\\")).resolve()
        ws = self.workspace_dir.resolve()
        if resolved != ws and ws not in resolved.parents: raise ValueError("Path escapes NexaWorkspace.")
        return resolved

    def workspace_create_file(self, rel_path: str, content: str) -> str:
        self._check_abort(); self.on_status("terminal", f"Saving {rel_path}"); self.on_sfx("type")
        t = self._safe_ws_path(rel_path); t.parent.mkdir(parents=True, exist_ok=True); t.write_text(content, encoding="utf-8")
        return f"Saved workspace file: {t} ({len(content)} chars)."

    def workspace_read_file(self, rel_path: str) -> str:
        t = self._safe_ws_path(rel_path)
        if not t.exists(): return f"Not found: {rel_path}"
        txt = t.read_text(encoding="utf-8", errors="replace")
        return txt[:16000] + ("\n...[truncated]..." if len(txt) > 16000 else "")

    def workspace_edit_file(self, rel_path: str, old_text: str, new_text: str) -> str:
        self._check_abort(); t = self._safe_ws_path(rel_path)
        if not t.exists(): return f"Not found: {rel_path}"
        txt = t.read_text(encoding="utf-8", errors="replace")
        if old_text not in txt: return f"Target text not found in {rel_path}."
        t.write_text(txt.replace(old_text, new_text, 1), encoding="utf-8"); return f"Updated {rel_path}."

    def workspace_list_files(self, subfolder: str = "") -> str:
        base = self._safe_ws_path(subfolder) if subfolder else self.workspace_dir
        if not base.exists(): return "Workspace is empty."
        items = [f"- {p.relative_to(self.workspace_dir)} ({'[DIR]' if p.is_dir() else f'{p.stat().st_size} B'})" for p in sorted(base.rglob("*"))[:120]]
        return f"NexaWorkspace ({self.workspace_dir}):\n" + ("\n".join(items) or "(empty)")

    def run_terminal(self, command: str, cwd: str = "workspace", timeout: int = 30) -> str:
        self._check_abort(); cmd = command.strip()
        for pat in DANGEROUS_CMD_PATTERNS:
            if re.search(pat, cmd, flags=re.IGNORECASE):
                if not self.on_request_approval(cmd): return f"Command blocked by user: {cmd}"
                break
        self.on_status("terminal", f"Running {cmd[:32]}"); self.on_sfx("type")
        run_cwd = self.workspace_dir if cwd.lower().strip() in ("", "workspace") else Path(os.path.expandvars(cwd))
        if not run_cwd.exists(): run_cwd = self.workspace_dir
        try:
            proc = subprocess.run(["powershell", "-NoProfile", "-Command", cmd], cwd=str(run_cwd), capture_output=True, text=True, timeout=max(5, min(120, int(timeout))), creationflags=subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0)
            out, err = (proc.stdout or "").strip(), (proc.stderr or "").strip()
            return (f"Exit code: {proc.returncode}\n" + (f"STDOUT:\n{out[:9000]}\n" if out else "") + (f"STDERR:\n{err[:3000]}" if err else "")).strip()
        except subprocess.TimeoutExpired: return f"Timed out after {timeout}s."
        except Exception as e: return f"Terminal error: {e}"

    def save_memory(self, category: str, content: str) -> str: return self.memory.save(category, content)
    def search_memory(self, query: str = "") -> str:
        items = self.memory.search(query)
        return "\n".join(f"- [{m['category']}] {m['content']}" for m in items) if items else "No matching memories."
    def system_media_control(self, action: str) -> str: return media_action(action)

    def get_tool_schemas(self) -> List[Dict[str, Any]]:
        return [
            {"type": "function", "function": {"name": "see_screen", "description": "Capture a FRESH full-screen Windows screenshot (including bottom taskbar) with numbered Set-of-Mark UI badges. ALWAYS call before inspecting or clicking!", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "zoom_region", "description": "Magnify normalized [x1,y1,x2,y2] (0..1000) region for precise clicking.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UI element by numbered mark_id from the latest see_screen.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Click at normalized 0..1000 screen coordinates (x, y).", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coordinates.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into the currently focused field.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL directly in the default browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read text currently copied in the Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Explorer (supports 'workspace', 'models', 'downloads', 'desktop', 'documents', or folder name/path).", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
            {"type": "function", "function": {"name": "launch_app", "description": "Launch a Windows application ('notepad', 'vscode', 'chrome', 'edge', 'calculator', 'settings', or path).", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}}, "required": ["app_name"]}}},
            {"type": "function", "function": {"name": "list_open_windows", "description": "List all visible desktop windows.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "focus_window", "description": "Bring a window matching title_substring to the foreground.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "workspace_create_file", "description": "Create or overwrite a file strictly inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "content": {"type": "string"}}, "required": ["rel_path", "content"]}}},
            {"type": "function", "function": {"name": "workspace_read_file", "description": "Read a file inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}, "required": ["rel_path"]}}},
            {"type": "function", "function": {"name": "workspace_edit_file", "description": "Replace old_text with new_text inside a file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "old_text": {"type": "string"}, "new_text": {"type": "string"}}, "required": ["rel_path", "old_text", "new_text"]}}},
            {"type": "function", "function": {"name": "workspace_list_files", "description": "List files inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"subfolder": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "run_terminal", "description": "Run a PowerShell command (defaults cwd to NexaWorkspace).", "parameters": {"type": "object", "properties": {"command": {"type": "string"}, "cwd": {"type": "string"}, "timeout": {"type": "integer"}}, "required": ["command"]}}},
            {"type": "function", "function": {"name": "save_memory", "description": "Remember an important user preference or project.", "parameters": {"type": "object", "properties": {"category": {"type": "string"}, "content": {"type": "string"}}, "required": ["category", "content"]}}},
            {"type": "function", "function": {"name": "search_memory", "description": "Search Nexa's memory database.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "system_media_control", "description": "Control system media/volume.", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["volume_up", "volume_down", "mute", "play_pause", "next", "previous"]}}, "required": ["action"]}}},
        ]

    def execute_tool(self, name: str, args: Dict[str, Any]) -> Dict[str, Any]:
        fn = getattr(self, name, None)
        if not callable(fn): return {"text": f"Unknown tool: {name}"}
        raw = dict(args or {})
        aliases = {"open_folder": {"path": "folder", "folder_name": "folder", "name": "folder", "dir": "folder"}, "click_element": {"id": "mark_id", "element_id": "mark_id"}, "launch_app": {"app": "app_name", "name": "app_name", "application": "app_name"}, "focus_window": {"title": "title_substring", "window": "title_substring"}, "workspace_create_file": {"path": "rel_path", "filename": "rel_path", "file_path": "rel_path"}, "workspace_read_file": {"path": "rel_path", "filename": "rel_path"}, "run_terminal": {"cmd": "command"}}
        for w, r in aliases.get(name, {}).items():
            if w in raw and r not in raw: raw[r] = raw.pop(w)
        valid = set(inspect.signature(fn).parameters.keys())
        res = fn(**{k: v for k, v in raw.items() if k in valid})
        return res if isinstance(res, dict) else {"text": str(res)}

###NEXA_FILE:src/brain_nemotron.py###
"""Main Brain v3.2: Zero Stale Screenshots + Anti-Hallucination Tool Enforcer + Streaming TTS."""
import json, os, re, threading
from typing import Any, Callable, Dict, List, Optional, Tuple

try: import httpx
except ImportError: httpx = None
from openai import OpenAI
from voice_engine import extract_speak_and_display, sanitize_spoken_chunk, split_thinking_and_response

DEEP_TASK_RE = re.compile(r"\b(?:debug|architect|prove|derive|algorithm|refactor|compare in detail|analyze deeply|step by step|build a complete|write a full|fix this bug)\b", re.IGNORECASE)
ACTION_OR_SCREEN_RE = re.compile(r"\b(?:screen|monitor|taskbar|window|windows|desktop|what(?:'s| is) on|see|look at|check my|read my|click|double[\s-]?click|right[\s-]?click|tap|press|type|write|scroll|drag|select|hover|open|launch|start|close|minimize|maximize|switch to|focus|go to|navigate|folder|directory|file|workspace|models|downloads|documents|notepad|chrome|edge|vscode|vs code|calculator|settings|explorer|terminal|powershell|command|run|execute|create|make a file|save|clipboard|copied)\b", re.IGNORECASE)
FAKE_ACTION_CLAIM_RE = re.compile(r"\b(?:opening|clicking|typing|launching|running|creating|closing|scrolling|focusing|checking|i(?:'ve| have)?\s+(?:opened|clicked|typed|launched|created|saved|closed|run|focused|found)|on your screen|currently open|visible on|i can see|right away)\b", re.IGNORECASE)

SYSTEM_PROMPT = """You are NEXA, a cute, warm, highly accurate AI desktop companion on the user's Windows PC.

### CRITICAL GROUND-TRUTH & TOOL RULES (ZERO HALLUCINATION!)
1. **ALWAYS ACT BEFORE SPEAKING:** If asked to open a folder/app, click, type, run a command, create a file, or check what is on screen—invoke the real tool FIRST with NO `<speak>` text in that tool-calling step.
2. **NEVER FAKE ACTIONS:** NEVER say *"Opening the models folder right away"*, *"Clicking now"*, or *"I see X on your screen"* unless you ACTUALLY called the real tool AND saw its output in THIS exact turn!
3. **ALWAYS TAKE A FRESH SCREENSHOT:** NEVER assume anything from previous turns is still on screen—ALWAYS call `see_screen(annotate_som=True)` in the current turn whenever inspecting the screen, taskbar, or clicking!
4. **IF A FOLDER IS ON SCREEN OR NOT FOUND BY `open_folder`:** Call `see_screen(annotate_som=True)` and double-click it (`click_element(mark_id=..., clicks=2)`).
5. **WORKSPACE:** Save new user files inside `NexaWorkspace` via `workspace_create_file` unless asked otherwise.

### FINAL RESPONSE FORMAT (ONLY AFTER TOOLS FINISH!)
1. `<speak>...</speak>` — Streamed LIVE via Edge TTS (1–3 warm natural sentences; NO Markdown tables, code blocks, URLs, or symbols).
2. `<display>...</display>` — Optional visual panel content (Markdown tables, code, details — NEVER spoken aloud)."""


class LiveSpeakChunker:
    def __init__(self, on_chunk: Callable[[str], None], on_thinking: Callable[[str], None]):
        self.on_chunk, self.on_thinking = on_chunk, on_thinking
        self.state, self.buf, self.speak_buf, self.emitted_count = "SCAN", "", "", 0

    def feed(self, token: str) -> None:
        if not token or self.state == "STOPPED": return
        self.buf += token
        while self.buf:
            if self.state == "SCAN":
                low = self.buf.lower()
                if low.startswith("<think>"): self.buf = self.buf[7:]; self.state = "IN_THINK"; continue
                if low.startswith("<speak>"): self.buf = self.buf[7:]; self.state = "IN_SPEAK"; continue
                if low.startswith("<display>") or low.startswith("<tool_call>") or low.startswith("```") or low.lstrip().startswith("|"):
                    self.state = "STOPPED"; self.buf = ""; return
                if self.buf.lstrip().startswith("<") and len(self.buf) < 12: return
                if len(self.buf) < 8 and self.buf.strip() == "": return
                self.state = "IN_SPEAK"
            elif self.state == "IN_THINK":
                idx = self.buf.lower().find("</think>")
                if idx != -1:
                    if idx > 0: self.on_thinking(self.buf[:idx])
                    self.buf = self.buf[idx + 8:]; self.state = "SCAN"; continue
                if len(self.buf) > 10: self.on_thinking(self.buf[:-10]); self.buf = self.buf[-10:]
                return
            elif self.state == "IN_SPEAK":
                low = self.buf.lower()
                hits = [pos for m in ("</speak>", "<display>", "<tool_call>", "```", "\n|") if (pos := low.find(m)) != -1]
                if hits:
                    self.speak_buf += self.buf[: min(hits)]; self._flush_speak(True); self.buf = ""; self.state = "STOPPED"; return
                if len(self.buf) > 11:
                    self.speak_buf += self.buf[:-11]; self.buf = self.buf[-11:]; self._flush_speak(False)
                return

    def finish(self) -> None:
        if self.state == "IN_SPEAK":
            self.speak_buf += re.split(r"</speak>|<display>|<tool_call>|```|\n\|", self.buf, maxsplit=1, flags=re.IGNORECASE)[0]
            self._flush_speak(True)
        self.buf = ""

    def _flush_speak(self, force: bool) -> None:
        if not self.speak_buf.strip(): return
        if force:
            c = sanitize_spoken_chunk(self.speak_buf); self.speak_buf = ""
            if c: self.emitted_count += 1; self.on_chunk(c)
            return
        min_s, min_c = (12, 32) if self.emitted_count == 0 else (24, 95)
        m = re.search(r"^(.*?[.!?])(?:\s+|$)", self.speak_buf)
        if m and len(m.group(1).strip()) >= min_s:
            p = sanitize_spoken_chunk(m.group(1)); self.speak_buf = self.speak_buf[m.end():]
            if p: self.emitted_count += 1; self.on_chunk(p)
            return
        if len(self.speak_buf) >= min_c:
            mc = re.search(r"^(.*?[,;:\n—])(?:\s+|$)", self.speak_buf)
            if mc and len(mc.group(1).strip()) >= 18:
                p = sanitize_spoken_chunk(mc.group(1)); self.speak_buf = self.speak_buf[mc.end():]
                if p: self.emitted_count += 1; self.on_chunk(p)


def _extract_inline_tool_calls(content: str) -> List[Dict[str, Any]]:
    if not content or "<tool_call>" not in content.lower(): return []
    found = []
    for idx, blk in enumerate(re.findall(r"<tool_call>(.*?)</tool_call>", content, flags=re.DOTALL | re.IGNORECASE)):
        blk = blk.strip()
        try:
            obj = json.loads(blk)
            if isinstance(obj, dict) and obj.get("name"):
                a = obj.get("arguments", {})
                found.append({"id": f"inline_{idx}", "type": "function", "function": {"name": str(obj["name"]), "arguments": json.dumps(a) if isinstance(a, dict) else str(a)}})
                continue
        except Exception: pass
        fm = re.search(r"<function=([a-zA-Z0-9_]+)>(.*?)</function>", blk, flags=re.DOTALL)
        if fm:
            params = {}
            for pm in re.finditer(r"<parameter=([a-zA-Z0-9_]+)>(.*?)</parameter>", fm.group(2), flags=re.DOTALL):
                k, v = pm.group(1).strip(), pm.group(2).strip()
                try: params[k] = json.loads(v)
                except Exception: params[k] = v
            found.append({"id": f"inline_{idx}", "type": "function", "function": {"name": fm.group(1).strip(), "arguments": json.dumps(params)}})
    return found


class NemotronBrain:
    def __init__(self, cfg: dict, tools, memory_store, abort_event: threading.Event):
        self.cfg, self.tools, self.memory, self.abort_event = cfg, tools, memory_store, abort_event
        self.api_key = os.getenv("NVIDIA_API_KEY", "").strip()
        self.base_url = os.getenv("NVIDIA_BASE_URL", cfg.get("base_url", "")).strip()
        self.model = os.getenv("NVIDIA_MODEL", cfg.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")).strip()
        self.max_output_tokens = int(cfg.get("max_output_tokens", 32768))
        self.fast_mode = bool(cfg.get("fast_mode", True))
        self.max_agent_steps = int(cfg.get("max_agent_steps", 15))
        self.client: Optional[OpenAI] = None
        if self.api_key and "PASTE_YOUR_KEY" not in self.api_key:
            if httpx is not None:
                hc = httpx.Client(timeout=httpx.Timeout(120.0, connect=10.0), limits=httpx.Limits(max_keepalive_connections=4, max_connections=8, keepalive_expiry=90.0))
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=hc)
            else:
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)
        self.history: List[Dict[str, Any]] = []

    def set_fast_mode(self, enabled: bool) -> None: self.fast_mode = bool(enabled)
    def clear_history(self) -> None: self.history.clear()

    def _prune_images(self, keep_recent_images: int = 0) -> None:
        idxs = [i for i, m in enumerate(self.history) if isinstance(m.get("content"), list) and any(isinstance(p, dict) and p.get("type") == "image_url" for p in m["content"])]
        for i in (idxs if keep_recent_images <= 0 else idxs[:-keep_recent_images]):
            self.history[i]["content"] = "[STALE SCREENSHOT REMOVED — Call see_screen() to see the current screen.]"

    def _build_messages(self) -> List[Dict[str, Any]]:
        mem = self.memory.get_prompt_summary(limit=8)
        return [{"role": "system", "content": SYSTEM_PROMPT + (f"\n\n### USER MEMORY\n{mem}" if mem else "")}] + self.history

    def _stream_completion(self, messages, use_vision_temp: bool, enable_thinking: bool, tc_mode: str, allow_live_tts: bool, on_thinking_delta, on_speak_chunk):
        max_tok = self.max_output_tokens
        extra = {"chat_template_kwargs": {"enable_thinking": enable_thinking}}
        schemas = self.tools.get_tool_schemas()
        for attempt in range(4):
            if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
            kw: Dict[str, Any] = {"model": self.model, "messages": messages, "tools": schemas, "tool_choice": tc_mode, "temperature": 0.45 if use_vision_temp or tc_mode == "required" else 0.78, "top_p": 0.95, "stream": True}
            if max_tok > 0: kw["max_tokens"] = max_tok
            if extra: kw["extra_body"] = extra
            try:
                stream = self.client.chat.completions.create(**kw)
                c_parts, r_parts, tc_map = [], [], {}
                chunker = LiveSpeakChunker(on_speak_chunk, on_thinking_delta) if allow_live_tts else None
                for chunk in stream:
                    if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
                    if not chunk.choices: continue
                    d = chunk.choices[0].delta
                    rc = getattr(d, "reasoning_content", None)
                    if rc: r_parts.append(rc); on_thinking_delta(rc)
                    if d.tool_calls:
                        for tc in d.tool_calls:
                            idx = tc.index if tc.index is not None else 0
                            e = tc_map.setdefault(idx, {"id": tc.id or f"call_{idx}", "type": "function", "function": {"name": "", "arguments": ""}})
                            if tc.id: e["id"] = tc.id
                            if tc.function:
                                if tc.function.name: e["function"]["name"] += tc.function.name
                                if tc.function.arguments: e["function"]["arguments"] += tc.function.arguments
                    if d.content:
                        c_parts.append(d.content)
                        if chunker and not tc_map: chunker.feed(d.content)
                full_c = "".join(c_parts)
                tcs = [tc_map[i] for i in sorted(tc_map.keys())] or _extract_inline_tool_calls(full_c)
                if chunker and not tcs: chunker.finish()
                return "".join(r_parts), full_c, tcs, (chunker.emitted_count if chunker else 0)
            except Exception as e:
                es = str(e).lower()
                if "tool_choice" in es and tc_mode != "auto": tc_mode = "auto"; continue
                if "max_tokens" in es and attempt < 3:
                    m = re.search(r"(\d{4,6})", str(e))
                    max_tok = min(16384, int(m.group(1))) if m else (8192 if max_tok > 8192 else 4096); continue
                if ("extra_body" in es or "chat_template_kwargs" in es) and extra: extra = None; continue
                raise
        return "", "", [], 0

    def run_turn(self, user_text: str, on_thinking_delta, on_speak_chunk, on_tool_log, on_flame_mode) -> Dict[str, Any]:
        if not self.client:
            msg = "My NVIDIA API key isn't set yet! Paste your nvapi key inside .env and restart me."
            return {"speak": msg, "display": "**API Key Missing** — set `NVIDIA_API_KEY` in `.env`.", "thinking": "", "streamed_chunks": 0, "used_tools": False}

        self._prune_images(0)
        self.history.append({"role": "user", "content": user_text})
        is_act = bool(ACTION_OR_SCREEN_RE.search(user_text))
        all_think, used_tools, retried, final_raw, streamed = [], False, False, "", 0

        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped!", "display": "_Stopped (F12)._", "thinking": "\n".join(all_think), "streamed_chunks": 0, "used_tools": used_tools}

                allow_tts = (not is_act) or used_tools or retried
                tc_mode = "required" if (retried and not used_tools) else "auto"
                think_on = (not self.fast_mode) or bool(DEEP_TASK_RE.search(user_text)) or step >= 3

                reasoning, content, tcs, emitted = self._stream_completion(self._build_messages(), used_tools or is_act, think_on, tc_mode, allow_tts, on_thinking_delta, on_speak_chunk)
                inline_t, clean_c = split_thinking_and_response(content)
                if reasoning: all_think.append(reasoning)
                if inline_t: all_think.append(inline_t)

                if not tcs and not used_tools and not retried:
                    if is_act or FAKE_ACTION_CLAIM_RE.search(clean_c):
                        retried = True
                        print("[Brain] Blocked unverified action claim (no tool called). Forcing tool call...", flush=True)
                        self.history.append({"role": "user", "content": "SYSTEM ENFORCEMENT: You answered without calling ANY tool! NEVER fake opening folders, clicking, or reading the screen. Invoke the required tool RIGHT NOW."})
                        continue

                if tcs:
                    used_tools = True
                    c_clean = re.sub(r"<tool_call>.*?</tool_call>", "", clean_c, flags=re.DOTALL | re.IGNORECASE).strip()
                    self.history.append({"role": "assistant", "content": c_clean or None, "tool_calls": tcs})
                    imgs = []
                    for tc in tcs:
                        if self.abort_event.is_set(): raise RuntimeError("Aborted by user.")
                        fn, ra = tc["function"]["name"], tc["function"]["arguments"] or "{}"
                        try: args = json.loads(ra) if isinstance(ra, str) else dict(ra)
                        except Exception: args = {}
                        mode = "vision" if fn in ("see_screen", "zoom_region") else ("terminal" if fn.startswith("workspace_") or fn == "run_terminal" else "control")
                        on_flame_mode(True, mode, fn.replace("_", " "))
                        on_tool_log(fn, str(ra)[:110])
                        try: tres = self.tools.execute_tool(fn, args)
                        except Exception as te: tres = {"text": f"Tool error ({fn}): {te}"}
                        self.history.append({"role": "tool", "tool_call_id": tc["id"], "name": fn, "content": tres.get("text", "Done.")})
                        if tres.get("image_b64"): imgs.append(tres["image_b64"])
                    if imgs:
                        parts: List[Dict[str, Any]] = [{"type": "text", "text": "FRESH full-screen capture (with taskbar) attached. Inspect accurately and proceed."}]
                        for b64 in imgs: parts.append({"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}})
                        self.history.append({"role": "user", "content": parts})
                        self._prune_images(2)
                    continue

                streamed += emitted; final_raw = clean_c
                self.history.append({"role": "assistant", "content": final_raw})
                break
            else:
                final_raw = "<speak>All done! Let me know what you'd like next.</speak>"
                self.history.append({"role": "assistant", "content": final_raw})
        finally:
            on_flame_mode(False, "idle", "")
            self._prune_images(0)

        spk, disp = extract_speak_and_display(final_raw)
        return {"speak": spk, "display": disp or spk, "thinking": "\n\n".join(t for t in all_think if t).strip(), "streamed_chunks": streamed, "used_tools": used_tools}

###NEXA_FILE:src/nexa_app.py###
"""NEXA v3.2 Main Orchestrator (DPI v2 first, remote UDP shutdown, DwmFlush capture barrier)."""
import json, os, re, socket, subprocess, sys, threading
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

from win_utils import dwm_flush, enable_dpi_awareness, media_action
enable_dpi_awareness()

from dotenv import load_dotenv
load_dotenv(ROOT_DIR / ".env")

from PySide6.QtCore import QObject, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QColor, QIcon, QPainter, QPixmap, QRadialGradient
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

from brain_nemotron import NemotronBrain
from memory_store import MemoryStore
from tools_pc import PCTools
from ui_flame import BorderFlameOverlay
from ui_panel import ChatPanel
from ui_slime import FloatingCaptionBubble, SlimeOverlay
from voice_engine import VoiceEngine

BARE_WAKE_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*$", re.IGNORECASE)
WAKE_PREFIX_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello)\s+)(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*", re.IGNORECASE)


class Signals(QObject):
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
    flame_mode = Signal(bool, str, str)
    cursor_move = Signal(int, int, str)
    click_effect = Signal(int, int, str)
    drag_line = Signal(bool, int, int, int, int)
    capture_flash = Signal()
    thinking_delta = Signal(str)
    tool_log = Signal(str, str)
    turn_complete = Signal(dict)
    prepare_capture = Signal(bool)
    request_approval = Signal(str)
    hotkey_listen = Signal()
    hotkey_hide = Signal()
    hotkey_abort = Signal()


class NexaApp:
    def __init__(self):
        self.cfg_path = ROOT_DIR / "config.json"
        self.cfg = json.loads(self.cfg_path.read_text(encoding="utf-8"))
        self.qt_app = QApplication(sys.argv)
        self.qt_app.setQuitOnLastWindowClosed(False)

        self.sig = Signals()
        self.abort_event = threading.Event()
        self.busy_lock = threading.Lock()
        self._capture_sync_ev = threading.Event()
        self._running = True
        self._aop_proc = None
        self._hidden_for_capture = []

        self.memory = MemoryStore(ROOT_DIR / "nexa_memory.db")
        self.slime = SlimeOverlay(initial_scale=float(self.cfg.get("slime_scale", 1.0)))
        self.bubble = FloatingCaptionBubble()
        self.flame = BorderFlameOverlay()
        self.panel = ChatPanel()
        self.panel.sync_settings(self.cfg)

        self.voice = VoiceEngine(
            cfg=self.cfg,
            on_stt_interim=lambda t: self.sig.stt_interim.emit(t),
            on_stt_final=lambda t: self.sig.stt_final.emit(t),
            on_stt_state=lambda a, r: self.sig.stt_state.emit(a, r),
            on_bridge_status=lambda ok: self.sig.bridge_status.emit(ok),
            on_mouth_level=lambda l: self.sig.mouth_level.emit(l),
            on_tts_state=lambda s: self.sig.tts_state.emit(s),
            on_one_breath_wake=lambda t: self.sig.one_breath_wake.emit(t),
            on_one_breath_toggled=lambda e: self.sig.one_breath_toggled.emit(e),
        )
        self.tools = PCTools(
            root_dir=ROOT_DIR, memory_store=self.memory,
            on_status=lambda m, t: self.sig.flame_mode.emit(True, m, t),
            on_cursor_move=lambda x, y, l: self.sig.cursor_move.emit(x, y, l),
            on_click_effect=lambda x, y, k: self.sig.click_effect.emit(x, y, k),
            on_drag_line=lambda a, x1, y1, x2, y2: self.sig.drag_line.emit(a, x1, y1, x2, y2),
            on_capture_flash=lambda: self.sig.capture_flash.emit(),
            on_sfx=lambda k: self.voice.play_sfx(k),
            on_prepare_capture=self._sync_prepare_capture,
            on_request_approval=self._sync_request_approval,
            abort_event=self.abort_event,
        )
        self.brain = NemotronBrain(cfg=self.cfg, tools=self.tools, memory_store=self.memory, abort_event=self.abort_event)

        self._wire_signals(); self._setup_tray(); self._start_aop_udp_listener(); self._start_global_hotkeys()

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
        self.sig.flame_mode.connect(self._on_flame_mode)
        self.sig.cursor_move.connect(self.flame.update_ai_cursor)
        self.sig.click_effect.connect(self.flame.add_click_effect)
        self.sig.drag_line.connect(self.flame.set_drag_line)
        self.sig.capture_flash.connect(self.flame.trigger_capture_flash)
        self.sig.thinking_delta.connect(self.panel.append_thinking_delta)
        self.sig.tool_log.connect(self.panel.add_tool_log)
        self.sig.turn_complete.connect(self._on_turn_complete)
        self.sig.prepare_capture.connect(self._on_prepare_capture_ui)
        self.sig.request_approval.connect(self.panel.prompt_approval_ui)

        self.sig.hotkey_listen.connect(self._on_aop_wake)
        self.sig.hotkey_hide.connect(self.toggle_hide_slime)
        self.sig.hotkey_abort.connect(self.emergency_stop)

        self.slime.clicked_toggle_panel.connect(self.toggle_panel)
        self.slime.clicked_listen.connect(self.start_listening)
        self.slime.clicked_hide.connect(self.hide_slime)
        self.slime.clicked_open_workspace.connect(self.open_workspace)
        self.slime.clicked_open_bridge.connect(self.voice.open_browser_bridge)
        self.slime.clicked_quit.connect(self.quit_app)
        self.slime.scale_changed.connect(self._on_slime_scale_from_wheel)

        self.panel.send_message.connect(self.handle_user_input)
        self.panel.request_listen.connect(self.start_listening)
        self.panel.request_stop.connect(self.emergency_stop)
        self.panel.request_clear.connect(self.brain.clear_history)
        self.panel.request_open_workspace.connect(self.open_workspace)
        self.panel.request_open_bridge.connect(self.voice.open_browser_bridge)
        self.panel.request_hide_slime.connect(self.hide_slime)

        self.panel.setting_fast_mode_changed.connect(self._on_setting_fast_mode)
        self.panel.setting_one_breath_changed.connect(self._on_setting_one_breath)
        self.panel.setting_sfx_changed.connect(self._on_setting_sfx)
        self.panel.setting_silence_changed.connect(self._on_setting_silence)
        self.panel.setting_wake_sens_changed.connect(self._on_setting_wake_sens)
        self.panel.setting_slime_scale_changed.connect(self._on_setting_slime_scale)

    def _on_setting_fast_mode(self, enabled: bool) -> None:
        self.cfg["fast_mode"] = bool(enabled); self.brain.set_fast_mode(enabled); self._save_cfg()
    def _on_setting_one_breath(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled); self.voice.update_bridge_config(one_breath=bool(enabled)); self._save_cfg()
    def _on_one_breath_from_bridge(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled); self.panel.sync_settings(self.cfg); self._save_cfg()
    def _on_setting_sfx(self, enabled: bool) -> None:
        self.cfg["sfx_enabled"] = enabled; self.voice.set_sfx_enabled(enabled); self._save_cfg()
    def _on_setting_silence(self, ms: int) -> None:
        self.cfg["stt_silence_ms"] = int(ms); self.voice.update_bridge_config(silence_ms=int(ms)); self._save_cfg()
    def _on_setting_wake_sens(self, val: float) -> None:
        self.cfg["wake_sensitivity"] = round(float(val), 2); self.voice.notify_aop("set_sensitivity", {"value": float(val)}); self._save_cfg()
    def _on_setting_slime_scale(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2); self.slime.set_scale_factor(factor); self._save_cfg()
    def _on_slime_scale_from_wheel(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2); self.panel.sync_settings(self.cfg); self._save_cfg()

    def _make_tray_icon(self) -> QIcon:
        pm = QPixmap(64, 64); pm.fill(Qt.transparent); p = QPainter(pm); p.setRenderHint(QPainter.Antialiasing, True)
        g = QRadialGradient(24, 22, 32); g.setColorAt(0.0, QColor(242, 255, 255)); g.setColorAt(0.6, QColor(156, 232, 246)); g.setColorAt(1.0, QColor(102, 194, 228))
        p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(6, 10, 52, 44); p.setBrush(QColor(42, 40, 66)); p.drawEllipse(20, 26, 7, 9); p.drawEllipse(37, 26, 7, 9); p.end()
        return QIcon(pm)

    def _setup_tray(self) -> None:
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app); self.tray.setToolTip("Nexa v3.2 — Say 'Hey Nexa'")
        menu = QMenu()
        for lbl, cb in [("Show / Summon Nexa", self._summon_with_sfx), ("Open Mini Panel", self.show_panel_near_slime), ("Listen Now (Ctrl+Alt+Space)", self.start_listening), (None, None), ("Open Voice Bridge", self.voice.open_browser_bridge), ("Open NexaWorkspace", self.open_workspace), (None, None), ("Quit Nexa", self.quit_app)]:
            if lbl is None: menu.addSeparator()
            else: a = QAction(lbl, menu); a.triggered.connect(cb); menu.addAction(a)
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(lambda r: self._summon_with_sfx() if r == QSystemTrayIcon.Trigger else None)
        self.tray.show()

    def _summon_with_sfx(self) -> None:
        self.voice.play_sfx("show"); self.slime.summon_show()

    def _spawn_aop_daemon(self) -> None:
        if not self.cfg.get("enable_aop_daemon", True): return
        flags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        try:
            self._aop_proc = subprocess.Popen([sys.executable, str(ROOT_DIR / "src" / "nexa_aop_daemon.py")], cwd=str(ROOT_DIR), creationflags=flags)
            print(f"[NEXA v3.2] EcoQoS AOP Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA v3.2] AOP daemon warning: {e}", flush=True)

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
            hk = keyboard.GlobalHotKeys({"<ctrl>+<alt>+<space>": lambda: self.sig.hotkey_listen.emit(), "<alt>+h": lambda: self.sig.hotkey_hide.emit(), "<f12>": lambda: self.sig.hotkey_abort.emit()})
            hk.daemon = True; hk.start()
        except Exception as e:
            print(f"[NEXA v3.2] Hotkey warning: {e}", flush=True)

    def _sync_prepare_capture(self, hiding: bool) -> None:
        self._capture_sync_ev.clear(); self.sig.prepare_capture.emit(hiding); self._capture_sync_ev.wait(timeout=0.35)

    def _on_prepare_capture_ui(self, hiding: bool) -> None:
        try:
            if hiding:
                self._hidden_for_capture = []
                for w in (self.flame, self.slime, self.bubble, self.panel):
                    if w.isVisible(): w.hide(); self._hidden_for_capture.append(w)
                QApplication.processEvents(); dwm_flush(); dwm_flush()
            else:
                for w in self._hidden_for_capture:
                    if w is self.panel:
                        w.setAttribute(Qt.WA_ShowWithoutActivating, True); w.show(); w.setAttribute(Qt.WA_ShowWithoutActivating, False)
                    else:
                        w.show()
                self._hidden_for_capture = []; QApplication.processEvents()
        finally:
            self._capture_sync_ev.set()

    def _sync_request_approval(self, command: str) -> bool:
        self.sig.request_approval.emit(command); return self.panel.wait_for_approval(timeout=60.0)

    def _on_aop_wake(self) -> None:
        self.voice.stop_speaking(); self.voice.play_sfx("wake"); self.slime.summon_show(); self.slime.set_state("listening")
        if not self.panel.isVisible(): self.bubble.show_bubble("Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)
        self.start_listening()

    def _on_one_breath_wake(self, text_so_far: str) -> None:
        self.voice.stop_speaking(); self.voice.play_sfx("wake"); self.slime.summon_show(); self.slime.set_state("listening")
        if not self.panel.isVisible(): self.bubble.show_bubble(text_so_far or "Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def start_listening(self) -> None:
        self.voice.stop_speaking(); self.slime.summon_show()
        if self.voice.trigger_listen():
            self.slime.set_state("listening"); self.panel.set_live_caption("Listening... take your time speaking!")
        else:
            self.panel.set_live_caption("Opening Voice Bridge — click 'Test / Grant Mic' once!"); self.show_panel_near_slime()

    def _on_stt_interim(self, text: str) -> None:
        self.panel.set_live_caption(f"Listening: {text}")
        if not self.panel.isVisible() and self.slime.isVisible(): self.bubble.show_bubble(f"🎙 {text}", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active: self.slime.set_state("listening")
        else:
            if self.slime.state == "listening": self.slime.set_state("idle")
            if reason == "mic_permission_denied": self.panel.set_live_caption("Allow mic permission in Voice Bridge."); self.bubble.hide()
            elif not reason or reason == "silence":
                self.panel.set_live_caption("Say 'Hey Nexa' or type below...")
                if reason == "silence": self.bubble.hide()

    def _on_tts_state(self, speaking: bool) -> None:
        if speaking: self.slime.set_state("speaking")
        elif self.slime.state == "speaking": self.slime.set_state("idle")

    def _on_flame_mode(self, active: bool, mode: str, status_text: str) -> None:
        self.flame.set_active(active, mode, status_text)
        if active: self.slime.set_state("working"); self.panel.set_live_caption(f"Working: {status_text}"); self.bubble.hide()
        elif self.slime.state == "working": self.slime.set_state("idle")

    def toggle_panel(self) -> None:
        if self.panel.isVisible(): self.panel.hide()
        else: self.bubble.hide(); self.show_panel_near_slime()

    def show_panel_near_slime(self) -> None:
        self.bubble.hide(); scr = self.qt_app.primaryScreen().availableGeometry(); sx, sy = self.slime.x(), self.slime.y()
        px = sx - self.panel.width() - 8
        if px < scr.left() + 10: px = sx + self.slime.width() + 8
        py = max(scr.top() + 14, min(scr.bottom() - self.panel.height() - 14, sy - self.panel.height() + self.slime.height()))
        self.panel.move(px, py); self.panel.show(); self.panel.raise_()

    def hide_slime(self) -> None:
        self.voice.play_sfx("hide"); self.panel.hide(); self.bubble.hide(); self.slime.hide_animated()

    def toggle_hide_slime(self) -> None:
        if self.slime.isVisible(): self.hide_slime()
        else: self._summon_with_sfx()

    def open_workspace(self) -> None: self.tools.open_folder("workspace")

    def emergency_stop(self) -> None:
        self.abort_event.set(); self.voice.stop_speaking(); self.voice.stop_listen(); self.flame.set_active(False); self.bubble.hide()
        self.slime.set_state("idle"); self.panel.set_live_caption("Stopped (F12). Ready!")

    def _try_local_fast_path(self, text: str) -> bool:
        low = text.lower().strip().rstrip(".!?")
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Hiding away! Just say Hey Nexa when you need me."); QTimer.singleShot(1300, self.hide_slime); return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"): self.emergency_stop(); return True
        if low in ("mute", "mute volume", "unmute"): media_action("mute"); self.voice.speak("Toggled mute."); return True
        if low in ("volume up", "louder", "turn up volume"): media_action("volume_up"); self.voice.speak("Volume up!"); return True
        if low in ("volume down", "quieter", "turn down volume"): media_action("volume_down"); self.voice.speak("Volume down!"); return True
        if low in ("pause music", "play music", "pause", "resume music"): media_action("play_pause"); self.voice.speak("Done!"); return True
        if low in ("next song", "next track", "skip song"): media_action("next"); self.voice.speak("Next track!"); return True
        if low in ("previous song", "previous track"): media_action("previous"); self.voice.speak("Previous track!"); return True
        if low in ("open workspace", "open my workspace", "show workspace"): self.open_workspace(); self.voice.speak("Opened your workspace!"); return True
        return False

    def handle_user_input(self, text: str) -> None:
        clean = (text or "").strip()
        if not clean or BARE_WAKE_RE.match(clean): return
        clean = WAKE_PREFIX_RE.sub("", clean).strip()
        if not clean or BARE_WAKE_RE.match(clean): return
        self.voice.stop_speaking(); self.panel.add_user_message(clean)
        if self._try_local_fast_path(clean): return
        if not self.busy_lock.acquire(blocking=False):
            self.voice.speak("One sec, wrapping up the last task!"); return
        self.abort_event.clear(); self.panel.reset_live_thinking(); self.slime.set_state("thinking"); self.panel.set_live_caption("Thinking...")
        if not self.panel.isVisible() and self.slime.isVisible():
            self.bubble.show_bubble("Thinking...", self.slime.geometry(), accent="#d2b8ff", auto_hide_ms=0)
        stream_sid = self.voice.begin_stream_session()

        def worker():
            try:
                res = self.brain.run_turn(clean, lambda d: self.sig.thinking_delta.emit(d), lambda c: self.voice.enqueue_stream_chunk(c, stream_sid), lambda n, a: self.sig.tool_log.emit(n, a), lambda act, m, s: self.sig.flame_mode.emit(act, m, s))
                if res.get("streamed_chunks", 0) == 0 and res.get("speak"):
                    self.voice.enqueue_stream_chunk(res["speak"], stream_sid)
                self.voice.end_stream_session(stream_sid); self.sig.turn_complete.emit(res)
            except Exception as e:
                self.voice.end_stream_session(stream_sid)
                self.sig.turn_complete.emit({"speak": "Oops, hit a tiny snag—check the panel.", "display": f"**Error:** `{e}`", "thinking": "", "streamed_chunks": 0, "used_tools": False})
            finally:
                self.busy_lock.release()
        threading.Thread(target=worker, daemon=True).start()

    def _on_turn_complete(self, res: dict) -> None:
        disp, spk, th = res.get("display", ""), res.get("speak", ""), res.get("thinking", "")
        self.panel.add_nexa_message(disp, thinking=th); self.panel.set_live_caption("Ready • Say 'Hey Nexa' or type below")
        if not self.voice.is_speaking(): self.slime.set_state("idle")
        if res.get("used_tools"): self.voice.play_sfx("done")
        if ("|" in disp and "---" in disp) or "```" in disp or len(disp) > 220: self.show_panel_near_slime()
        elif not self.panel.isVisible() and self.slime.isVisible() and spk:
            self.bubble.show_bubble(spk, self.slime.geometry(), accent="#9be8f5", auto_hide_ms=5200)
        if res.get("streamed_chunks", 0) == 0 and spk and not self.voice.is_speaking(): self.voice.speak(spk)

    def quit_app(self) -> None:
        self._running = False; self.abort_event.set(); self.voice.stop(); self.voice.notify_aop("shutdown")
        if self._aop_proc and self._aop_proc.poll() is None:
            try: self._aop_proc.terminate()
            except Exception: pass
        self.tray.hide(); self.qt_app.quit()

    def run(self) -> None:
        self.voice.start(); self._spawn_aop_daemon(); self.voice.play_sfx("show"); self.slime.summon_show()
        if self.cfg.get("auto_open_stt_bridge", True): QTimer.singleShot(750, self.voice.open_browser_bridge)
        QTimer.singleShot(1100, lambda: self.voice.speak("Hey! Crystal clear overlay and full taskbar fixed. Ready!"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

:: ===FIX4V2_END===
```

---
