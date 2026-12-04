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


def _send_mouse_input(flags: int, dx: int = 0, dy: int = 0, mouse_data: int = 0) -> bool:
    if not IS_WIN: return False
    ex = ctypes.c_ulong(0)
    inp = _INPUT(type=0, ii=_INPUT_U(mi=_MOUSEINPUT(dx, dy, mouse_data, flags, 0, ctypes.pointer(ex))))
    return ctypes.windll.user32.SendInput(1, ctypes.byref(inp), ctypes.sizeof(_INPUT)) == 1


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


def win32_mouse_scroll(notches: int, horizontal: bool = False) -> bool:
    delta = int(notches) * 120
    return _send_mouse_input(0x1000 if horizontal else 0x0800, mouse_data=delta & 0xFFFFFFFF)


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
def kill_process_tree(pid: Optional[int]) -> None:
    """Terminates a process and all its child processes (handles venv Python -> base Python & Chromium trees)."""
    if not pid:
        return
    if IS_WIN:
        try:
            subprocess.run(["taskkill", "/F", "/T", "/PID", str(int(pid))], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=4, creationflags=subprocess.CREATE_NO_WINDOW)
        except Exception:
            pass


def kill_nexa_bridge_processes(profile_marker: str = ".voice_profile") -> None:
    """Terminates ONLY isolated Nexa Voice Bridge browser processes (NEVER touches user's real browser!)."""
    if not IS_WIN: return
    try:
        cmd = f"Get-CimInstance Win32_Process | Where-Object {{ $_.CommandLine -like '*{profile_marker}*' }} | ForEach-Object {{ Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }}"
        subprocess.run(["powershell", "-NoProfile", "-Command", cmd], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5, creationflags=subprocess.CREATE_NO_WINDOW)
    except Exception:
        pass


def kill_orphaned_aop_daemons() -> None:
    """Terminates any leftover nexa_aop_daemon.py processes so port 8766 and mic are freed cleanly."""
    if not IS_WIN: return
    try:
        cmd = "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like '*nexa_aop_daemon.py*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }"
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

def get_app_root() -> Path:
    """Return the writable app root (install folder when frozen, repo root in dev)."""
    import sys
    if getattr(sys, "frozen", False):
        return Path(sys.executable).resolve().parent
    return Path(__file__).resolve().parent.parent


def _get_hwnd_pid_and_exe(hwnd: int) -> Tuple[int, str]:
    if not IS_WIN:
        return 0, ""
    u32 = ctypes.windll.user32
    k32 = ctypes.windll.kernel32
    wpid = wintypes.DWORD(0)
    u32.GetWindowThreadProcessId(wintypes.HWND(hwnd), ctypes.byref(wpid))
    pid = int(wpid.value)
    exe = ""
    hproc = k32.OpenProcess(0x0400 | 0x0010, False, pid)
    if hproc:
        try:
            buf = ctypes.create_unicode_buffer(260)
            sz = wintypes.DWORD(260)
            if k32.QueryFullProcessImageNameW(hproc, 0, buf, ctypes.byref(sz)):
                exe = Path(buf.value).name
        except Exception:
            pass
        finally:
            k32.CloseHandle(hproc)
    return pid, exe


def list_windows_detailed() -> List[Dict]:
    if not IS_WIN:
        return []
    u32 = ctypes.windll.user32
    fg = int(u32.GetForegroundWindow() or 0)
    my_pid = os.getpid()
    items: List[Dict] = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(hwnd, lp):
        if u32.IsWindowVisible(hwnd):
            n = u32.GetWindowTextLengthW(hwnd)
            if n > 0:
                b = ctypes.create_unicode_buffer(n + 1)
                u32.GetWindowTextW(hwnd, b, n + 1)
                title = b.value.strip()
                if title and title not in ("Program Manager", "Windows Input Experience"):
                    pid, exe = _get_hwnd_pid_and_exe(int(hwnd))
                    if pid != my_pid:
                        items.append({"hwnd": int(hwnd), "title": title, "pid": pid, "exe": exe, "active": int(hwnd) == fg})
        return True

    u32.EnumWindows(cb, 0)
    return items


def close_window_by_title(title_substring: str) -> str:
    if not IS_WIN:
        return "Requires Windows."
    tgt = (title_substring or "").strip().lower()
    if not tgt:
        return "Provide a specific window title or app name to close (never guessing)."
    wins = list_windows_detailed()
    exact = [w for w in wins if w["title"].lower() == tgt or w["exe"].lower().replace(".exe", "") == tgt]
    partial = [w for w in wins if tgt in w["title"].lower() or tgt in w["exe"].lower()]
    matches = exact or partial
    if not matches:
        avail = ", ".join(f"'{w['title']}'" for w in wins[:10]) or "(none)"
        return f"No open window matched '{title_substring}'. Open windows: {avail}"
    target = matches[0]
    u32 = ctypes.windll.user32
    u32.PostMessageW(wintypes.HWND(target["hwnd"]), 0x0010, 0, 0)  # WM_CLOSE
    return f"SUCCESS: Sent close (WM_CLOSE) ONLY to '{target['title']}' ({target['exe'] or 'window'})."


def move_resize_window(title_substring: str, x: int, y: int, width: int, height: int) -> str:
    if not IS_WIN:
        return "Requires Windows."
    tgt = (title_substring or "").strip().lower()
    wins = list_windows_detailed()
    matches = [w for w in wins if tgt in w["title"].lower() or tgt in w["exe"].lower()]
    if not matches:
        return f"No visible window matching '{title_substring}'."
    w = matches[0]
    u32 = ctypes.windll.user32
    u32.ShowWindow(wintypes.HWND(w["hwnd"]), 9)
    u32.MoveWindow(wintypes.HWND(w["hwnd"]), int(x), int(y), max(120, int(width)), max(100, int(height)), True)
    u32.SetForegroundWindow(wintypes.HWND(w["hwnd"]))
    return f"SUCCESS: Moved/resized '{w['title']}' to ({x}, {y}, {width}x{height})."


def minimize_all_except(title_substring: str) -> str:
    if not IS_WIN:
        return "Requires Windows."
    tgt = (title_substring or "").strip().lower()
    u32 = ctypes.windll.user32
    wins = list_windows_detailed()
    count = 0
    for w in wins:
        if tgt and (tgt in w["title"].lower() or tgt in w["exe"].lower()):
            u32.ShowWindow(wintypes.HWND(w["hwnd"]), 9)
            u32.SetForegroundWindow(wintypes.HWND(w["hwnd"]))
        else:
            u32.ShowWindow(wintypes.HWND(w["hwnd"]), 6)
            count += 1
    return f"SUCCESS: Minimized {count} other windows, keeping '{title_substring}' visible."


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

