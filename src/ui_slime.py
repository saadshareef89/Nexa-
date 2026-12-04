"""
NEXA v5.0 Cute Compact Mochi-Slime:
- VERTICAL 2-EYE SIDE-BORDER PEEK! Stuck flat vertically onto Left/Right edge showing BOTH cute glossy eyes & blush (NO cut-off half-smile!)
- Drag-and-Drop files/images/PDFs straight onto the slime!
- Crisp transparent frame clear + scroll-wheel resize + 50 FPS lip-sync mouth
"""
import math, random, time
from typing import Any, Dict, List, Optional

from PySide6.QtCore import QPoint, QPointF, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QBrush, QColor, QCursor, QPainter, QPainterPath, QPen, QRadialGradient
from PySide6.QtWidgets import QApplication, QMenu, QWidget

from win_utils import exclude_from_capture


STATE_PALETTES = {
    "mapping": (QColor(245,255,240), QColor(162,224,189), QColor(81,157,146)),
    "idle":      (QColor(246, 255, 255, 248), QColor(156, 232, 246, 234), QColor(102, 194, 228, 225)),
    "listening": (QColor(242, 255, 248, 250), QColor(142, 240, 192, 238), QColor(82, 200, 152, 228)),
    "thinking":  (QColor(250, 245, 255, 250), QColor(212, 186, 255, 238), QColor(162, 130, 240, 228)),
    "speaking":  (QColor(255, 246, 252, 250), QColor(166, 230, 255, 240), QColor(126, 178, 248, 228)),
    "working":   (QColor(255, 248, 238, 250), QColor(255, 192, 154, 238), QColor(246, 140, 148, 228)),
    "sleepy":    (QColor(245, 248, 255, 242), QColor(186, 202, 242, 225), QColor(142, 162, 218, 215)),
}


class SlimeOverlay(QWidget):
    relocated = Signal()

    def moveEvent(self, event):
        super().moveEvent(event)
        self.relocated.emit()

    clicked_toggle_panel = Signal()
    clicked_listen = Signal()
    clicked_snip = Signal()
    clicked_hide = Signal()
    clicked_open_workspace = Signal()
    clicked_toggle_bridge = Signal()
    clicked_quit = Signal()
    scale_changed = Signal(float)
    docked_to_edge = Signal(str)
    file_dropped = Signal(str)

    def __init__(self, initial_scale: float = 1.0):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setMouseTracking(True)
        self.setAcceptDrops(True)

        self.user_scale = max(0.72, min(1.38, float(initial_scale)))
        self._apply_canvas_size()
        scr = QApplication.primaryScreen().availableGeometry()
        self.move(scr.right() - self.width() - 18, scr.bottom() - self.height() - 18)

        self.capture_excluded = False
        self.state = "idle"
        self.mouth_level = 0.0; self.target_mouth = 0.0
        self.scale_anim = 0.02; self.target_scale = 1.0; self.hiding_out = False
        self.dock_edge: Optional[str] = None; self.peek_progress = 0.0; self.dock_ready_ts = 0.0

        self.n_nodes = 16; self.base_radius = 29.0
        self.offsets = [0.0] * self.n_nodes; self.vels = [0.0] * self.n_nodes
        self.dragging = False; self.drag_offset = QPoint(); self.drag_start_pos = QPoint(); self.last_win_pos = self.pos()
        self.vx = 0.0; self.vy = 0.0; self.stretch_x = 0.0; self.stretch_y = 0.0
        self.t = 0.0; self.last_active_ts = time.time(); self.blink_timer = 2.5; self.blink_progress = 0.0
        self.happy_until = 0.0; self.hovering = False; self.hover_alpha = 0.0
        self.particles: List[List[float]] = []; self.eye_look_x = 0.0; self.eye_look_y = 0.0
        self.swarm_agents: List[Dict[str, Any]] = []
        self._swarm_active = False
        self._swarm_pop = 0.0

        self._update_pill_rects()
        self.timer = QTimer(self); self.timer.timeout.connect(self._tick); self.timer.start(22)

    def _apply_canvas_size(self) -> None:
        self.resize(int(130 * self.user_scale), int(138 * self.user_scale))
        self._update_pill_rects()

    def _update_pill_rects(self) -> None:
        cx, y = self.width() / 2.0, self.height() - 25.0
        self._btn_panel = QRectF(cx - 42, y, 24, 21)
        self._btn_mic = QRectF(cx - 12, y, 24, 21)
        self._btn_hide = QRectF(cx + 18, y, 24, 21)

    def set_scale_factor(self, factor: float) -> None:
        clamped = round(max(0.72, min(1.38, float(factor))), 2)
        if abs(clamped - self.user_scale) < 0.01: return
        center = self.geometry().center()
        self.user_scale = clamped; self._apply_canvas_size()
        self.move(center.x() - self.width() // 2, center.y() - self.height() // 2)
        if self.dock_edge: self._snap_to_dock_edge(self.dock_edge)
        self.impulse_jiggle(4.2); self.update()

    def showEvent(self, event):
        super().showEvent(event); self.capture_excluded = exclude_from_capture(int(self.winId()))

    def dragEnterEvent(self, event):
        if event.mimeData().hasUrls():
            event.acceptProposedAction(); self.trigger_happy(0.8)

    def dropEvent(self, event):
        for url in event.mimeData().urls():
            p = url.toLocalFile()
            if p:
                self.trigger_happy(1.2)
                self.file_dropped.emit(p)
                break

    def set_state(self, state: str) -> None:
        if state in STATE_PALETTES:
            self.state = state; self.last_active_ts = time.time()
            if state in ("listening", "working", "thinking", "speaking"): self.dock_ready_ts = time.time() + 2.8
            if state in ("listening", "working"): self.impulse_jiggle(4.5)
            self._adjust_fps()

    def set_mouth_level(self, level: float) -> None:
        self.target_mouth = max(0.0, min(1.0, float(level)))
        if self.target_mouth > 0.02:
            self.last_active_ts = time.time(); self.dock_ready_ts = time.time() + 2.5
            if self.state in ("idle", "sleepy"): self.state = "speaking"

    def trigger_happy(self, duration: float = 1.45) -> None:
        self.last_active_ts = time.time(); self.happy_until = time.time() + duration
        self.impulse_jiggle(6.8); self._spawn_particles(6)

    def set_swarm_progress(self, agents: List[Dict[str, Any]], active: bool) -> None:
        self.swarm_agents = list(agents or [])[:5]
        self._swarm_active = bool(active)
        if active:
            self.last_active_ts = time.time()
            self.dock_ready_ts = time.time() + 3.0
            self.impulse_jiggle(4.8)
        self._adjust_fps(); self.update()

    def impulse_jiggle(self, strength: float = 5.5) -> None:
        for i in range(self.n_nodes):
            self.vels[i] += (1.0 if i % 2 == 0 else -0.82) * strength * random.uniform(0.72, 1.28)

    def summon_show(self) -> None:
        self.last_active_ts = time.time(); self.dock_ready_ts = time.time() + 3.0
        self.hiding_out = False; self.target_scale = 1.0
        if not self.isVisible(): self.scale_anim = 0.05; self.show()
        self.raise_(); self.trigger_happy(1.3)
        if not self.timer.isActive(): self.timer.start(22)

    def hide_animated(self) -> None:
        self.hiding_out = True; self.target_scale = 0.0; self.impulse_jiggle(5.0)

    def dock_to_edge(self, edge: str) -> None:
        if edge in ("left", "right", "top", "bottom"):
            self._snap_to_dock_edge(edge)

    def _snap_to_dock_edge(self, edge: str) -> None:
        scr = QApplication.primaryScreen().availableGeometry()
        self.dock_edge = edge; self.dock_ready_ts = time.time() + 0.45
        if edge == "left": self.move(scr.left(), max(scr.top(), min(scr.bottom() - self.height(), self.y())))
        elif edge == "right": self.move(scr.right() - self.width() + 1, max(scr.top(), min(scr.bottom() - self.height(), self.y())))
        elif edge == "top": self.move(max(scr.left(), min(scr.right() - self.width(), self.x())), scr.top())
        elif edge == "bottom": self.move(max(scr.left(), min(scr.right() - self.width(), self.x())), scr.bottom() - self.height() + 1)
        self.vx = 0.0; self.vy = 0.0; self.impulse_jiggle(6.8); self.docked_to_edge.emit(edge)

    def _check_edge_dock(self) -> None:
        scr = QApplication.primaryScreen().availableGeometry()
        cx, cy = self.x() + self.width() // 2, self.y() + int(self.height() * 0.45)
        m = int(42 * self.user_scale)
        if cx <= scr.left() + m: self._snap_to_dock_edge("left")
        elif cx >= scr.right() - m: self._snap_to_dock_edge("right")
        elif cy <= scr.top() + m: self._snap_to_dock_edge("top")
        elif cy >= scr.bottom() - m: self._snap_to_dock_edge("bottom")
        else: self.dock_edge = None

    def _adjust_fps(self) -> None:
        active = (
            self.dragging or self.hovering or self.state not in ("idle", "sleepy")
            or self.mouth_level > 0.02 or abs(self.vx) > 0.25 or abs(self.vy) > 0.25
            or time.time() < self.happy_until or len(self.particles) > 0
            or abs(self.scale_anim - self.target_scale) > 0.02 or (0.01 < self.peek_progress < 0.99)
        )
        iv = 20 if active else 45
        if self.timer.interval() != iv: self.timer.setInterval(iv)

    def _spawn_particles(self, count: int = 5) -> None:
        cx, cy = self.width() / 2.0, self.height() * 0.45
        for i in range(count):
            ang, spd = random.uniform(0, math.tau), random.uniform(0.9, 2.2)
            self.particles.append([cx + math.cos(ang) * 20 * self.user_scale, cy + math.sin(ang) * 18 * self.user_scale, math.cos(ang) * spd, math.sin(ang) * spd - 1.0, 1.0, random.uniform(2.6, 4.6), i % 2])

    def _tick(self) -> None:
        dt = 0.032; self.t += dt; now = time.time()
        self.scale_anim += (self.target_scale - self.scale_anim) * 0.25
        if self.hiding_out and self.scale_anim < 0.05: self.hide(); self.timer.stop(); return
        self.mouth_level += (self.target_mouth - self.mouth_level) * 0.45
        if self.mouth_level < 0.008: self.mouth_level = 0.0
        self.hover_alpha += ((1.0 if (self.hovering and self.peek_progress < 0.4) else 0.0) - self.hover_alpha) * 0.24

        should_peek = self.dock_edge is not None and not self.dragging and not self.hovering and self.state in ("idle", "sleepy") and self.mouth_level < 0.02 and now >= self.dock_ready_ts
        tp = 1.0 if should_peek else 0.0
        self.peek_progress += (tp - self.peek_progress) * 0.17
        if abs(tp - self.peek_progress) < 0.008: self.peek_progress = tp

        if self.state == "idle" and not self.hovering and not self.dragging and self.dock_edge is None and now - self.last_active_ts > 45.0:
            self.state = "sleepy"
        elif self.state == "sleepy" and (self.hovering or self.dragging):
            self.state = "idle"; self.trigger_happy(0.9)

        if not self.dragging and self.dock_edge is None and (abs(self.vx) > 0.2 or abs(self.vy) > 0.2):
            scr = QApplication.primaryScreen().availableGeometry()
            nx, ny = self.x() + int(self.vx), self.y() + int(self.vy)
            if nx <= scr.left() - 6: self.move(scr.left(), ny); self._snap_to_dock_edge("left")
            elif nx + self.width() >= scr.right() + 6: self.move(scr.right() - self.width() + 1, ny); self._snap_to_dock_edge("right")
            elif ny <= scr.top() - 6: self.move(nx, scr.top()); self._snap_to_dock_edge("top")
            elif ny + self.height() >= scr.bottom() + 6: self.move(nx, scr.bottom() - self.height() + 1); self._snap_to_dock_edge("bottom")
            else: self.move(nx, ny); self.vx *= 0.85; self.vy *= 0.85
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
        self.eye_look_x += ((dx / dist) * min(3.4, dist / 52.0) - self.eye_look_x) * 0.2
        self.eye_look_y += ((dy / dist) * min(3.4, dist / 52.0) - self.eye_look_y) * 0.2
        self.blink_timer -= dt
        if self.blink_timer <= 0: self.blink_progress = 1.0; self.blink_timer = random.uniform(2.8, 5.2)
        if self.blink_progress > 0: self.blink_progress = max(0.0, self.blink_progress - 0.19)
        self.particles = [[pt[0] + pt[2], pt[1] + pt[3], pt[2], pt[3] - 0.02, pt[4] - 0.045, pt[5], pt[6]] for pt in self.particles if pt[4] > 0.05]
        self._swarm_pop += ((1.0 if self._swarm_active else 0.0) - self._swarm_pop) * 0.18
        self._adjust_fps(); self.update()

    def _build_mochi_path(self, cx: float, cy: float, sc: float, pk: float) -> QPainterPath:
        pts: List[QPointF] = []
        breathe = 1.0 + 0.038 * math.sin(self.t * 2.7) + 0.050 * self.mouth_level
        inv_b = 1.0 / breathe
        w, h = float(self.width()), float(self.height())

        # Vertically elongated cute sticky silhouette when docked on Left/Right edges!
        v_stretch = 1.0 + (0.28 * pk if self.dock_edge in ("left", "right") else 0.0)
        h_stretch = 1.0 + (0.24 * pk if self.dock_edge in ("top", "bottom") else 0.0)

        for i in range(self.n_nodes):
            ang = (i / self.n_nodes) * math.tau; ca, sa = math.cos(ang), math.sin(ang)
            rx = (self.base_radius * breathe * h_stretch * (1.06 if sa > 0.1 else 0.98) + self.offsets[i] * 0.68) * sc
            ry = (self.base_radius * inv_b * v_stretch * (0.94 if sa > 0.25 else 0.98) + self.offsets[i] * 0.68) * sc
            px = cx + ca * rx - self.stretch_x * (0.42 if ca * self.stretch_x < 0 else -0.14) * self.user_scale
            py = cy + sa * ry - self.stretch_y * (0.42 if sa * self.stretch_y < 0 else -0.14) * self.user_scale
            if pk > 0.05 and self.dock_edge:
                if self.dock_edge == "left": px = max(0.5, px)
                elif self.dock_edge == "right": px = min(w - 0.5, px)
                elif self.dock_edge == "top": py = max(0.5, py)
                elif self.dock_edge == "bottom": py = min(h - 0.5, py)
            pts.append(QPointF(px, py))

        path = QPainterPath(); n = len(pts)
        path.moveTo(QPointF((pts[-1].x() + pts[0].x()) / 2, (pts[-1].y() + pts[0].y()) / 2))
        for i in range(n):
            p0, p1 = pts[i], pts[(i + 1) % n]
            path.quadTo(p0, QPointF((p0.x() + p1.x()) / 2, (p0.y() + p1.y()) / 2))
        path.closeSubpath()
        return path

    def _draw_eye(self, p: QPainter, ex: float, ey: float, sc: float, is_happy: bool, big: bool = False) -> None:
        m = 1.08 if big else 1.0
        if is_happy:
            p.setPen(QPen(QColor(46, 44, 68, 235), 2.0 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            arc = QPainterPath(); arc.moveTo(ex - 4.0 * sc * m, ey + 1.4 * sc); arc.quadTo(ex, ey - 4.4 * sc * m, ex + 4.0 * sc * m, ey + 1.4 * sc); p.drawPath(arc)
        elif self.blink_progress > 0.35:
            p.setPen(QPen(QColor(46, 44, 68, 225), 1.9 * sc, Qt.SolidLine, Qt.RoundCap))
            p.drawLine(QPointF(ex - 3.6 * sc * m, ey), QPointF(ex + 3.6 * sc * m, ey))
        else:
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(42, 40, 66, 244)); p.drawEllipse(QPointF(ex, ey), 3.5 * sc * m, 4.3 * sc * m)
            p.setBrush(QColor(255, 255, 255, 252)); p.drawEllipse(QPointF(ex - 1.1 * sc * m, ey - 1.5 * sc * m), 1.45 * sc * m, 1.55 * sc * m)
            p.drawEllipse(QPointF(ex + 1.15 * sc * m, ey + 1.2 * sc * m), 0.68 * sc * m, 0.68 * sc * m)

    def paintEvent(self, event):
        p = QPainter(self)
        p.setCompositionMode(QPainter.CompositionMode_Source); p.fillRect(self.rect(), Qt.transparent)
        p.setCompositionMode(QPainter.CompositionMode_SourceOver); p.setRenderHint(QPainter.Antialiasing, True)

        w, h = float(self.width()), float(self.height())
        sc = max(0.01, self.scale_anim) * self.user_scale
        pk = self.peek_progress
        bob = math.sin(self.t * 2.4) * 2.2 * self.user_scale * (1.0 - pk * 0.7)

        base_cx, base_cy = w / 2.0, h * 0.45 + bob
        cx, cy = base_cx, base_cy
        if pk > 0.005 and self.dock_edge:
            if self.dock_edge == "left":    cx = base_cx * (1.0 - pk) + (6.0 * sc) * pk
            elif self.dock_edge == "right": cx = base_cx * (1.0 - pk) + (w - 6.0 * sc) * pk
            elif self.dock_edge == "top":   cy = base_cy * (1.0 - pk) + (6.0 * sc) * pk
            elif self.dock_edge == "bottom": cy = base_cy * (1.0 - pk) + (h - 6.0 * sc) * pk

        c_hi, c_mid, c_deep = STATE_PALETTES.get(self.state, STATE_PALETTES["idle"])
        aura_r = (39.0 + 8.0 * self.mouth_level + 2.5 * math.sin(self.t * 3.0)) * sc
        aura = QRadialGradient(cx, cy, aura_r)
        aura.setColorAt(0.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 86))
        aura.setColorAt(0.65, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 28))
        aura.setColorAt(1.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 0))
        p.setPen(Qt.NoPen); p.setBrush(QBrush(aura)); p.drawEllipse(QPointF(cx, cy), aura_r, aura_r)

        if self.state == "listening":
            prog = (self.t * 0.85) % 1.0
            p.setPen(QPen(QColor(142, 240, 192, int((1.0 - prog) * 145)), 1.8)); p.setBrush(Qt.NoBrush)
            p.drawEllipse(QPointF(cx, cy), (30.0 + prog * 22.0) * sc, (30.0 + prog * 22.0) * sc)

        mochi = self._build_mochi_path(cx, cy, sc, pk)
        grad = QRadialGradient(cx - 8 * sc, cy - 10 * sc, 42 * sc)
        grad.setColorAt(0.0, c_hi); grad.setColorAt(0.58, c_mid); grad.setColorAt(1.0, c_deep)
        p.setBrush(QBrush(grad)); p.setPen(QPen(QColor(255, 255, 255, 175), 1.4)); p.drawPath(mochi)

        # Glossy jelly shine
        p.setPen(Qt.NoPen); p.setBrush(QColor(255, 255, 255, 150))
        sx = cx + (12 * sc if (pk > 0.5 and self.dock_edge == "left") else (-10 * sc))
        sy = cy + (10 * sc if (pk > 0.5 and self.dock_edge == "top") else (-14 * sc))
        p.save(); p.translate(sx, sy); p.rotate(-24); p.drawEllipse(QPointF(0, 0), 6.5 * sc, 3.2 * sc); p.restore()

        is_happy = time.time() < self.happy_until

        # =====================================================================
        # VERTICAL 2-EYE SIDE-BORDER PEEK (BOTH EYES CLEANLY VISIBLE, ZERO CUT-OFF SMILE!)
        # =====================================================================
        if pk > 0.45 and self.dock_edge in ("left", "right"):
            sgn = 1.0 if self.dock_edge == "left" else -1.0
            ex = cx + sgn * 14.0 * sc + self.eye_look_x * 0.65 * sc
            ey_top = cy - 9.0 * sc + self.eye_look_y * 0.65 * sc
            ey_bot = cy + 9.0 * sc + self.eye_look_y * 0.65 * sc
            # Rosy pastel cheeks above & below vertically tilted cute face!
            p.setPen(Qt.NoPen); p.setBrush(QColor(255, 146, 184, 130))
            p.drawEllipse(QPointF(ex - sgn * 3.0 * sc, ey_top - 5.2 * sc), 3.0 * sc, 4.4 * sc)
            p.drawEllipse(QPointF(ex - sgn * 3.0 * sc, ey_bot + 5.2 * sc), 3.0 * sc, 4.4 * sc)
            # BOTH cute glossy cursor-tracking eyes cleanly visible vertically!
            self._draw_eye(p, ex, ey_top, sc, is_happy, big=True)
            self._draw_eye(p, ex, ey_bot, sc, is_happy, big=True)

        elif pk > 0.45 and self.dock_edge in ("top", "bottom"):
            sgn = 1.0 if self.dock_edge == "top" else -1.0
            ey = cy + sgn * 13.5 * sc + self.eye_look_y * 0.6 * sc
            p.setPen(Qt.NoPen); p.setBrush(QColor(255, 146, 184, 125))
            p.drawEllipse(QPointF(cx - 13.0 * sc, ey + sgn * 3.2 * sc), 4.2 * sc, 2.5 * sc)
            p.drawEllipse(QPointF(cx + 13.0 * sc, ey + sgn * 3.2 * sc), 4.2 * sc, 2.5 * sc)
            self._draw_eye(p, cx - 8.4 * sc + self.eye_look_x * 0.65 * sc, ey, sc, is_happy, big=True)
            self._draw_eye(p, cx + 8.4 * sc + self.eye_look_x * 0.65 * sc, ey, sc, is_happy, big=True)

        else:
            p.setPen(Qt.NoPen); p.setBrush(QColor(255, 146, 184, 155 if (is_happy or self.mouth_level > 0.12) else 95))
            p.drawEllipse(QPointF(cx - 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)
            p.drawEllipse(QPointF(cx + 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)

            ex_l, ex_r, ey = cx - 9.2 * sc + self.eye_look_x * sc, cx + 9.2 * sc + self.eye_look_x * sc, cy - 2.2 * sc + self.eye_look_y * sc
            if self.state == "sleepy":
                p.setPen(QPen(QColor(56, 58, 86, 210), 1.9 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
                for ex in (ex_l, ex_r):
                    arc = QPainterPath(); arc.moveTo(ex - 3.6 * sc, ey - 0.5 * sc); arc.quadTo(ex, ey + 3.0 * sc, ex + 3.6 * sc, ey - 0.5 * sc); p.drawPath(arc)
                f = p.font(); f.setPointSizeF(8.5 * self.user_scale); f.setBold(True); p.setFont(f)
                z_off = (self.t * 8.0) % 16.0
                p.setPen(QColor(215, 224, 255, int(200 * (1.0 - z_off / 16.0)))); p.drawText(QPointF(cx + 22 * sc, cy - (14 + z_off) * sc), "z")
            else:
                self._draw_eye(p, ex_l, ey, sc, is_happy)
                self._draw_eye(p, ex_r, ey, sc, is_happy)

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

        if getattr(self, "telegram_activity", ""):
            p.setPen(QPen(QColor(255,255,255),1.4*sc))
            p.setBrush(QColor(71,163,207))
            p.drawEllipse(QPointF(cx+23*sc,cy-21*sc),4*sc,4*sc)
        if self.state == "mapping":
            p.save()
            p.translate(cx, cy-36*sc)
            p.setPen(QPen(QColor(51,130,112),1.6*sc))
            p.setBrush(Qt.NoBrush)
            p.drawEllipse(QPointF(0,0),9*sc,9*sc)
            p.drawEllipse(QPointF(0,0),(2+5*abs(math.sin(self.t*2)))*sc,9*sc)
            p.drawLine(QPointF(-9*sc,0),QPointF(9*sc,0))
            p.restore()
        # Mini-slimes emerging from main slime during Anti-Gravity Swarm!
        if self._swarm_pop > 0.03 and self.swarm_agents:
            mini_cols = [
                QColor(142, 240, 192, 240), QColor(125, 211, 252, 240),
                QColor(249, 168, 212, 240), QColor(216, 180, 254, 240),
                QColor(253, 224, 130, 240),
            ]
            n_m = len(self.swarm_agents)
            for idx_m, ag in enumerate(self.swarm_agents):
                ang_m = math.pi + (idx_m - (n_m - 1) / 2.0) * 0.56
                orbit = (36.0 + 3.0 * math.sin(self.t * 4.2 + idx_m * 1.3)) * sc * self._swarm_pop
                mx_m = cx + math.cos(ang_m) * orbit
                my_m = cy + math.sin(ang_m) * orbit * 0.88 - 4.0 * sc
                mr = (7.4 if ag.get("status") == "done" else (7.0 + 0.8 * math.sin(self.t * 7.0 + idx_m))) * sc * self._swarm_pop
                mc = mini_cols[idx_m % len(mini_cols)]
                p.setBrush(mc); p.setPen(QPen(QColor(255, 255, 255, 210), 1.0))
                p.drawEllipse(QPointF(mx_m, my_m), mr, mr * 0.88)
                p.setPen(Qt.NoPen); p.setBrush(QColor(35, 35, 58, 220))
                p.drawEllipse(QPointF(mx_m - 2.1 * sc, my_m - 0.6 * sc), 1.0 * sc, 1.3 * sc)
                p.drawEllipse(QPointF(mx_m + 2.1 * sc, my_m - 0.6 * sc), 1.0 * sc, 1.3 * sc)
                if ag.get("status") == "done":
                    p.setPen(QPen(QColor(142, 240, 192, 255), 1.6 * sc))
                    p.drawEllipse(QPointF(mx_m, my_m), mr + 2.2 * sc, (mr + 2.2 * sc) * 0.88)

        for pt in self.particles:
            a = int(max(0, min(255, pt[4] * 255))); p.setPen(Qt.NoPen)
            p.setBrush(QColor(255, 168, 206, a) if pt[6] == 1 else QColor(255, 252, 210, a)); p.drawEllipse(QPointF(pt[0], pt[1]), pt[5] * pt[4], pt[5] * pt[4])

        if self.hover_alpha > 0.05 and self.scale_anim > 0.8:
            a = int(self.hover_alpha * 225); f = p.font(); f.setPointSize(8); f.setBold(True); p.setFont(f)
            for rect, txt in ((self._btn_panel, "Chat"), (self._btn_mic, "Mic"), (self._btn_hide, "Hide")):
                p.setPen(QPen(QColor(200, 232, 255, int(a * 0.5)), 1.0)); p.setBrush(QColor(22, 25, 38, a)); p.drawRoundedRect(rect, 9, 9)
                p.setPen(QColor(242, 248, 255, a)); p.drawText(rect, Qt.AlignCenter, txt)

    def wheelEvent(self, event):
        self.set_scale_factor(self.user_scale + (0.07 if event.angleDelta().y() > 0 else -0.07)); self.scale_changed.emit(self.user_scale)

    def enterEvent(self, event):
        self.hovering = True
        if self.peek_progress > 0.35: self.impulse_jiggle(4.2)
        self._adjust_fps(); super().enterEvent(event)

    def leaveEvent(self, event):
        self.hovering = False
        if self.dock_edge: self.dock_ready_ts = time.time() + 1.0
        super().leaveEvent(event)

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
            if (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength() > 24: self.dock_edge = None
            if abs(self.vx) + abs(self.vy) > 4: self.impulse_jiggle(1.4)

    def mouseReleaseEvent(self, event):
        if event.button() == Qt.LeftButton and self.dragging:
            self.dragging = False
            if (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength() < 8:
                self.trigger_happy(1.3); self.clicked_toggle_panel.emit()
            else:
                self._check_edge_dock()
                if not self.dock_edge: self.impulse_jiggle(6.2)

    def _show_context_menu(self, global_pos: QPoint) -> None:
        menu = QMenu(self)
        menu.setStyleSheet("QMenu { background:#181b2a; color:#f1f5f9; border:1px solid #7dd3fc; border-radius:12px; padding:5px; } QMenu::item { padding:5px 12px; border-radius:7px; } QMenu::item:selected { background:#2a3454; }")
        for lbl, sig in [
            ("Open Nexa Panel", self.clicked_toggle_panel), ("Listen (Ctrl+Alt+Space)", self.clicked_listen),
            ("Quick Screen Snip (Alt+S)", self.clicked_snip), (None, None),
            ("Open NexaWorkspace", self.clicked_open_workspace), ("Show / Hide Voice Bridge", self.clicked_toggle_bridge),
            ("Hide Slime (Alt+H)", self.clicked_hide), (None, None), ("Quit Nexa", self.clicked_quit),
        ]:
            if lbl is None: menu.addSeparator()
            else: a = QAction(lbl, self); a.triggered.connect(sig.emit); menu.addAction(a)
        menu.exec(global_pos)

