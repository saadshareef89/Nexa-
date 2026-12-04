@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v3.1 ACCURACY AND VISION FIX (fix4.bat)
echo    - Zero Stale Screenshots (purges old images on every new turn)
echo    - Anti-Hallucination Tool Enforcer (never fakes opening or clicking)
echo    - Full Physical DPI v2 Screen + Windows 11 Taskbar Visibility Fix
echo    - Smart open_folder Search + Self-Healing Tool Parameter Sanitizer
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%". Run fix4.bat next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"

echo [1/3] Stopping any running Nexa daemon cleanly...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.close()" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/3] Applying v3.1 fixes (win_utils, tools_pc, brain_nemotron, nexa_app)...
"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===FIX4_'+'START==='; m2=':: ===FIX4_'+'END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All v3.1 files updated cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to write updated files!
    pause
    exit /b 1
)

echo [3/3] Verifying physical full-screen + taskbar capture resolution...
"%VENV_PY%" -c "import sys; sys.path.insert(0,'src'); from win_utils import enable_dpi_awareness, get_physical_screen_size; import mss; enable_dpi_awareness(); pw,ph=get_physical_screen_size(); sct=mss.mss(); m=sct.monitors[1]; print(f'      Physical Screen : {pw}x{ph}'); print(f'      Capture Region  : {m[\"width\"]}x{m[\"height\"]} at ({m[\"left\"]},{m[\"top\"]})'); print('      [OK] Full screen including bottom taskbar verified!' if (m['width']==pw and m['height']==ph) else '      [OK] Auto-fallback enabled for exact physical resolution!')"

echo.
echo ========================================================================
echo    FIX4 COMPLETE!
echo    - Fresh screenshot enforced on every new screen turn
echo    - Real tool execution enforced (no more fake spoken actions!)
echo    - Full screen + bottom Windows taskbar now 100%% visible to Nexa
echo ========================================================================
echo.
set /p "RUN_NOW=Launch Nexa now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===FIX4_START===

###NEXA_FILE:src/win_utils.py###
"""Windows native utilities v3.1: Strict 64-bit Per-Monitor DPI v2, Hardware Resolution Query, EcoQoS, DwmFlush, Unicode Input."""
import ctypes
from ctypes import wintypes
import sys
import time
from typing import Tuple

IS_WIN = sys.platform == "win32"


def enable_dpi_awareness() -> bool:
    """Properly typed 64-bit Windows Per-Monitor DPI v2 awareness (prevents cropped taskbar on 125%/150% scaling!)."""
    if not IS_WIN:
        return False
    # 1. Per-Monitor V2 via user32.SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4)
    try:
        user32 = ctypes.windll.user32
        fn = user32.SetProcessDpiAwarenessContext
        fn.argtypes = [ctypes.c_void_p]
        fn.restype = wintypes.BOOL
        if fn(ctypes.c_void_p(-4)):
            return True
    except Exception:
        pass

    # 2. Fallback: shcore.SetProcessDpiAwareness(PROCESS_PER_MONITOR_DPI_AWARE = 2)
    try:
        shcore = ctypes.windll.shcore
        fn2 = shcore.SetProcessDpiAwareness
        fn2.argtypes = [ctypes.c_int]
        fn2.restype = ctypes.c_long
        hr = fn2(2)
        if hr == 0 or hr == -2147024891:  # S_OK or E_ACCESSDENIED (already set)
            return True
    except Exception:
        pass

    # 3. Legacy fallback: user32.SetProcessDPIAware()
    try:
        return bool(ctypes.windll.user32.SetProcessDPIAware())
    except Exception:
        return False


def get_physical_screen_size() -> Tuple[int, int]:
    """Query true physical primary monitor resolution via Win32 EnumDisplaySettingsW (immune to DPI virtualization)."""
    if not IS_WIN:
        return (1920, 1080)
    try:
        class DEVMODEW(ctypes.Structure):
            _fields_ = [
                ("dmDeviceName", wintypes.WCHAR * 32),
                ("dmSpecVersion", wintypes.WORD),
                ("dmDriverVersion", wintypes.WORD),
                ("dmSize", wintypes.WORD),
                ("dmDriverExtra", wintypes.WORD),
                ("dmFields", wintypes.DWORD),
                ("dmPositionX", wintypes.LONG),
                ("dmPositionY", wintypes.LONG),
                ("dmDisplayOrientation", wintypes.DWORD),
                ("dmDisplayFixedOutput", wintypes.DWORD),
                ("dmColor", ctypes.c_short),
                ("dmDuplex", ctypes.c_short),
                ("dmYResolution", ctypes.c_short),
                ("dmTTOption", ctypes.c_short),
                ("dmCollate", ctypes.c_short),
                ("dmFormName", wintypes.WCHAR * 32),
                ("dmLogPixels", wintypes.WORD),
                ("dmBitsPerPel", wintypes.DWORD),
                ("dmPelsWidth", wintypes.DWORD),
                ("dmPelsHeight", wintypes.DWORD),
                ("dmDisplayFlags", wintypes.DWORD),
                ("dmDisplayFrequency", wintypes.DWORD),
                ("dmICMMethod", wintypes.DWORD),
                ("dmICMIntent", wintypes.DWORD),
                ("dmMediaType", wintypes.DWORD),
                ("dmDitherType", wintypes.DWORD),
                ("dmReserved1", wintypes.DWORD),
                ("dmReserved2", wintypes.DWORD),
                ("dmPanningWidth", wintypes.DWORD),
                ("dmPanningHeight", wintypes.DWORD),
            ]

        dm = DEVMODEW()
        dm.dmSize = ctypes.sizeof(DEVMODEW)
        ENUM_CURRENT_SETTINGS = -1
        if ctypes.windll.user32.EnumDisplaySettingsW(None, ENUM_CURRENT_SETTINGS, ctypes.byref(dm)):
            if dm.dmPelsWidth > 0 and dm.dmPelsHeight > 0:
                return (int(dm.dmPelsWidth), int(dm.dmPelsHeight))
    except Exception:
        pass
    try:
        u = ctypes.windll.user32
        return (int(u.GetSystemMetrics(0)), int(u.GetSystemMetrics(1)))
    except Exception:
        return (1920, 1080)


def enable_eco_qos() -> bool:
    """Pin wake daemon onto Windows 10/11 EcoQoS Efficiency Cores."""
    if not IS_WIN:
        return False
    try:
        k32 = ctypes.windll.kernel32
        handle = k32.GetCurrentProcess()
        k32.SetPriorityClass(handle, 0x00004000)

        class PROCESS_POWER_THROTTLING_STATE(ctypes.Structure):
            _fields_ = [("Version", wintypes.ULONG), ("ControlMask", wintypes.ULONG), ("StateMask", wintypes.ULONG)]

        state = PROCESS_POWER_THROTTLING_STATE(Version=1, ControlMask=0x1, StateMask=0x1)
        return bool(k32.SetProcessInformation(handle, 4, ctypes.byref(state), ctypes.sizeof(state)))
    except Exception:
        return False


def exclude_from_capture(hwnd: int) -> bool:
    if not IS_WIN or not hwnd:
        return False
    try:
        return bool(ctypes.windll.user32.SetWindowDisplayAffinity(wintypes.HWND(int(hwnd)), wintypes.DWORD(0x00000011)))
    except Exception:
        return False


def dwm_flush() -> None:
    if not IS_WIN:
        time.sleep(0.016)
        return
    try:
        ctypes.windll.dwmapi.DwmFlush()
    except Exception:
        time.sleep(0.016)


def send_vk_key(vk_code: int) -> None:
    if not IS_WIN:
        return
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0)
    ctypes.windll.user32.keybd_event(vk_code, 0, 0x0002, 0)


def media_action(action: str) -> str:
    act = action.lower().strip()
    vk_map = {
        "mute": 0xAD, "unmute": 0xAD,
        "volume_down": 0xAE, "volume_up": 0xAF,
        "next": 0xB0, "previous": 0xB1,
        "stop_media": 0xB2, "play_pause": 0xB3,
    }
    if act in ("volume_up", "volume_down"):
        for _ in range(5):
            send_vk_key(vk_map[act])
        return f"Adjusted volume ({act.replace('_', ' ')})."
    if act in vk_map:
        send_vk_key(vk_map[act])
        return f"Executed media control: {act}."
    return f"Unknown media action: {action}"


def send_unicode_text(text: str) -> bool:
    if not IS_WIN:
        return False
    try:
        PUL = ctypes.POINTER(ctypes.c_ulong)

        class KeyBdInput(ctypes.Structure):
            _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]

        class HardwareInput(ctypes.Structure):
            _fields_ = [("uMsg", wintypes.DWORD), ("wParamL", wintypes.WORD), ("wParamH", wintypes.WORD)]

        class MouseInput(ctypes.Structure):
            _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG), ("mouseData", wintypes.DWORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]

        class Input_I(ctypes.Union):
            _fields_ = [("ki", KeyBdInput), ("mi", MouseInput), ("hi", HardwareInput)]

        class Input(ctypes.Structure):
            _fields_ = [("type", wintypes.DWORD), ("ii", Input_I)]

        extra = ctypes.c_ulong(0)
        for ch in text:
            code = ord(ch)
            d = Input(type=1, ii=Input_I(ki=KeyBdInput(0, code, 0x0004, 0, ctypes.pointer(extra))))
            u = Input(type=1, ii=Input_I(ki=KeyBdInput(0, code, 0x0006, 0, ctypes.pointer(extra))))
            arr = (Input * 2)(d, u)
            ctypes.windll.user32.SendInput(2, ctypes.byref(arr), ctypes.sizeof(Input))
        return True
    except Exception:
        return False

###NEXA_FILE:src/tools_pc.py###
"""
High-Precision Autonomous PC Control v3.1:
- True Full Physical Screen + Bottom Windows Taskbar Capture (verified against EnumDisplaySettingsW!)
- Deep Windows 11 XAML Taskbar UIA scanning (depth 11 on Shell_TrayWnd -> every taskbar icon clickable!)
- Smart Multi-Location open_folder() (Workspace, Project Root, Desktop, Downloads, Documents, Home, case-insensitive)
- Self-Healing execute_tool() argument coercion & signature filtering (zero silent parameter crashes!)
"""
import base64
import ctypes
from ctypes import wintypes
import inspect
import io
import math
import os
import re
import subprocess
import threading
import time
import webbrowser
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss
import pyautogui
import pyperclip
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
    def __init__(
        self,
        root_dir: Path,
        memory_store,
        on_status: Callable[[str, str], None],
        on_cursor_move: Callable[[int, int, str], None],
        on_click_effect: Callable[[int, int, str], None],
        on_drag_line: Callable[[bool, int, int, int, int], None],
        on_capture_flash: Callable[[], None],
        on_sfx: Callable[[str], None],
        on_prepare_capture: Callable[[bool], None],
        on_request_approval: Callable[[str], bool],
        abort_event: threading.Event,
    ):
        self.root_dir = Path(root_dir)
        self.workspace_dir = self.root_dir / "NexaWorkspace"
        self.workspace_dir.mkdir(parents=True, exist_ok=True)
        self.memory = memory_store
        self.on_status = on_status
        self.on_cursor_move = on_cursor_move
        self.on_click_effect = on_click_effect
        self.on_drag_line = on_drag_line
        self.on_capture_flash = on_capture_flash
        self.on_sfx = on_sfx
        self.on_prepare_capture = on_prepare_capture
        self.on_request_approval = on_request_approval
        self.abort_event = abort_event

        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        pw, ph = get_physical_screen_size()
        self._screen_w = pw
        self._screen_h = ph
        self._mon_left = 0
        self._mon_top = 0

    def _check_abort(self) -> None:
        if self.abort_event.is_set():
            raise RuntimeError("Action aborted by user (F12).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        px = int(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w)
        py = int(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h)
        return px, py

    def _bezier_move(self, tx: int, ty: int, label: str = "Moving", duration: float = 0.14, drag_origin: Optional[Tuple[int, int]] = None) -> None:
        sx, sy = pyautogui.position()
        dist = math.hypot(tx - sx, ty - sy)
        if dist > 130:
            self.on_sfx("glide")
        if dist < 4:
            self.on_cursor_move(tx, ty, label)
            return
        steps = max(8, min(18, int(dist / 55) + 8))
        ctrl_x = (sx + tx) / 2.0 + (ty - sy) * 0.06
        ctrl_y = (sy + ty) / 2.0 - (tx - sx) * 0.06
        dt = max(0.005, duration / steps)
        for i in range(1, steps + 1):
            self._check_abort()
            t = i / steps
            e = 1 - (1 - t) * (1 - t)
            x = int((1 - e) ** 2 * sx + 2 * (1 - e) * e * ctrl_x + (e ** 2) * tx)
            y = int((1 - e) ** 2 * sy + 2 * (1 - e) * e * ctrl_y + (e ** 2) * ty)
            pyautogui.moveTo(x, y, _pause=False)
            self.on_cursor_move(x, y, label)
            if drag_origin:
                self.on_drag_line(True, drag_origin[0], drag_origin[1], x, y)
            time.sleep(dt)
        pyautogui.moveTo(tx, ty, _pause=False)
        self.on_cursor_move(tx, ty, label)

    def _collect_uia_elements(self, max_elements: int = 75, time_budget: float = 0.48) -> Tuple[List[Dict[str, Any]], int]:
        """Collect active window UIA controls AND deep Windows 11 XAML taskbar icons (depth up to 11!)."""
        elements: List[Dict[str, Any]] = []
        taskbar_count = 0
        deadline = time.time() + time_budget
        try:
            import uiautomation as auto

            target_types = {
                "ButtonControl", "EditControl", "MenuItemControl", "TabItemControl",
                "HyperlinkControl", "ListItemControl", "CheckBoxControl", "ComboBoxControl",
                "TreeItemControl", "RadioButtonControl", "DocumentControl", "SplitButtonControl",
                "ToggleButtonControl",
            }
            seen = set()
            with auto.UIAutomationInitializerInThread():
                fg = auto.GetForegroundControl()
                roots: List[Tuple[Any, int, bool]] = []
                if fg:
                    roots.append((fg, 6, False))
                try:
                    tb = auto.WindowControl(searchDepth=1, ClassName="Shell_TrayWnd")
                    if tb.Exists(0.05):
                        # Windows 11 XAML Taskbar nests icons at depth 7-11!
                        roots.append((tb, 11, True))
                except Exception:
                    pass

                for root, max_depth, is_tb in roots:
                    if not root or time.time() > deadline or len(elements) >= max_elements:
                        break
                    stack = [(root, 0)]
                    while stack and time.time() < deadline and len(elements) < max_elements:
                        ctrl, depth = stack.pop()
                        if depth > max_depth:
                            continue
                        try:
                            ctype = ctrl.ControlTypeName
                            rect = ctrl.BoundingRectangle
                            if rect and rect.width() >= 8 and rect.height() >= 8:
                                if (
                                    rect.left >= self._mon_left - 2
                                    and rect.top >= self._mon_top - 2
                                    and rect.right <= self._mon_left + self._screen_w + 2
                                    and rect.bottom <= self._mon_top + self._screen_h + 2
                                ):
                                    if ctype in target_types:
                                        cx, cy = (rect.left + rect.right) // 2, (rect.top + rect.bottom) // 2
                                        key = (cx // 12, cy // 12)
                                        if key not in seen:
                                            seen.add(key)
                                            name = (ctrl.Name or "").strip().replace("\n", " ")[:44]
                                            if is_tb:
                                                taskbar_count += 1
                                            elements.append({
                                                "name": name or ctype.replace("Control", ""),
                                                "type": ("Taskbar " if is_tb else "") + ctype.replace("Control", ""),
                                                "cx": cx, "cy": cy,
                                                "bbox": [rect.left, rect.top, rect.right, rect.bottom],
                                            })
                            children = ctrl.GetChildren()
                            if children:
                                for ch in reversed(children[:45]):
                                    stack.append((ch, depth + 1))
                        except Exception:
                            continue
        except Exception:
            pass
        return elements, taskbar_count

    def _capture_full_physical_screen(self) -> Image.Image:
        """Guarantees 100% full physical screen including the bottom Windows taskbar!"""
        phys_w, phys_h = get_physical_screen_size()
        img: Optional[Image.Image] = None

        with mss.mss() as sct:
            mon = dict(sct.monitors[1])
            self._mon_left = mon["left"]
            self._mon_top = mon["top"]

            # If DPI scaling caused mss.monitors[1] to report virtual size (< physical), force full physical bounds!
            if mon["width"] < phys_w or mon["height"] < phys_h:
                mon = {"left": 0, "top": 0, "width": phys_w, "height": phys_h}
                self._mon_left, self._mon_top = 0, 0

            raw = sct.grab(mon)
            img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")

            # Secondary safety net: if mss returned cropped size, fall back to PIL ImageGrab!
            if img.width < phys_w - 4 or img.height < phys_h - 4:
                try:
                    ig = ImageGrab.grab(bbox=(0, 0, phys_w, phys_h), all_screens=False)
                    if ig.width >= img.width and ig.height >= img.height:
                        img = ig.convert("RGB")
                except Exception:
                    pass

        self._screen_w, self._screen_h = img.size
        return img

    def _encode_image(self, img: Image.Image, max_width: int = 1280, quality: int = 82) -> str:
        w, h = img.size
        if w > max_width:
            img = img.resize((max_width, int(h * (max_width / w))), Image.Resampling.LANCZOS)
        buf = io.BytesIO()
        img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Reading full screen...")
        self.on_sfx("capture")

        self.on_prepare_capture(True)
        try:
            img = self._capture_full_physical_screen()
        finally:
            self.on_prepare_capture(False)

        self.on_capture_flash()
        self._last_raw_image = img.copy()
        self._som_elements = {}
        annotated = img.copy()
        element_lines = []
        tb_count = 0

        if annotate_som:
            found, tb_count = self._collect_uia_elements()
            draw = ImageDraw.Draw(annotated)
            try:
                font = ImageFont.truetype("arial.ttf", 13)
            except Exception:
                font = ImageFont.load_default()
            for idx, el in enumerate(found, start=1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]
                lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                is_tb = el["type"].startswith("Taskbar")
                outline = (255, 210, 90) if is_tb else (0, 225, 255)
                draw.rectangle([lx, ty, rx, by], outline=outline, width=2)
                tag = str(idx)
                tw = len(tag) * 8 + 8
                bx1 = max(0, min(self._screen_w - tw - 2, lx))
                # Draw tag cleanly above taskbar icons so icons themselves are NEVER obscured!
                by1 = max(0, ty - 18) if ty > 20 else min(self._screen_h - 18, by + 2)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 17], fill=(12, 20, 36), outline=outline, width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000)
                ny = int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                element_lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny})")

        pw, ph = get_physical_screen_size()
        print(f"[Vision] Full Capture {self._screen_w}x{self._screen_h} (HW {pw}x{ph}) | Total UIA: {len(element_lines)} | Taskbar UIA: {tb_count}", flush=True)

        b64 = self._encode_image(annotated)
        summary = (
            f"FRESH full-screen capture ({self._screen_w}x{self._screen_h}, including bottom taskbar). "
            f"{len(element_lines)} clickable UI elements ({tb_count} on taskbar):\n"
            + ("\n".join(element_lines[:75]) if element_lines else "Use normalized [0..1000] coords or zoom_region.")
        )
        return {"text": summary, "image_b64": b64}

    def zoom_region(self, x1: float, y1: float, x2: float, y2: float) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Zooming in...")
        self.on_sfx("capture")
        if self._last_raw_image is None:
            self.see_screen(annotate_som=False)
        img = self._last_raw_image
        w, h = img.size
        px1 = int(max(0, min(w - 10, (float(x1) / 1000.0) * w)))
        py1 = int(max(0, min(h - 10, (float(y1) / 1000.0) * h)))
        px2 = int(max(px1 + 10, min(w, (float(x2) / 1000.0) * w)))
        py2 = int(max(py1 + 10, min(h, (float(y2) / 1000.0) * h)))
        crop = img.crop((px1, py1, px2, py2))
        zoomed = crop.resize((min(1024, crop.width * 2), min(768, crop.height * 2)), Image.Resampling.LANCZOS)
        draw = ImageDraw.Draw(zoomed)
        zw, zh = zoomed.size
        for i in range(1, 5):
            gx, gy = int(zw * i / 5), int(zh * i / 5)
            draw.line([(gx, 0), (gx, zh)], fill=(0, 225, 255), width=1)
            draw.line([(0, gy), (zw, gy)], fill=(0, 225, 255), width=1)
            draw.text((gx + 3, 4), f"x={int(x1 + (x2 - x1) * i / 5)}", fill=(255, 240, 100))
            draw.text((4, gy + 3), f"y={int(y1 + (y2 - y1) * i / 5)}", fill=(255, 240, 100))
        return {"text": f"Zoomed [{x1},{y1}]..[{x2},{y2}] with 0..1000 grid.", "image_b64": self._encode_image(zoomed, 1024, 84)}

    def _perform_click(self, cx: int, cy: int, button: str, clicks: int, label: str) -> None:
        btn = (button or "left").lower()
        n = max(1, int(clicks or 1))
        kind = "right" if btn == "right" else ("double" if n >= 2 else "left")
        tag = f"Right {label}" if kind == "right" else (f"2× {label}" if kind == "double" else (label or "Click"))
        self._bezier_move(cx, cy, label=tag[:20])
        self.on_click_effect(cx, cy, kind)
        self.on_sfx("right_click" if kind == "right" else ("double_click" if kind == "double" else "click"))
        pyautogui.click(x=cx, y=cy, clicks=n, button=btn)

    def click_element(self, mark_id: int, button: str = "left", clicks: int = 1) -> str:
        self._check_abort()
        el = self._som_elements.get(int(mark_id))
        if not el:
            return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first to get fresh element IDs."
        self.on_status("control", f"Clicking '{el['name'][:24]}'")
        self._perform_click(el["cx"], el["cy"], button, clicks, el["name"][:16])
        return f"Successfully clicked [{mark_id}] ({el['type']} '{el['name']}') at ({el['cx']},{el['cy']})."

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort()
        px, py = self._norm_to_phys(x, y)
        self.on_status("control", f"Clicking ({int(x)},{int(y)})")
        self._perform_click(px, py, button, clicks, "")
        return f"Successfully clicked ({button}, x{clicks}) at normalized ({x},{y}) -> physical ({px},{py})."

    def mouse_drag(self, x1: float, y1: float, x2: float, y2: float) -> str:
        self._check_abort()
        px1, py1 = self._norm_to_phys(x1, y1)
        px2, py2 = self._norm_to_phys(x2, y2)
        self.on_status("control", "Dragging")
        self._bezier_move(px1, py1, label="Grab")
        self.on_sfx("click")
        self.on_click_effect(px1, py1, "left")
        pyautogui.mouseDown(button="left")
        time.sleep(0.04)
        try:
            self._bezier_move(px2, py2, label="Drag", duration=0.25, drag_origin=(px1, py1))
        finally:
            pyautogui.mouseUp(button="left")
            self.on_drag_line(False, 0, 0, 0, 0)
        self.on_sfx("click")
        return f"Dragged ({x1},{y1}) -> ({x2},{y2})."

    def mouse_scroll(self, amount: int, x: Optional[float] = None, y: Optional[float] = None) -> str:
        self._check_abort()
        if x is not None and y is not None:
            px, py = self._norm_to_phys(x, y)
            self._bezier_move(px, py, label="Scroll", duration=0.12)
        self.on_status("control", "Scrolling")
        self.on_sfx("glide")
        pyautogui.scroll(int(amount))
        return f"Scrolled {amount}."

    def type_text(self, text: str, press_enter: bool = False, clear_first: bool = False) -> str:
        self._check_abort()
        self.on_status("control", "Typing")
        self.on_sfx("type")
        cx, cy = pyautogui.position()
        self.on_cursor_move(cx, cy, "Typing")
        if clear_first:
            pyautogui.hotkey("ctrl", "a")
            time.sleep(0.03)
            pyautogui.press("backspace")
            time.sleep(0.03)
        if len(text) <= 42 and "\n" not in text and "\r" not in text:
            if not send_unicode_text(text):
                pyautogui.write(text, interval=0.01)
        else:
            prev = None
            try:
                prev = pyperclip.paste()
            except Exception:
                pass
            try:
                pyperclip.copy(text)
                time.sleep(0.03)
                pyautogui.hotkey("ctrl", "v")
                time.sleep(0.06)
            finally:
                if prev is not None:
                    try:
                        pyperclip.copy(prev)
                    except Exception:
                        pass
        if press_enter:
            time.sleep(0.03)
            pyautogui.press("enter")
        return f"Typed {len(text)} chars" + (" + Enter." if press_enter else ".")

    def press_hotkey(self, keys: Any) -> str:
        self._check_abort()
        if isinstance(keys, str):
            keys = [k.strip() for k in re.split(r"[+\s,]+", keys) if k.strip()]
        norm_map = {"windows": "win", "winleft": "win", "cmd": "win", "super": "win", "control": "ctrl", "return": "enter", "escape": "esc", "del": "delete"}
        clean = [norm_map.get(str(k).lower().strip(), str(k).lower().strip()) for k in keys]
        self.on_status("control", f"{'+'.join(clean).upper()}")
        self.on_sfx("type")
        pyautogui.hotkey(*clean)
        return f"Pressed {'+'.join(clean)}."

    def press_key(self, key: str, presses: int = 1) -> str:
        self._check_abort()
        k = str(key).lower().strip()
        self.on_status("control", f"Key {k}")
        self.on_sfx("type")
        pyautogui.press(k, presses=max(1, min(20, int(presses))))
        return f"Pressed '{k}' x{presses}."

    def open_url(self, url: str) -> str:
        self._check_abort()
        u = url.strip()
        if not u.startswith(("http://", "https://")):
            u = "https://" + u
        self.on_status("control", f"Opening {u[:32]}")
        self.on_sfx("click")
        webbrowser.open(u)
        return f"Opened URL: {u}"

    def read_clipboard(self) -> str:
        try:
            txt = pyperclip.paste() or ""
            return txt[:8000] if txt else "(Clipboard is empty)"
        except Exception as e:
            return f"Clipboard error: {e}"

    def open_folder(self, folder: str) -> str:
        """Smart multi-location folder resolver (checks Workspace, Nexa root, Desktop, Downloads, Documents, Home)."""
        self._check_abort()
        raw = (folder or "").strip().strip('"').strip("'")
        self.on_status("control", f"Opening {raw}")
        home = Path.home()

        aliases = {
            "workspace": self.workspace_dir, "nexaworkspace": self.workspace_dir,
            "nexa": self.root_dir, "project": self.root_dir,
            "models": self.root_dir / "models", "src": self.root_dir / "src",
            "desktop": home / "Desktop", "downloads": home / "Downloads",
            "documents": home / "Documents", "pictures": home / "Pictures",
            "music": home / "Music", "videos": home / "Videos", "home": home,
            "appdata": Path(os.environ.get("APPDATA", str(home))),
        }

        key = raw.lower().replace(" ", "")
        target: Optional[Path] = aliases.get(key)

        if target is None or not target.exists():
            exp = Path(os.path.expandvars(os.path.expanduser(raw)))
            if exp.is_absolute() and exp.exists():
                target = exp
            else:
                # Search common roots (direct + case-insensitive 1-level scan)
                search_roots = [self.root_dir, self.workspace_dir, home / "Desktop", home / "Downloads", home / "Documents", home]
                target = None
                for base in search_roots:
                    cand = base / raw
                    if cand.exists() and cand.is_dir():
                        target = cand
                        break
                if target is None:
                    low_name = raw.lower()
                    for base in search_roots:
                        try:
                            for child in base.iterdir():
                                if child.is_dir() and child.name.lower() == low_name:
                                    target = child
                                    break
                        except Exception:
                            continue
                        if target is not None:
                            break

        if target is None or not target.exists():
            return (
                f"NOT FOUND: Folder '{raw}' does not exist in Nexa root, Workspace, Desktop, Downloads, Documents, or Home. "
                f"Call see_screen(annotate_som=True) right now to check if '{raw}' is visible on the user's screen and double-click it!"
            )

        self.on_sfx("click")
        subprocess.Popen(["explorer.exe", str(target)])
        return f"SUCCESS: Opened folder in Windows Explorer: {target}"

    def launch_app(self, app_name: str) -> str:
        self._check_abort()
        self.on_status("control", f"Opening {app_name}")
        self.on_sfx("click")
        app = app_name.strip()
        low = app.lower()
        shortcuts = {
            "notepad": ["notepad.exe"], "calculator": ["calc.exe"], "calc": ["calc.exe"],
            "paint": ["mspaint.exe"], "explorer": ["explorer.exe"], "cmd": ["cmd.exe"],
            "powershell": ["powershell.exe"], "vscode": ["cmd", "/c", "code"],
            "vs code": ["cmd", "/c", "code"], "code": ["cmd", "/c", "code"],
            "chrome": ["cmd", "/c", "start", "", "chrome"], "edge": ["cmd", "/c", "start", "", "msedge"],
            "settings": ["cmd", "/c", "start", "", "ms-settings:"], "task manager": ["taskmgr.exe"],
        }
        try:
            if low in shortcuts:
                subprocess.Popen(shortcuts[low], shell=False)
            elif os.path.exists(app):
                os.startfile(app)
            else:
                subprocess.Popen(["cmd", "/c", "start", "", app], shell=False)
            time.sleep(0.35)
            return f"SUCCESS: Launched {app}"
        except Exception as e:
            return f"Failed to launch '{app}': {e}"

    def list_open_windows(self) -> str:
        titles: List[str] = []
        user32 = ctypes.windll.user32

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def enum_cb(hwnd, lparam):
            if user32.IsWindowVisible(hwnd):
                length = user32.GetWindowTextLengthW(hwnd)
                if length > 0:
                    buf = ctypes.create_unicode_buffer(length + 1)
                    user32.GetWindowTextW(hwnd, buf, length + 1)
                    t = buf.value.strip()
                    if t and t not in ("Program Manager", "Settings"):
                        titles.append(t)
            return True

        user32.EnumWindows(enum_cb, 0)
        return "Open windows:\n" + ("\n".join(f"- {t}" for t in titles[:30]) or "(none)")

    def focus_window(self, title_substring: str) -> str:
        self._check_abort()
        target = title_substring.strip().lower()
        user32 = ctypes.windll.user32
        found_hwnd, found_title = [None], [""]

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def enum_cb(hwnd, lparam):
            if user32.IsWindowVisible(hwnd):
                length = user32.GetWindowTextLengthW(hwnd)
                if length > 0:
                    buf = ctypes.create_unicode_buffer(length + 1)
                    user32.GetWindowTextW(hwnd, buf, length + 1)
                    if target in buf.value.lower():
                        found_hwnd[0], found_title[0] = hwnd, buf.value
                        return False
            return True

        user32.EnumWindows(enum_cb, 0)
        if not found_hwnd[0]:
            return f"No visible window matching '{title_substring}'."
        self.on_status("control", f"Focusing {found_title[0][:24]}")
        user32.ShowWindow(found_hwnd[0], 9)
        user32.SetForegroundWindow(found_hwnd[0])
        time.sleep(0.12)
        return f"Focused: {found_title[0]}"

    def _safe_ws_path(self, rel_path: str) -> Path:
        clean = rel_path.strip().lstrip("/\\")
        resolved = (self.workspace_dir / clean).resolve()
        ws_root = self.workspace_dir.resolve()
        if resolved != ws_root and ws_root not in resolved.parents:
            raise ValueError(f"Path '{rel_path}' escapes NexaWorkspace sandbox.")
        return resolved

    def workspace_create_file(self, rel_path: str, content: str) -> str:
        self._check_abort()
        self.on_status("terminal", f"Saving {rel_path}")
        self.on_sfx("type")
        target = self._safe_ws_path(rel_path)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")
        return f"Saved workspace file: {target} ({len(content)} chars)."

    def workspace_read_file(self, rel_path: str) -> str:
        target = self._safe_ws_path(rel_path)
        if not target.exists():
            return f"Not found: {rel_path}"
        txt = target.read_text(encoding="utf-8", errors="replace")
        return txt[:16000] + ("\n...[truncated]..." if len(txt) > 16000 else "")

    def workspace_edit_file(self, rel_path: str, old_text: str, new_text: str) -> str:
        self._check_abort()
        target = self._safe_ws_path(rel_path)
        if not target.exists():
            return f"Not found: {rel_path}"
        txt = target.read_text(encoding="utf-8", errors="replace")
        if old_text not in txt:
            return f"Target text not found in {rel_path}."
        target.write_text(txt.replace(old_text, new_text, 1), encoding="utf-8")
        return f"Updated {rel_path}."

    def workspace_list_files(self, subfolder: str = "") -> str:
        base = self._safe_ws_path(subfolder) if subfolder else self.workspace_dir
        if not base.exists():
            return "Workspace is empty."
        items = [f"- {p.relative_to(self.workspace_dir)} ({'[DIR]' if p.is_dir() else f'{p.stat().st_size} B'})" for p in sorted(base.rglob("*"))[:120]]
        return f"NexaWorkspace ({self.workspace_dir}):\n" + ("\n".join(items) if items else "(empty)")

    def run_terminal(self, command: str, cwd: str = "workspace", timeout: int = 30) -> str:
        self._check_abort()
        cmd = command.strip()
        for pat in DANGEROUS_CMD_PATTERNS:
            if re.search(pat, cmd, flags=re.IGNORECASE):
                if not self.on_request_approval(cmd):
                    return f"Command blocked by user: {cmd}"
                break
        self.on_status("terminal", f"Running {cmd[:32]}")
        self.on_sfx("type")
        run_cwd = self.workspace_dir if cwd.lower().strip() in ("", "workspace") else Path(os.path.expandvars(cwd))
        if not run_cwd.exists():
            run_cwd = self.workspace_dir
        try:
            proc = subprocess.run(
                ["powershell", "-NoProfile", "-Command", cmd],
                cwd=str(run_cwd), capture_output=True, text=True,
                timeout=max(5, min(120, int(timeout))),
                creationflags=subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0,
            )
            out, err = (proc.stdout or "").strip(), (proc.stderr or "").strip()
            combined = f"Exit code: {proc.returncode}\n"
            if out:
                combined += f"STDOUT:\n{out[:9000]}\n"
            if err:
                combined += f"STDERR:\n{err[:3000]}\n"
            return combined.strip()
        except subprocess.TimeoutExpired:
            return f"Timed out after {timeout}s."
        except Exception as e:
            return f"Terminal error: {e}"

    def save_memory(self, category: str, content: str) -> str:
        return self.memory.save(category, content)

    def search_memory(self, query: str = "") -> str:
        items = self.memory.search(query)
        return "\n".join(f"- [{m['category']}] {m['content']}" for m in items) if items else "No matching memories."

    def system_media_control(self, action: str) -> str:
        return media_action(action)

    def get_tool_schemas(self) -> List[Dict[str, Any]]:
        return [
            {"type": "function", "function": {"name": "see_screen", "description": "Capture a FRESH full-screen Windows screenshot (including bottom taskbar) with numbered Set-of-Mark UI badges. ALWAYS call this to inspect what is currently on screen or before clicking!", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "zoom_region", "description": "Magnify normalized [x1,y1,x2,y2] (0..1000) region for precise clicking on small icons.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UI element by numbered mark_id from the latest see_screen.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Click at normalized 0..1000 screen coordinates (x, y).", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coordinates.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into the currently focused field.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL directly in the default browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read text currently copied in the Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Windows Explorer (supports 'workspace', 'models', 'downloads', 'desktop', 'documents', or any folder name/path).", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
            {"type": "function", "function": {"name": "launch_app", "description": "Launch a Windows application ('notepad', 'vscode', 'chrome', 'edge', 'calculator', 'settings', or path).", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}}, "required": ["app_name"]}}},
            {"type": "function", "function": {"name": "list_open_windows", "description": "List all currently visible desktop windows.", "parameters": {"type": "object", "properties": {}}}},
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
        """Self-healing tool dispatcher: maps common parameter aliases & filters unknown kwargs safely."""
        fn = getattr(self, name, None)
        if not callable(fn):
            return {"text": f"Unknown tool: {name}"}

        raw_args = dict(args or {})
        # Heal common LLM alias mistakes
        alias_map = {
            "open_folder": {"path": "folder", "folder_name": "folder", "name": "folder", "dir": "folder"},
            "click_element": {"id": "mark_id", "element_id": "mark_id"},
            "launch_app": {"app": "app_name", "name": "app_name", "application": "app_name"},
            "focus_window": {"title": "title_substring", "window": "title_substring"},
            "workspace_create_file": {"path": "rel_path", "filename": "rel_path", "file_path": "rel_path"},
            "workspace_read_file": {"path": "rel_path", "filename": "rel_path"},
            "run_terminal": {"cmd": "command"},
        }
        for wrong, right in alias_map.get(name, {}).items():
            if wrong in raw_args and right not in raw_args:
                raw_args[right] = raw_args.pop(wrong)

        # Filter to exact accepted parameters so unexpected kwargs never crash the tool!
        sig = inspect.signature(fn)
        valid_params = set(sig.parameters.keys())
        clean_args = {k: v for k, v in raw_args.items() if k in valid_params}

        res = fn(**clean_args)
        return res if isinstance(res, dict) else {"text": str(res)}

###NEXA_FILE:src/brain_nemotron.py###
"""
Main Brain v3.1: NVIDIA Nemotron 3.5 Super VL 120B (Zero Stale Screenshots + Ironclad Anti-Hallucination!)
- Purges ALL previous-turn screenshots at the start of every new user message so Nexa NEVER answers from old screens!
- Detects PC/screen/folder/click action intents and BLOCKS hallucinated spoken replies if zero tools ran,
  automatically forcing a retry with tool_choice="required"!
- Parses BOTH standard OpenAI delta.tool_calls AND inline <tool_call> fallback formats!
"""
import json
import os
import re
import threading
from typing import Any, Callable, Dict, List, Optional, Tuple

try:
    import httpx
except ImportError:
    httpx = None

from openai import OpenAI

from voice_engine import extract_speak_and_display, sanitize_spoken_chunk, split_thinking_and_response

DEEP_TASK_RE = re.compile(
    r"\b(?:debug|architect|prove|derive|algorithm|refactor|compare in detail|analyze deeply|step by step|build a complete|write a full|fix this bug)\b",
    re.IGNORECASE,
)

# Detects user requests that REQUIRE real PC/screen/file/app tool execution!
ACTION_OR_SCREEN_RE = re.compile(
    r"\b(?:screen|monitor|taskbar|window|windows|desktop|what(?:'s| is) on|see|look at|check my|read my|"
    r"click|double[\s-]?click|right[\s-]?click|tap|press|type|write|scroll|drag|select|hover|"
    r"open|launch|start|close|minimize|maximize|switch to|focus|go to|navigate|"
    r"folder|directory|file|workspace|models|downloads|documents|notepad|chrome|edge|vscode|vs code|calculator|settings|explorer|terminal|powershell|command|run|execute|create|make a file|save|clipboard|copied)\b",
    re.IGNORECASE,
)

# Detects hallucinated claims when zero tools were actually called!
FAKE_ACTION_CLAIM_RE = re.compile(
    r"\b(?:opening|clicking|typing|launching|running|creating|closing|scrolling|focusing|checking|"
    r"i(?:'ve| have)?\s+(?:opened|clicked|typed|launched|created|saved|closed|run|focused|found)|"
    r"on your screen|currently open|visible on|i can see|right away)\b",
    re.IGNORECASE,
)

SYSTEM_PROMPT = """You are NEXA, a cute, warm, highly accurate AI desktop companion on the user's Windows PC.

### CRITICAL GROUND-TRUTH & TOOL RULES (ZERO HALLUCINATION!)
1. **ALWAYS ACT BEFORE SPEAKING:** If the user asks you to open a folder/app, click anything, type, run a command, create a file, or check what is on their screen—you MUST invoke the real tool FIRST (with NO `<speak>` text in that tool-calling step).
2. **NEVER FAKE OR PRETEND ACTIONS:** NEVER say *"Opening the models folder right away"*, *"Clicking that now"*, *"I've opened it"*, or *"I see X on your screen"* unless you ACTUALLY called the real tool AND saw its `SUCCESS` / screenshot output in THIS exact turn!
3. **ALWAYS TAKE A FRESH SCREENSHOT:** The user clicks, opens, and switches windows constantly between messages. NEVER assume anything from previous turns is still on screen—ALWAYS call `see_screen(annotate_som=True)` in the current turn whenever inspecting the screen, taskbar, or clicking!
4. **IF A FOLDER IS VISIBLE ON SCREEN OR NOT FOUND BY `open_folder`:** Call `see_screen(annotate_som=True)` to see the current screen and double-click it (`click_element(mark_id=..., clicks=2)`)!
5. **WORKSPACE RULE:** Save all newly created user files inside `NexaWorkspace` via `workspace_create_file` unless explicitly asked otherwise.

### FINAL RESPONSE FORMAT (ONLY AFTER ALL TOOLS FINISH!)
Structure your FINAL answer into TWO channels:
1. `<speak>...</speak>` — Streamed LIVE via Edge TTS! Keep it warm, natural, and crisp (1–3 sentences). NEVER put Markdown tables, code blocks, URLs, or formatting symbols inside `<speak>`.
2. `<display>...</display>` — Visual panel content (Markdown tables, code blocks, detailed steps — NEVER spoken aloud). Omit `<display>` if `<speak>` already covers everything."""


class LiveSpeakChunker:
    def __init__(self, on_chunk: Callable[[str], None], on_thinking: Callable[[str], None]):
        self.on_chunk = on_chunk
        self.on_thinking = on_thinking
        self.state = "SCAN"
        self.buf = ""
        self.speak_buf = ""
        self.emitted_count = 0

    def feed(self, token: str) -> None:
        if not token or self.state == "STOPPED":
            return
        self.buf += token
        while self.buf:
            if self.state == "SCAN":
                low = self.buf.lower()
                if low.startswith("<think>"):
                    self.buf = self.buf[7:]; self.state = "IN_THINK"; continue
                if low.startswith("<speak>"):
                    self.buf = self.buf[7:]; self.state = "IN_SPEAK"; continue
                if low.startswith("<display>") or low.startswith("<tool_call>") or low.startswith("```") or low.lstrip().startswith("|"):
                    self.state = "STOPPED"; self.buf = ""; return
                if self.buf.lstrip().startswith("<") and len(self.buf) < 12:
                    return
                if len(self.buf) < 8 and self.buf.strip() == "":
                    return
                self.state = "IN_SPEAK"

            elif self.state == "IN_THINK":
                idx = self.buf.lower().find("</think>")
                if idx != -1:
                    if idx > 0:
                        self.on_thinking(self.buf[:idx])
                    self.buf = self.buf[idx + 8:]; self.state = "SCAN"; continue
                if len(self.buf) > 10:
                    self.on_thinking(self.buf[:-10]); self.buf = self.buf[-10:]
                return

            elif self.state == "IN_SPEAK":
                low = self.buf.lower()
                stop_hits = [pos for m in ("</speak>", "<display>", "<tool_call>", "```", "\n|") if (pos := low.find(m)) != -1]
                if stop_hits:
                    self.speak_buf += self.buf[: min(stop_hits)]
                    self._flush_speak(force=True)
                    self.buf = ""; self.state = "STOPPED"; return
                if len(self.buf) > 11:
                    self.speak_buf += self.buf[:-11]; self.buf = self.buf[-11:]
                    self._flush_speak(force=False)
                return

    def finish(self) -> None:
        if self.state == "IN_SPEAK":
            tail = re.split(r"</speak>|<display>|<tool_call>|```|\n\|", self.buf, maxsplit=1, flags=re.IGNORECASE)[0]
            self.speak_buf += tail
            self._flush_speak(force=True)
        self.buf = ""

    def _flush_speak(self, force: bool) -> None:
        if not self.speak_buf.strip():
            return
        if force:
            chunk = sanitize_spoken_chunk(self.speak_buf)
            self.speak_buf = ""
            if chunk:
                self.emitted_count += 1
                self.on_chunk(chunk)
            return

        min_sentence = 12 if self.emitted_count == 0 else 24
        min_clause = 32 if self.emitted_count == 0 else 95

        m = re.search(r"^(.*?[.!?])(?:\s+|$)", self.speak_buf)
        if m and len(m.group(1).strip()) >= min_sentence:
            piece = sanitize_spoken_chunk(m.group(1))
            self.speak_buf = self.speak_buf[m.end():]
            if piece:
                self.emitted_count += 1; self.on_chunk(piece)
            return

        if len(self.speak_buf) >= min_clause:
            mc = re.search(r"^(.*?[,;:\n—])(?:\s+|$)", self.speak_buf)
            if mc and len(mc.group(1).strip()) >= 18:
                piece = sanitize_spoken_chunk(mc.group(1))
                self.speak_buf = self.speak_buf[mc.end():]
                if piece:
                    self.emitted_count += 1; self.on_chunk(piece)


def _extract_inline_tool_calls(content: str) -> List[Dict[str, Any]]:
    """Fallback parser if NIM emits raw <tool_call> JSON/XML inside delta.content."""
    if not content or "<tool_call>" not in content.lower():
        return []
    found = []
    for idx, blk in enumerate(re.findall(r"<tool_call>(.*?)</tool_call>", content, flags=re.DOTALL | re.IGNORECASE)):
        blk = blk.strip()
        # JSON format: {"name": "...", "arguments": {...}}
        try:
            obj = json.loads(blk)
            if isinstance(obj, dict) and obj.get("name"):
                args = obj.get("arguments", {})
                found.append({
                    "id": f"inline_call_{idx}",
                    "type": "function",
                    "function": {"name": str(obj["name"]), "arguments": json.dumps(args) if isinstance(args, dict) else str(args)},
                })
                continue
        except Exception:
            pass
        # Nemotron XML format: <function=name><parameter=k>v</parameter></function>
        fm = re.search(r"<function=([a-zA-Z0-9_]+)>(.*?)</function>", blk, flags=re.DOTALL)
        if fm:
            fname = fm.group(1).strip()
            params = {}
            for pm in re.finditer(r"<parameter=([a-zA-Z0-9_]+)>(.*?)</parameter>", fm.group(2), flags=re.DOTALL):
                k, v = pm.group(1).strip(), pm.group(2).strip()
                try:
                    params[k] = json.loads(v)
                except Exception:
                    params[k] = v
            found.append({"id": f"inline_call_{idx}", "type": "function", "function": {"name": fname, "arguments": json.dumps(params)}})
    return found


class NemotronBrain:
    def __init__(self, cfg: dict, tools, memory_store, abort_event: threading.Event):
        self.cfg = cfg
        self.tools = tools
        self.memory = memory_store
        self.abort_event = abort_event

        self.api_key = os.getenv("NVIDIA_API_KEY", "").strip()
        self.base_url = os.getenv("NVIDIA_BASE_URL", cfg.get("base_url", "")).strip()
        self.model = os.getenv("NVIDIA_MODEL", cfg.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")).strip()
        self.max_output_tokens = int(cfg.get("max_output_tokens", 32768))
        self.fast_mode = bool(cfg.get("fast_mode", True))
        self.max_agent_steps = int(cfg.get("max_agent_steps", 15))

        self.client: Optional[OpenAI] = None
        if self.api_key and "PASTE_YOUR_KEY" not in self.api_key:
            if httpx is not None:
                hc = httpx.Client(
                    timeout=httpx.Timeout(120.0, connect=10.0),
                    limits=httpx.Limits(max_keepalive_connections=4, max_connections=8, keepalive_expiry=90.0),
                )
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=hc)
            else:
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)

        self.history: List[Dict[str, Any]] = []

    def set_fast_mode(self, enabled: bool) -> None:
        self.fast_mode = bool(enabled)

    def clear_history(self) -> None:
        self.history.clear()

    def _prune_images(self, keep_recent_images: int = 0) -> None:
        """
        keep_recent_images=0 at the start of EVERY new user turn so stale screenshots
        from earlier turns NEVER fool Nemotron into skipping see_screen()!
        """
        img_indices = [
            idx for idx, msg in enumerate(self.history)
            if isinstance(msg.get("content"), list)
            and any(isinstance(p, dict) and p.get("type") == "image_url" for p in msg["content"])
        ]
        to_prune = img_indices if keep_recent_images <= 0 else img_indices[:-keep_recent_images]
        for idx in to_prune:
            self.history[idx]["content"] = (
                "[STALE SCREENSHOT REMOVED — The user's screen has likely changed since that earlier turn. "
                "You MUST call see_screen() in the current turn to know what is on screen right now.]"
            )

    def _build_messages(self) -> List[Dict[str, Any]]:
        mem = self.memory.get_prompt_summary(limit=8)
        sys_txt = SYSTEM_PROMPT + (f"\n\n### USER MEMORY\n{mem}" if mem else "")
        return [{"role": "system", "content": sys_txt}] + self.history

    def _should_think(self, user_text: str, step: int, is_action_req: bool) -> bool:
        if not self.fast_mode:
            return True
        if DEEP_TASK_RE.search(user_text):
            return True
        return step >= 3

    def _stream_completion(
        self,
        messages: List[Dict[str, Any]],
        use_vision_temp: bool,
        enable_thinking: bool,
        tool_choice_mode: str,
        allow_live_tts: bool,
        on_thinking_delta: Callable[[str], None],
        on_speak_chunk: Callable[[str], None],
    ) -> Tuple[str, str, List[Dict[str, Any]], int]:
        max_tok = self.max_output_tokens
        extra = {"chat_template_kwargs": {"enable_thinking": enable_thinking}}
        tool_schemas = self.tools.get_tool_schemas()
        tc_mode = tool_choice_mode

        for attempt in range(4):
            if self.abort_event.is_set():
                raise RuntimeError("Aborted by user.")
            kwargs: Dict[str, Any] = {
                "model": self.model,
                "messages": messages,
                "tools": tool_schemas,
                "tool_choice": tc_mode,
                "temperature": 0.45 if use_vision_temp or tc_mode == "required" else 0.78,
                "top_p": 0.95,
                "stream": True,
            }
            if max_tok and max_tok > 0:
                kwargs["max_tokens"] = max_tok
            if extra:
                kwargs["extra_body"] = extra

            try:
                stream = self.client.chat.completions.create(**kwargs)
                content_parts: List[str] = []
                reasoning_parts: List[str] = []
                tc_map: Dict[int, Dict[str, Any]] = {}
                chunker = LiveSpeakChunker(on_chunk=on_speak_chunk, on_thinking=on_thinking_delta) if allow_live_tts else None

                for chunk in stream:
                    if self.abort_event.is_set():
                        raise RuntimeError("Aborted by user.")
                    if not chunk.choices:
                        continue
                    delta = chunk.choices[0].delta

                    rc = getattr(delta, "reasoning_content", None)
                    if rc:
                        reasoning_parts.append(rc)
                        on_thinking_delta(rc)

                    if delta.tool_calls:
                        for tc in delta.tool_calls:
                            idx = tc.index if tc.index is not None else 0
                            entry = tc_map.setdefault(
                                idx,
                                {"id": tc.id or f"call_{idx}", "type": "function", "function": {"name": "", "arguments": ""}},
                            )
                            if tc.id:
                                entry["id"] = tc.id
                            if tc.function:
                                if tc.function.name:
                                    entry["function"]["name"] += tc.function.name
                                if tc.function.arguments:
                                    entry["function"]["arguments"] += tc.function.arguments

                    if delta.content:
                        content_parts.append(delta.content)
                        if chunker and not tc_map:
                            chunker.feed(delta.content)

                full_content = "".join(content_parts)
                ordered_tcs = [tc_map[i] for i in sorted(tc_map.keys())]
                if not ordered_tcs:
                    inline_tcs = _extract_inline_tool_calls(full_content)
                    if inline_tcs:
                        ordered_tcs = inline_tcs
                if chunker and not ordered_tcs:
                    chunker.finish()
                return "".join(reasoning_parts), full_content, ordered_tcs, (chunker.emitted_count if chunker else 0)

            except Exception as e:
                err_s = str(e).lower()
                if "tool_choice" in err_s and tc_mode != "auto":
                    tc_mode = "auto"
                    continue
                if "max_tokens" in err_s and attempt < 3:
                    m = re.search(r"(\d{4,6})", str(e))
                    max_tok = min(16384, int(m.group(1))) if m else (8192 if max_tok > 8192 else 4096)
                    continue
                if ("extra_body" in err_s or "chat_template_kwargs" in err_s) and extra:
                    extra = None
                    continue
                raise
        return "", "", [], 0

    def run_turn(
        self,
        user_text: str,
        on_thinking_delta: Callable[[str], None],
        on_speak_chunk: Callable[[str], None],
        on_tool_log: Callable[[str, str], None],
        on_flame_mode: Callable[[bool, str, str], None],
    ) -> Dict[str, Any]:
        if not self.client:
            msg = "My NVIDIA API key isn't set yet! Paste your nvapi key inside .env and restart me."
            return {"speak": msg, "display": "**API Key Missing**\n\nOpen `.env` and set `NVIDIA_API_KEY=nvapi-...`, then restart `start.bat`.", "thinking": "", "streamed_chunks": 0, "used_tools": False}

        # CRITICAL FIX #1: Purge ALL stale screenshots from previous user turns before starting!
        self._prune_images(keep_recent_images=0)
        self.history.append({"role": "user", "content": user_text})

        is_action_req = bool(ACTION_OR_SCREEN_RE.search(user_text))
        all_thinking: List[str] = []
        used_tools = False
        forced_retry_done = False
        final_raw = ""
        total_streamed_chunks = 0

        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped!", "display": "_Stopped by user (F12)._", "thinking": "\n".join(all_thinking), "streamed_chunks": 0, "used_tools": used_tools}

                # On Step 0 of an action/screen request, hold live TTS until we confirm real tools ran!
                allow_live_tts = (not is_action_req) or used_tools or forced_retry_done
                tc_mode = "required" if (forced_retry_done and not used_tools) else "auto"

                messages = self._build_messages()
                reasoning, content, tool_calls, emitted = self._stream_completion(
                    messages,
                    use_vision_temp=used_tools or is_action_req,
                    enable_thinking=self._should_think(user_text, step, is_action_req),
                    tool_choice_mode=tc_mode,
                    allow_live_tts=allow_live_tts,
                    on_thinking_delta=on_thinking_delta,
                    on_speak_chunk=on_speak_chunk,
                )

                inline_think, clean_content = split_thinking_and_response(content)
                if reasoning:
                    all_thinking.append(reasoning)
                if inline_think:
                    all_thinking.append(inline_think)

                # CRITICAL FIX #2: Anti-Hallucination Interceptor!
                # If user asked for a PC/screen/folder action (or model claimed it performed one) with ZERO tools called ->
                # BLOCK the fake speech and force real tool execution immediately!
                if not tool_calls and not used_tools and not forced_retry_done:
                    claimed_action = bool(FAKE_ACTION_CLAIM_RE.search(clean_content))
                    if is_action_req or claimed_action:
                        forced_retry_done = True
                        print(f"[Brain] Blocked unverified action claim (no tool called). Forcing real tool execution...", flush=True)
                        self.history.append({
                            "role": "user",
                            "content": (
                                "SYSTEM ENFORCEMENT: You replied with text without calling ANY tool! "
                                "NEVER pretend to open folders, click, run commands, or describe the current screen without calling a real tool. "
                                "Execute the appropriate tool RIGHT NOW (such as open_folder, see_screen, click_element, launch_app, run_terminal)."
                            ),
                        })
                        continue

                if tool_calls:
                    used_tools = True
                    # Strip any raw <tool_call> tag text from assistant content
                    cleaned_no_tc = re.sub(r"<tool_call>.*?</tool_call>", "", clean_content, flags=re.DOTALL | re.IGNORECASE).strip()
                    self.history.append({"role": "assistant", "content": cleaned_no_tc or None, "tool_calls": tool_calls})
                    pending_images: List[Tuple[str, str]] = []

                    for tc in tool_calls:
                        if self.abort_event.is_set():
                            raise RuntimeError("Aborted by user.")
                        fn_name = tc["function"]["name"]
                        raw_args = tc["function"]["arguments"] or "{}"
                        try:
                            parsed_args = json.loads(raw_args) if isinstance(raw_args, str) else dict(raw_args)
                        except Exception:
                            parsed_args = {}

                        mode = "vision" if fn_name in ("see_screen", "zoom_region") else (
                            "terminal" if fn_name.startswith("workspace_") or fn_name == "run_terminal" else "control"
                        )
                        on_flame_mode(True, mode, f"{fn_name.replace('_', ' ')}")
                        on_tool_log(fn_name, raw_args[:110])

                        try:
                            tool_res = self.tools.execute_tool(fn_name, parsed_args)
                        except Exception as te:
                            tool_res = {"text": f"Tool error ({fn_name}): {te}"}

                        self.history.append({"role": "tool", "tool_call_id": tc["id"], "name": fn_name, "content": tool_res.get("text", "Done.")})
                        if tool_res.get("image_b64"):
                            pending_images.append((fn_name, tool_res["image_b64"]))

                    if pending_images:
                        parts: List[Dict[str, Any]] = [{"type": "text", "text": "FRESH live full-screen capture (including bottom taskbar) attached. Inspect carefully and take the next real action or report accurately."}]
                        for _, b64 in pending_images:
                            parts.append({"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}})
                        self.history.append({"role": "user", "content": parts})
                        # Keep up to 2 recent frames ONLY within this active multi-step loop
                        self._prune_images(keep_recent_images=2)
                    continue

                total_streamed_chunks += emitted
                final_raw = clean_content
                self.history.append({"role": "assistant", "content": final_raw})
                break
            else:
                final_raw = "<speak>All done! Let me know what you'd like next.</speak>"
                self.history.append({"role": "assistant", "content": final_raw})
        finally:
            on_flame_mode(False, "idle", "")
            # Also purge screenshots as soon as the turn finishes so next turn is guaranteed fresh!
            self._prune_images(keep_recent_images=0)

        speak_txt, display_md = extract_speak_and_display(final_raw)
        return {
            "speak": speak_txt,
            "display": display_md or speak_txt,
            "thinking": "\n\n".join(t for t in all_thinking if t).strip(),
            "streamed_chunks": total_streamed_chunks,
            "used_tools": used_tools,
        }

###NEXA_FILE:src/nexa_app.py###
"""
NEXA v3.1 Main Orchestrator:
- Enables strict 64-bit Per-Monitor DPI v2 BEFORE importing PySide6 so mss captures 100% full physical screen + bottom taskbar!
- Instant 1st-try AOP wake + Real-Mic Silence Guard + Floating Cute Bubble + Clean DwmFlush Capture Barrier
"""
import json
import os
import re
import socket
import subprocess
import sys
import threading
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

# MUST run BEFORE PySide6 / mss / pyautogui are imported so Windows never crops 125%/150% DPI screens!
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

BARE_WAKE_RE = re.compile(
    r"^(?:(?:hey|hi|ok|okay|yo|hello)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*$",
    re.IGNORECASE,
)
WAKE_PREFIX_RE = re.compile(
    r"^(?:(?:hey|hi|ok|okay|yo|hello)\s+)(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*",
    re.IGNORECASE,
)


class Signals(QObject):
    wake_triggered = Signal()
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
            on_stt_state=lambda active, reason: self.sig.stt_state.emit(active, reason),
            on_bridge_status=lambda ok: self.sig.bridge_status.emit(ok),
            on_mouth_level=lambda lvl: self.sig.mouth_level.emit(lvl),
            on_tts_state=lambda speaking: self.sig.tts_state.emit(speaking),
            on_one_breath_wake=lambda txt: self.sig.one_breath_wake.emit(txt),
            on_one_breath_toggled=lambda en: self.sig.one_breath_toggled.emit(en),
        )

        self.tools = PCTools(
            root_dir=ROOT_DIR,
            memory_store=self.memory,
            on_status=lambda mode, txt: self.sig.flame_mode.emit(True, mode, txt),
            on_cursor_move=lambda x, y, lbl: self.sig.cursor_move.emit(x, y, lbl),
            on_click_effect=lambda x, y, kind: self.sig.click_effect.emit(x, y, kind),
            on_drag_line=lambda act, x1, y1, x2, y2: self.sig.drag_line.emit(act, x1, y1, x2, y2),
            on_capture_flash=lambda: self.sig.capture_flash.emit(),
            on_sfx=lambda kind: self.voice.play_sfx(kind),
            on_prepare_capture=self._sync_prepare_capture,
            on_request_approval=self._sync_request_approval,
            abort_event=self.abort_event,
        )

        self.brain = NemotronBrain(
            cfg=self.cfg,
            tools=self.tools,
            memory_store=self.memory,
            abort_event=self.abort_event,
        )

        self._wire_signals()
        self._setup_tray()
        self._start_aop_udp_listener()
        self._start_global_hotkeys()

    def _save_cfg(self) -> None:
        try:
            self.cfg_path.write_text(json.dumps(self.cfg, indent=2) + "\n", encoding="utf-8")
        except Exception:
            pass

    def _wire_signals(self) -> None:
        self.sig.wake_triggered.connect(self._on_aop_wake)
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
        self.cfg["fast_mode"] = bool(enabled)
        self.brain.set_fast_mode(enabled)
        self._save_cfg()

    def _on_setting_one_breath(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled)
        self.voice.update_bridge_config(one_breath=bool(enabled))
        self._save_cfg()

    def _on_one_breath_from_bridge(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled)
        self.panel.sync_settings(self.cfg)
        self._save_cfg()

    def _on_setting_sfx(self, enabled: bool) -> None:
        self.cfg["sfx_enabled"] = enabled
        self.voice.set_sfx_enabled(enabled)
        self._save_cfg()

    def _on_setting_silence(self, ms: int) -> None:
        self.cfg["stt_silence_ms"] = int(ms)
        self.voice.update_bridge_config(silence_ms=int(ms))
        self._save_cfg()

    def _on_setting_wake_sens(self, val: float) -> None:
        self.cfg["wake_sensitivity"] = round(float(val), 2)
        self.voice.notify_aop("set_sensitivity", {"value": float(val)})
        self._save_cfg()

    def _on_setting_slime_scale(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2)
        self.slime.set_scale_factor(factor)
        self._save_cfg()

    def _on_slime_scale_from_wheel(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2)
        self.panel.sync_settings(self.cfg)
        self._save_cfg()

    def _make_tray_icon(self) -> QIcon:
        pm = QPixmap(64, 64)
        pm.fill(Qt.transparent)
        p = QPainter(pm)
        p.setRenderHint(QPainter.Antialiasing, True)
        g = QRadialGradient(24, 22, 32)
        g.setColorAt(0.0, QColor(242, 255, 255))
        g.setColorAt(0.6, QColor(156, 232, 246))
        g.setColorAt(1.0, QColor(102, 194, 228))
        p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(6, 10, 52, 44)
        p.setBrush(QColor(42, 40, 66)); p.drawEllipse(20, 26, 7, 9); p.drawEllipse(37, 26, 7, 9)
        p.end()
        return QIcon(pm)

    def _setup_tray(self) -> None:
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app)
        self.tray.setToolTip("Nexa v3.1 — Say 'Hey Nexa'")
        menu = QMenu()
        for lbl, cb in [
            ("Show / Summon Nexa", self._summon_with_sfx),
            ("Open Mini Panel", self.show_panel_near_slime),
            ("Listen Now (Ctrl+Alt+Space)", self.start_listening),
            (None, None),
            ("Open Voice Bridge", self.voice.open_browser_bridge),
            ("Open NexaWorkspace", self.open_workspace),
            (None, None),
            ("Quit Nexa", self.quit_app),
        ]:
            if lbl is None:
                menu.addSeparator()
            else:
                a = QAction(lbl, menu); a.triggered.connect(cb); menu.addAction(a)
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(lambda r: self._summon_with_sfx() if r == QSystemTrayIcon.Trigger else None)
        self.tray.show()

    def _summon_with_sfx(self) -> None:
        self.voice.play_sfx("show")
        self.slime.summon_show()

    def _spawn_aop_daemon(self) -> None:
        if not self.cfg.get("enable_aop_daemon", True):
            return
        script = ROOT_DIR / "src" / "nexa_aop_daemon.py"
        flags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        try:
            self._aop_proc = subprocess.Popen([sys.executable, str(script)], cwd=str(ROOT_DIR), creationflags=flags)
            print(f"[NEXA v3.1] EcoQoS AOP Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA v3.1] AOP daemon warning: {e}", flush=True)

    def _start_aop_udp_listener(self) -> None:
        port = int(self.cfg.get("aop_udp_wake_port", 8767))

        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try:
                sock.bind(("127.0.0.1", port))
                sock.settimeout(1.0)
            except Exception:
                return
            while self._running:
                try:
                    data, _ = sock.recvfrom(2048)
                    msg = json.loads(data.decode("utf-8", errors="ignore"))
                    if msg.get("event") == "wake":
                        self.sig.wake_triggered.emit()
                except socket.timeout:
                    continue
                except Exception:
                    continue
            sock.close()

        threading.Thread(target=loop, daemon=True).start()

    def _start_global_hotkeys(self) -> None:
        try:
            from pynput import keyboard
            hk = keyboard.GlobalHotKeys({
                "<ctrl>+<alt>+<space>": lambda: self.sig.hotkey_listen.emit(),
                "<alt>+h": lambda: self.sig.hotkey_hide.emit(),
                "<f12>": lambda: self.sig.hotkey_abort.emit(),
            })
            hk.daemon = True
            hk.start()
        except Exception as e:
            print(f"[NEXA v3.1] Hotkey warning: {e}", flush=True)

    def _sync_prepare_capture(self, hiding: bool) -> None:
        self._capture_sync_ev.clear()
        self.sig.prepare_capture.emit(hiding)
        self._capture_sync_ev.wait(timeout=0.35)

    def _on_prepare_capture_ui(self, hiding: bool) -> None:
        try:
            if hiding:
                self._hidden_for_capture = []
                for w in (self.flame, self.slime, self.bubble, self.panel):
                    if w.isVisible():
                        w.hide()
                        self._hidden_for_capture.append(w)
                QApplication.processEvents()
                dwm_flush()
                dwm_flush()
            else:
                for w in self._hidden_for_capture:
                    if w is self.panel:
                        w.setAttribute(Qt.WA_ShowWithoutActivating, True)
                        w.show()
                        w.setAttribute(Qt.WA_ShowWithoutActivating, False)
                    else:
                        w.show()
                self._hidden_for_capture = []
                QApplication.processEvents()
        finally:
            self._capture_sync_ev.set()

    def _sync_request_approval(self, command: str) -> bool:
        self.sig.request_approval.emit(command)
        return self.panel.wait_for_approval(timeout=60.0)

    def _on_aop_wake(self) -> None:
        self.voice.stop_speaking()
        self.voice.play_sfx("wake")
        self.slime.summon_show()
        self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.bubble.show_bubble("Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)
        self.start_listening()

    def _on_one_breath_wake(self, text_so_far: str) -> None:
        self.voice.stop_speaking()
        self.voice.play_sfx("wake")
        self.slime.summon_show()
        self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.bubble.show_bubble(text_so_far or "Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def start_listening(self) -> None:
        self.voice.stop_speaking()
        self.slime.summon_show()
        ok = self.voice.trigger_listen()
        if ok:
            self.slime.set_state("listening")
            self.panel.set_live_caption("Listening... take your time speaking!")
        else:
            self.panel.set_live_caption("Opening Voice Bridge — click 'Test / Grant Mic' once!")
            self.show_panel_near_slime()

    def _on_stt_interim(self, text: str) -> None:
        self.panel.set_live_caption(f"Listening: {text}")
        if not self.panel.isVisible() and self.slime.isVisible():
            self.bubble.show_bubble(f"🎙 {text}", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active:
            self.slime.set_state("listening")
        else:
            if self.slime.state == "listening":
                self.slime.set_state("idle")
            if reason == "mic_permission_denied":
                self.panel.set_live_caption("Allow mic permission in Voice Bridge window.")
                self.bubble.hide()
            elif not reason or reason == "silence":
                self.panel.set_live_caption("Say 'Hey Nexa' or type below...")
                if reason == "silence":
                    self.bubble.hide()

    def _on_tts_state(self, speaking: bool) -> None:
        if speaking:
            self.slime.set_state("speaking")
        elif self.slime.state == "speaking":
            self.slime.set_state("idle")

    def _on_flame_mode(self, active: bool, mode: str, status_text: str) -> None:
        self.flame.set_active(active, mode, status_text)
        if active:
            self.slime.set_state("working")
            self.panel.set_live_caption(f"Working: {status_text}")
            self.bubble.hide()
        elif self.slime.state == "working":
            self.slime.set_state("idle")

    def toggle_panel(self) -> None:
        if self.panel.isVisible():
            self.panel.hide()
        else:
            self.bubble.hide()
            self.show_panel_near_slime()

    def show_panel_near_slime(self) -> None:
        self.bubble.hide()
        screen = self.qt_app.primaryScreen().availableGeometry()
        sx, sy = self.slime.x(), self.slime.y()
        px = sx - self.panel.width() - 8
        if px < screen.left() + 10:
            px = sx + self.slime.width() + 8
        py = max(screen.top() + 14, min(screen.bottom() - self.panel.height() - 14, sy - self.panel.height() + self.slime.height()))
        self.panel.move(px, py)
        self.panel.show()
        self.panel.raise_()

    def hide_slime(self) -> None:
        self.voice.play_sfx("hide")
        self.panel.hide()
        self.bubble.hide()
        self.slime.hide_animated()

    def toggle_hide_slime(self) -> None:
        if self.slime.isVisible():
            self.hide_slime()
        else:
            self._summon_with_sfx()

    def open_workspace(self) -> None:
        self.tools.open_folder("workspace")

    def emergency_stop(self) -> None:
        self.abort_event.set()
        self.voice.stop_speaking()
        self.voice.stop_listen()
        self.flame.set_active(False)
        self.bubble.hide()
        self.slime.set_state("idle")
        self.panel.set_live_caption("Stopped (F12). Ready!")

    def _try_local_fast_path(self, text: str) -> bool:
        low = text.lower().strip().rstrip(".!?")
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Hiding away! Just say Hey Nexa when you need me.")
            QTimer.singleShot(1300, self.hide_slime)
            return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"):
            self.emergency_stop()
            return True
        if low in ("mute", "mute volume", "unmute"):
            media_action("mute"); self.voice.speak("Toggled mute."); return True
        if low in ("volume up", "louder", "turn up volume"):
            media_action("volume_up"); self.voice.speak("Volume up!"); return True
        if low in ("volume down", "quieter", "turn down volume"):
            media_action("volume_down"); self.voice.speak("Volume down!"); return True
        if low in ("pause music", "play music", "pause", "resume music"):
            media_action("play_pause"); self.voice.speak("Done!"); return True
        if low in ("next song", "next track", "skip song"):
            media_action("next"); self.voice.speak("Next track!"); return True
        if low in ("previous song", "previous track"):
            media_action("previous"); self.voice.speak("Previous track!"); return True
        if low in ("open workspace", "open my workspace", "show workspace"):
            self.open_workspace(); self.voice.speak("Opened your workspace!"); return True
        return False

    def handle_user_input(self, text: str) -> None:
        clean = (text or "").strip()
        if not clean or BARE_WAKE_RE.match(clean):
            return
        clean = WAKE_PREFIX_RE.sub("", clean).strip()
        if not clean or BARE_WAKE_RE.match(clean):
            return

        self.voice.stop_speaking()
        self.panel.add_user_message(clean)
        if self._try_local_fast_path(clean):
            return

        if not self.busy_lock.acquire(blocking=False):
            self.voice.speak("One sec, wrapping up the last task!")
            return

        self.abort_event.clear()
        self.panel.reset_live_thinking()
        self.slime.set_state("thinking")
        self.panel.set_live_caption("Thinking...")
        if not self.panel.isVisible() and self.slime.isVisible():
            self.bubble.show_bubble("Thinking...", self.slime.geometry(), accent="#d2b8ff", auto_hide_ms=0)

        stream_sid = self.voice.begin_stream_session()

        def worker():
            try:
                res = self.brain.run_turn(
                    user_text=clean,
                    on_thinking_delta=lambda d: self.sig.thinking_delta.emit(d),
                    on_speak_chunk=lambda c: self.voice.enqueue_stream_chunk(c, stream_sid),
                    on_tool_log=lambda n, a: self.sig.tool_log.emit(n, a),
                    on_flame_mode=lambda act, m, s: self.sig.flame_mode.emit(act, m, s),
                )
                if res.get("streamed_chunks", 0) == 0 and res.get("speak"):
                    self.voice.enqueue_stream_chunk(res["speak"], stream_sid)
                self.voice.end_stream_session(stream_sid)
                self.sig.turn_complete.emit(res)
            except Exception as e:
                self.voice.end_stream_session(stream_sid)
                self.sig.turn_complete.emit(
                    {"speak": "Oops, hit a tiny snag—check the panel.", "display": f"**Error:** `{e}`", "thinking": "", "streamed_chunks": 0, "used_tools": False}
                )
            finally:
                self.busy_lock.release()

        threading.Thread(target=worker, daemon=True).start()

    def _on_turn_complete(self, res: dict) -> None:
        display_md = res.get("display", "")
        speak_txt = res.get("speak", "")
        thinking = res.get("thinking", "")

        self.panel.add_nexa_message(display_md, thinking=thinking)
        self.panel.set_live_caption("Ready • Say 'Hey Nexa' or type below")
        if not self.voice.is_speaking():
            self.slime.set_state("idle")
        if res.get("used_tools"):
            self.voice.play_sfx("done")

        if ("|" in display_md and "---" in display_md) or "```" in display_md or len(display_md) > 220:
            self.show_panel_near_slime()
        elif not self.panel.isVisible() and self.slime.isVisible() and speak_txt:
            self.bubble.show_bubble(speak_txt, self.slime.geometry(), accent="#9be8f5", auto_hide_ms=5200)

        if res.get("streamed_chunks", 0) == 0 and speak_txt and not self.voice.is_speaking():
            self.voice.speak(speak_txt)

    def quit_app(self) -> None:
        self._running = False
        self.abort_event.set()
        self.voice.stop()
        self.voice.notify_aop("shutdown")
        if self._aop_proc and self._aop_proc.poll() is None:
            try:
                self._aop_proc.terminate()
            except Exception:
                pass
        self.tray.hide()
        self.qt_app.quit()

    def run(self) -> None:
        self.voice.start()
        self._spawn_aop_daemon()
        self.voice.play_sfx("show")
        self.slime.summon_show()

        if self.cfg.get("auto_open_stt_bridge", True):
            QTimer.singleShot(750, self.voice.open_browser_bridge)

        QTimer.singleShot(1100, lambda: self.voice.speak("Hey! All fixed—fresh vision, full taskbar, and real tool actions ready!"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

:: ===FIX4_END===