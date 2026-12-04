"""
NEXA v5.0 Clean Transparent Border Flame + Minimalist Click Animations ONLY!
- ZERO chasing cursor overlay and ZERO trailing lines (real OS Hardware Squishy Cursor Skin replaces it!)
- Non-fullscreen (height - 1) so Windows taskbar is ALWAYS 100% visible
- Explicit CompositionMode_Source -> Qt.transparent frame clear (zero ghosting!)
"""
import math, time
from typing import List, Tuple

from PySide6.QtCore import QPointF, QRect, QRectF, Qt, QTimer
from PySide6.QtGui import QBrush, QColor, QLinearGradient, QPainter, QPainterPath, QPen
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
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.WindowTransparentForInput)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)

        self.capture_excluded = False
        self.active = False; self.mode = "vision"; self.status_text = ""; self.t = 0.0; self.capture_flash = 0.0
        self.drag_active = False; self.drag_pts = (0.0, 0.0, 0.0, 0.0)
        self.effects: List[list] = []
        self.timer = QTimer(self); self.timer.timeout.connect(self._tick)

    def showEvent(self, event):
        super().showEvent(event); self.capture_excluded = exclude_from_capture(int(self.winId()))

    def _safe_rect(self) -> QRect:
        g = QApplication.primaryScreen().geometry()
        return QRect(g.left(), g.top(), g.width(), max(120, g.height() - 1))

    def _ensure_visible(self) -> None:
        r = self._safe_rect()
        if self.geometry() != r: self.setGeometry(r)
        if not self.isVisible(): self.show()
        if not self.timer.isActive(): self.timer.start(22)

    def _phys_to_local(self, phys_x: int, phys_y: int) -> Tuple[float, float]:
        g = QApplication.primaryScreen().geometry(); dpr = self.devicePixelRatioF() or 1.0
        return (phys_x / dpr) - g.left(), (phys_y / dpr) - g.top()

    def set_active(self, active: bool, mode: str = "vision", status_text: str = "") -> None:
        self.mode = mode if mode in FLAME_COLORS else "vision"
        self.status_text = status_text if active else ""; self.active = active
        if active: self._ensure_visible()
        elif self.isVisible(): self.update()

    def trigger_capture_flash(self) -> None:
        self.capture_flash = 1.0; self._ensure_visible()

    def set_drag_line(self, active: bool, x1: int, y1: int, x2: int, y2: int) -> None:
        self.drag_active = active
        if active:
            lx1, ly1 = self._phys_to_local(x1, y1); lx2, ly2 = self._phys_to_local(x2, y2)
            self.drag_pts = (lx1, ly1, lx2, ly2); self._ensure_visible()

    def add_click_effect(self, phys_x: int, phys_y: int, kind: str = "left") -> None:
        lx, ly = self._phys_to_local(phys_x, phys_y)
        self.effects.append([lx, ly, 0.0, kind]); self._ensure_visible()

    def _tick(self) -> None:
        self.t += 0.072
        if self.capture_flash > 0: self.capture_flash = max(0.0, self.capture_flash - 0.15)
        self.effects = [[e[0], e[1], e[2] + (0.075 if e[3] == "double" else 0.090), e[3]] for e in self.effects if e[2] + (0.075 if e[3] == "double" else 0.090) < 1.0]
        if not self.active and not self.effects and self.capture_flash <= 0.01 and not self.drag_active:
            self.timer.stop(); self.repaint(); self.hide(); return
        self.update()

    def _draw_edge(self, p: QPainter, side: str, w: int, h: int, col: QColor, depth: float, speed: float, phase: float, alpha: int) -> None:
        path = QPainterPath(); pts: List[QPointF] = []; step = 48
        def wh(pos: float, length: float) -> float:
            env = 0.55 + 0.45 * math.sin(math.pi * (pos / max(1.0, length)))
            return max(2.5, depth * env * (0.62 + 0.24 * math.sin(pos * 0.012 + self.t * speed + phase) + 0.14 * math.cos(pos * 0.025 - self.t * speed * 1.4 + phase)))
        if side == "top":
            path.moveTo(0, 0)
            for x in range(0, w + step, step): xx = min(w, x); pts.append(QPointF(xx, wh(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1): path.quadTo(pts[i], QPointF((pts[i].x() + pts[i+1].x()) / 2, (pts[i].y() + pts[i+1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, 0); path.closeSubpath(); grad = QLinearGradient(0, 0, 0, depth * 1.15)
        elif side == "bottom":
            path.moveTo(0, h)
            for x in range(0, w + step, step): xx = min(w, x); pts.append(QPointF(xx, h - wh(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1): path.quadTo(pts[i], QPointF((pts[i].x() + pts[i+1].x()) / 2, (pts[i].y() + pts[i+1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath(); grad = QLinearGradient(0, h, 0, h - depth * 1.15)
        elif side == "left":
            path.moveTo(0, 0)
            for y in range(0, h + step, step): yy = min(h, y); pts.append(QPointF(wh(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1): path.quadTo(pts[i], QPointF((pts[i].x() + pts[i+1].x()) / 2, (pts[i].y() + pts[i+1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(0, h); path.closeSubpath(); grad = QLinearGradient(0, 0, depth * 1.15, 0)
        else:
            path.moveTo(w, 0)
            for y in range(0, h + step, step): yy = min(h, y); pts.append(QPointF(w - wh(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1): path.quadTo(pts[i], QPointF((pts[i].x() + pts[i+1].x()) / 2, (pts[i].y() + pts[i+1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath(); grad = QLinearGradient(w, 0, w - depth * 1.15, 0)
        grad.setColorAt(0.0, QColor(col.red(), col.green(), col.blue(), alpha))
        grad.setColorAt(0.45, QColor(col.red(), col.green(), col.blue(), int(alpha * 0.36)))
        grad.setColorAt(1.0, QColor(col.red(), col.green(), col.blue(), 0))
        p.setPen(Qt.NoPen); p.setBrush(QBrush(grad)); p.drawPath(path)

    def paintEvent(self, event):
        p = QPainter(self)
        p.setCompositionMode(QPainter.CompositionMode_Source); p.fillRect(self.rect(), Qt.transparent)
        p.setCompositionMode(QPainter.CompositionMode_SourceOver); p.setRenderHint(QPainter.Antialiasing, True)
        w, h = self.width(), self.height()
        c1, c2 = FLAME_COLORS.get(self.mode, FLAME_COLORS["vision"])

        if self.active:
            pulse = 0.85 + 0.15 * math.sin(self.t * 2.0)
            self._draw_edge(p, "top", w, h, c1, 21.0, 2.4, 0.0, int(138 * pulse))
            self._draw_edge(p, "bottom", w, h, c2, 15.0, 2.5, 1.8, int(128 * pulse))
            self._draw_edge(p, "left", w, h, c2, 19.0, 2.3, 3.1, int(134 * pulse))
            self._draw_edge(p, "right", w, h, c1, 19.0, 2.6, 4.4, int(134 * pulse))
            self._draw_edge(p, "top", w, h, c2, 6.0, 3.8, 1.1, int(108 * pulse))
            self._draw_edge(p, "bottom", w, h, c1, 4.0, 3.9, 2.7, int(92 * pulse))
            self._draw_edge(p, "left", w, h, c1, 5.5, 3.6, 0.5, int(102 * pulse))
            self._draw_edge(p, "right", w, h, c2, 5.5, 3.8, 3.9, int(102 * pulse))

            if self.status_text:
                txt = f"  ● Nexa · {self.status_text}   F12 stop  "
                f = p.font(); f.setPointSize(8.5); f.setBold(True); p.setFont(f)
                pw = min(w - 100, p.fontMetrics().horizontalAdvance(txt) + 22)
                pr = QRectF((w - pw) / 2, 10, pw, 25)
                p.setBrush(QColor(20, 22, 34, 205)); p.setPen(QPen(QColor(c1.red(), c1.green(), c1.blue(), 145), 1.0)); p.drawRoundedRect(pr, 12.5, 12.5)
                p.setPen(QColor(244, 248, 255, 240)); p.drawText(pr, Qt.AlignCenter, txt)

        if self.capture_flash > 0.01:
            fa = int(self.capture_flash * 68)
            self._draw_edge(p, "top", w, h, QColor(240, 252, 255), 16.0, 4.0, 0.0, fa)
            self._draw_edge(p, "bottom", w, h, QColor(240, 252, 255), 9.0, 4.0, 1.0, fa)

        if self.drag_active:
            x1, y1, x2, y2 = self.drag_pts
            p.setPen(QPen(QColor(255, 178, 148, 175), 1.8, Qt.DashLine, Qt.RoundCap)); p.drawLine(QPointF(x1, y1), QPointF(x2, y2))

        for rx, ry, prog, kind in self.effects:
            ease = 1.0 - (1.0 - prog) ** 2.4; alpha = int((1.0 - prog) * 235)
            if kind == "left":
                rad = 4.0 + ease * 20.0
                p.setBrush(QColor(148, 240, 216, int(alpha * 0.16))); p.setPen(QPen(QColor(148, 240, 216, alpha), 2.0))
                p.drawEllipse(QPointF(rx, ry), rad, rad)
            elif kind == "double":
                p.setBrush(Qt.NoBrush); p.setPen(QPen(QColor(136, 224, 255, alpha), 2.0))
                p.drawEllipse(QPointF(rx, ry), 4.0 + ease * 24.0, 4.0 + ease * 24.0)
                if prog > 0.20:
                    p2 = min(1.0, (prog - 0.20) / 0.80); e2 = 1.0 - (1.0 - p2) ** 2.2
                    p.setPen(QPen(QColor(255, 178, 214, int((1.0 - p2) * 235)), 1.9))
                    p.drawEllipse(QPointF(rx, ry), 3.0 + e2 * 17.0, 3.0 + e2 * 17.0)
                f = p.font(); f.setPointSize(8); f.setBold(True); p.setFont(f)
                p.setPen(QColor(242, 250, 255, alpha)); p.drawText(QPointF(rx + 10, ry - 8 - ease * 5), "2×")
            elif kind == "right":
                rad = 5.0 + ease * 20.0; rect = QRectF(rx - rad, ry - rad, rad * 2, rad * 2)
                p.setBrush(Qt.NoBrush); p.setPen(QPen(QColor(255, 206, 146, alpha), 2.1, Qt.SolidLine, Qt.RoundCap))
                for k in range(4): p.drawArc(rect, int((k * 90 + prog * 70.0) * 16), int(48 * 16))

