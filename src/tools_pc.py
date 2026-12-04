"""
NEXA v5.1 ULTRA-LIGHTWEIGHT PRECISION PC CONTROL & BULLETPROOF FREE WEB SEARCH!
- ZERO heavy local OCR / ML models (zero CPU burnout! ~100ms screenshots!)
- Fixed Native Win32 UIA (safe COM init + center-point bounds -> captures Active Window, Taskbar & Desktop Icons cleanly!)
- Featherweight Visual 0..1000 Ruler Grid drawn on screenshots (<4ms, 0% CPU!) so Nemotron VL 120B's native cloud vision sees exact coordinates!
- Direct Win32 SendInput Exact Mouse (0px error!) + Double-Click rules + High-Res crop_screen()
- Bulletproof 4-Stage Zero-Key Web Search (DDGS v9 multi-engine -> Bing/Brave/Yahoo -> Google News RSS -> httpx HTML / Wikipedia)
"""
import base64, collections, ctypes, datetime, inspect, io, json, math, os, re, shutil, subprocess, threading, time, urllib.parse, urllib.request, webbrowser
import xml.etree.ElementTree as ET
from ctypes import wintypes
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss, pyautogui, pyperclip
from PIL import Image, ImageDraw, ImageEnhance, ImageFont, ImageGrab

import project_tools
import win_ocr
import image_fetcher

from win_utils import (
    activate_ai_cursor,
    adjust_system_volume,
    close_window_by_title,
    get_cursor_pos,
    get_physical_screen_size,
    get_system_stats,
    get_system_volume,
    list_audio_apps,
    list_windows_detailed,
    media_action,
    minimize_all_except,
    move_resize_window,
    send_unicode_text,
    set_app_volume,
    set_system_mute,
    set_system_volume,
    snap_window,
    win32_mouse_click,
    win32_mouse_down,
    win32_mouse_scroll,
    win32_mouse_up,
    win32_move_mouse,
)

pyautogui.FAILSAFE = True
pyautogui.PAUSE = 0.01

DANGEROUS_CMD_PATTERNS = [
    r"\brm\s+-[rf]", r"\brmdir\s+/s", r"\bdel\s+/[sfq]", r"\berase\s+/[sfq]",
    r"\bformat\s+[a-z]:", r"\bdiskpart\b", r"\bshutdown\b", r"\brestart-computer\b",
    r"\breg\s+delete\b", r"\bbcdedit\b", r"\bremove-item\b.*-recurse", r"\bcipher\s+/w",
]


AUTOMATION_TOOLS = {
    "automation_status", "see_screen", "mouse_scroll", "wait_for_window", "list_open_windows", "focus_window", "snap_window", "open_url",
    "workspace_find_files", "workspace_list_files", "workspace_read_file", "workspace_create_file",
    "workspace_edit_file", "get_system_info", "web_search", "load_skill", "set_timer",
    "place_forecast", "place_globe", "plan_trip", "world_monitor_news", "recent_earthquakes", "open_original_project"
}


class PCTools:
    def __init__(self, root_dir: Path, memory_sys, skills_mgr, scheduler, on_status, on_click_effect, on_drag_line, on_capture_flash, on_sfx, on_prepare_capture, on_request_approval, on_spawn_timer, on_dock_slime, abort_event: threading.Event, on_visual_stage=None):
        self.root_dir = Path(root_dir)
        self.workspace_dir = self.root_dir / "NexaWorkspace"
        self.snapshot_dir = self.workspace_dir / ".snapshots"
        self.workspace_dir.mkdir(parents=True, exist_ok=True)
        self.snapshot_dir.mkdir(parents=True, exist_ok=True)
        self.cursor_path = self.root_dir / "assets" / "nexa_squishy.cur"

        self.memory = memory_sys; self.skills = skills_mgr; self.scheduler = scheduler
        self.brain = None; self.swarm = None

        self.on_status = on_status; self.on_click_effect = on_click_effect; self.on_drag_line = on_drag_line
        self.on_capture_flash = on_capture_flash; self.on_sfx = on_sfx; self.on_prepare_capture = on_prepare_capture
        self.on_request_approval = on_request_approval; self.on_spawn_timer = on_spawn_timer
        self.on_dock_slime = on_dock_slime; self.abort_event = abort_event
        self.on_visual_stage = on_visual_stage or (lambda payload: None)

        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        self.clipboard_history: collections.deque = collections.deque(maxlen=10)
        pw, ph = get_physical_screen_size()
        self._screen_w, self._screen_h, self._mon_left, self._mon_top = pw, ph, 0, 0

    def attach_brain_and_swarm(self, brain, swarm) -> None:
        self.brain = brain; self.swarm = swarm

    def attach_pc_bridge(self, pc_bridge) -> None:
        self.pc_bridge = pc_bridge

    def send_to_mobile(self, task: str, tool: Optional[str] = None, args: Optional[Dict[str, Any]] = None, wait_for_result: bool = True) -> str:
        self._check_abort()
        bridge = getattr(self, "pc_bridge", None)
        if bridge is None:
            return "ERROR: PC-Mobile bridge is not initialized."
        self.on_status("control", f"Sending to phone: {task[:36]}")
        res = bridge.send_task_to_mobile(task=task, tool=tool, args=args or {}, wait_for_result=bool(wait_for_result))
        if res.get("ok"):
            return str(res.get("result") or "Task forwarded to mobile.")
        return f"Mobile task failed: {res.get('error') or 'unknown error'}"

    def record_clipboard_snapshot(self, text: str) -> None:
        s = (text or "").strip()
        if s and (not self.clipboard_history or self.clipboard_history[0] != s):
            self.clipboard_history.appendleft(s)

    def _check_abort(self) -> None:
        if self.abort_event.is_set(): raise RuntimeError("Action aborted by user (F12).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        return (int(round(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w)),
                int(round(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h)))

    def _bezier_move(self, tx: int, ty: int, duration: float = 0.14, drag_origin=None) -> Tuple[int, int]:
        activate_ai_cursor(self.cursor_path)
        sx, sy = get_cursor_pos()
        dist = math.hypot(tx - sx, ty - sy)
        if dist > 130: self.on_sfx("glide")
        if dist < 4: return win32_move_mouse(tx, ty, verify=True)
        steps = max(8, min(18, int(dist / 55) + 8))
        ctrl_x, ctrl_y = (sx + tx) / 2.0 + (ty - sy) * 0.06, (sy + ty) / 2.0 - (tx - sx) * 0.06
        dt = max(0.005, duration / steps)
        for i in range(1, steps + 1):
            self._check_abort()
            e = 1 - (1 - i / steps) ** 2
            x = int(round((1 - e) ** 2 * sx + 2 * (1 - e) * e * ctrl_x + (e ** 2) * tx))
            y = int(round((1 - e) ** 2 * sy + 2 * (1 - e) * e * ctrl_y + (e ** 2) * ty))
            win32_move_mouse(x, y, verify=False)
            if drag_origin: self.on_drag_line(True, drag_origin[0], drag_origin[1], x, y)
            time.sleep(dt)
        return win32_move_mouse(tx, ty, verify=True)

    def _collect_uia_elements(self, max_elements: int = 85, time_budget: float = 0.55, bounds: Optional[Tuple[int, int, int, int]] = None):
        """Featherweight Native Win32 UIA (COM-safe on both main & worker threads, center-point bounds -> 0% CPU burn!)."""
        elements, tb_count, desk_count, deadline = [], 0, 0, time.time() + time_budget
        bx1, by1, bx2, by2 = bounds if bounds else (self._mon_left, self._mon_top, self._mon_left + self._screen_w, self._mon_top + self._screen_h)
        try:
            import uiautomation as auto
            # Safe COM init: never crashes if COM is already initialized on main thread!
            try:
                auto.InitializeUIAutomationInCurrentThread()
            except Exception:
                pass

            target_types = {
                "ButtonControl", "EditControl", "MenuItemControl", "TabItemControl",
                "HyperlinkControl", "ListItemControl", "CheckBoxControl", "ComboBoxControl",
                "TreeItemControl", "RadioButtonControl", "DocumentControl", "SplitButtonControl",
                "ToggleButtonControl", "DataItemControl",
            }
            seen = set()
            fg = None
            try: fg = auto.GetForegroundControl()
            except Exception: pass
            fg_cls = (getattr(fg, "ClassName", "") or "") if fg else ""
            is_explorer_fg = fg_cls in ("CabinetWClass", "ExploreWClass")
            roots = [(fg, 6, "Window")] if fg else []

            # Always scan Windows Taskbar (Start, Search, pinned apps, tray)
            try:
                tb = auto.WindowControl(searchDepth=1, ClassName="Shell_TrayWnd")
                if tb.Exists(0.08): roots.append((tb, 11, "Taskbar"))
            except Exception: pass

            # Scan Desktop Icons (Progman / WorkerW -> SysListView32)
            if fg_cls in ("Progman", "WorkerW", "Shell_TrayWnd", "ConsoleWindowClass", ""):
                try:
                    for cls_name in ("Progman", "WorkerW"):
                        w = auto.WindowControl(searchDepth=1, ClassName=cls_name)
                        if w.Exists(0.04):
                            lv = w.ListControl(searchDepth=3, ClassName="SysListView32")
                            if lv.Exists(0.04):
                                roots.append((lv, 2, "Desktop")); break
                except Exception: pass

            for root, max_d, zone in roots:
                if not root or time.time() > deadline or len(elements) >= max_elements: break
                stack = [(root, 0)]
                while stack and time.time() < deadline and len(elements) < max_elements:
                    ctrl, d = stack.pop()
                    if d > max_d: continue
                    try:
                        ct = ctrl.ControlTypeName
                        r = ctrl.BoundingRectangle
                        if r and r.width() >= 8 and r.height() >= 8 and ct in target_types:
                            cx, cy = (r.left + r.right) // 2, (r.top + r.bottom) // 2
                            # Check center point in bounds (works even on maximized windows with -8px borders!)
                            if bx1 <= cx <= bx2 and by1 <= cy <= by2:
                                if (cx // 12, cy // 12) not in seen:
                                    seen.add((cx // 12, cy // 12))
                                    base_t = ct.replace("Control", "")
                                    needs_dbl = False
                                    if zone == "Desktop":
                                        desk_count += 1; label_t = "Desktop Icon"; needs_dbl = True
                                    elif zone == "Taskbar":
                                        tb_count += 1; label_t = f"Taskbar {base_t}"
                                    elif is_explorer_fg and ct in ("ListItemControl", "DataItemControl"):
                                        label_t = f"Explorer {base_t}"; needs_dbl = True
                                    else:
                                        label_t = base_t
                                    cl_l = max(self._mon_left, r.left); cl_t = max(self._mon_top, r.top)
                                    cl_r = min(self._mon_left + self._screen_w, r.right); cl_b = min(self._mon_top + self._screen_h, r.bottom)
                                    elements.append({
                                        "name": (ctrl.Name or "").strip().replace("\n", " ")[:48] or base_t,
                                        "type": label_t, "source": "uia", "needs_double_click": needs_dbl,
                                        "cx": cx, "cy": cy, "bbox": [cl_l, cl_t, cl_r, cl_b],
                                    })
                        children = ctrl.GetChildren()
                        if children:
                            for ch in reversed(children[:50]): stack.append((ch, d + 1))
                    except Exception: continue
        except Exception as e:
            print(f"[UIA] Warning: {e}", flush=True)
        return elements, tb_count, desk_count

    def _draw_coordinate_ruler(self, img: Image.Image, font) -> Image.Image:
        """Draws a featherweight translucent 0..1000 visual ruler grid (<4ms, 0% CPU!) so Cloud VL never guesses pixels blindly."""
        base = img.convert("RGBA")
        ov = Image.new("RGBA", base.size, (0, 0, 0, 0))
        d = ImageDraw.Draw(ov)
        w, h = base.size
        for i in range(1, 10):
            gx = int(w * i / 10.0)
            gy = int(h * i / 10.0)
            d.line([(gx, 0), (gx, h)], fill=(120, 225, 255, 36), width=1)
            d.line([(0, gy), (w, gy)], fill=(120, 225, 255, 36), width=1)
            val = str(i * 100)
            d.rectangle([gx + 2, 2, gx + 30, 16], fill=(10, 14, 24, 155))
            d.text((gx + 4, 2), val, fill=(255, 242, 130, 220), font=font)
            d.rectangle([2, gy + 2, 30, gy + 16], fill=(10, 14, 24, 155))
            d.text((4, gy + 2), val, fill=(255, 242, 130, 220), font=font)
        return Image.alpha_composite(base, ov).convert("RGB")

    def _resolve_monitor(self, sct, monitor: Any = 1) -> Tuple[dict, int]:
        """Resolve monitor=1..N, 'active' (cursor monitor), or 'all' (virtual desktop)."""
        mons = sct.monitors
        n_mons = max(1, len(mons) - 1)
        if isinstance(monitor, str):
            m_low = monitor.strip().lower()
            if m_low == "all":
                return dict(mons[0]), 0
            if m_low == "active":
                cx, cy = get_cursor_pos()
                for idx in range(1, len(mons)):
                    m = mons[idx]
                    if m["left"] <= cx < m["left"] + m["width"] and m["top"] <= cy < m["top"] + m["height"]:
                        return dict(m), idx
                return dict(mons[1]), 1
            try:
                monitor = int(m_low)
            except Exception:
                monitor = 1
        idx = max(0, min(n_mons, int(monitor or 1)))
        if idx == 0 and len(mons) > 1 and monitor != 0:
            idx = 1
        return dict(mons[idx]), idx

    def capture_clean_pil(self, monitor: Any = 1) -> Image.Image:
        self.on_prepare_capture(True)
        try:
            phys_w, phys_h = get_physical_screen_size()
            with mss.mss() as sct:
                self._monitor_count = max(1, len(sct.monitors) - 1)
                mon, idx = self._resolve_monitor(sct, monitor)
                self._active_monitor = idx
                self._mon_left, self._mon_top = mon["left"], mon["top"]
                if idx == 1 and self._monitor_count == 1 and (mon["width"] < phys_w or mon["height"] < phys_h):
                    mon = {"left": 0, "top": 0, "width": phys_w, "height": phys_h}; self._mon_left, self._mon_top = 0, 0
                raw = sct.grab(mon); img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")
                if idx == 1 and self._monitor_count == 1 and (img.width < phys_w - 4 or img.height < phys_h - 4):
                    try:
                        ig = ImageGrab.grab(bbox=(0, 0, phys_w, phys_h), all_screens=False)
                        if ig.width >= img.width and ig.height >= img.height: img = ig.convert("RGB")
                    except Exception: pass
            self._screen_w, self._screen_h = img.size
            self._last_raw_image = img.copy()
            return img
        finally:
            self.on_prepare_capture(False)

    def encode_pil_b64(self, img: Image.Image, max_width: int = 1280, quality: int = 84) -> str:
        if img.width > max_width:
            img = img.resize((max_width, int(img.height * (max_width / img.width))), Image.Resampling.LANCZOS)
        buf = io.BytesIO(); img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    def see_screen(self, annotate_som: bool = True, monitor: Any = 1) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Reading screen..."); self.on_sfx("capture")
        img = self.capture_clean_pil(monitor=monitor)
        self.on_capture_flash(); self._som_elements = {}
        try: font = ImageFont.truetype("arial.ttf", 12)
        except Exception: font = ImageFont.load_default()

        annotated = self._draw_coordinate_ruler(img, font)
        lines, tb_count, desk_count, ocr_count = [], 0, 0, 0
        if annotate_som:
            bounds = (self._mon_left, self._mon_top, self._mon_left + self._screen_w, self._mon_top + self._screen_h)
            found, tb_count, desk_count = self._collect_uia_elements(bounds=bounds)
            # Layer 3: Native Windows OS OCR (hardware-accelerated, 0% idle CPU) for unlabeled web/Electron/game text!
            try:
                ocr_words = win_ocr.ocr_image_words(img, max_words=45)
                for ow in ocr_words:
                    ox, oy = ow["cx"] + self._mon_left, ow["cy"] + self._mon_top
                    if any(el["bbox"][0] <= ox <= el["bbox"][2] and el["bbox"][1] <= oy <= el["bbox"][3] for el in found):
                        continue
                    l, t, r, b = ow["bbox"]
                    found.append({
                        "type": "OCR", "name": ow["text"],
                        "bbox": (l + self._mon_left, t + self._mon_top, r + self._mon_left, b + self._mon_top),
                        "cx": ox, "cy": oy, "needs_double_click": False,
                    })
                    ocr_count += 1
            except Exception:
                pass
            draw = ImageDraw.Draw(annotated)
            for idx, el in enumerate(found, 1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]; lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                if el["type"].startswith("Taskbar"): col = (255, 220, 90)
                elif el["type"].startswith("Desktop"): col = (130, 245, 175)
                elif el["type"] == "OCR": col = (216, 155, 255)
                else: col = (0, 225, 255)
                draw.rectangle([lx, ty, rx, by], outline=col, width=2)
                tag = str(idx); tw = len(tag) * 8 + 8
                bx1 = max(0, min(self._screen_w - tw - 2, lx))
                by1 = max(0, ty - 17) if ty > 19 else min(self._screen_h - 17, by + 2)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 16], fill=(12, 20, 36), outline=col, width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx, ny = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000), int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                dbl_h = " [DOUBLE-CLICK clicks=2 to open!]" if el.get("needs_double_click") else ""
                lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny}){dbl_h}")

        mon_count = getattr(self, "_monitor_count", 1)
        mon_idx = getattr(self, "_active_monitor", 1)
        mon_tag = f" [Monitor {mon_idx}/{mon_count}]" if mon_count > 1 else ""
        summary = (
            f"FRESH Full-Screen Capture{mon_tag} ({self._screen_w}x{self._screen_h}) with 0..1000 ruler + {len(lines)} targets ({tb_count} Taskbar, {desk_count} Desktop, {ocr_count} Windows OCR).\n"
            f"RULES: Prefer click_element(mark_id, clicks=1|2) or click_text(name, clicks=1|2). Use clicks=2 for Desktop Icons & Explorer folders/files! For unlabeled targets, read the exact 0..1000 grid or call crop_screen() first.\n"
            + ("\n".join(lines[:95]) or "Read exact 0..1000 grid markers or call crop_screen().")
        )
        return {"text": summary, "image_b64": self.encode_pil_b64(annotated)}

    def crop_screen(self, x1: float, y1: float, x2: float, y2: float, upscale: int = 2, show_grid: bool = True) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Zooming region..."); self.on_sfx("capture")
        if self._last_raw_image is None: self.capture_clean_pil()
        img = self._last_raw_image; w, h = img.size
        nx1, ny1 = max(0.0, min(990.0, float(x1))), max(0.0, min(990.0, float(y1)))
        nx2, ny2 = max(nx1 + 10.0, min(1000.0, float(x2))), max(ny1 + 10.0, min(1000.0, float(y2)))
        px1, py1, px2, py2 = int((nx1 / 1000.0) * w), int((ny1 / 1000.0) * h), int((nx2 / 1000.0) * w), int((ny2 / 1000.0) * h)

        crop = img.crop((px1, py1, px2, py2))
        mult = max(1, min(3, int(upscale or 2)))
        zw, zh = min(1400, crop.width * mult), min(1050, crop.height * mult)
        hi = ImageEnhance.Sharpness(crop.resize((zw, zh), Image.Resampling.LANCZOS)).enhance(1.35)
        draw = ImageDraw.Draw(hi)
        try: font = ImageFont.truetype("arial.ttf", 13)
        except Exception: font = ImageFont.load_default()

        sub_els, _, _ = self._collect_uia_elements(max_elements=30, time_budget=0.30, bounds=(self._mon_left + px1 - 4, self._mon_top + py1 - 4, self._mon_left + px2 + 4, self._mon_top + py2 + 4))
        base_id = (max(self._som_elements.keys()) + 1) if self._som_elements else 1
        sx_r, sy_r = zw / max(1, crop.width), zh / max(1, crop.height)
        sub_lines = []
        for offset, el in enumerate(sub_els):
            mid = base_id + offset; self._som_elements[mid] = el
            l, t, r, b = el["bbox"]
            rl, rt, rr, rb = int((l - self._mon_left - px1) * sx_r), int((t - self._mon_top - py1) * sy_r), int((r - self._mon_left - px1) * sx_r), int((b - self._mon_top - py1) * sy_r)
            draw.rectangle([rl, rt, rr, rb], outline=(86, 240, 195), width=2)
            draw.rectangle([max(0, rl), max(0, rt - 16), max(0, rl) + len(str(mid)) * 8 + 8, max(0, rt)], fill=(12, 20, 36), outline=(86, 240, 195))
            draw.text((max(0, rl) + 4, max(0, rt - 15)), str(mid), fill=(255, 255, 255), font=font)
            dbl_h = " [DOUBLE-CLICK clicks=2]" if el.get("needs_double_click") else ""
            sub_lines.append(f"[{mid}] {el['type']} \"{el['name']}\" @ ({int(((el['cx']-self._mon_left)/w)*1000)},{int(((el['cy']-self._mon_top)/h)*1000)}){dbl_h}")

        if show_grid:
            for i in range(1, 5):
                gx, gy = int(zw * i / 5), int(zh * i / 5)
                draw.line([(gx, 0), (gx, zh)], fill=(0, 220, 255), width=1); draw.line([(0, gy), (zw, gy)], fill=(0, 220, 255), width=1)
                draw.text((gx + 3, 4), f"x={int(nx1 + (nx2 - nx1) * i / 5)}", fill=(255, 240, 110), font=font)
                draw.text((4, gy + 3), f"y={int(ny1 + (ny2 - ny1) * i / 5)}", fill=(255, 240, 110), font=font)

        return {"text": f"HIGH-RES CROP [{int(nx1)},{int(ny1)}]..[{int(nx2)},{int(ny2)}] ({zw}x{zh}) with exact 0..1000 grid.\n" + ("\n".join(sub_lines) if sub_lines else "Use exact grid x,y to click ONCE accurately!"), "image_b64": self.encode_pil_b64(hi, max_width=1400, quality=90)}

    def zoom_region(self, x1: float, y1: float, x2: float, y2: float) -> Dict[str, Any]:
        return self.crop_screen(x1, y1, x2, y2, upscale=2, show_grid=True)

    # =========================================================================
    # DIRECT WIN32 EXACT MOUSE ACTIONS
    # =========================================================================
    def _perform_click(self, cx: int, cy: int, button: str, clicks: int) -> Tuple[int, int]:
        btn, n = (button or "left").lower(), max(1, int(clicks or 1))
        kind = "right" if btn == "right" else ("double" if n >= 2 else "left")
        self._bezier_move(cx, cy); self.on_click_effect(cx, cy, kind)
        self.on_sfx("right_click" if kind == "right" else ("double_click" if kind == "double" else "click"))
        return win32_mouse_click(cx, cy, button=btn, clicks=n)

    def click_element(self, mark_id: int, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); el = self._som_elements.get(int(mark_id))
        if not el: return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first."
        n = max(1, int(clicks or 1))
        self.on_status("control", f"{'Double-clicking' if n >= 2 else 'Clicking'} '{el['name'][:22]}'")
        ax, ay = self._perform_click(el["cx"], el["cy"], button, n)
        note = " WARNING: Desktop/Explorer item received 1 click (only selects it). Use clicks=2 to OPEN!" if (el.get("needs_double_click") and n == 1 and (button or "left").lower() == "left") else ""
        return f"Clicked [{mark_id}] ({el['type']} '{el['name']}', {button} x{n}) at verified ({ax},{ay}).{note}"

    def click_text(self, text_query: str, clicks: int = 1, button: str = "left", occurrence: int = 0) -> str:
        self._check_abort(); q = (text_query or "").strip().lower()
        if not q: return "Provide text_query."
        self.see_screen(annotate_som=True)
        def _find():
            ex, pt = [], []
            for mid, el in self._som_elements.items():
                nm = (el.get("name") or "").strip().lower()
                if nm == q: ex.append((mid, el))
                elif q in nm: pt.append((mid, el))
            return ex or pt
        matches = _find()
        if not matches:
            self.see_screen(annotate_som=True); matches = _find()
        if not matches: return f"No UIA element named '{text_query}'. Inspect the screenshot grid or call crop_screen()."
        if len(matches) > 1 and not occurrence:
            return "Multiple controls match. Inspect these positions and specify occurrence: " + str([(i+1, el["name"], el["cx"], el["cy"]) for i, (_, el) in enumerate(matches)])
        if occurrence < 0 or occurrence > len(matches):
            return "Requested occurrence is outside the current matches."
        mid, el = matches[(occurrence or 1)-1]
        n = max(1, int(clicks or 1))
        self.on_status("control", f"{'2× ' if n >= 2 else ''}'{el['name'][:20]}'")
        ax, ay = self._perform_click(el["cx"], el["cy"], button, n)
        note = " NOTE: Desktop/Explorer item received 1 click; use clicks=2 to open." if (el.get("needs_double_click") and n == 1) else ""
        return f"Clicked '{el['name']}' [{mid}] ({button} x{n}) at verified ({ax},{ay}).{note}"

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); px, py = self._norm_to_phys(x, y); n = max(1, int(clicks or 1))
        self.on_status("control", f"{'Double-clicking' if n >= 2 else 'Clicking'} ({int(x)},{int(y)})")
        ax, ay = self._perform_click(px, py, button, n)
        return f"Clicked ({button}, x{n}) at norm ({x},{y}) -> verified physical ({ax},{ay})."

    def mouse_drag(self, x1: float, y1: float, x2: float, y2: float) -> str:
        self._check_abort(); px1, py1 = self._norm_to_phys(x1, y1); px2, py2 = self._norm_to_phys(x2, y2)
        self.on_status("control", "Dragging"); self._bezier_move(px1, py1); self.on_sfx("click"); self.on_click_effect(px1, py1, "left")
        win32_mouse_down("left"); time.sleep(0.05)
        try: self._bezier_move(px2, py2, duration=0.28, drag_origin=(px1, py1))
        finally: win32_mouse_up("left"); self.on_drag_line(False, 0, 0, 0, 0)
        self.on_sfx("click"); return f"Dragged ({x1},{y1}) -> ({x2},{y2})."

    def mouse_scroll(self, amount: int = 3, x: Optional[float] = None, y: Optional[float] = None,
                     direction: Optional[str] = None) -> str:
        self._check_abort()
        if (x is None) != (y is None):
            raise ValueError("Supply both coordinates of the scrolling pane.")
        horizontal = direction in ("left", "right")
        if direction is not None:
            if direction not in ("up", "down", "left", "right"):
                raise ValueError("Use up, down, left or right.")
            amount = abs(amount) * (-1 if direction in ("down", "left") else 1)
        if not amount:
            return "No wheel movement requested."
        if x is not None:
            target = self._norm_to_phys(x, y)
            actual = win32_move_mouse(*target, verify=True)
            if max(abs(a-b) for a,b in zip(actual, target)) > 3:
                return "Could not move the pointer to the requested pane."
        self.on_status("control", "Scrolling")
        self.on_sfx("glide")
        sign = 1 if amount > 0 else -1
        for notch in range(min(abs(amount), 30)):
            self._check_abort()
            if not win32_mouse_scroll(sign, horizontal=horizontal):
                return f"Windows accepted {notch} wheel events before rejecting input."
            if self.abort_event.wait(0.024):
                self._check_abort()
        return f"Sent {min(abs(amount), 30)} wheel events {direction or ('up' if sign > 0 else 'down')}. Check the pane to verify movement."

    def type_text(self, text: str, press_enter: bool = False, clear_first: bool = False) -> str:
        self._check_abort(); self.on_status("control", "Typing"); self.on_sfx("type")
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

    # =========================================================================
    # BULLETPROOF 4-STAGE FREE WEB SEARCH (ZERO API KEYS!)
    # =========================================================================
    def web_search(self, query: str, max_results: int = 6, news: bool = False) -> str:
        self._check_abort(); q = (query or "").strip(); n = max(1, min(10, int(max_results or 6)))
        if not q: return "Empty query."
        self.on_status("vision", f"Searching: {q[:26]}..."); self.on_sfx("click")
        results: List[str] = []

        # Stage 1: ddgs v9 Multi-Engine Metasearch (auto -> bing/brave/yahoo/wikipedia)
        DDGS_cls = None
        try: from ddgs import DDGS as DDGS_cls
        except ImportError:
            try: from duckduckgo_search import DDGS as DDGS_cls
            except ImportError: pass

        if DDGS_cls is not None:
            for backend in ("auto", "bing, brave, yahoo, wikipedia"):
                try:
                    ddgs = DDGS_cls(timeout=10)
                    raw = list(ddgs.news(q, max_results=n) if news else ddgs.text(q, max_results=n, backend=backend))
                    for r in raw:
                        title = r.get("title", ""); href = r.get("href") or r.get("url", ""); body = r.get("body") or r.get("excerpt") or ""
                        if title or body:
                            results.append(f"- **{title}**\n  URL: {href}\n  {body}")
                    if results: break
                except TypeError:
                    try:
                        ddgs = DDGS_cls()
                        raw = list(ddgs.news(q, max_results=n) if news else ddgs.text(q, max_results=n))
                        for r in raw:
                            results.append(f"- **{r.get('title','')}**\n  URL: {r.get('href') or r.get('url','')}\n  {r.get('body') or ''}")
                        if results: break
                    except Exception: pass
                except Exception as e:
                    print(f"[WebSearch] DDGS({backend}) notice: {e}", flush=True)

        # Stage 2: Google News RSS (100% free, zero API keys, subject to provider availability)
        if not results and (news or any(w in q.lower() for w in ("news", "latest", "today", "price", "score", "update", "2026"))):
            try:
                rss_url = "https://news.google.com/rss/search?q=" + urllib.parse.quote_plus(q) + "&hl=en&gl=US&ceid=US:en"
                req = urllib.request.Request(rss_url, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"})
                xml_data = urllib.request.urlopen(req, timeout=10).read()
                root = ET.fromstring(xml_data)
                for item in root.findall(".//item")[:n]:
                    t = (item.findtext("title") or "").strip(); lk = (item.findtext("link") or "").strip(); pd = (item.findtext("pubDate") or "").strip()
                    if t: results.append(f"- **{t}** ({pd})\n  URL: {lk}")
            except Exception as e:
                print(f"[WebSearch] News RSS notice: {e}", flush=True)

        # Stage 3: DuckDuckGo Lite HTML via httpx (real browser headers)
        if not results:
            try:
                import httpx
                from bs4 import BeautifulSoup
                hdrs = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36"}
                resp = httpx.post("https://lite.duckduckgo.com/lite/", data={"q": q}, headers=hdrs, timeout=10.0, follow_redirects=True)
                soup = BeautifulSoup(resp.text, "html.parser")
                links = soup.select("a.result-link")
                snips = soup.select("td.result-snippet")
                for i, a in enumerate(links[:n]):
                    sn = snips[i].get_text(" ", strip=True) if i < len(snips) else ""
                    results.append(f"- **{a.get_text(' ', strip=True)}**\n  URL: {a.get('href', '')}\n  {sn}")
            except Exception as e:
                print(f"[WebSearch] DDG Lite notice: {e}", flush=True)

        # Stage 4: Free Wikipedia Search API fallback (always reliable for factual/knowledge queries!)
        if not results:
            try:
                wurl = "https://en.wikipedia.org/w/api.php?action=query&list=search&utf8=1&format=json&srlimit=" + str(n) + "&srsearch=" + urllib.parse.quote_plus(q)
                req = urllib.request.Request(wurl, headers={"User-Agent": "NexaAI/5.1"})
                data = json.loads(urllib.request.urlopen(req, timeout=10).read().decode("utf-8", errors="ignore"))
                for hit in data.get("query", {}).get("search", [])[:n]:
                    title = hit.get("title", "")
                    snip = re.sub(r"<[^>]+>", "", hit.get("snippet", ""))
                    results.append(f"- **{title}**\n  URL: https://en.wikipedia.org/wiki/{urllib.parse.quote(title.replace(' ', '_'))}\n  {snip}")
            except Exception as e:
                return f"Web search failed across all engines: {e}"

        return f"Web Search Results for '{q}':\n\n" + "\n\n".join(results) if results else f"No web results found for '{q}'."

    def web_fetch(self, url: str, max_chars: int = 10000, extract_links: bool = False) -> str:
        self._check_abort(); u = (url or "").strip(); u = u if u.startswith(("http://", "https://")) else "https://" + u
        if "github.com" in u and "/blob/" in u: u = u.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")
        self.on_status("vision", "Fetching webpage..."); self.on_sfx("click")
        try:
            raw = urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"}), timeout=14).read().decode("utf-8", errors="ignore")
            lim = max(1000, min(20000, int(max_chars or 10000)))
            if "<html" not in raw[:600].lower(): return f"Raw URL ({u}):\n\n{raw[:lim]}"
            from bs4 import BeautifulSoup
            soup = BeautifulSoup(raw, "html.parser"); title = soup.title.get_text(" ", strip=True) if soup.title else u; lk = ""
            if extract_links: lk = "\n\nLinks:\n" + "\n".join(f"- [{a.get_text(' ', strip=True)[:50]}]({urllib.parse.urljoin(u, a['href'])})" for a in soup.find_all("a", href=True)[:25] if a.get_text(strip=True))
            for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]): tag.decompose()
            return f"Title: {title}\nURL: {u}\n\n{re.sub(r'\n{3,}', '\n\n', soup.get_text('\n', strip=True))[:lim]}{lk}"
        except Exception as e: return f"web_fetch error: {e}"

    # Remaining tools (Online Images/Visual Stage, Swarm, Memory, Skills, Timers, Crons, Routines, Volume, Clipboard, Apps, Workspace, Shell)
    def fetch_online_images(self, keywords: str, count: int = 4, title: str = "", show_on_stage: bool = True) -> str:
        self._check_abort(); self.on_status("vision", f"Fetching images: {keywords[:28]}"); self.on_sfx("click")
        imgs = image_fetcher.fetch_images(keywords, count=max(1, min(6, int(count or 4))), root_dir=self.root_dir)
        if not imgs:
            return f"No online images found for '{keywords}'."
        if show_on_stage:
            self.on_visual_stage({"mode": "gallery", "title": title or keywords.title(), "subtitle": f"{len(imgs)} images fetched", "images": imgs})
        return "Fetched images (shown on floating right-side stage):\n" + "\n".join(f"- {im['title']} ({im['source']}): {im['image_url']}" for im in imgs)

    def show_visual_card(self, mode: str = "gallery", title: str = "", subtitle: str = "", keywords: str = "", left_name: str = "", left_keywords: str = "", right_name: str = "", right_keywords: str = "", metrics: Optional[List[Dict[str, str]]] = None, bullets: Optional[List[str]] = None, rows: Optional[List[Dict[str, str]]] = None) -> str:
        self._check_abort(); self.on_status("vision", f"Visualizing: {(title or mode)[:26]}")
        m = (mode or "gallery").strip().lower()
        if m == "vs":
            li = image_fetcher.fetch_images(left_keywords or left_name, count=1, root_dir=self.root_dir)
            ri = image_fetcher.fetch_images(right_keywords or right_name, count=1, root_dir=self.root_dir)
            self.on_visual_stage({
                "mode": "vs",
                "title": title or f"{left_name} vs {right_name}",
                "subtitle": subtitle,
                "vs_left": {"name": left_name or left_keywords, "image": li[0] if li else {}},
                "vs_right": {"name": right_name or right_keywords, "image": ri[0] if ri else {}},
                "rows": rows or [],
            })
            return f"Displayed VS comparison card '{title or f'{left_name} vs {right_name}'}' on right-side visual stage."
        imgs = image_fetcher.fetch_images(keywords, count=1 if m == "research" else 4, root_dir=self.root_dir) if keywords else []
        self.on_visual_stage({
            "mode": m,
            "title": title or keywords or "Nexa Visual",
            "subtitle": subtitle,
            "images": imgs,
            "metrics": metrics or [],
            "bullets": bullets or [],
            "rows": rows or [],
        })
        return f"Displayed {m} visual card '{title}' on right-side visual stage (without opening main panel)."

    def spawn_subagent(self, role: str, task: str) -> str: self._check_abort(); return self.swarm.spawn_subagent(role, task) if self.swarm else "Swarm unavailable."
    def launch_swarm(self, goal: str, subtasks: Optional[List[Dict[str, str]]] = None) -> str: self._check_abort(); return self.swarm.launch_swarm(goal, subtasks) if self.swarm else "Swarm unavailable."
    def memory_save(self, tier: str = "long_term", content: str = "", category: str = "general") -> str: return self.memory.save_memory(tier=tier, content=content, category=category)
    def memory_search(self, query: str = "", k: int = 5) -> str:
        hits = self.memory.hybrid_search(query, k=max(1, min(12, int(k or 5))))
        return "\n".join(f"- [#{h['id']} {h['tier']}/{h['category']} score={h['score']}] {h['content']}" for h in hits) if hits else "No matching memories."
    def memory_forget(self, query_or_id: str) -> str: return self.memory.forget_memory(query_or_id)
    def memory_read_file(self, name: str = "MEMORY.md") -> str: return self.memory.read_memory_file(name)
    def search_past_chats(self, query: str = "") -> str: return self.memory.search_past_chats(query)
    def list_skills(self) -> str: return "\n".join(f"- **{s['slug']}**: {s['description']}" for s in self.skills.list_skills()) or "No skills."
    def load_skill(self, name: str) -> str: return self.skills.load_skill(name)
    def skill_manage(self, action: str, name: str, description: str = "", content: str = "", old_string: str = "", new_string: str = "") -> str:
        self.on_status("terminal", f"Skill {action}: {name}"); return self.skills.skill_manage(action=action, name=name, description=description, content=content, old_string=old_string, new_string=new_string)
    def install_skill_from_source(self, source: str, skill_name: str = "") -> str:
        self._check_abort(); self.on_status("vision", "Installing skill...")
        return self.skills.install_skill_from_source(source=source, skill_name=skill_name, llm_formatter=(self.brain.format_as_skill_md if self.brain else None))
    def set_timer(self, minutes: float = 0, seconds: float = 0, label: str = "Timer") -> str:
        total = int(round(float(minutes or 0) * 60 + float(seconds or 0)))
        if total <= 0: return "Specify a positive duration."
        self.on_spawn_timer(total, label or "Timer"); m, s = divmod(total, 60); return f"SUCCESS: Started timer '{label}' for {m}m {s}s."
    def add_reminder(self, time_str: str, message: str, repeat: str = "") -> str: return self.scheduler.add_reminder(time_str=time_str, message=message, repeat=repeat)
    def list_reminders(self) -> str: return "\n".join(f"- [#{r['id']}] {r['time_label']} ({r['repeat']}): {r['label']}" for r in self.scheduler.list_reminders()) or "No active reminders."
    def delete_reminder(self, job_id: int) -> str: return self.scheduler.delete_reminder(int(job_id))
    def create_routine(self, name: str, steps: List[Dict[str, Any]], description: str = "") -> str: return self.memory.save_routine(name=name, steps=steps, description=description)
    def list_routines(self) -> str:
        d = self.memory.list_routines(); return "\n".join(f"- **{v['name']}** ({len(v['steps'])} steps)" for v in d.values()) if d else "No routines."
    def delete_routine(self, name: str) -> str: return self.memory.delete_routine(name)
    def run_routine(self, name: str) -> str:
        r = self.memory.match_routine(name)
        if not r: return f"Routine '{name}' not found."
        logs = [self.execute_tool(st.get("tool") or st.get("action"), st.get("args") or {}).get("text", "Done") for st in r.get("steps", []) if (st.get("tool") or st.get("action"))]
        return f"Executed routine '{r['name']}':\n" + "\n".join(f"- {l}" for l in logs)
    def dock_slime(self, edge: str = "right") -> str:
        e = edge.lower().strip() if (edge and edge.lower().strip() in ("left", "right", "top", "bottom")) else "right"
        self.on_dock_slime(e); return f"SUCCESS: Docked Nexa onto {e} edge."
    def set_system_volume(self, level: int) -> str: self._check_abort(); self.on_status("control", f"Volume {int(level)}%"); self.on_sfx("click"); return set_system_volume(int(level))
    def adjust_system_volume(self, delta: int) -> str: self._check_abort(); self.on_status("control", f"Volume {int(delta):+d}%"); self.on_sfx("click"); return adjust_system_volume(int(delta))
    def get_system_volume(self) -> str: v = get_system_volume(); return f"Master volume: {v['percent']}% (Muted: {v['muted']})."
    def set_system_mute(self, muted: bool) -> str: return set_system_mute(bool(muted))
    def list_audio_apps(self) -> str: return list_audio_apps()
    def set_app_volume(self, app_name: str, level: int) -> str: self._check_abort(); self.on_status("control", f"{app_name} vol {int(level)}%"); self.on_sfx("click"); return set_app_volume(app_name, int(level))
    def snap_window(self, title_substring: str = "active", position: str = "maximize") -> str: self._check_abort(); self.on_status("control", f"Snap {position}"); self.on_sfx("click"); return snap_window(title_substring, position)
    def read_clipboard(self) -> str:
        try:
            txt = pyperclip.paste() or ""
            if txt: self.record_clipboard_snapshot(txt)
            return f"Clipboard ({len(txt)} chars):\n{txt[:10000]}" if txt else "(Clipboard empty)"
        except Exception as e: return f"Clipboard error: {e}"
    def write_clipboard(self, text: str) -> str: self._check_abort(); pyperclip.copy(str(text)); self.record_clipboard_snapshot(str(text)); return f"SUCCESS: Copied {len(str(text))} chars."
    def append_clipboard(self, text: str, separator: str = "\n") -> str: self._check_abort(); cur = pyperclip.paste() or ""; upd = (cur + separator + str(text)) if cur else str(text); pyperclip.copy(upd); self.record_clipboard_snapshot(upd); return f"SUCCESS: Appended ({len(upd)} chars)."
    def edit_clipboard(self, find_text: str, replace_text: str, replace_all: bool = True) -> str:
        self._check_abort(); cur = pyperclip.paste() or ""
        if not cur or find_text not in cur: return f"Text '{find_text}' not found."
        upd = cur.replace(find_text, replace_text) if replace_all else cur.replace(find_text, replace_text, 1); pyperclip.copy(upd); self.record_clipboard_snapshot(upd); return f"SUCCESS: Edited clipboard.\nPreview: {upd[:400]}"
    def get_clipboard_history(self) -> str: return "Recent clipboard:\n" + "\n".join(f"[{i+1}] {x[:160].replace(chr(10), ' ')}" for i, x in enumerate(self.clipboard_history)) if self.clipboard_history else "Empty."
    def get_system_info(self) -> str:
        st = get_system_stats(); return f"Time: {st['time']}\nBattery: {st['battery']}\nRAM: {st['ram_percent']}% ({st['ram_avail_gb']}/{st['ram_total_gb']} GB free)\nVolume: {st['volume_percent']}% (Muted: {st['volume_muted']})"
    def open_url(self, url: str) -> str: self._check_abort(); u = url.strip(); u = u if u.startswith(("http://", "https://")) else "https://" + u; self.on_status("control", f"Opening {u[:32]}"); self.on_sfx("click"); webbrowser.open(u); return f"Opened URL: {u}"
    def open_folder(self, folder: str) -> str:
        self._check_abort(); raw = (folder or "").strip().strip('"').strip("'"); self.on_status("control", f"Opening {raw}"); home = Path.home()
        aliases = {"workspace": self.workspace_dir, "nexaworkspace": self.workspace_dir, "nexa": self.root_dir, "project": self.root_dir, "models": self.root_dir / "models", "skills": self.root_dir / "skills", "memory": self.root_dir / "memory", "src": self.root_dir / "src", "desktop": home / "Desktop", "downloads": home / "Downloads", "documents": home / "Documents", "pictures": home / "Pictures", "music": home / "Music", "videos": home / "Videos", "home": home, "appdata": Path(os.environ.get("APPDATA", str(home)))}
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
        if not target or not target.exists(): return f"NOT FOUND: Folder '{raw}' not found. Call see_screen() and double-click (clicks=2) if visible!"
        self.on_sfx("click"); subprocess.Popen(["explorer.exe", str(target)]); return f"SUCCESS: Opened folder: {target}"
    def launch_app(self, app_name: str) -> str:
        self._check_abort(); self.on_status("control", f"Opening {app_name}"); self.on_sfx("click"); app, low = app_name.strip(), app_name.strip().lower()
        sc = {"notepad": ["notepad.exe"], "calculator": ["calc.exe"], "calc": ["calc.exe"], "paint": ["mspaint.exe"], "explorer": ["explorer.exe"], "cmd": ["cmd.exe"], "powershell": ["powershell.exe"], "vscode": ["cmd", "/c", "code"], "vs code": ["cmd", "/c", "code"], "code": ["cmd", "/c", "code"], "chrome": ["cmd", "/c", "start", "", "chrome"], "edge": ["cmd", "/c", "start", "", "msedge"], "settings": ["cmd", "/c", "start", "", "ms-settings:"], "task manager": ["taskmgr.exe"], "spotify": ["cmd", "/c", "start", "", "spotify:"]}
        try:
            if low in sc:
                flags = getattr(subprocess, "CREATE_NO_WINDOW", 0) if low not in ("cmd", "powershell") else 0
                subprocess.Popen(sc[low], shell=False, creationflags=flags)
            elif os.path.exists(app): os.startfile(app)
            else: os.startfile(app)
            time.sleep(0.35); return f"SUCCESS: Launched {app}"
        except Exception as e: return f"Failed to launch '{app}': {e}"
    def list_open_windows(self) -> str:
        wins = list_windows_detailed()
        if not wins:
            return "Open windows (0): (none)"
        lines = [f"- {'[ACTIVE] ' if w['active'] else ''}{w['title']} ({w['exe'] or 'app'})" for w in wins[:35]]
        return f"Open windows ({len(wins)} total):\n" + "\n".join(lines)

    def close_window(self, title_substring: str) -> str:
        self._check_abort(); self.on_status("control", f"Closing {title_substring[:24]}"); self.on_sfx("click")
        return close_window_by_title(title_substring)

    def move_resize_window(self, title_substring: str, x: int, y: int, width: int, height: int) -> str:
        self._check_abort(); self.on_status("control", f"Resizing {title_substring[:20]}"); self.on_sfx("click")
        return move_resize_window(title_substring, x, y, width, height)

    def minimize_all_except(self, title_substring: str) -> str:
        self._check_abort(); self.on_status("control", "Focusing workspace"); self.on_sfx("click")
        return minimize_all_except(title_substring)

    def list_running_apps(self) -> str:
        wins = list_windows_detailed()
        apps = sorted({w["exe"] for w in wins if w.get("exe")})
        return f"Running windowed apps ({len(apps)}): " + (", ".join(apps) if apps else "(none)")

    def play_youtube(self, query: str) -> str:
        self._check_abort(); q = (query or "").strip()
        if not q: return "Provide a YouTube search query or URL."
        self.on_status("vision", f"YouTube: {q[:26]}"); self.on_sfx("click")
        url = q if q.startswith("http") else f"https://www.youtube.com/results?search_query={urllib.parse.quote_plus(q)}"
        webbrowser.open(url)
        return f"Opened YouTube for '{q}'. Call see_screen() next to click the video or click 'Skip' if an ad appears."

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

    def _snapshot_file(self, target: Path) -> None:
        if not target.exists() or not target.is_file(): return
        try:
            rel = str(target.relative_to(self.workspace_dir)).replace("\\", "/")
            shutil.copy2(target, self.snapshot_dir / f"{int(time.time()*1000)}__{rel.replace('/', '__')}")
            for old in sorted(self.snapshot_dir.glob("*__*"), reverse=True)[30:]:
                try: old.unlink()
                except Exception: pass
        except Exception: pass

    def workspace_create_file(self, rel_path: str, content: str) -> str:
        self._check_abort(); self.on_status("terminal", f"Saving {rel_path}"); self.on_sfx("type")
        t = self._safe_ws_path(rel_path); t.parent.mkdir(parents=True, exist_ok=True); self._snapshot_file(t)
        t.write_text(content, encoding="utf-8"); return f"Saved workspace file: {t} ({len(content)} chars)."

    def workspace_read_file(self, rel_path: str) -> str:
        t = self._safe_ws_path(rel_path)
        if not t.exists(): return f"Not found: {rel_path}"
        txt = t.read_text(encoding="utf-8", errors="replace"); return txt[:16000] + ("\n...[truncated]..." if len(txt) > 16000 else "")

    def workspace_edit_file(self, rel_path: str, old_text: str, new_text: str) -> str:
        self._check_abort(); t = self._safe_ws_path(rel_path)
        if not t.exists(): return f"Not found: {rel_path}"
        txt = t.read_text(encoding="utf-8", errors="replace")
        if old_text not in txt: return f"Target text not found in {rel_path}."
        self._snapshot_file(t); t.write_text(txt.replace(old_text, new_text, 1), encoding="utf-8"); return f"Updated {rel_path}."

    def workspace_undo(self, rel_path: str = "") -> str:
        snaps = sorted(self.snapshot_dir.glob("*__*"), reverse=True)
        if not snaps: return "No workspace snapshots available."
        trel = rel_path.strip().replace("\\", "/").lstrip("/")
        chosen = next(((s, s.name.split("__", 1)[1].replace("__", "/")) for s in snaps if not trel or s.name.split("__", 1)[1].replace("__", "/").lower() == trel.lower()), None)
        if not chosen: return f"No snapshot found for '{rel_path}'."
        dest = self._safe_ws_path(chosen[1]); dest.parent.mkdir(parents=True, exist_ok=True); shutil.copy2(chosen[0], dest); chosen[0].unlink(missing_ok=True); self.on_sfx("click")
        return f"SUCCESS: Restored '{chosen[1]}' from snapshot!"

    def automation_status(self) -> str:
        return "Desktop automation active. Press F2 to stop. " + self.list_open_windows()

    def wait_for_window(self, title: str, seconds: int = 5) -> str:
        target = title.strip().casefold()
        if not target:
            raise ValueError("Supply part of the window title.")
        deadline = time.monotonic() + min(15, max(0, seconds))
        while True:
            self._check_abort()
            matches = [w["title"] for w in list_windows_detailed() if target in w["title"].casefold()]
            if matches:
                return "Matching windows: " + " | ".join(matches[:8])
            if time.monotonic() >= deadline:
                return "Window did not appear within the requested time."
            self.abort_event.wait(0.2)

    def workspace_find_files(self, name: str) -> str:
        needle = name.strip().casefold()
        if not needle:
            raise ValueError("Supply part of the filename.")
        hits = []
        for folder, dirs, files in os.walk(self.workspace_dir):
            self._check_abort()
            dirs[:] = sorted(d for d in dirs if not d.startswith(".") and d != "node_modules"
                             and not os.path.isjunction(Path(folder, d)) and not Path(folder, d).is_symlink())
            for filename in sorted(files):
                if needle in filename.casefold() and not filename.startswith("."):
                    hits.append(str(Path(folder, filename).relative_to(self.workspace_dir)))
                    if len(hits) == 50:
                        return "\n".join(hits)
        return "\n".join(hits) or "No matching files."

    def workspace_list_snapshots(self) -> str:
        snaps = sorted(self.snapshot_dir.glob("*__*"), reverse=True)[:15]
        return "Snapshots:\n" + "\n".join(f"- {s.name.split('__',1)[1].replace('__','/')}" for s in snaps) if snaps else "No snapshots yet."

    def workspace_list_files(self, subfolder: str = "") -> str:
        base = self._safe_ws_path(subfolder) if subfolder else self.workspace_dir
        if not base.exists(): return "Workspace is empty."
        items = [f"- {p.relative_to(self.workspace_dir)} ({'[DIR]' if p.is_dir() else f'{p.stat().st_size} B'})" for p in sorted(base.rglob("*"))[:120] if ".snapshots" not in p.parts]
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

    def system_media_control(self, action: str) -> str: return media_action(action)

    def telegram_file(self, path: str) -> str:
        return self.telegram.send_file(self._safe_ws_path(path))

    def whatsapp_draft(self, number: str, message: str) -> str:
        return self.whatsapp_web(number, "draft", message)

    def whatsapp_web(self, recipient: str, action: str, message: str = "") -> str:
        from whatsapp_web import use
        return use(self, recipient, action, message)

    def plan_trip(self, origin: str, destination: str, days: int = 5,
                  start_date: str = None, end_date: str = None) -> str:
        from trek_integration import plan_trip
        return plan_trip(origin, destination, days=days,
                         start_date=start_date, end_date=end_date)

    def get_tool_schemas(self, query: Optional[str] = None, force_gui: bool = False) -> List[Dict[str, Any]]:
        all_schemas = [
            {"type": "function", "function": {"name": "see_screen", "description": "Capture FRESH full-screen image with translucent 0..1000 coordinate ruler + numbered Win32 UIA & Native Windows OS OCR badges. Supports multi-monitor (`monitor`: 1, 2, 'active', or 'all'). ALWAYS call before clicking!", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}, "monitor": {"description": "Monitor index (1, 2, ...), 'active', or 'all'", "type": ["integer", "string"]}}}}},
            {"type": "function", "function": {"name": "crop_screen", "description": "High-res uncompressed zoom crop of [x1,y1,x2,y2] (0..1000) with local UIA badges & exact 0..1000 grid. Call before clicking small/unlabeled targets!", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}, "upscale": {"type": "integer"}, "show_grid": {"type": "boolean"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UIA element by [mark_id] via Win32 SendInput. IMPORTANT: Use clicks=2 to open Desktop Icons and Explorer files/folders! Use clicks=1 for taskbar/buttons/links.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "click_text", "description": "Find a UIA element by name/label on screen and click its EXACT center! Use clicks=2 for desktop/folder items, clicks=1 for buttons/links/menus.", "parameters": {"type": "object", "properties": {"text_query": {"type": "string"}, "clicks": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "occurrence": {"type": "integer"}}, "required": ["text_query"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Exact Win32 click at normalized 0..1000 coords (x, y) read from the screenshot ruler or crop_screen grid.", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coords.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll the Windows pane under x,y (0–1000 in the latest capture). Supply direction and 1–30 wheel notches. For legacy signed amounts, positive is up and negative is down.", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "direction": {"type": "string", "enum": ["up", "down", "left", "right"]}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": []}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into focused input.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "web_search", "description": "Free multi-engine live web & news search (DDGS + Google News RSS + fallbacks).", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "max_results": {"type": "integer"}, "news": {"type": "boolean"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "web_fetch", "description": "Fetch and read clean text/docs from any URL.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}, "max_chars": {"type": "integer"}, "extract_links": {"type": "boolean"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "fetch_online_images", "description": "Fetch real online images for keywords and show them on Nexa's floating right-side visual stage (carousel/gallery with zoom, save, copy — does NOT pop open the main panel).", "parameters": {"type": "object", "properties": {"keywords": {"type": "string"}, "count": {"type": "integer"}, "title": {"type": "string"}, "show_on_stage": {"type": "boolean"}}, "required": ["keywords"]}}},
            {"type": "function", "function": {"name": "show_visual_card", "description": "Display a rich floating card on Nexa's right-side stage WITHOUT opening the small panel: mode='vs' (2 photos with VS badge + comparison rows), mode='research' (stock/topic brief with metric pills, bullets, optional photo), or mode='gallery'.", "parameters": {"type": "object", "properties": {"mode": {"type": "string", "enum": ["gallery", "vs", "research"]}, "title": {"type": "string"}, "subtitle": {"type": "string"}, "keywords": {"type": "string"}, "left_name": {"type": "string"}, "left_keywords": {"type": "string"}, "right_name": {"type": "string"}, "right_keywords": {"type": "string"}, "metrics": {"type": "array", "items": {"type": "object", "properties": {"label": {"type": "string"}, "value": {"type": "string"}, "tone": {"type": "string"}}}}, "bullets": {"type": "array", "items": {"type": "string"}}, "rows": {"type": "array", "items": {"type": "object", "properties": {"metric": {"type": "string"}, "left": {"type": "string"}, "right": {"type": "string"}, "value": {"type": "string"}}}}}, "required": ["mode", "title"]}}},
            {"type": "function", "function": {"name": "launch_swarm", "description": "Project Team: launches 5 parallel specialist sub-agents for complex research/coding goals.", "parameters": {"type": "object", "properties": {"goal": {"type": "string"}, "subtasks": {"type": "array", "items": {"type": "object", "properties": {"role": {"type": "string"}, "task": {"type": "string"}}}}}, "required": ["goal"]}}},
            {"type": "function", "function": {"name": "spawn_subagent", "description": "Delegate a focused subtask to a specialist sub-agent.", "parameters": {"type": "object", "properties": {"role": {"type": "string"}, "task": {"type": "string"}}, "required": ["role", "task"]}}},
            {"type": "function", "function": {"name": "memory_save", "description": "Save a fact into local RAG & Markdown memory (tier: 'long_term', 'short_term', 'user_profile', or 'soul'). Always save user's name to user_profile!", "parameters": {"type": "object", "properties": {"tier": {"type": "string", "enum": ["long_term", "short_term", "user_profile", "soul"]}, "content": {"type": "string"}, "category": {"type": "string"}}, "required": ["tier", "content"]}}},
            {"type": "function", "function": {"name": "memory_search", "description": "Hybrid local Vector + BM25 search across saved memories.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "k": {"type": "integer"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "memory_forget", "description": "Remove a memory by ID or phrase.", "parameters": {"type": "object", "properties": {"query_or_id": {"type": "string"}}, "required": ["query_or_id"]}}},
            {"type": "function", "function": {"name": "memory_read_file", "description": "Read SOUL.md, USER.md, MEMORY.md, or TODAY's log.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "search_past_chats", "description": "Search past saved conversation transcripts.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "list_skills", "description": "List installed Hermes-style skills.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "load_skill", "description": "Load full SKILL.md procedure for a named skill.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "skill_manage", "description": "Create, patch, edit, or delete a reusable skill in skills/<name>/SKILL.md.", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["create", "patch", "edit", "delete"]}, "name": {"type": "string"}, "description": {"type": "string"}, "content": {"type": "string"}, "old_string": {"type": "string"}, "new_string": {"type": "string"}}, "required": ["action", "name"]}}},
            {"type": "function", "function": {"name": "install_skill_from_source", "description": "Install a skill from ANY URL or local file path (auto-converts into skills/<topic>/SKILL.md).", "parameters": {"type": "object", "properties": {"source": {"type": "string"}, "skill_name": {"type": "string"}}, "required": ["source"]}}},
            {"type": "function", "function": {"name": "set_timer", "description": "Start a visible floating countdown timer box.", "parameters": {"type": "object", "properties": {"minutes": {"type": "number"}, "seconds": {"type": "number"}, "label": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "add_reminder", "description": "Schedule a silent background AM/PM reminder or daily cron.", "parameters": {"type": "object", "properties": {"time_str": {"type": "string"}, "message": {"type": "string"}, "repeat": {"type": "string", "enum": ["once", "daily", ""]}}, "required": ["time_str", "message"]}}},
            {"type": "function", "function": {"name": "list_reminders", "description": "List active scheduled reminders.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "delete_reminder", "description": "Cancel a scheduled reminder by ID.", "parameters": {"type": "object", "properties": {"job_id": {"type": "integer"}}, "required": ["job_id"]}}},
            {"type": "function", "function": {"name": "create_routine", "description": "Save a Voice Macro Routine.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}, "description": {"type": "string"}, "steps": {"type": "array", "items": {"type": "object", "properties": {"tool": {"type": "string"}, "args": {"type": "object"}}}}}, "required": ["name", "steps"]}}},
            {"type": "function", "function": {"name": "list_routines", "description": "List saved voice macro routines.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "delete_routine", "description": "Delete a saved routine.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "run_routine", "description": "Run a saved voice macro routine.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "dock_slime", "description": "Stick Nexa slime onto a screen edge ('left', 'right', 'top', 'bottom').", "parameters": {"type": "object", "properties": {"edge": {"type": "string", "enum": ["left", "right", "top", "bottom"]}}, "required": ["edge"]}}},
            {"type": "function", "function": {"name": "set_system_volume", "description": "Set exact Windows master volume (0-100).", "parameters": {"type": "object", "properties": {"level": {"type": "integer"}}, "required": ["level"]}}},
            {"type": "function", "function": {"name": "adjust_system_volume", "description": "Adjust master volume by delta.", "parameters": {"type": "object", "properties": {"delta": {"type": "integer"}}, "required": ["delta"]}}},
            {"type": "function", "function": {"name": "get_system_volume", "description": "Check current Windows master volume.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "set_system_mute", "description": "Mute or unmute master audio.", "parameters": {"type": "object", "properties": {"muted": {"type": "boolean"}}, "required": ["muted"]}}},
            {"type": "function", "function": {"name": "list_audio_apps", "description": "List active audio apps.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "set_app_volume", "description": "Set volume (0-100) for a specific app.", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}, "level": {"type": "integer"}}, "required": ["app_name", "level"]}}},
            {"type": "function", "function": {"name": "snap_window", "description": "Snap/tile a window ('left', 'right', 'maximize', 'minimize', 'center').", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}, "position": {"type": "string", "enum": ["left", "right", "maximize", "minimize", "center"]}}, "required": ["position"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "write_clipboard", "description": "Write text to Windows clipboard.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "append_clipboard", "description": "Append text to Windows clipboard.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "separator": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "edit_clipboard", "description": "Find & replace inside Windows clipboard.", "parameters": {"type": "object", "properties": {"find_text": {"type": "string"}, "replace_text": {"type": "string"}, "replace_all": {"type": "boolean"}}, "required": ["find_text", "replace_text"]}}},
            {"type": "function", "function": {"name": "get_clipboard_history", "description": "List last 10 clipboard items.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "get_system_info", "description": "Get live PC time, battery, RAM, and volume.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL in browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Windows Explorer.", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
            {"type": "function", "function": {"name": "launch_app", "description": "Launch a Windows application.", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}}, "required": ["app_name"]}}},
            {"type": "function", "function": {"name": "list_open_windows", "description": "List all visible desktop windows with exact titles, process names, active status, and count.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "close_window", "description": "Safely close ONLY the specific window matching title_substring (via WM_CLOSE). NEVER use Alt+F4 when closing a named window!", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "move_resize_window", "description": "Move and resize a specific window to exact (x, y, width, height) pixels.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}, "x": {"type": "integer"}, "y": {"type": "integer"}, "width": {"type": "integer"}, "height": {"type": "integer"}}, "required": ["title_substring", "x", "y", "width", "height"]}}},
            {"type": "function", "function": {"name": "minimize_all_except", "description": "Minimize all windows except the one matching title_substring.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "list_running_apps", "description": "List currently running windowed applications.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "play_youtube", "description": "Open YouTube search or video URL in the browser. Follow up with see_screen() to click the video or skip ads.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "focus_window", "description": "Bring a window matching title_substring to foreground.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "workspace_create_file", "description": "Create/overwrite file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "content": {"type": "string"}}, "required": ["rel_path", "content"]}}},
            {"type": "function", "function": {"name": "workspace_read_file", "description": "Read a file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}, "required": ["rel_path"]}}},
            {"type": "function", "function": {"name": "workspace_edit_file", "description": "Edit a file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "old_text": {"type": "string"}, "new_text": {"type": "string"}}, "required": ["rel_path", "old_text", "new_text"]}}},
            {"type": "function", "function": {"name": "workspace_undo", "description": "Undo the last file edit in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "workspace_list_snapshots", "description": "List NexaWorkspace undo snapshots.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "workspace_list_files", "description": "List files inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"subfolder": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "run_terminal", "description": "Run a PowerShell command.", "parameters": {"type": "object", "properties": {"command": {"type": "string"}, "cwd": {"type": "string"}, "timeout": {"type": "integer"}}, "required": ["command"]}}},
            {"type": "function", "function": {"name": "system_media_control", "description": "Control media playback.", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["volume_up", "volume_down", "mute", "play_pause", "next", "previous"]}}, "required": ["action"]}}},
            {"type": "function", "function": {"name": "send_to_mobile", "description": "Forward a task or command to the user's connected Android phone (e.g. send WhatsApp message, make a call, toggle flashlight/Bluetooth/Wi-Fi, set phone alarm, read phone notifications).", "parameters": {"type": "object", "properties": {"task": {"type": "string", "description": "Natural language task for the phone"}, "tool": {"type": "string", "description": "Optional specific mobile tool name"}, "args": {"type": "object", "description": "Optional JSON arguments for the mobile tool"}, "wait_for_result": {"type": "boolean"}}, "required": ["task"]}}},
        ]
        all_schemas.extend(project_tools.SCHEMAS)
        all_schemas.extend([
            project_tools.schema("automation_status","Inspect the active desktop automation session and visible windows.",{},[]),
            project_tools.schema("wait_for_window","Wait briefly for a visible window by title.",
                                 {"title":{"type":"string"},"seconds":{"type":"integer"}}, ["title"]),
            project_tools.schema("workspace_find_files","Find a workspace file by part of its filename.",
                                 {"name":{"type":"string"}}, ["name"])
        ])
        all_schemas.append(project_tools.schema("whatsapp_web","Open WhatsApp Web in the configured Chrome profile, find the recipient, and perform the explicitly requested action.",
            {"recipient":{"type":"string"},"action":{"type":"string","enum":["open","draft","send","voice_call","video_call"]},"message":{"type":"string"}},["recipient","action"]))
        for name, description, fields in [
            ("whatsapp_draft", "Open an addressed WhatsApp Web draft in Chrome. Verify the recipient before sending.", ["number", "message"]),
            ("telegram_file", "Deliver a workspace report, photo or file to the configured Telegram owner when requested.", ["path"])
        ]:
            all_schemas.append({"type":"function","function":{"name":name,"description":description,"parameters":{"type":"object","properties":{k:{"type":"string"} for k in fields},"required":fields}}})
        if query is None:
            return all_schemas
        q = query.lower()
        selected = {
            "see_screen", "click_element", "click_text", "mouse_click", "type_text",
            "web_search", "web_fetch", "memory_save", "memory_search",
            "launch_app", "open_folder", "open_url", "get_system_info", "load_skill", "workspace_find_files", "wait_for_window",
            "fetch_online_images", "show_visual_card",
        }
        if re.search(r"trip|route|distance|map|travel|weather", q): selected.add("plan_trip")
        if force_gui or re.search(r"trip|route|weather|rain|forecast|map|globe|geograph|earth|god.{0,3}eye|terrain|satellite|flight|aircraft|news|brief|trek|cesium|casium|atmos|atoms|monitor|itinerary|budget|journey|stop", q): selected.update(project_tools.NAMES)
        if "whatsapp" in q: selected.update({"whatsapp_web","see_screen"})
        if "telegram" in q: selected.update({"telegram_file", "workspace_create_file"})
        if force_gui or re.search(r"\b(?:screen|click|crop|zoom|scroll|drag|hotkey|press|window|windows|snap|tile|dock|monitor|desktop|icon|folder|button|menu|type|tab|close|minimize|maximize|focus|youtube|video|ad|skip|apps|running)\b", q):
            selected.update({"crop_screen", "mouse_drag", "mouse_scroll", "press_hotkey", "press_key", "snap_window", "list_open_windows", "close_window", "move_resize_window", "minimize_all_except", "list_running_apps", "play_youtube", "focus_window", "dock_slime"})
        if re.search(r"\b(?:code|file|workspace|script|python|build|edit|create|read|undo|snapshot|terminal|powershell|cmd|command|run|debug|refactor|project)\b", q):
            selected.update({"workspace_create_file", "workspace_read_file", "workspace_edit_file", "workspace_undo", "workspace_list_snapshots", "workspace_list_files", "run_terminal"})
        if re.search(r"\b(?:volume|mute|unmute|sound|audio|music|song|track|pause|play|clipboard|copy|copied|paste|louder|quieter)\b", q):
            selected.update({"set_system_volume", "adjust_system_volume", "get_system_volume", "set_system_mute", "list_audio_apps", "set_app_volume", "system_media_control", "read_clipboard", "write_clipboard", "append_clipboard", "edit_clipboard", "get_clipboard_history"})
        if re.search(r"\b(?:timer|remind|reminder|alarm|schedule|cron|routine|macro|minutes|seconds|am|pm)\b", q):
            selected.update({"set_timer", "add_reminder", "list_reminders", "delete_reminder", "create_routine", "list_routines", "delete_routine", "run_routine"})
        if re.search(r"\b(?:swarm|sub-?agent|parallel|research|compare|vs|stock|stocks|skill|skills|memory|forget|past|history|chat|soul)\b", q):
            selected.update({"launch_swarm", "spawn_subagent", "list_skills", "load_skill", "skill_manage", "install_skill_from_source", "memory_forget", "memory_read_file", "search_past_chats"})
        if re.search(r"\b(?:mobile|phone|android|whatsapp|call|sms|text|alarm|flashlight|torch|bluetooth|wifi|ring|notify|notification)\b", q):
            if not "whatsapp" in q: selected.add("send_to_mobile")
        return [s for s in all_schemas if s["function"]["name"] in selected]

    def execute_tool(self, name: str, args: Dict[str, Any]) -> Dict[str, Any]:
        self._check_abort()
        if name.startswith("_"): return {"text":"Unknown tool."}
        if name in project_tools.NAMES:
            self.on_status("mapping", "Mapping · " + name.replace("_", " "))
            try:
                return {"text":str(project_tools.dispatch(name, args, cancel=self.abort_event))}
            except Exception as exc:
                return {"text":f"{name} failed: {exc}"}
        if name == "fetch_webpage": name = "web_fetch"
        if name == "save_memory": name = "memory_save"
        if name == "search_memory": name = "memory_search"
        fn = getattr(self, name, None)
        if not callable(fn): return {"text": f"Unknown tool: {name}"}
        raw = dict(args or {})
        aliases = {
            "open_folder": {"path": "folder", "folder_name": "folder", "name": "folder", "dir": "folder"},
            "click_element": {"id": "mark_id", "element_id": "mark_id"},
            "click_text": {"text": "text_query", "query": "text_query", "label": "text_query"},
            "launch_app": {"app": "app_name", "name": "app_name", "application": "app_name"},
            "focus_window": {"title": "title_substring", "window": "title_substring"},
            "set_system_volume": {"volume": "level", "percent": "level", "value": "level"},
            "set_app_volume": {"app": "app_name", "volume": "level", "percent": "level"},
            "adjust_system_volume": {"change": "delta", "amount": "delta"},
            "write_clipboard": {"content": "text", "value": "text"},
            "append_clipboard": {"content": "text", "value": "text"},
            "edit_clipboard": {"old_text": "find_text", "find": "find_text", "new_text": "replace_text", "replace": "replace_text"},
            "web_search": {"q": "query", "search": "query"},
            "install_skill_from_source": {"url": "source", "link": "source", "file": "source", "path": "source", "name": "skill_name"},
            "workspace_create_file": {"path": "rel_path", "filename": "rel_path", "file_path": "rel_path"},
            "workspace_read_file": {"path": "rel_path", "filename": "rel_path"},
            "run_terminal": {"cmd": "command"},
        }
        for w, r in aliases.get(name, {}).items():
            if w in raw and r not in raw: raw[r] = raw.pop(w)
        valid = set(inspect.signature(fn).parameters.keys())
        res = fn(**{k: v for k, v in raw.items() if k in valid})
        return res if isinstance(res, dict) else {"text": str(res)}

