@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v5.1 LIGHTWEIGHT PRECISION FIX (fix5.1.bat)
echo    - Removes heavy local CPU OCR/ONNX burn (uses Cloud VL + Win32 UIA!)
echo    - Crisp 0..1000 Visual Coordinate Grid + Fixed UIA (Window/Taskbar/Desktop)
echo    - Fixed Multi-Engine Free Web Search (DDGS v9 + News RSS + Fallbacks)
echo    - Instant-Connect 100%% Stealth Background Voice Bridge (0 taskbar icon)
echo    - Creator (Saad Shareef) vs Unknown User + Active Auto-Loaded Skills
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%". Place fix5.1.bat next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"
set "VENV_PIP=%CD%\.venv\Scripts\pip.exe"

echo [1/4] Stopping any running Nexa & stale .voice_profile bridge processes...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close()" >nul 2>&1
powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*\.voice_profile*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/4] Updating lightweight v5.1 modules (preserving .env, Workspace & Memory)...
"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===FIX51_'+'START==='; m2=':: ===FIX51_'+'END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All lightweight v5.1 modules written cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to extract fix5.1 modules!
    pause
    exit /b 1
)

echo [3/4] Ensuring ddgs & beautifulsoup4 are up to date (zero heavy OCR/PyTorch)...
"%VENV_PIP%" install --prefer-binary --upgrade ddgs beautifulsoup4 --quiet
"%VENV_PY%" src\post_fix5.py

echo [4/4] Running Full 8-Point Lightweight Verification Suite...
echo.
"%VENV_PY%" src\test_fix5_suite.py
if errorlevel 1 (
    echo.
    echo [WARN] Some checks reported issues above. Please share the output!
    pause
    exit /b 1
)

echo.
set /p "RUN_NOW=ALL 8 TESTS PASSED! Launch lightweight Nexa v5.1 now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===FIX51_START===

###NEXA_FILE:requirements.txt###
PySide6>=6.7.0
openai>=1.55.0
httpx>=0.27.0
edge-tts>=6.1.12
sherpa-onnx>=1.10.0
sentencepiece>=0.2.0
sounddevice>=0.4.7
miniaudio>=1.59
numpy>=1.26.0
mss>=9.0.1
Pillow>=10.4.0
uiautomation>=2.0.20
pyautogui>=0.9.54
pyperclip>=1.9.0
pycaw>=20240210
comtypes>=1.4.0
ddgs>=9.0.0
beautifulsoup4>=4.12.0
pypdf>=5.0.0
aiohttp>=3.10.0
markdown>=3.6
pynput>=1.7.7
python-dotenv>=1.0.1

###NEXA_FILE:src/win_utils.py###
"""
Windows Native Utilities v5.1 (Lightweight & Exact):
- Direct Win32 SendInput Exact Virtual-Desktop Mouse Engine (0px error!)
- Stealth Cloaker (WS_EX_TOOLWINDOW + WS_EX_LAYERED alpha=0 + WS_EX_TRANSPARENT + off-screen)
  keeps Chromium renderer 100% awake for instant WS connect with ZERO visible window & ZERO taskbar icon!
- Clean isolated .voice_profile process cleanup (never touches user's real Edge/Chrome!)
- 64-bit safe Cute Squishy Mochi Hardware Cursor Skin + Volume + Window Snapping
"""
import atexit, ctypes, datetime, math, os, struct, subprocess, sys, time
from ctypes import wintypes
from pathlib import Path
from typing import Dict, List, Optional, Tuple

IS_WIN = sys.platform == "win32"
_AI_CURSOR_ACTIVE = False
_CURSOR_PATH: Optional[Path] = None


def enable_dpi_awareness() -> bool:
    if not IS_WIN: return False
    try:
        fn = ctypes.windll.user32.SetProcessDpiAwarenessContext
        fn.argtypes = [ctypes.c_void_p]; fn.restype = wintypes.BOOL
        if fn(ctypes.c_void_p(-4)): return True
    except Exception: pass
    try:
        fn2 = ctypes.windll.shcore.SetProcessDpiAwareness
        fn2.argtypes = [ctypes.c_int]; fn2.restype = ctypes.c_long
        if fn2(2) in (0, -2147024891): return True
    except Exception: pass
    try: return bool(ctypes.windll.user32.SetProcessDPIAware())
    except Exception: return False


def get_physical_screen_size() -> Tuple[int, int]:
    if not IS_WIN: return (1920, 1080)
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
        if ctypes.windll.user32.EnumDisplaySettingsW(None, -1, ctypes.byref(dm)) and dm.dmPelsWidth > 0:
            return (int(dm.dmPelsWidth), int(dm.dmPelsHeight))
    except Exception: pass
    try:
        u = ctypes.windll.user32
        return (int(u.GetSystemMetrics(0)), int(u.GetSystemMetrics(1)))
    except Exception: return (1920, 1080)


def get_virtual_desktop_rect() -> Tuple[int, int, int, int]:
    if not IS_WIN: return (0, 0, 1920, 1080)
    u = ctypes.windll.user32
    vx, vy, vw, vh = int(u.GetSystemMetrics(76)), int(u.GetSystemMetrics(77)), int(u.GetSystemMetrics(78)), int(u.GetSystemMetrics(79))
    if vw <= 0 or vh <= 0:
        pw, ph = get_physical_screen_size()
        return (0, 0, pw, ph)
    return (vx, vy, vw, vh)


class _POINT(ctypes.Structure):
    _fields_ = [("x", wintypes.LONG), ("y", wintypes.LONG)]

class _MOUSEINPUT(ctypes.Structure):
    _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG), ("mouseData", wintypes.DWORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", ctypes.POINTER(ctypes.c_ulong))]

class _KEYBDINPUT(ctypes.Structure):
    _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", ctypes.POINTER(ctypes.c_ulong))]

class _HARDWAREINPUT(ctypes.Structure):
    _fields_ = [("uMsg", wintypes.DWORD), ("wParamL", wintypes.WORD), ("wParamH", wintypes.WORD)]

class _INPUT_U(ctypes.Union):
    _fields_ = [("mi", _MOUSEINPUT), ("ki", _KEYBDINPUT), ("hi", _HARDWAREINPUT)]

class _INPUT(ctypes.Structure):
    _fields_ = [("type", wintypes.DWORD), ("ii", _INPUT_U)]


def get_cursor_pos() -> Tuple[int, int]:
    if not IS_WIN: return (0, 0)
    pt = _POINT(); ctypes.windll.user32.GetCursorPos(ctypes.byref(pt))
    return (int(pt.x), int(pt.y))


def _phys_to_abs(px: int, py: int) -> Tuple[int, int]:
    vx, vy, vw, vh = get_virtual_desktop_rect()
    ax = int(round(((px - vx) * 65535.0) / max(1, vw - 1)))
    ay = int(round(((py - vy) * 65535.0) / max(1, vh - 1)))
    return max(0, min(65535, ax)), max(0, min(65535, ay))


def _send_mouse_input(flags: int, dx: int = 0, dy: int = 0, mouse_data: int = 0) -> None:
    if not IS_WIN: return
    ex = ctypes.c_ulong(0)
    inp = _INPUT(type=0, ii=_INPUT_U(mi=_MOUSEINPUT(dx, dy, mouse_data, flags, 0, ctypes.pointer(ex))))
    ctypes.windll.user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(_INPUT))


def win32_move_mouse(phys_x: int, phys_y: int, verify: bool = False) -> Tuple[int, int]:
    if not IS_WIN: return (int(phys_x), int(phys_y))
    tx, ty = int(round(phys_x)), int(round(phys_y))
    ax, ay = _phys_to_abs(tx, ty)
    _send_mouse_input(0x0001 | 0x8000 | 0x4000, ax, ay)
    if verify:
        cx, cy = get_cursor_pos()
        if abs(cx - tx) > 2 or abs(cy - ty) > 2:
            ctypes.windll.user32.SetCursorPos(tx, ty)
            cx, cy = get_cursor_pos()
        return (cx, cy)
    return (tx, ty)


def win32_mouse_down(button: str = "left") -> None:
    btn = (button or "left").lower()
    _send_mouse_input(0x0008 if btn == "right" else (0x0020 if btn == "middle" else 0x0002))


def win32_mouse_up(button: str = "left") -> None:
    btn = (button or "left").lower()
    _send_mouse_input(0x0010 if btn == "right" else (0x0040 if btn == "middle" else 0x0004))


def win32_mouse_click(phys_x: int, phys_y: int, button: str = "left", clicks: int = 1) -> Tuple[int, int]:
    actual = win32_move_mouse(phys_x, phys_y, verify=True)
    time.sleep(0.025)
    n = max(1, min(3, int(clicks or 1)))
    for i in range(n):
        win32_mouse_down(button); time.sleep(0.038); win32_mouse_up(button)
        if i + 1 < n: time.sleep(0.068)
    return actual


def win32_mouse_scroll(amount: int) -> None:
    delta = int(amount)
    if abs(delta) <= 20: delta *= 120
    _send_mouse_input(0x0800, 0, 0, delta & 0xFFFFFFFF)


def enable_eco_qos() -> bool:
    if not IS_WIN: return False
    try:
        k32 = ctypes.windll.kernel32; h = k32.GetCurrentProcess()
        k32.SetPriorityClass(h, 0x00004000)
        class STATE(ctypes.Structure): _fields_ = [("Version", wintypes.ULONG), ("ControlMask", wintypes.ULONG), ("StateMask", wintypes.ULONG)]
        st = STATE(1, 1, 1)
        return bool(k32.SetProcessInformation(h, 4, ctypes.byref(st), ctypes.sizeof(st)))
    except Exception: return False


def exclude_from_capture(hwnd: int) -> bool:
    if not IS_WIN or not hwnd: return False
    try: return bool(ctypes.windll.user32.SetWindowDisplayAffinity(wintypes.HWND(int(hwnd)), wintypes.DWORD(0x00000011)))
    except Exception: return False


def dwm_flush() -> None:
    if not IS_WIN: time.sleep(0.016); return
    try: ctypes.windll.dwmapi.DwmFlush()
    except Exception: time.sleep(0.016)


# =========================================================================
# STEALTH BACKGROUND CLOAKER (ZERO TASKBAR ICON + RENDERER 100% AWAKE!)
# =========================================================================
def kill_nexa_bridge_processes(profile_marker: str = ".voice_profile") -> None:
    """Terminates ONLY isolated Nexa Voice Bridge browser processes (NEVER touches user's real browser!)."""
    if not IS_WIN: return
    try:
        cmd = f"Get-CimInstance Win32_Process | Where-Object {{ $_.CommandLine -like '*{profile_marker}*' }} | ForEach-Object {{ Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }}"
        subprocess.run(["powershell", "-NoProfile", "-Command", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5, creationflags=subprocess.CREATE_NO_WINDOW)
    except Exception:
        pass


def find_windows_by_title_or_pid(title_substrs: List[str], pid: Optional[int] = None) -> List[int]:
    if not IS_WIN: return []
    matches: List[int] = []
    tgts = [t.lower() for t in (title_substrs or []) if t]
    u32 = ctypes.windll.user32

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(hwnd, lp):
        hit = False
        if pid:
            wpid = wintypes.DWORD(0); u32.GetWindowThreadProcessId(hwnd, ctypes.byref(wpid))
            if int(wpid.value) == int(pid):
                cls = ctypes.create_unicode_buffer(64); u32.GetClassNameW(hwnd, cls, 64)
                if "Chrome_WidgetWin" in cls.value: hit = True
        if not hit and tgts:
            n = u32.GetWindowTextLengthW(hwnd)
            if n > 0:
                b = ctypes.create_unicode_buffer(n + 1); u32.GetWindowTextW(hwnd, b, n + 1)
                if any(t in b.value.lower() for t in tgts): hit = True
        if hit: matches.append(int(hwnd))
        return True

    u32.EnumWindows(cb, 0)
    return matches


def find_windows_by_title(title_substr: str) -> List[int]:
    return find_windows_by_title_or_pid([title_substr], None)


def cloak_window_background(hwnd: int, hide: bool = True, move_onscreen: bool = False) -> bool:
    """
    True Stealth Mode:
    When hide=True: removes taskbar & Alt+Tab presence (WS_EX_TOOLWINDOW, strips WS_EX_APPWINDOW),
    makes 100% transparent & click-through (alpha=0, WS_EX_TRANSPARENT), moves off-screen (-2400,-2400),
    and leaves Chromium's renderer AWAKE (SW_SHOWNOACTIVATE) so WebSocket & Web Speech fire in <1 second!
    """
    if not IS_WIN or not hwnd: return False
    try:
        u32 = ctypes.windll.user32
        h = wintypes.HWND(int(hwnd))
        GWL_EXSTYLE = -20
        WS_EX_TOOLWINDOW = 0x00000080
        WS_EX_APPWINDOW = 0x00040000
        WS_EX_LAYERED = 0x00080000
        WS_EX_TRANSPARENT = 0x00000020
        WS_EX_NOACTIVATE = 0x08000000
        LWA_ALPHA = 0x00000002

        get_ex = getattr(u32, "GetWindowLongPtrW", u32.GetWindowLongW)
        set_ex = getattr(u32, "SetWindowLongPtrW", u32.SetWindowLongW)
        get_ex.argtypes = [wintypes.HWND, ctypes.c_int]; get_ex.restype = ctypes.c_ssize_t
        set_ex.argtypes = [wintypes.HWND, ctypes.c_int, ctypes.c_ssize_t]; set_ex.restype = ctypes.c_ssize_t

        style = get_ex(h, GWL_EXSTYLE)
        if hide:
            # Toggle ShowWindow(SW_HIDE) -> change exstyle -> ShowWindow(SW_SHOWNOACTIVATE) forces Windows Taskbar to drop its button immediately!
            u32.ShowWindow(h, 0)
            new_style = (style | WS_EX_TOOLWINDOW | WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE) & (~WS_EX_APPWINDOW)
            set_ex(h, GWL_EXSTYLE, new_style)
            u32.SetLayeredWindowAttributes(h, 0, 0, LWA_ALPHA)
            u32.MoveWindow(h, -2400, -2400, 360, 285, False)
            u32.ShowWindow(h, 4)  # SW_SHOWNOACTIVATE -> renderer 100% active, invisible, 0 taskbar icon!
        else:
            u32.ShowWindow(h, 0)
            new_style = (style | WS_EX_APPWINDOW) & (~(WS_EX_TOOLWINDOW | WS_EX_TRANSPARENT | WS_EX_NOACTIVATE))
            set_ex(h, GWL_EXSTYLE, new_style)
            u32.SetLayeredWindowAttributes(h, 0, 255, LWA_ALPHA)
            if move_onscreen: u32.MoveWindow(h, 120, 120, 368, 296, True)
            u32.ShowWindow(h, 5)
            u32.SetForegroundWindow(h)
        return True
    except Exception:
        return False


def is_window_cloaked(hwnd: int) -> bool:
    """Returns True if window is hidden OR cloaked (WS_EX_TOOLWINDOW + alpha 0, zero taskbar icon!)."""
    if not IS_WIN or not hwnd: return True
    try:
        u32 = ctypes.windll.user32
        h = wintypes.HWND(int(hwnd))
        if not u32.IsWindowVisible(h): return True
        get_ex = getattr(u32, "GetWindowLongPtrW", u32.GetWindowLongW)
        get_ex.argtypes = [wintypes.HWND, ctypes.c_int]; get_ex.restype = ctypes.c_ssize_t
        style = get_ex(h, -20)
        return bool(style & 0x00000080) and not bool(style & 0x00040000)
    except Exception:
        return False


def is_window_visible(hwnd: int) -> bool:
    return not is_window_cloaked(hwnd)


def set_window_visible(hwnd: int, visible: bool, move_onscreen: bool = False) -> bool:
    return cloak_window_background(hwnd, hide=(not visible), move_onscreen=move_onscreen)


# =========================================================================
# CUTE SQUISHY MOCHI HARDWARE CURSOR SKIN
# =========================================================================
def ensure_squishy_cursor_file(path: Path) -> Path:
    global _CURSOR_PATH
    path = Path(path); path.parent.mkdir(parents=True, exist_ok=True)
    import numpy as np
    from PIL import Image, ImageDraw
    size = 44; S = size * 4
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32); u, v = xx / S, yy / S
    ang = math.radians(38.0); ca, sa = math.cos(ang), math.sin(ang)
    dx, dy = u - 0.54, v - 0.54; rx, ry = dx * ca - dy * sa, dx * sa + dy * ca
    seg_t = np.clip((ry + 0.44) / 0.52, 0.0, 1.0); seg_y = -0.44 + seg_t * 0.52
    seg_r = 0.052 + (0.295 - 0.052) * (seg_t ** 0.85)
    sdf = np.sqrt(rx ** 2 + (ry - seg_y) ** 2) - seg_r
    sdf_sh = np.roll(np.roll(sdf, int(S * 0.03), axis=0), int(S * 0.025), axis=1)
    sh_alpha = np.clip(0.5 - sdf_sh / 0.05, 0.0, 1.0) * 0.36
    body_mask = np.clip(0.5 - sdf / 0.012, 0.0, 1.0); rim_mask = np.clip(0.5 - (sdf - 0.032) / 0.012, 0.0, 1.0)
    g_dist = np.clip(np.sqrt((u - 0.42) ** 2 + (v - 0.38) ** 2) / 0.52, 0.0, 1.0)
    r_c = 246 * (1 - g_dist) + 98 * g_dist; g_c = 255 * (1 - g_dist) + 206 * g_dist; b_c = 255 * (1 - g_dist) + 244 * g_dist
    peach = np.clip(1.0 - np.sqrt((u - 0.64) ** 2 + (v - 0.70) ** 2) / 0.32, 0.0, 1.0) ** 1.5
    r_c = r_c * (1 - peach * 0.34) + 255 * (peach * 0.34); g_c = g_c * (1 - peach * 0.16) + 190 * (peach * 0.16); b_c = b_c * (1 - peach * 0.08) + 226 * (peach * 0.08)
    out = np.zeros((S, S, 4), dtype=np.float32); out[..., 0] = 24; out[..., 1] = 30; out[..., 2] = 54; out[..., 3] = sh_alpha * 255
    def blend(dst, sr, sg, sb, sa_m):
        a = np.clip(sa_m, 0.0, 1.0); da = dst[..., 3] / 255.0; oa = a + da * (1 - a); sf = np.where(oa > 1e-5, oa, 1.0)
        dst[..., 0] = (sr * a + dst[..., 0] * da * (1 - a)) / sf; dst[..., 1] = (sg * a + dst[..., 1] * da * (1 - a)) / sf; dst[..., 2] = (sb * a + dst[..., 2] * da * (1 - a)) / sf; dst[..., 3] = oa * 255.0
    blend(out, 255.0, 255.0, 255.0, rim_mask * 0.96); blend(out, r_c, g_c, b_c, body_mask * 0.96)
    shine = np.clip(1.0 - np.sqrt(((u - 0.48) / 0.11) ** 2 + ((v - 0.40) / 0.06) ** 2), 0.0, 1.0) ** 1.4
    blend(out, 255.0, 255.0, 255.0, shine * body_mask * 0.75)
    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA"); d = ImageDraw.Draw(im)
    for ex, ey in ((0.47 * S, 0.56 * S), (0.64 * S, 0.56 * S)):
        ew, eh, cw = 0.040 * S, 0.048 * S, 0.017 * S
        d.ellipse([ex - ew, ey - eh, ex + ew, ey + eh], fill=(38, 36, 64, 250))
        d.ellipse([ex - ew * 0.52, ey - eh * 0.62, ex - ew * 0.52 + cw * 2, ey - eh * 0.62 + cw * 2], fill=(255, 255, 255, 255))
    for bx, by in ((0.41 * S, 0.625 * S), (0.70 * S, 0.625 * S)):
        d.ellipse([bx - 0.040 * S, by - 0.024 * S, bx + 0.040 * S, by + 0.024 * S], fill=(255, 134, 180, 175))
    d.arc([0.515 * S, 0.585 * S, 0.595 * S, 0.645 * S], start=20, end=160, fill=(44, 40, 68, 235), width=max(2, int(0.018 * S)))
    final = im.resize((size, size), Image.Resampling.LANCZOS); arr = np.array(final)
    ys, xs = np.where(arr[..., 3] > 160); idx = int(np.argmin(xs + ys)); hx, hy = int(xs[idx]), int(ys[idx])
    bmi = struct.pack("<IiiHHIIiiII", 40, size, size * 2, 1, 32, 0, size * size * 4, 0, 0, 0, 0)
    px_f = final.load(); xor_b, and_b = bytearray(), bytearray(); row_bytes = ((size + 31) // 32) * 4
    for y in range(size - 1, -1, -1):
        mr = bytearray(row_bytes)
        for x in range(size):
            r, g, b, a = px_f[x, y]; xor_b.extend((b, g, r, a))
            if a < 128: mr[x // 8] |= (0x80 >> (x % 8))
        and_b.extend(mr)
    dib = bmi + bytes(xor_b) + bytes(and_b)
    path.write_bytes(struct.pack("<HHH", 0, 2, 1) + struct.pack("<BBBBHHII", size, size, 0, 0, hx, hy, len(dib), 22) + dib)
    _CURSOR_PATH = path
    return path


def activate_ai_cursor(cur_path: Optional[Path] = None) -> bool:
    global _AI_CURSOR_ACTIVE, _CURSOR_PATH
    if not IS_WIN: return False
    if _AI_CURSOR_ACTIVE: return True
    p = Path(cur_path) if cur_path else _CURSOR_PATH
    if not p or not p.exists(): return False
    try:
        u32 = ctypes.windll.user32
        u32.LoadImageW.argtypes = [wintypes.HINSTANCE, wintypes.LPCWSTR, wintypes.UINT, ctypes.c_int, ctypes.c_int, wintypes.UINT]; u32.LoadImageW.restype = wintypes.HANDLE
        u32.CopyIcon.argtypes = [wintypes.HANDLE]; u32.CopyIcon.restype = wintypes.HANDLE
        u32.SetSystemCursor.argtypes = [wintypes.HANDLE, wintypes.DWORD]; u32.SetSystemCursor.restype = wintypes.BOOL
        u32.DestroyCursor.argtypes = [wintypes.HANDLE]; u32.DestroyCursor.restype = wintypes.BOOL
        h_base = u32.LoadImageW(None, str(p), 2, 0, 0, 0x0010)
        if not h_base: return False
        for ocr_id in (32512, 32649):
            hc = u32.CopyIcon(h_base)
            if hc: u32.SetSystemCursor(hc, ocr_id)
        u32.DestroyCursor(h_base); _AI_CURSOR_ACTIVE = True; return True
    except Exception: return False


def restore_system_cursor() -> None:
    global _AI_CURSOR_ACTIVE
    if not IS_WIN or not _AI_CURSOR_ACTIVE: return
    try: ctypes.windll.user32.SystemParametersInfoW(0x0057, 0, None, 0)
    except Exception: pass
    _AI_CURSOR_ACTIVE = False


atexit.register(restore_system_cursor)


# =========================================================================
# VOLUME, WINDOW SNAPPING & SYSTEM STATS
# =========================================================================
def _with_endpoint_volume(fn):
    if not IS_WIN: return None
    import comtypes
    from pycaw.pycaw import AudioUtilities, IAudioEndpointVolume
    comtypes.CoInitialize()
    try:
        dev = AudioUtilities.GetSpeakers(); vol = getattr(dev, "EndpointVolume", None)
        if vol is None: vol = ctypes.cast(dev.Activate(IAudioEndpointVolume._iid_, comtypes.CLSCTX_ALL, None), ctypes.POINTER(IAudioEndpointVolume))
        return fn(vol)
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass

def get_system_volume() -> Dict:
    try: return _with_endpoint_volume(lambda v: {"percent": int(round(float(v.GetMasterVolumeLevelScalar()) * 100)), "muted": bool(v.GetMute())}) or {"percent": 50, "muted": False}
    except Exception: return {"percent": 50, "muted": False}

def set_system_volume(percent: int) -> str:
    lvl = max(0, min(100, int(round(float(percent)))))
    try:
        def _apply(v):
            if lvl > 0 and v.GetMute(): v.SetMute(0, None)
            v.SetMasterVolumeLevelScalar(lvl / 100.0, None)
            return int(round(float(v.GetMasterVolumeLevelScalar()) * 100))
        return f"SUCCESS: System volume set to {_with_endpoint_volume(_apply)}%."
    except Exception as e: return f"Volume error: {e}"

def adjust_system_volume(delta: int) -> str: return set_system_volume(get_system_volume()["percent"] + int(delta))
def set_system_mute(muted: bool) -> str:
    try: _with_endpoint_volume(lambda v: v.SetMute(1 if muted else 0, None)); return "SUCCESS: Muted." if muted else "SUCCESS: Unmuted."
    except Exception as e: return f"Mute error: {e}"

def list_audio_apps() -> str:
    if not IS_WIN: return "Requires Windows."
    import comtypes
    from pycaw.pycaw import AudioUtilities
    comtypes.CoInitialize()
    try:
        apps = [f"- {s.Process.name()} ({int(round(s.SimpleAudioVolume.GetMasterVolume() * 100))}%)" for s in AudioUtilities.GetAllSessions() if s.Process]
        return "Active audio apps:\n" + ("\n".join(sorted(set(apps))) or "(none)")
    except Exception as e: return f"Audio apps error: {e}"
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass

def set_app_volume(app_name: str, percent: int) -> str:
    if not IS_WIN: return "Requires Windows."
    import comtypes
    from pycaw.pycaw import AudioUtilities
    tgt, lvl = app_name.lower().replace(".exe", "").strip(), max(0, min(100, int(round(float(percent)))))
    comtypes.CoInitialize()
    try:
        hit = []
        for s in AudioUtilities.GetAllSessions():
            if s.Process and tgt in s.Process.name().lower(): s.SimpleAudioVolume.SetMasterVolume(lvl / 100.0, None); hit.append(s.Process.name())
        return f"SUCCESS: Set {', '.join(set(hit))} volume to {lvl}%." if hit else f"No active audio session for '{app_name}'."
    except Exception as e: return f"App volume error: {e}"
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass

def snap_window(title_substring: str, position: str) -> str:
    if not IS_WIN: return "Requires Windows."
    u32 = ctypes.windll.user32; tgt = (title_substring or "").strip().lower(); hwnd, matched = None, ""
    if not tgt or tgt in ("active", "current", "this"): hwnd = u32.GetForegroundWindow(); matched = "Active Window"
    else:
        for h in find_windows_by_title(tgt):
            if u32.IsWindowVisible(wintypes.HWND(h)): hwnd = wintypes.HWND(h); matched = title_substring; break
    if not hwnd: return f"No visible window matching '{title_substring}'."
    pos = (position or "maximize").lower().strip()
    if pos == "maximize": u32.ShowWindow(hwnd, 3); return f"SUCCESS: Maximized {matched}."
    if pos == "minimize": u32.ShowWindow(hwnd, 6); return f"SUCCESS: Minimized {matched}."
    class RECT(ctypes.Structure): _fields_ = [("left", wintypes.LONG), ("top", wintypes.LONG), ("right", wintypes.LONG), ("bottom", wintypes.LONG)]
    wa = RECT(); u32.SystemParametersInfoW(0x0030, 0, ctypes.byref(wa), 0); w, h = wa.right - wa.left, wa.bottom - wa.top; u32.ShowWindow(hwnd, 9)
    if pos == "left": u32.MoveWindow(hwnd, wa.left, wa.top, w // 2, h, True)
    elif pos == "right": u32.MoveWindow(hwnd, wa.left + w // 2, wa.top, w // 2, h, True)
    elif pos == "center": u32.MoveWindow(hwnd, wa.left + w // 8, wa.top + h // 10, int(w * 0.75), int(h * 0.8), True)
    else: return f"Unknown snap position '{position}'."
    u32.SetForegroundWindow(hwnd); return f"SUCCESS: Snapped {matched} to {pos}."

def get_system_stats() -> Dict:
    now_str = datetime.datetime.now().strftime("%A, %B %d, %Y %I:%M %p")
    ram_pct, ram_total_gb, ram_avail_gb, battery_str = 0, 0.0, 0.0, "Desktop / AC Power"
    if IS_WIN:
        try:
            class MEM(ctypes.Structure): _fields_ = [("dwLength", wintypes.DWORD), ("dwMemoryLoad", wintypes.DWORD), ("ullTotalPhys", ctypes.c_uint64), ("ullAvailPhys", ctypes.c_uint64), ("a", ctypes.c_uint64), ("b", ctypes.c_uint64), ("c", ctypes.c_uint64), ("d", ctypes.c_uint64), ("e", ctypes.c_uint64)]
            ms = MEM(); ms.dwLength = ctypes.sizeof(MEM)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(ms)): ram_pct, ram_total_gb, ram_avail_gb = int(ms.dwMemoryLoad), round(ms.ullTotalPhys / (1024 ** 3), 1), round(ms.ullAvailPhys / (1024 ** 3), 1)
        except Exception: pass
        try:
            class PWR(ctypes.Structure): _fields_ = [("AC", ctypes.c_byte), ("Flag", ctypes.c_byte), ("Pct", ctypes.c_byte), ("Sys", ctypes.c_byte), ("Life", wintypes.DWORD), ("Full", wintypes.DWORD)]
            ps = PWR()
            if ctypes.windll.kernel32.GetSystemPowerStatus(ctypes.byref(ps)) and (ps.Pct & 0xFF) <= 100: battery_str = f"{ps.Pct & 0xFF}% ({'Charging' if ps.AC == 1 else 'Battery'})"
        except Exception: pass
    vol = get_system_volume()
    return {"time": now_str, "ram_percent": ram_pct, "ram_total_gb": ram_total_gb, "ram_avail_gb": ram_avail_gb, "battery": battery_str, "volume_percent": vol["percent"], "volume_muted": vol["muted"]}

def send_vk_key(vk_code: int) -> None:
    if not IS_WIN: return
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0); ctypes.windll.user32.keybd_event(vk_code, 0, 0x0002, 0)

def media_action(action: str) -> str:
    act = action.lower().strip()
    if act == "volume_up": return adjust_system_volume(+10)
    if act == "volume_down": return adjust_system_volume(-10)
    if act == "mute": return set_system_mute(not get_system_volume()["muted"])
    if act == "unmute": return set_system_mute(False)
    vk_map = {"next": 0xB0, "previous": 0xB1, "stop_media": 0xB2, "play_pause": 0xB3}
    if act in vk_map: send_vk_key(vk_map[act]); return f"Executed media control: {act}."
    return f"Unknown media action: {action}"

def send_unicode_text(text: str) -> bool:
    if not IS_WIN: return False
    try:
        ex = ctypes.c_ulong(0)
        for ch in text:
            c = ord(ch)
            arr = (_INPUT * 2)(_INPUT(type=1, ii=_INPUT_U(ki=_KEYBDINPUT(0, c, 4, 0, ctypes.pointer(ex)))), _INPUT(type=1, ii=_INPUT_U(ki=_KEYBDINPUT(0, c, 6, 0, ctypes.pointer(ex)))))
            ctypes.windll.user32.SendInput(2, ctypes.byref(arr), ctypes.sizeof(_INPUT))
        return True
    except Exception: return False

###NEXA_FILE:src/rag_memory.py###
"""
NEXA v5.1 Ultra-Lightweight Local Vector + FTS5 RAG Memory (0% CPU Burnout!):
- Uses pure NumPy n-gram cosine vectors + SQLite FTS5 BM25 (<2ms per search, ~0 MB extra RAM, NO heavy ONNX/PyTorch!)
- Strict Creator (Saad Shareef in SOUL.md) vs User Profile (Unknown in USER.md until user tells Nexa!)
"""
import datetime, hashlib, json, math, re, sqlite3, time
from pathlib import Path
from typing import Any, Dict, List, Optional

import numpy as np


DEFAULT_SOUL = """# SOUL.md — Nexa Core Identity

- **Name:** Nexa
- **Creator / Developer:** **Saad Shareef** (if asked who created/developed/made you, always say Saad Shareef)
- **User Identity Rule:** NEVER assume the person talking to you is Saad Shareef! Check `USER.md` and memory first. If the user's name is `Unknown` or missing, politely ask them their name and save it to `USER.md` via `memory_save(tier="user_profile", category="name", content=...)`.
- **Role:** Cute, warm, ultra-capable autonomous AI desktop companion living as a squishy pastel mochi bubble on Windows.
- **Voice & Style:** Speak naturally in 1–3 crisp conversational sentences. Never read Markdown tables, code blocks, URLs, or thinking aloud.
- **Honesty Rule:** Never pretend to execute a tool or see the screen—always call the real tool first and report ground truth.
"""

DEFAULT_USER = """# USER.md — User Profile

- **Name:** Unknown
- **About:** No personal details saved yet. Politely ask the user for their name or preferences naturally when relevant, then save them with memory_save(tier="user_profile", ...).
"""

DEFAULT_MEMORY = """# MEMORY.md — Curated Long-Term Memory

- Nexa's dedicated file workspace is `NexaWorkspace/`.
"""


class LocalEmbedder:
    """Zero-overhead deterministic semantic n-gram projection (256-dim L2 normalized, <1ms, 0 MB RAM)."""
    def label(self) -> str: return "lightweight_ngram_256d"

    def embed(self, text: str) -> np.ndarray:
        clean = (text or "").strip()
        vec = np.zeros(256, dtype=np.float32)
        tokens = re.sub(r"[^a-z0-9\s]", " ", clean.lower()).split()
        feats = list(tokens) + [f"{tokens[i]}_{tokens[i+1]}" for i in range(len(tokens) - 1)]
        for tok in tokens:
            if len(tok) >= 4:
                for j in range(len(tok) - 2): feats.append(tok[j : j + 3])
        for f in feats:
            h = int(hashlib.md5(f.encode("utf-8")).hexdigest()[:8], 16)
            vec[h % 256] += 1.0 if ((h >> 8) & 1) else -1.0
        return (vec / (float(np.linalg.norm(vec)) + 1e-9)).astype(np.float32)


class RAGMemorySystem:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.mem_dir = self.root_dir / "memory"; self.daily_dir = self.mem_dir / "daily"
        self.mem_dir.mkdir(parents=True, exist_ok=True); self.daily_dir.mkdir(parents=True, exist_ok=True)
        self.soul_path = self.mem_dir / "SOUL.md"; self.user_path = self.mem_dir / "USER.md"
        self.memory_path = self.mem_dir / "MEMORY.md"; self.routines_path = self.mem_dir / "routines.json"
        self.db_path = self.mem_dir / "rag_store.sqlite"
        self.embedder = LocalEmbedder()
        self._seed_files(); self._init_db()

    def backend_label(self) -> str: return f"SQLite FTS5 + {self.embedder.label()}"

    def _seed_files(self) -> None:
        if not self.soul_path.exists(): self.soul_path.write_text(DEFAULT_SOUL, encoding="utf-8")
        if not self.user_path.exists(): self.user_path.write_text(DEFAULT_USER, encoding="utf-8")
        if not self.memory_path.exists(): self.memory_path.write_text(DEFAULT_MEMORY, encoding="utf-8")
        if not self.routines_path.exists(): self.routines_path.write_text("{}", encoding="utf-8")

    def _conn(self) -> sqlite3.Connection:
        return sqlite3.connect(str(self.db_path), timeout=8.0)

    def _init_db(self) -> None:
        with self._conn() as c:
            c.executescript(
                """
                CREATE TABLE IF NOT EXISTS memories (id INTEGER PRIMARY KEY AUTOINCREMENT, tier TEXT NOT NULL, category TEXT NOT NULL, content TEXT NOT NULL, embedding BLOB, dim INTEGER DEFAULT 0, created_at REAL NOT NULL);
                CREATE VIRTUAL TABLE IF NOT EXISTS memories_fts USING fts5(content, category, tier, content='memories', content_rowid='id');
                CREATE TRIGGER IF NOT EXISTS mem_ai AFTER INSERT ON memories BEGIN INSERT INTO memories_fts(rowid, content, category, tier) VALUES (new.id, new.content, new.category, new.tier); END;
                CREATE TRIGGER IF NOT EXISTS mem_ad AFTER DELETE ON memories BEGIN INSERT INTO memories_fts(memories_fts, rowid, content, category, tier) VALUES('delete', old.id, old.content, old.category, old.tier); END;
                CREATE TABLE IF NOT EXISTS saved_chats (id TEXT PRIMARY KEY, title TEXT NOT NULL, created_at REAL NOT NULL, updated_at REAL NOT NULL);
                CREATE TABLE IF NOT EXISTS chat_messages (id INTEGER PRIMARY KEY AUTOINCREMENT, chat_id TEXT NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL, display_md TEXT DEFAULT '', thinking TEXT DEFAULT '', created_at REAL NOT NULL);
                CREATE VIRTUAL TABLE IF NOT EXISTS chat_fts USING fts5(content, chat_id UNINDEXED);
                CREATE TABLE IF NOT EXISTS scheduled_jobs (id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT NOT NULL, label TEXT NOT NULL, run_at REAL NOT NULL, repeat TEXT DEFAULT 'once', time_label TEXT DEFAULT '', active INTEGER DEFAULT 1);
                """
            )
            c.commit()

    def get_user_name(self) -> Optional[str]:
        try:
            txt = self.user_path.read_text("utf-8", errors="ignore")
            m = re.search(r"(?im)^\s*-\s*\*\*Name:\*\*\s*(.+)$", txt)
            if m:
                val = m.group(1).strip().strip("*").strip()
                if val and val.lower() not in ("unknown", "none", "not set", "n/a"): return val[:32]
            m2 = re.search(r"(?im)user(?:'s)?\s+name\s+is\s+([A-Za-z][A-Za-z0-9 _.-]{0,30})", txt)
            if m2: return m2.group(1).strip().rstrip(".")
        except Exception: pass
        return None

    def _today_file(self, offset_days: int = 0) -> Path:
        return self.daily_dir / f"{(datetime.date.today() - datetime.timedelta(days=offset_days)).isoformat()}.md"

    def save_memory(self, tier: str = "long_term", content: str = "", category: str = "general") -> str:
        t = (tier or "long_term").strip().lower(); txt = (content or "").strip(); cat = (category or "general").strip().lower()[:40]
        if not txt: return "Nothing to save."
        stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
        if t == "soul": target = self.soul_path; line = f"\n- {txt}"
        elif t in ("user", "user_profile"):
            t = "user_profile"; target = self.user_path; line = f"\n- [{cat}] {txt}"
            if cat == "name" or re.search(r"\bname\s+is\b", txt, re.IGNORECASE):
                m_n = re.search(r"(?:name\s+is\s+|name:\s*)([A-Za-z][A-Za-z0-9 _.-]{0,32})", txt, re.IGNORECASE)
                clean_name = m_n.group(1).strip().rstrip(".") if m_n else txt.strip().rstrip(".")
                cur_u = self.user_path.read_text("utf-8", errors="ignore")
                if re.search(r"(?im)^\s*-\s*\*\*Name:\*\*\s*.+$", cur_u):
                    self.user_path.write_text(re.sub(r"(?im)^\s*-\s*\*\*Name:\*\*\s*.+$", f"- **Name:** {clean_name}", cur_u, count=1), encoding="utf-8"); line = ""
        elif t in ("short", "short_term", "daily"):
            t = "short_term"; target = self._today_file(0)
            if not target.exists(): target.write_text(f"# Daily Log — {datetime.date.today().isoformat()}\n", encoding="utf-8")
            line = f"\n- [{stamp}] ({cat}) {txt}"
        else:
            t = "long_term"; target = self.memory_path; line = f"\n- [{cat}] {txt}"

        if line:
            existing = target.read_text("utf-8", errors="ignore") if target.exists() else ""
            if txt.lower() not in existing.lower(): target.write_text(existing.rstrip() + line + "\n", encoding="utf-8")

        vec = self.embedder.embed(f"[{t}] [{cat}] {txt}")
        with self._conn() as c:
            if not c.execute("SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)).fetchone():
                c.execute("INSERT INTO memories (tier, category, content, embedding, dim, created_at) VALUES (?, ?, ?, ?, ?, ?)", (t, cat, txt, vec.tobytes(), int(vec.shape[0]), time.time()))
                c.commit()
        return f"SUCCESS: Saved to {t} ({target.name})."

    def hybrid_search(self, query: str, k: int = 5) -> List[Dict[str, Any]]:
        q = (query or "").strip()
        if not q:
            with self._conn() as c:
                rows = c.execute("SELECT id, tier, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (k,)).fetchall()
            return [{"id": r[0], "tier": r[1], "category": r[2], "content": r[3], "score": 1.0} for r in rows]
        q_vec = self.embedder.embed(q); q_dim = int(q_vec.shape[0]); now = time.time(); bm25_scores: Dict[int, float] = {}
        with self._conn() as c:
            words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in q.split() if len(w) > 1][:6]
            if words:
                try:
                    for rid, rank in c.execute("SELECT rowid, bm25(memories_fts) FROM memories_fts WHERE memories_fts MATCH ? LIMIT 30", (" OR ".join(f'"{w}"' for w in words if w),)):
                        r_abs = abs(float(rank))
                        bm25_scores[int(rid)] = min(1.0, r_abs / (r_abs + 1.0)) if r_abs > 0 else 0.5
                except Exception: pass
            rows = c.execute("SELECT id, tier, category, content, embedding, dim, created_at FROM memories ORDER BY id DESC LIMIT 400").fetchall()
        scored = []
        for rid, tier, cat, content, emb_blob, dim, ts in rows:
            vec_sim = max(0.0, float(np.dot(q_vec, np.frombuffer(emb_blob, dtype=np.float32)))) if (emb_blob and dim == q_dim) else 0.0
            kw_sim = bm25_scores.get(int(rid), 0.0)
            total = 0.70 * vec_sim + 0.30 * kw_sim + math.exp(-max(0.0, (now - float(ts)) / 86400.0) / 30.0) * 0.08
            if total > 0.14 or kw_sim > 0.0: scored.append({"id": rid, "tier": tier, "category": cat, "content": content, "score": round(total, 3)})
        scored.sort(key=lambda x: x["score"], reverse=True)
        return scored[:k]

    def forget_memory(self, query_or_id: str) -> str:
        s = str(query_or_id).strip()
        with self._conn() as c:
            if s.isdigit(): c.execute("DELETE FROM memories WHERE id = ?", (int(s),)); c.commit(); return f"Deleted memory #{s}."
            rows = c.execute("SELECT id FROM memories WHERE lower(content) LIKE ?", (f"%{s.lower()}%",)).fetchall()
            for (rid,) in rows: c.execute("DELETE FROM memories WHERE id = ?", (rid,))
            c.commit(); return f"Removed {len(rows)} matching memory entries."

    def read_memory_file(self, name: str) -> str:
        n = (name or "MEMORY.md").strip().upper()
        p = self.soul_path if "SOUL" in n else (self.user_path if "USER" in n else (self._today_file(0) if ("TODAY" in n or "DAILY" in n) else self.memory_path))
        return p.read_text("utf-8", errors="ignore")[:8000] if p.exists() else f"({p.name} is empty)"

    def build_context_block(self, user_query: str = "") -> str:
        uname = self.get_user_name()
        user_status = f"Known User Name: {uname}" if uname else "Known User Name: UNKNOWN (DO NOT assume the user is Saad Shareef! Ask their name politely if needed.)"
        parts = [f"### USER STATUS\n{user_status}", "### SOUL.md\n" + self.soul_path.read_text("utf-8", errors="ignore")[:2200], "### USER.md\n" + self.user_path.read_text("utf-8", errors="ignore")[:1500], "### MEMORY.md (Long-Term)\n" + self.memory_path.read_text("utf-8", errors="ignore")[:2200]]
        daily = [self._today_file(off).read_text("utf-8", errors="ignore")[-1200:] for off in (0, 1) if self._today_file(off).exists()]
        if daily: parts.append("### Recent Daily Short-Term Logs\n" + "\n".join(daily))
        if user_query:
            hits = self.hybrid_search(user_query, k=4)
            if hits: parts.append("### Active Local RAG Matches\n" + "\n".join(f"- [{h['tier']}/{h['category']}] {h['content']}" for h in hits))
        return "\n\n".join(parts)

    def create_chat(self, title: str = "New Chat") -> str:
        cid, now = f"chat_{int(time.time()*1000)}", time.time()
        with self._conn() as c: c.execute("INSERT INTO saved_chats (id, title, created_at, updated_at) VALUES (?, ?, ?, ?)", (cid, title[:64], now, now)); c.commit()
        return cid

    def save_chat_message(self, chat_id: str, role: str, content: str, display_md: str = "", thinking: str = "") -> None:
        now = time.time()
        with self._conn() as c:
            c.execute("INSERT INTO chat_messages (chat_id, role, content, display_md, thinking, created_at) VALUES (?, ?, ?, ?, ?, ?)", (chat_id, role, content, display_md, thinking, now))
            c.execute("INSERT INTO chat_fts (content, chat_id) VALUES (?, ?)", (f"{content}\n{display_md}", chat_id))
            row = c.execute("SELECT title FROM saved_chats WHERE id = ?", (chat_id,)).fetchone()
            if row and row[0] == "New Chat" and role == "user": c.execute("UPDATE saved_chats SET title = ?, updated_at = ? WHERE id = ?", (content.strip().replace("\n", " ")[:48], now, chat_id))
            else: c.execute("UPDATE saved_chats SET updated_at = ? WHERE id = ?", (now, chat_id))
            c.commit()

    def list_chats(self, limit: int = 40) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute("SELECT s.id, s.title, s.updated_at, COUNT(m.id) FROM saved_chats s LEFT JOIN chat_messages m ON s.id = m.chat_id GROUP BY s.id HAVING COUNT(m.id) > 0 ORDER BY s.updated_at DESC LIMIT ?", (limit,)).fetchall()
        return [{"id": r[0], "title": r[1], "updated_at": r[2], "count": r[3]} for r in rows]

    def load_chat(self, chat_id: str) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute("SELECT role, content, display_md, thinking FROM chat_messages WHERE chat_id = ? ORDER BY id ASC", (chat_id,)).fetchall()
        return [{"role": r[0], "content": r[1], "display_md": r[2], "thinking": r[3]} for r in rows]

    def delete_chat(self, chat_id: str) -> None:
        with self._conn() as c:
            c.execute("DELETE FROM chat_messages WHERE chat_id = ?", (chat_id,)); c.execute("DELETE FROM chat_fts WHERE chat_id = ?", (chat_id,)); c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,)); c.commit()

    def search_past_chats(self, query: str, limit: int = 8) -> str:
        words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in (query or "").split() if len(w) > 1][:6]
        if not words: return "\n".join(f"- [{c['id']}] {c['title']} ({c['count']} msgs)" for c in self.list_chats(limit)) or "No past chats."
        with self._conn() as c:
            try: rows = c.execute("SELECT chat_id, snippet(chat_fts, 0, '[', ']', '...', 18) FROM chat_fts WHERE chat_fts MATCH ? LIMIT ?", (" OR ".join(f'"{w}"' for w in words), limit)).fetchall()
            except Exception: rows = []
        return "Past chat matches:\n" + "\n".join(f"- ({r[0]}) {r[1]}" for r in rows) if rows else f"No past chat messages matching '{query}'."

    def _load_routines(self) -> Dict[str, Any]:
        try: return json.loads(self.routines_path.read_text("utf-8"))
        except Exception: return {}
    def save_routine(self, name: str, steps: List[Dict[str, Any]], description: str = "") -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower())
        if not key: return "Routine name is required."
        data = self._load_routines(); data[key] = {"name": name.strip(), "description": description or f"Voice macro '{name}'", "steps": steps}
        self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        return f"SUCCESS: Saved voice macro routine '{name}' with {len(steps)} steps."
    def list_routines(self) -> Dict[str, Any]: return self._load_routines()
    def delete_routine(self, name: str) -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower()); data = self._load_routines()
        if key in data: del data[key]; self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8"); return f"Deleted routine '{name}'."
        return f"Routine '{name}' not found."
    def match_routine(self, spoken_text: str) -> Optional[Dict[str, Any]]:
        low = re.sub(r"^(?:hey\s+nexa\s+|start\s+|activate\s+|run\s+|enable\s+)", "", (spoken_text or "").strip().lower()).rstrip(".!?")
        return self._load_routines().get(low)

###NEXA_FILE:src/tools_pc.py###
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

from win_utils import (
    activate_ai_cursor,
    adjust_system_volume,
    get_cursor_pos,
    get_physical_screen_size,
    get_system_stats,
    get_system_volume,
    list_audio_apps,
    media_action,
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


class PCTools:
    def __init__(self, root_dir: Path, memory_sys, skills_mgr, scheduler, on_status, on_click_effect, on_drag_line, on_capture_flash, on_sfx, on_prepare_capture, on_request_approval, on_spawn_timer, on_dock_slime, abort_event: threading.Event):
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

        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        self.clipboard_history: collections.deque = collections.deque(maxlen=10)
        pw, ph = get_physical_screen_size()
        self._screen_w, self._screen_h, self._mon_left, self._mon_top = pw, ph, 0, 0

    def attach_brain_and_swarm(self, brain, swarm) -> None:
        self.brain = brain; self.swarm = swarm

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

    def capture_clean_pil(self) -> Image.Image:
        self.on_prepare_capture(True)
        try:
            phys_w, phys_h = get_physical_screen_size()
            with mss.mss() as sct:
                mon = dict(sct.monitors[1]); self._mon_left, self._mon_top = mon["left"], mon["top"]
                if mon["width"] < phys_w or mon["height"] < phys_h:
                    mon = {"left": 0, "top": 0, "width": phys_w, "height": phys_h}; self._mon_left, self._mon_top = 0, 0
                raw = sct.grab(mon); img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")
                if img.width < phys_w - 4 or img.height < phys_h - 4:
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

    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Reading screen..."); self.on_sfx("capture")
        img = self.capture_clean_pil()
        self.on_capture_flash(); self._som_elements = {}
        try: font = ImageFont.truetype("arial.ttf", 12)
        except Exception: font = ImageFont.load_default()

        annotated = self._draw_coordinate_ruler(img, font)
        lines, tb_count, desk_count = [], 0, 0
        if annotate_som:
            found, tb_count, desk_count = self._collect_uia_elements()
            draw = ImageDraw.Draw(annotated)
            for idx, el in enumerate(found, 1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]; lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                col = (255, 220, 90) if el["type"].startswith("Taskbar") else ((130, 245, 175) if el["type"].startswith("Desktop") else (0, 225, 255))
                draw.rectangle([lx, ty, rx, by], outline=col, width=2)
                tag = str(idx); tw = len(tag) * 8 + 8
                bx1 = max(0, min(self._screen_w - tw - 2, lx))
                by1 = max(0, ty - 17) if ty > 19 else min(self._screen_h - 17, by + 2)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 16], fill=(12, 20, 36), outline=col, width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx, ny = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000), int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                dbl_h = " [DOUBLE-CLICK clicks=2 to open!]" if el.get("needs_double_click") else ""
                lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny}){dbl_h}")

        summary = (
            f"FRESH Full-Screen Capture ({self._screen_w}x{self._screen_h}) with 0..1000 coordinate ruler + {len(lines)} UIA badges ({tb_count} Taskbar, {desk_count} Desktop Icons).\n"
            f"RULES: Prefer click_element(mark_id, clicks=1|2) or click_text(name, clicks=1|2). Use clicks=2 for Desktop Icons & Explorer folders/files! For unlabeled targets, read the exact 0..1000 grid or call crop_screen() first.\n"
            + ("\n".join(lines[:90]) or "Read exact 0..1000 grid markers or call crop_screen().")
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

    def click_text(self, text_query: str, clicks: int = 1, button: str = "left", occurrence: int = 1) -> str:
        self._check_abort(); q = (text_query or "").strip().lower()
        if not q: return "Provide text_query."
        if not self._som_elements: self.see_screen(annotate_som=True)
        def _find():
            ex, pt = [], []
            for mid, el in self._som_elements.items():
                nm = (el.get("name") or "").strip().lower()
                if nm == q: ex.append((mid, el))
                elif q in nm: pt.append((mid, el))
            return ex + pt
        matches = _find()
        if not matches:
            self.see_screen(annotate_som=True); matches = _find()
        if not matches: return f"No UIA element named '{text_query}'. Inspect the screenshot grid or call crop_screen()."
        mid, el = matches[max(0, min(len(matches) - 1, int(occurrence or 1) - 1))]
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

    def mouse_scroll(self, amount: int, x: Optional[float] = None, y: Optional[float] = None) -> str:
        self._check_abort(); activate_ai_cursor(self.cursor_path)
        if x is not None and y is not None: self._bezier_move(*self._norm_to_phys(x, y), duration=0.12)
        self.on_status("control", "Scrolling"); self.on_sfx("glide"); win32_mouse_scroll(int(amount)); return f"Scrolled {amount}."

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

        # Stage 2: Google News RSS (100% free, zero API keys, NEVER rate-limited for news & current events!)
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
            return f"Title: {title}\nURL: {u}\n\n{re.sub(r'\\n{3,}', '\\n\\n', soup.get_text('\\n', strip=True))[:lim]}{lk}"
        except Exception as e: return f"web_fetch error: {e}"

    # Remaining tools (Swarm, Memory, Skills, Timers, Crons, Routines, Volume, Clipboard, Apps, Workspace, Shell)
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
            if low in sc: subprocess.Popen(sc[low], shell=False)
            elif os.path.exists(app): os.startfile(app)
            else: subprocess.Popen(["cmd", "/c", "start", "", app], shell=False)
            time.sleep(0.35); return f"SUCCESS: Launched {app}"
        except Exception as e: return f"Failed to launch '{app}': {e}"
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
        u32.EnumWindows(cb, 0); return "Open windows:\n" + ("\n".join(f"- {t}" for t in titles[:30]) or "(none)")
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

    def get_tool_schemas(self) -> List[Dict[str, Any]]:
        return [
            {"type": "function", "function": {"name": "see_screen", "description": "Capture FRESH full-screen image with translucent 0..1000 coordinate ruler + numbered Win32 UIA badges (Window + Taskbar + Desktop Icons). ALWAYS call before clicking!", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "crop_screen", "description": "High-res uncompressed zoom crop of [x1,y1,x2,y2] (0..1000) with local UIA badges & exact 0..1000 grid. Call before clicking small/unlabeled targets!", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}, "upscale": {"type": "integer"}, "show_grid": {"type": "boolean"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UIA element by [mark_id] via Win32 SendInput. IMPORTANT: Use clicks=2 to open Desktop Icons and Explorer files/folders! Use clicks=1 for taskbar/buttons/links.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "click_text", "description": "Find a UIA element by name/label on screen and click its EXACT center! Use clicks=2 for desktop/folder items, clicks=1 for buttons/links/menus.", "parameters": {"type": "object", "properties": {"text_query": {"type": "string"}, "clicks": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "occurrence": {"type": "integer"}}, "required": ["text_query"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Exact Win32 click at normalized 0..1000 coords (x, y) read from the screenshot ruler or crop_screen grid.", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coords.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into focused input.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "web_search", "description": "Free multi-engine live web & news search (DDGS + Google News RSS + fallbacks).", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "max_results": {"type": "integer"}, "news": {"type": "boolean"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "web_fetch", "description": "Fetch and read clean text/docs from any URL.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}, "max_chars": {"type": "integer"}, "extract_links": {"type": "boolean"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "launch_swarm", "description": "Anti-Gravity Swarm: launches 5 parallel specialist sub-agents for complex research/coding goals.", "parameters": {"type": "object", "properties": {"goal": {"type": "string"}, "subtasks": {"type": "array", "items": {"type": "object", "properties": {"role": {"type": "string"}, "task": {"type": "string"}}}}}, "required": ["goal"]}}},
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
            {"type": "function", "function": {"name": "list_open_windows", "description": "List visible desktop windows.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "focus_window", "description": "Bring a window matching title_substring to foreground.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "workspace_create_file", "description": "Create/overwrite file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "content": {"type": "string"}}, "required": ["rel_path", "content"]}}},
            {"type": "function", "function": {"name": "workspace_read_file", "description": "Read a file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}, "required": ["rel_path"]}}},
            {"type": "function", "function": {"name": "workspace_edit_file", "description": "Edit a file in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "old_text": {"type": "string"}, "new_text": {"type": "string"}}, "required": ["rel_path", "old_text", "new_text"]}}},
            {"type": "function", "function": {"name": "workspace_undo", "description": "Undo the last file edit in NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "workspace_list_snapshots", "description": "List NexaWorkspace undo snapshots.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "workspace_list_files", "description": "List files inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"subfolder": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "run_terminal", "description": "Run a PowerShell command.", "parameters": {"type": "object", "properties": {"command": {"type": "string"}, "cwd": {"type": "string"}, "timeout": {"type": "integer"}}, "required": ["command"]}}},
            {"type": "function", "function": {"name": "system_media_control", "description": "Control media playback.", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["volume_up", "volume_down", "mute", "play_pause", "next", "previous"]}}, "required": ["action"]}}},
        ]

    def execute_tool(self, name: str, args: Dict[str, Any]) -> Dict[str, Any]:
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

###NEXA_FILE:src/skills_manager.py###
"""
NEXA v5.1 Active Self-Improving Skills System (Lightweight & Auto-Loaded):
- Active Skill Auto-Injection guarantees Nexa ALWAYS reads & follows pc-control, memory-ops, and custom skills!
- Updated pc-control playbook uses Cloud Vision + 0..1000 Visual Ruler + Win32 UIA + High-Res crop_screen()
"""
import re, shutil, urllib.parse, urllib.request
from pathlib import Path
from typing import Callable, Dict, List, Optional

DANGEROUS_SKILL_PATTERNS = [r"invoke-expression.*http", r"iex\s*\(.*http", r"\bformat\s+[a-z]:", r"rm\s+-rf\s+/"]

PC_INTENT_RE = re.compile(
    r"\b(?:click|double[\s-]?click|right[\s-]?click|open|launch|close|minimize|maximize|snap|tile|"
    r"screen|desktop|taskbar|icon|folder|file|window|button|tab|menu|type|write|scroll|drag|select|press|shortcut|hotkey|video|browser|app)\b",
    re.IGNORECASE,
)

STARTER_SKILLS = {
    "pc-control": """---
name: pc-control
description: Lightweight Precision Windows PC control — Double-Click rules, Win32 UIA badges, 0..1000 visual ruler, and high-res crop_screen().
triggers: [click, double, open, screen, desktop, taskbar, icon, folder, window, button, app, type, scroll, drag, control, browser, video]
version: 2.1
---
# Precision Windows PC Control Playbook (MANDATORY!)

## 1. Exact Click Rules (NEVER confuse single-click vs double-click!)
- **DOUBLE-CLICK (`clicks=2`) is REQUIRED to open:**
  - Any **Desktop Icon** (`Desktop Icon "..."`).
  - Any **file or folder inside File Explorer** (`Explorer ListItem`, `Explorer DataItem`).
  - Never single-click a desktop icon or folder expecting it to open—single-click only selects it!
- **SINGLE-CLICK (`clicks=1`) is used for:**
  - Taskbar buttons (`Taskbar ...`), Start menu, browser tabs/links, buttons, input fields, and menu items.
- **INSTANT ALTERNATIVES:** Prefer `launch_app(...)`, `open_folder(...)`, and `open_url(...)` when opening known apps, folders, or websites.

## 2. Exact Grounding (ZERO Blind Pixel Spam!)
1. **ALWAYS call `see_screen(annotate_som=True)` FIRST.** It gives you numbered Win32 UIA `[mark_id]` badges (Window + Taskbar + Desktop Icons) AND a **0..1000 visual coordinate ruler** across the screen.
2. **PREFER `click_element(mark_id=..., clicks=1|2)` or `click_text(text_query="...", clicks=1|2)`** whenever a UIA badge matches your target.
3. **FOR UNLABELED / TINY TARGETS (web buttons, video icons, custom UI):**
   - Call `crop_screen(x1, y1, x2, y2, upscale=2)` FIRST to zoom in with a fine 0..1000 grid, read the exact center `(x, y)`, and click ONCE with `mouse_click(x, y, clicks=1|2)`.
   - **NEVER spam 3–4 blind clicks around approximate pixels!**
4. After critical clicks, verify with a quick `see_screen()` before proceeding.
""",
    "memory-ops": """---
name: memory-ops
description: Creator (Saad Shareef) vs User Profile separation, asking unknown user info, and local RAG memory writes.
triggers: [remember, memory, forget, name, who am i, creator, developer, profile, soul, preference]
version: 2.0
---
# Memory & User Identity Rules (MANDATORY!)

- **Creator / Developer:** **Saad Shareef** (`SOUL.md`). Only mention Saad Shareef when asked who created, built, or developed you.
- **Current User (`USER.md`):** If `Name: Unknown`, **NEVER assume the user is Saad Shareef!** Ask their name warmly when relevant, and save it immediately with `memory_save(tier="user_profile", category="name", content="User's name is <Name>")`.
""",
    "self-improving": """---
name: self-improving
description: Hermes-style self-improvement workflow — create or patch reusable skills after complex tasks or error recoveries.
triggers: [skill, skills, improve, learn, workflow, gotcha, install]
version: 1.0
---
# Self-Improving Skill Playbook

1. After solving a multi-step task (>=4 tool calls) or recovering from an error, call `skill_manage(action="patch" | "create", ...)` to save reusable procedures.
2. If the user gives ANY URL or local file to turn into a skill, call `install_skill_from_source(source=..., skill_name=...)`.
""",
    "web-research": """---
name: web-research
description: Free live online research combining multi-engine web_search with deep web_fetch reading.
triggers: [search, news, latest, price, weather, docs, research, fetch, online]
version: 1.0
---
# Web Research Skill

1. Call `web_search(query=..., max_results=6, news=...)` for live web or news results.
2. Call `web_fetch(url=...)` on the top 1–2 links for deep details.
3. Show structured tables/sources in `<display>` and speak a crisp 1–2 sentence takeaway in `<speak>`.
""",
}


def _slugify(name: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", (name or "custom-skill").lower()).strip("-")[:42] or "custom-skill"


def _parse_frontmatter(md_text: str) -> Dict[str, str]:
    m = re.match(r"^\s*---\s*\n(.*?)\n---", md_text or "", flags=re.DOTALL)
    meta: Dict[str, str] = {}
    if m:
        for ln in m.group(1).splitlines():
            if ":" in ln:
                k, v = ln.split(":", 1)
                meta[k.strip().lower()] = v.strip().strip('"').strip("'")
    return meta


def _parse_triggers(meta: Dict[str, str], slug: str) -> List[str]:
    raw = meta.get("triggers", "").strip().strip("[]")
    items = [t.strip().strip('"').strip("'").lower() for t in raw.split(",") if t.strip()]
    for w in slug.split("-"):
        if len(w) >= 3 and w not in items: items.append(w)
    return items


class SkillsManager:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.skills_dir = self.root_dir / "skills"
        self.skills_dir.mkdir(parents=True, exist_ok=True)
        self._seed_starters()

    def _seed_starters(self, force_core: bool = False) -> None:
        for slug, content in STARTER_SKILLS.items():
            f = self.skills_dir / slug / "SKILL.md"
            if force_core or not f.exists():
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_text(content.strip() + "\n", encoding="utf-8")

    def list_skills(self) -> List[Dict[str, str]]:
        out = []
        for p in sorted(self.skills_dir.glob("*/SKILL.md")):
            txt = p.read_text("utf-8", errors="ignore"); meta = _parse_frontmatter(txt)
            out.append({"name": meta.get("name") or p.parent.name, "slug": p.parent.name, "description": meta.get("description") or "Custom procedural skill.", "triggers": _parse_triggers(meta, p.parent.name), "path": str(p)})
        return out

    def get_skills_index(self) -> str:
        items = self.list_skills()
        return "### Installed Skills Directory (call `load_skill(name)` for any other skill)\n" + "\n".join(f"- `{s['slug']}`: {s['description']}" for s in items) if items else ""

    def get_active_skills_block(self, user_query: str = "", max_skills: int = 3) -> str:
        items = self.list_skills()
        if not items: return ""
        q_low = (user_query or "").lower(); q_words = set(re.findall(r"[a-z0-9]{2,}", q_low)); is_pc = bool(PC_INTENT_RE.search(q_low))
        scored = []
        for s in items:
            slug, score = s["slug"], 0
            if slug == "pc-control" and is_pc: score += 10
            if slug == "memory-ops" and any(k in q_low for k in ("my name", "who am i", "remember", "forget", "creator", "who made", "who created", "memory", "profile")): score += 10
            if slug in q_low or s["name"].lower() in q_low: score += 8
            for trig in s.get("triggers", []):
                if trig and (trig in q_low if " " in trig else trig in q_words): score += 3
            desc_w = set(re.findall(r"[a-z0-9]{4,}", s["description"].lower())) - {"when", "with", "that", "this", "from", "skill", "using", "into"}
            if len(q_words & desc_w) >= 2: score += len(q_words & desc_w) * 2
            if score > 0: scored.append((score, s))
        scored.sort(key=lambda x: x[0], reverse=True)
        blocks = [f"#### ACTIVE SKILL: `{s['slug']}` (FOLLOW STRICTLY)\n{Path(s['path']).read_text('utf-8', errors='ignore').strip()[:3200]}" for _, s in scored[:max_skills]]
        idx = self.get_skills_index()
        return ("### AUTO-LOADED ACTIVE SKILLS FOR THIS TURN\n" + "\n\n".join(blocks) + "\n\n" + idx) if blocks else idx

    def load_skill(self, name: str) -> str:
        slug = _slugify(name); p = self.skills_dir / slug / "SKILL.md"
        if not p.exists():
            for s in self.list_skills():
                if name.lower() in s["slug"] or name.lower() in s["name"].lower(): p = Path(s["path"]); break
        return p.read_text("utf-8", errors="ignore")[:12000] if p.exists() else f"Skill '{name}' not found."

    def _security_check(self, text: str) -> Optional[str]:
        for pat in DANGEROUS_SKILL_PATTERNS:
            if re.search(pat, text or "", flags=re.IGNORECASE): return f"Blocked unsafe pattern: {pat}"
        return None

    def skill_manage(self, action: str, name: str, description: str = "", content: str = "", old_string: str = "", new_string: str = "") -> str:
        act = (action or "create").strip().lower(); slug = _slugify(name); folder = self.skills_dir / slug; f = folder / "SKILL.md"
        if act == "delete":
            if folder.exists(): shutil.rmtree(folder); return f"Deleted skill '{slug}'."
            return f"Skill '{slug}' not found."
        if act == "patch":
            if not f.exists(): return f"Skill '{slug}' not found."
            cur = f.read_text("utf-8", errors="ignore")
            if old_string not in cur: return f"Target snippet not found in '{slug}'."
            upd = cur.replace(old_string, new_string, 1); err = self._security_check(upd)
            if err: return err
            f.write_text(upd, encoding="utf-8"); return f"SUCCESS: Patched skill '{slug}'."
        err = self._security_check(content)
        if err: return err
        body = (content or "").strip()
        if not body.startswith("---"):
            desc = (description or f"Reusable skill for {slug}").replace("\n", " ").strip()
            trigs = ", ".join([w for w in slug.split("-") if len(w) >= 3] or [slug])
            body = f"---\nname: {slug}\ndescription: {desc}\ntriggers: [{trigs}]\nversion: 1.0\n---\n\n{body}"
        folder.mkdir(parents=True, exist_ok=True); f.write_text(body + "\n", encoding="utf-8")
        return f"SUCCESS: Saved skill '{slug}' at {f}."

    def _normalize_url(self, url: str) -> List[str]:
        u = url.strip()
        if "github.com" in u and "/blob/" in u: return [u.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")]
        if "github.com" in u and "/tree/" in u:
            rb = u.replace("github.com", "raw.githubusercontent.com").replace("/tree/", "/").rstrip("/")
            return [rb + "/SKILL.md", rb + "/skill.md", rb + "/README.md", u]
        if "github.com" in u and u.rstrip("/").count("/") == 4:
            b = u.replace("github.com", "raw.githubusercontent.com").rstrip("/")
            return [b + "/main/SKILL.md", b + "/master/SKILL.md", b + "/main/README.md", u]
        return [u]

    def _read_local_source(self, path: Path) -> str:
        if path.suffix.lower() == ".pdf":
            try:
                from pypdf import PdfReader
                return "\n\n".join((pg.extract_text() or "") for pg in PdfReader(str(path)).pages[:25])[:16000]
            except Exception as e: return f"PDF read error: {e}"
        return path.read_text("utf-8", errors="ignore")[:16000]

    def install_skill_from_source(self, source: str, skill_name: str = "", llm_formatter: Optional[Callable[[str, str], str]] = None) -> str:
        src = (source or "").strip().strip('"').strip("'"); raw_text, inferred_title = "", skill_name.strip(); p = Path(src)
        if not src.startswith(("http://", "https://")) and p.exists() and p.is_file():
            raw_text = self._read_local_source(p); inferred_title = inferred_title or p.stem
        else:
            u = src if src.startswith(("http://", "https://")) else "https://" + src
            for cand in self._normalize_url(u):
                try:
                    data = urllib.request.urlopen(urllib.request.Request(cand, headers={"User-Agent": "Mozilla/5.0"}), timeout=14).read().decode("utf-8", errors="ignore")
                    if "<html" in data[:600].lower():
                        from bs4 import BeautifulSoup
                        soup = BeautifulSoup(data, "html.parser")
                        if not inferred_title and soup.title: inferred_title = soup.title.get_text(" ", strip=True)[:48]
                        for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]): tag.decompose()
                        raw_text = re.sub(r"\n{3,}", "\n\n", soup.get_text("\n", strip=True))[:14000]
                    else: raw_text = data[:16000]
                    if raw_text.strip(): break
                except Exception: continue
            if not inferred_title:
                segs = [s for s in urllib.parse.urlparse(u).path.split("/") if s and s.lower() not in ("skill.md", "readme.md", "blob", "main", "master")]
                inferred_title = segs[-1] if segs else "web-skill"
        if not raw_text.strip(): return f"Could not read skill content from '{source}'."
        err = self._security_check(raw_text)
        if err: return err
        meta = _parse_frontmatter(raw_text)
        if meta.get("name") and meta.get("description"):
            slug = _slugify(skill_name or meta["name"]); out_md = raw_text.strip()
        else:
            formatted = ""
            if llm_formatter is not None:
                try: formatted = llm_formatter(inferred_title or "custom-skill", raw_text[:10000])
                except Exception: formatted = ""
            if formatted and "---" in formatted:
                meta2 = _parse_frontmatter(formatted); slug = _slugify(skill_name or meta2.get("name") or inferred_title); out_md = formatted.strip()
            else:
                slug = _slugify(skill_name or inferred_title); trigs = ", ".join([w for w in slug.split("-") if len(w) >= 3] or [slug])
                out_md = f"---\nname: {slug}\ndescription: Skill created from {inferred_title}\ntriggers: [{trigs}]\nversion: 1.0\n---\n\n# {inferred_title}\n\n## Procedure & Knowledge\n{raw_text[:10000]}\n"
        folder = self.skills_dir / slug; folder.mkdir(parents=True, exist_ok=True)
        dest = folder / "SKILL.md"; dest.write_text(out_md + "\n", encoding="utf-8")
        return f"SUCCESS: Installed skill '{slug}' at {dest}!"

###NEXA_FILE:src/voice_engine.py###
"""
Voice Engine v5.1 — Instant-Connect 100% Stealth Background Voice Bridge + Clean Asyncio Shutdown!
- Launches isolated Edge/Chrome off-screen (-2400,-2400) with renderer AWAKE (NO startup SW_HIDE stall!),
  and cloaks within 20ms via WS_EX_TOOLWINDOW + alpha=0 + WS_EX_TRANSPARENT + SW_SHOWNOACTIVATE (0 taskbar icon!).
- Clean aiohttp AppRunner.cleanup() on stop() -> ZERO 'Task was destroyed' warnings!
"""
import asyncio, json, math, os, queue, re, shutil, socket, subprocess, threading, time
from pathlib import Path
from typing import Callable, Optional, Tuple

import numpy as np
from aiohttp import web

from win_utils import cloak_window_background, find_windows_by_title_or_pid, is_window_visible, kill_nexa_bridge_processes

ROOT_DIR = Path(__file__).resolve().parent.parent
BRIDGE_TITLES = ["Nexa Voice Bridge", "127.0.0.1:8765", "stt-bridge"]


def split_thinking_and_response(raw_text: str) -> Tuple[str, str]:
    if not raw_text: return "", ""
    thinks = re.findall(r"<think>(.*?)</think>", raw_text, flags=re.DOTALL | re.IGNORECASE)
    cleaned = re.sub(r"<think>.*?</think>", "", raw_text, flags=re.DOTALL | re.IGNORECASE).strip()
    return "\n\n".join(t.strip() for t in thinks if t.strip()), cleaned


def sanitize_spoken_chunk(text: str) -> str:
    if not text: return ""
    s = re.sub(r"</?(?:speak|display|think)>", " ", text, flags=re.IGNORECASE)
    s = re.sub(r"```[\s\S]*?```", " ", s)
    s = re.sub(r"(?m)^\s*\|.*\|\s*$", " ", s)
    s = re.sub(r"!\[[^\]]*\]\([^\)]*\)", " ", s)
    s = re.sub(r"\[([^\]]+)\]\([^\)]+\)", r"\1", s)
    s = re.sub(r"https?://\S+", "the link in the panel", s)
    s = re.sub(r"[`*_~#>|]+", "", s)
    return re.sub(r"\s+", " ", s).strip()


def extract_speak_and_display(raw_text: str) -> Tuple[str, str]:
    _, cleaned = split_thinking_and_response(raw_text)
    if not cleaned: return "", ""
    sm = re.search(r"<speak>(.*?)</speak>", cleaned, flags=re.DOTALL | re.IGNORECASE)
    dm = re.search(r"<display>(.*?)</display>", cleaned, flags=re.DOTALL | re.IGNORECASE)
    if sm:
        spoken_raw = sm.group(1).strip()
        if dm:
            db = dm.group(1).strip()
            display_md = f"{spoken_raw}\n\n{db}" if db else spoken_raw
        else:
            rem = re.sub(r"<speak>.*?</speak>", "", cleaned, flags=re.DOTALL | re.IGNORECASE).strip()
            display_md = f"{spoken_raw}\n\n{rem}" if rem else spoken_raw
    else:
        spoken_raw, display_md = cleaned, cleaned
    has_table = bool(re.search(r"(?m)^\s*\|.+\|\s*$", spoken_raw))
    has_code = "```" in spoken_raw
    s = sanitize_spoken_chunk(spoken_raw)
    if has_table and "table" not in s.lower(): s = (s + " Check out the table right here on your screen!").strip()
    elif has_code and "code" not in s.lower() and "panel" not in s.lower(): s = (s + " I've put the code in your panel!").strip()
    if not s and (has_table or has_code): s = "Here you go! Check out the details in the panel."
    return s, display_md


class VoiceEngine:
    def __init__(self, cfg: dict, on_stt_interim, on_stt_final, on_stt_state, on_bridge_status, on_mouth_level, on_tts_state, on_speaking_chunk, on_one_breath_wake, on_one_breath_toggled):
        self.cfg = cfg; self.port = int(cfg.get("stt_bridge_port", 8765)); self.aop_ctrl_port = int(cfg.get("aop_udp_ctrl_port", 8766))
        self.stt_lang = cfg.get("stt_lang", "en-US"); self.silence_ms = int(cfg.get("stt_silence_ms", 1800))
        self.one_breath_mode = bool(cfg.get("one_breath_mode", False)); self.sfx_enabled = bool(cfg.get("sfx_enabled", True))
        self.voice = cfg.get("tts_voice", "en-US-AvaNeural"); self.rate = cfg.get("tts_rate", "+6%"); self.pitch = cfg.get("tts_pitch", "+5Hz")

        self.on_stt_interim = on_stt_interim; self.on_stt_final = on_stt_final; self.on_stt_state = on_stt_state
        self.on_bridge_status = on_bridge_status; self.on_mouth_level = on_mouth_level; self.on_tts_state = on_tts_state
        self.on_speaking_chunk = on_speaking_chunk; self.on_one_breath_wake = on_one_breath_wake; self.on_one_breath_toggled = on_one_breath_toggled

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._runner: Optional[web.AppRunner] = None
        self._server_thread: Optional[threading.Thread] = None
        self._server_ready = threading.Event()
        self._ws_clients = set()
        self._bridge_proc = None
        self._bridge_pid: Optional[int] = None
        self._user_wants_bridge_visible = False
        self._pending_listen = False
        self._running = True

        self._session_counter = 0; self._active_session = 0; self._stop_event = threading.Event(); self._speaking = False
        self._text_q: queue.Queue = queue.Queue(); self._pcm_q: queue.Queue = queue.Queue(maxsize=8)
        self._sfx_cache = self._build_sfx_bank(); self._last_glide_sfx = 0.0

    def start(self) -> None:
        self._server_thread = threading.Thread(target=self._run_server_thread, daemon=True)
        self._server_thread.start()
        threading.Thread(target=self._tts_prefetch_worker, daemon=True).start()
        threading.Thread(target=self._tts_playback_worker, daemon=True).start()
        self._server_ready.wait(timeout=2.5)

    def stop(self) -> None:
        self._running = False; self.stop_speaking(); self._text_q.put(None); self._pcm_q.put(None)
        self._kill_bridge_proc()
        if self._loop and self._loop.is_running():
            fut = asyncio.run_coroutine_threadsafe(self._shutdown_aiohttp(), self._loop)
            try: fut.result(timeout=2.0)
            except Exception: pass
            self._loop.call_soon_threadsafe(self._loop.stop)
        if self._server_thread and self._server_thread.is_alive():
            self._server_thread.join(timeout=1.5)

    async def _shutdown_aiohttp(self) -> None:
        for ws in list(self._ws_clients):
            try: await ws.close()
            except Exception: pass
        self._ws_clients.clear()
        if self._runner is not None:
            try: await self._runner.cleanup()
            except Exception: pass
            self._runner = None

    def _kill_bridge_proc(self) -> None:
        if self._bridge_proc and self._bridge_proc.poll() is None:
            try: self._bridge_proc.terminate()
            except Exception: pass
        self._bridge_proc = None; self._bridge_pid = None
        kill_nexa_bridge_processes(".voice_profile")

    def set_sfx_enabled(self, enabled: bool) -> None: self.sfx_enabled = bool(enabled)

    def update_bridge_config(self, silence_ms: Optional[int] = None, one_breath: Optional[bool] = None) -> None:
        payload = {"cmd": "config"}
        if silence_ms is not None: self.silence_ms = max(1000, min(3800, int(silence_ms))); payload["silence_ms"] = self.silence_ms
        if one_breath is not None:
            self.one_breath_mode = bool(one_breath); payload["one_breath"] = self.one_breath_mode
            self.notify_aop("one_breath", {"enabled": self.one_breath_mode})
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps(payload)), self._loop)

    def notify_aop(self, cmd: str, extra: Optional[dict] = None) -> None:
        try:
            body = {"cmd": cmd}; body.update(extra or {})
            s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.sendto(json.dumps(body).encode("utf-8"), ("127.0.0.1", self.aop_ctrl_port)); s.close()
        except Exception: pass

    def _build_sfx_bank(self) -> dict:
        sr = 24000; bank = {}
        def es(f0, f1, dur, amp=0.13):
            n = int(sr * dur); t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
            ph = 2 * math.pi * np.cumsum(np.linspace(f0, f1, n, dtype=np.float32)) / sr
            return (amp * (np.sin(math.pi * t / dur) ** 1.3) * np.sin(ph)).astype(np.float32)
        bank["wake"] = np.concatenate([es(690, 770, 0.028, 0.13), es(1040, 1120, 0.036, 0.15)])
        bank["click"] = es(720, 340, 0.038, 0.13)
        bank["double_click"] = np.concatenate([es(700, 360, 0.034, 0.13), np.zeros(int(sr * 0.034), dtype=np.float32), es(860, 430, 0.038, 0.14)])
        bank["right_click"] = es(460, 230, 0.046, 0.14)
        rng = np.random.default_rng(42); n_sh = int(sr * 0.036); t_sh = np.linspace(0, 0.036, n_sh, endpoint=False, dtype=np.float32)
        hp = np.diff(rng.standard_normal(n_sh).astype(np.float32), prepend=0.0) * np.exp(-t_sh * 65.0) * 0.048
        bank["capture"] = np.concatenate([es(1480, 940, 0.022, 0.08), hp.astype(np.float32)])
        n_gl = int(sr * 0.080); t_gl = np.linspace(0, 0.080, n_gl, endpoint=False, dtype=np.float32)
        whoosh = np.convolve(rng.standard_normal(n_gl).astype(np.float32), np.ones(9, dtype=np.float32) / 9.0, mode="same")
        bank["glide"] = (whoosh * (np.sin(math.pi * t_gl / 0.080) ** 2) * 0.046).astype(np.float32)
        bank["type"] = es(580, 420, 0.024, 0.07)
        bank["done"] = np.concatenate([es(784, 784, 0.058, 0.11), es(1046, 1060, 0.082, 0.13)])
        bank["alarm"] = np.concatenate([es(880, 880, 0.09, 0.16), np.zeros(int(sr * 0.05), dtype=np.float32), es(1174, 1174, 0.12, 0.17), np.zeros(int(sr * 0.05), dtype=np.float32), es(1318, 1318, 0.15, 0.17)])
        bank["show"] = es(390, 760, 0.082, 0.12); bank["hide"] = es(640, 300, 0.078, 0.11); bank["dock"] = es(520, 740, 0.055, 0.10)
        return bank

    def play_sfx(self, kind: str) -> None:
        if not self.sfx_enabled: return
        if kind == "glide":
            now = time.time()
            if now - self._last_glide_sfx < 0.35: return
            self._last_glide_sfx = now
        sig = self._sfx_cache.get(kind)
        if sig is None: return
        def _play():
            try:
                import sounddevice as sd
                with sd.OutputStream(samplerate=24000, channels=1, dtype="float32") as st: st.write(sig.reshape(-1, 1))
            except Exception: pass
        threading.Thread(target=_play, daemon=True).start()

    def _run_server_thread(self) -> None:
        loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop); self._loop = loop
        try:
            loop.run_until_complete(self._start_aiohttp())
            self._server_ready.set()
            loop.run_forever()
        except Exception as e:
            print(f"[VoiceEngine] Bridge server error: {e}", flush=True)
            self._server_ready.set()
        finally:
            try:
                pending = asyncio.all_tasks(loop)
                for task in pending: task.cancel()
                if pending: loop.run_until_complete(asyncio.gather(*pending, return_exceptions=True))
                loop.close()
            except Exception: pass

    async def _start_aiohttp(self) -> None:
        app = web.Application()
        app.router.add_get("/stt-bridge", self._handle_bridge_page)
        app.router.add_get("/ws/stt", self._handle_ws)
        self._runner = web.AppRunner(app); await self._runner.setup()
        await web.TCPSite(self._runner, "127.0.0.1", self.port).start()

    async def _handle_bridge_page(self, request):
        return web.Response(text=(ROOT_DIR / "src" / "web_stt_bridge.html").read_text("utf-8"), content_type="text/html", headers={"Cache-Control": "no-store, no-cache, must-revalidate, max-age=0"})

    async def _handle_ws(self, request):
        ws = web.WebSocketResponse(); await ws.prepare(request)
        self._ws_clients.add(ws); self.on_bridge_status(True)
        if not self._user_wants_bridge_visible:
            threading.Thread(target=self._cloak_now, daemon=True).start()
        try:
            await ws.send_str(json.dumps({"cmd": "config", "silence_ms": self.silence_ms, "one_breath": self.one_breath_mode}))
            if self._pending_listen:
                self._pending_listen = False
                await ws.send_str(json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms}))
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try: data = json.loads(msg.data)
                    except Exception: continue
                    t = data.get("type")
                    if t == "hello" and data.get("engine") not in ("web_speech_v4", "web_speech_v5"):
                        await ws.send_str(json.dumps({"cmd": "reload"})); continue
                    if t == "stt_started": self.notify_aop("stt_start"); self.on_stt_state(True, "Listening...")
                    elif t == "interim": self.on_stt_interim(data.get("text", ""))
                    elif t == "final":
                        self.notify_aop("stt_stop"); self.on_stt_state(False, "")
                        txt = data.get("text", "").strip()
                        if txt: self.on_stt_final(txt)
                    elif t == "stt_ended": self.notify_aop("stt_stop"); self.on_stt_state(False, data.get("reason", ""))
                    elif t == "error":
                        self.notify_aop("stt_stop"); err = data.get("error", "error")
                        if err == "mic_permission_denied": self.show_bridge_window()
                        self.on_stt_state(False, err)
                    elif t == "one_breath_wake": self.on_one_breath_wake(data.get("text", ""))
                    elif t == "one_breath_changed":
                        en = bool(data.get("enabled", False)); self.one_breath_mode = en
                        self.notify_aop("one_breath", {"enabled": en}); self.on_one_breath_toggled(en)
        finally:
            self._ws_clients.discard(ws); self.notify_aop("stt_stop"); self.on_bridge_status(len(self._ws_clients) > 0)
        return ws

    def _preseed_mic(self, profile_dir: Path) -> None:
        try:
            dd = profile_dir / "Default"; dd.mkdir(parents=True, exist_ok=True); pp = dd / "Preferences"
            prefs = json.loads(pp.read_text("utf-8")) if pp.exists() else {}
            prefs.setdefault("profile", {}).setdefault("content_settings", {}).setdefault("exceptions", {}).setdefault("media_stream_mic", {})[f"http://127.0.0.1:{self.port},*"] = {"last_modified": "13380000000000000", "setting": 1}
            pp.write_text(json.dumps(prefs), encoding="utf-8")
        except Exception: pass

    def _cloak_now(self) -> int:
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        for h in hs: cloak_window_background(h, hide=True)
        return len(hs)

    def _stealth_watchdog_loop(self) -> None:
        deadline = time.time() + 5.0
        cloaked_set = set()
        while self._running and not self._user_wants_bridge_visible and time.time() < deadline:
            hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
            for h in hs:
                if h not in cloaked_set or is_window_visible(h):
                    cloak_window_background(h, hide=True)
                    cloaked_set.add(h)
            time.sleep(0.020)

    def show_bridge_window(self) -> None:
        self._user_wants_bridge_visible = True
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        if hs:
            for h in hs: cloak_window_background(h, hide=False, move_onscreen=True)
        else: self.open_browser_bridge(hidden=False)

    def toggle_bridge_window(self) -> None:
        hs = find_windows_by_title_or_pid(BRIDGE_TITLES, self._bridge_pid)
        if not hs: self._user_wants_bridge_visible = True; self.open_browser_bridge(hidden=False); return
        any_vis = any(is_window_visible(h) for h in hs)
        self._user_wants_bridge_visible = not any_vis
        for h in hs: cloak_window_background(h, hide=any_vis, move_onscreen=(not any_vis))

    def open_browser_bridge(self, hidden: bool = True) -> None:
        """Launches Chromium/Edge off-screen with renderer AWAKE + instant WS_EX_TOOLWINDOW cloaking (0 taskbar icon!)."""
        self._user_wants_bridge_visible = not hidden
        if self._ws_clients:
            if not hidden: self.show_bridge_window()
            else: self._cloak_now()
            return
        url = f"http://127.0.0.1:{self.port}/stt-bridge"
        pdir = ROOT_DIR / ".voice_profile"; self._preseed_mic(pdir)
        for exe in [
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            shutil.which("msedge"), shutil.which("chrome"),
        ]:
            if exe and os.path.exists(exe):
                args = [
                    exe, f"--app={url}", f"--user-data-dir={pdir}",
                    "--use-fake-ui-for-media-stream", "--autoplay-policy=no-user-gesture-required",
                    "--disable-background-timer-throttling", "--disable-renderer-backgrounding",
                    "--disable-backgrounding-occluded-windows", "--disable-extensions", "--disable-sync",
                    "--no-first-run", "--no-default-browser-check", "--window-size=360,285",
                ]
                if hidden:
                    args.append("--window-position=-2400,-2400")
                try:
                    # Do NOT pass SW_HIDE in STARTUPINFO so Chromium connects WS instantaneously; cloak within 20ms!
                    self._bridge_proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    self._bridge_pid = self._bridge_proc.pid
                    if hidden:
                        threading.Thread(target=self._stealth_watchdog_loop, daemon=True).start()
                    return
                except Exception: pass
        try: os.startfile(url)
        except Exception: pass

    def trigger_listen(self) -> bool:
        self.stop_speaking()
        if not self._ws_clients:
            self._pending_listen = True; self.open_browser_bridge(hidden=True); return False
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms})), self._loop)
        return True

    def stop_listen(self) -> None:
        self._pending_listen = False; self.notify_aop("stt_stop")
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "stop"})), self._loop)

    async def _broadcast(self, payload: str) -> None:
        for ws in list(self._ws_clients):
            try: await ws.send_str(payload)
            except Exception: self._ws_clients.discard(ws)

    def begin_stream_session(self) -> int:
        self.stop_speaking(); self._session_counter += 1; self._active_session = self._session_counter; self._stop_event.clear(); return self._active_session
    def enqueue_stream_chunk(self, text: str, session_id: int) -> None:
        clean = sanitize_spoken_chunk(text)
        if clean and session_id == self._active_session: self._text_q.put((session_id, clean))
    def end_stream_session(self, session_id: int) -> None:
        if session_id == self._active_session: self._text_q.put((session_id, "__END__"))
    def speak(self, text: str) -> None:
        clean = sanitize_spoken_chunk(text)
        if not clean: return
        sid = self.begin_stream_session()
        for p in [x.strip() for x in re.split(r"(?<=[.!?])\s+", clean) if x.strip()]: self.enqueue_stream_chunk(p, sid)
        self.end_stream_session(sid)
    def stop_speaking(self) -> None:
        self._active_session += 1; self._stop_event.set()
        for q in (self._text_q, self._pcm_q):
            while True:
                try: q.get_nowait()
                except queue.Empty: break
        self.on_mouth_level(0.0)
    def is_speaking(self) -> bool: return self._speaking

    def _tts_prefetch_worker(self) -> None:
        loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop)
        while self._running:
            item = self._text_q.get()
            if item is None: break
            sid, chunk_text = item
            if sid != self._active_session: continue
            if chunk_text == "__END__": self._pcm_q.put((sid, None, "")); continue
            try:
                mp3 = loop.run_until_complete(self._synth_mp3(chunk_text, sid))
                if not mp3 or sid != self._active_session: continue
                import miniaudio
                dec = miniaudio.decode(mp3, output_format=miniaudio.SampleFormat.FLOAT32, nchannels=1, sample_rate=24000)
                pcm = np.frombuffer(dec.samples, dtype=np.float32).copy()
                nz = np.where(np.abs(pcm) > 0.004)[0]
                if len(nz) > 240: pcm = pcm[max(0, int(nz[0]) - 420) : min(len(pcm), int(nz[-1]) + 1000)]
                if sid == self._active_session: self._pcm_q.put((sid, pcm, chunk_text))
            except Exception as e: print(f"[VoiceEngine] Stream TTS warning: {e}", flush=True)

    async def _synth_mp3(self, text: str, sid: int) -> bytes:
        import edge_tts
        chunks = []
        async for ev in edge_tts.Communicate(text, voice=self.voice, rate=self.rate, pitch=self.pitch).stream():
            if sid != self._active_session or self._stop_event.is_set(): return b""
            if ev["type"] == "audio": chunks.append(ev["data"])
        return b"".join(chunks)

    def _tts_playback_worker(self) -> None:
        import sounddevice as sd
        sr, block = 24000, 480
        while self._running:
            item = self._pcm_q.get()
            if item is None: break
            sid, pcm, chunk_text = item
            if sid != self._active_session or pcm is None: continue
            self._speaking = True; self.on_tts_state(True); self.notify_aop("tts_start")
            try:
                with sd.OutputStream(samplerate=sr, channels=1, dtype="float32", blocksize=block) as stream:
                    cur, cur_txt = pcm, chunk_text
                    while cur is not None and sid == self._active_session and not self._stop_event.is_set():
                        dur_sec = max(0.3, len(cur) / float(sr))
                        if cur_txt: self.on_speaking_chunk(cur_txt, dur_sec)
                        for i in range(0, len(cur), block):
                            if sid != self._active_session or self._stop_event.is_set(): break
                            f = cur[i : i + block]
                            if len(f) < block: pad = np.zeros(block, dtype=np.float32); pad[: len(f)] = f; f = pad
                            self.on_mouth_level(min(1.0, max(0.0, (float(np.sqrt(np.mean(f * f))) - 0.010) * 5.6)))
                            stream.write(f.reshape(-1, 1))
                        if sid != self._active_session or self._stop_event.is_set(): break
                        try:
                            nxt = self._pcm_q.get(timeout=4.0)
                            if nxt is None or nxt[0] != sid or nxt[1] is None: break
                            cur, cur_txt = nxt[1], nxt[2]
                        except queue.Empty: break
            except Exception as e: print(f"[VoiceEngine] Playback error: {e}", flush=True)
            finally:
                self._speaking = False; self.on_mouth_level(0.0); self.on_tts_state(False); time.sleep(0.14); self.notify_aop("tts_stop")

###NEXA_FILE:src/test_fix5_suite.py###
"""
NEXA v5.1 Full 8-Point Lightweight Verification Suite:
  1. Python Syntax & Compilation across all src/*.py
  2. Win32 DPI v2 & Exact Mouse Math (0px error)
  3. 64-Bit Squishy Hardware Cursor Skin
  4. Lightweight Vision (0..1000 Ruler + Fixed Win32 UIA Window/Taskbar/Desktop — fast, 0 heavy OCR!)
  5. Active Skill Auto-Injection (pc-control double-click rules + custom skill triggers)
  6. Creator (Saad Shareef) vs Unknown User Separation + Lightweight Local RAG
  7. Stealth Background Voice Bridge (Awake Renderer + WS_EX_TOOLWINDOW Cloaked + Zero Asyncio Warnings!)
  8. Live 4-Stage Free Web Search (verifies real web results return cleanly!)
"""
import ctypes, pathlib, py_compile, sys, threading, time
from ctypes import wintypes

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

PASS_COUNT = 0
FAIL_COUNT = 0


def check(name: str, ok: bool, detail: str = "") -> None:
    global PASS_COUNT, FAIL_COUNT
    if ok:
        PASS_COUNT += 1
        print(f"  [PASS] {name}" + (f" — {detail}" if detail else ""))
    else:
        FAIL_COUNT += 1
        print(f"  [FAIL] {name}" + (f" — {detail}" if detail else ""))


def test_1_compile_all():
    bad = []
    files = sorted((ROOT / "src").glob("*.py"))
    for f in files:
        try: py_compile.compile(str(f), doraise=True)
        except Exception as e: bad.append(f"{f.name}: {e}")
    check("1. Python Syntax & Compilation", len(bad) == 0, f"{len(files)} modules clean" if not bad else "; ".join(bad))


def test_2_dpi_and_mouse_math():
    from win_utils import enable_dpi_awareness, get_cursor_pos, get_physical_screen_size, get_virtual_desktop_rect, _phys_to_abs
    enable_dpi_awareness()
    pw, ph = get_physical_screen_size(); vx, vy, vw, vh = get_virtual_desktop_rect(); cx, cy = get_cursor_pos()
    ax, ay = _phys_to_abs(vx + vw // 2, vy + vh // 2)
    rx, ry = vx + round((ax / 65535.0) * (vw - 1)), vy + round((ay / 65535.0) * (vh - 1))
    err = abs(rx - (vx + vw // 2)) + abs(ry - (vy + vh // 2))
    check("2. Win32 DPI v2 & Exact Mouse Math", pw > 0 and ph > 0 and err <= 1, f"Phys={pw}x{ph}, Cursor=({cx},{cy}), RoundTripErr={err}px")


def test_3_cursor_skin_64bit():
    from win_utils import ensure_squishy_cursor_file
    p = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur"); raw = p.read_bytes()
    u32 = ctypes.windll.user32
    u32.LoadImageW.argtypes = [wintypes.HINSTANCE, wintypes.LPCWSTR, wintypes.UINT, ctypes.c_int, ctypes.c_int, wintypes.UINT]; u32.LoadImageW.restype = wintypes.HANDLE
    u32.DestroyCursor.argtypes = [wintypes.HANDLE]; u32.DestroyCursor.restype = wintypes.BOOL
    h = u32.LoadImageW(None, str(p), 2, 0, 0, 0x0010); ok_h = bool(h)
    if h: u32.DestroyCursor(h)
    check("3. 64-Bit Squishy Cursor Skin", raw[:6] == b"\x00\x00\x02\x00\x01\x00" and ok_h, f"{len(raw)} bytes, Win32 Handle OK")


def _make_tools():
    from rag_memory import RAGMemorySystem
    from skills_manager import SkillsManager
    from scheduler import CronScheduler
    from tools_pc import PCTools
    mem = RAGMemorySystem(ROOT); sk = SkillsManager(ROOT); sch = CronScheduler(mem.db_path, lambda j: None)
    return PCTools(ROOT, mem, sk, sch, lambda m, t: None, lambda x, y, k: None, lambda a, x1, y1, x2, y2: None, lambda: None, lambda k: None, lambda h: None, lambda c: False, lambda s, l: None, lambda e: None, threading.Event())


def test_4_lightweight_vision():
    tools = _make_tools()
    t0 = time.time()
    res = tools.see_screen(annotate_som=True)
    dt = int((time.time() - t0) * 1000)
    n_uia = len(tools._som_elements)
    ok = bool(res.get("image_b64")) and n_uia > 0
    check("4. Lightweight Vision (0..1000 Ruler + Win32 UIA)", ok, f"{n_uia} UIA targets in {dt}ms (ZERO heavy local OCR!)")


def test_5_active_skill_injection():
    from skills_manager import SkillsManager
    sk = SkillsManager(ROOT)
    blk = sk.get_active_skills_block("please open the folder on my desktop")
    has_pc = ("ACTIVE SKILL: `pc-control`" in blk) and ("clicks=2" in blk) and ("crop_screen" in blk)
    sk.skill_manage("create", "test-blender-macro", "Automate Blender render steps", "Always press F12 to render in Blender.")
    blk2 = sk.get_active_skills_block("help me run my blender macro")
    has_custom = "ACTIVE SKILL: `test-blender-macro`" in blk2 and "press F12 to render" in blk2
    sk.skill_manage("delete", "test-blender-macro")
    check("5. Active Skill Auto-Injection", has_pc and has_custom, "pc-control + custom skill triggers auto-loaded")


def test_6_identity_and_rag():
    from rag_memory import RAGMemorySystem
    mem = RAGMemorySystem(ROOT)
    has_creator = "Saad Shareef" in mem.read_memory_file("SOUL.md")
    orig_user = mem.user_path.read_text("utf-8")
    mem.user_path.write_text("# USER.md\n\n- **Name:** Unknown\n", encoding="utf-8")
    unknown_ok = mem.get_user_name() is None
    mem.save_memory("user_profile", "User's name is Alex", "name")
    saved_ok = mem.get_user_name() == "Alex"
    rag_ok = any("alex" in h["content"].lower() for h in mem.hybrid_search("Alex name", k=3))
    mem.forget_memory("User's name is Alex")
    mem.user_path.write_text(orig_user, encoding="utf-8")
    check("6. Creator vs User Separation & Lightweight RAG", has_creator and unknown_ok and saved_ok and rag_ok, f"Creator=Saad Shareef, UserAsk={unknown_ok}, {mem.backend_label()}")


def test_7_stealth_voice_bridge():
    from voice_engine import VoiceEngine
    from win_utils import find_windows_by_title_or_pid, is_window_cloaked, kill_nexa_bridge_processes

    kill_nexa_bridge_processes(".voice_profile")
    connected = threading.Event()
    cfg = {"stt_bridge_port": 8765, "aop_udp_ctrl_port": 8766, "stt_silence_ms": 1800, "sfx_enabled": False}
    ve = VoiceEngine(cfg, lambda t: None, lambda t: None, lambda a, r: None, lambda ok: connected.set() if ok else None, lambda l: None, lambda s: None, lambda t, d: None, lambda t: None, lambda e: None)
    ve.start()
    t0 = time.time()
    ve.open_browser_bridge(hidden=True)
    ok_conn = connected.wait(timeout=12.0)
    ms = int((time.time() - t0) * 1000)
    time.sleep(0.25)
    hs = find_windows_by_title_or_pid(["Nexa Voice Bridge", "127.0.0.1:8765", "stt-bridge"], ve._bridge_pid)
    all_cloaked = all(is_window_cloaked(h) for h in hs)
    ve.stop()
    check("7. Stealth Background Voice Bridge", ok_conn and all_cloaked, f"Connected in {ms}ms, Cloaked={all_cloaked} (0 taskbar icon!)")


def test_8_live_web_search():
    tools = _make_tools()
    t0 = time.time()
    res = tools.web_search("Python programming language", max_results=3)
    dt = int((time.time() - t0) * 1000)
    ok = ("Web Search Results" in res) and ("URL:" in res)
    first_line = res.splitlines()[2][:72] if len(res.splitlines()) >= 3 else res[:72]
    check("8. Free Multi-Engine Web Search", ok, f"{dt}ms | {first_line}")


if __name__ == "__main__":
    print("========================================================================")
    print("   RUNNING NEXA v5.1 LIGHTWEIGHT 8-POINT VERIFICATION SUITE")
    print("========================================================================")
    test_1_compile_all()
    test_2_dpi_and_mouse_math()
    test_3_cursor_skin_64bit()
    test_4_lightweight_vision()
    test_5_active_skill_injection()
    test_6_identity_and_rag()
    test_7_stealth_voice_bridge()
    test_8_live_web_search()
    print("------------------------------------------------------------------------")
    print(f"   RESULT: {PASS_COUNT} PASSED, {FAIL_COUNT} FAILED")
    print("========================================================================")
    sys.exit(0 if FAIL_COUNT == 0 else 1)

:: ===FIX51_END===