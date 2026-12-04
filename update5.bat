@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v5.0 MASTER UPGRADE (update5.bat)
echo    Creator Identity: Saad Shareef
echo    - Hermes + OpenClaw Local Vector RAG Memory + Self-Improving Skills
echo    - Parallel Sub-Agents + 5-Agent Anti-Gravity Swarm Coordinator
echo    - Real OS Cute Squishy Mochi Cursor Skin (zero trailing overlay!)
echo    - Redesigned Panel + Saved Chats + Word-by-Word Live Captions
echo    - Vertical 2-Eye Edge Peek + Alt+S Snip + Timers + AM/PM Crons
echo    - Voice Macro Routines + Workspace Undo + Far-Field Fuzzy Hey Nexa
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%". Place update5.bat next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"
set "VENV_PIP=%CD%\.venv\Scripts\pip.exe"

echo [1/4] Stopping any running Nexa background processes cleanly...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close()" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/4] Writing all Nexa v5.0 modules (preserving .env and NexaWorkspace)...
"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===UPD5_'+'START==='; m2=':: ===UPD5_'+'END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All v5.0 modules written cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to write v5.0 files!
    pause
    exit /b 1
)

echo [3/4] Installing lightweight v5.0 packages (fastembed, pypdf)...
"%VENV_PIP%" install --prefer-binary fastembed pypdf --quiet
if errorlevel 1 (
    echo       Optional fastembed wheel skipped - deterministic local vector fallback active!
    "%VENV_PIP%" install --prefer-binary pypdf --quiet
)

echo [4/4] Initializing RAG memory, Skills, Squishy Cursor, and Far-Field Wake Grammar...
"%VENV_PY%" src\post_update_v5.py
if errorlevel 1 (
    echo [ERROR] Initialization script hit an error above!
    pause
    exit /b 1
)

echo.
set /p "RUN_NOW=Launch Nexa v5.0 right now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===UPD5_START===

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
fastembed>=0.4.0
pypdf>=5.0.0
aiohttp>=3.10.0
markdown>=3.6
pynput>=1.7.7
python-dotenv>=1.0.1

###NEXA_FILE:src/post_update_v5.py###
"""Nexa v5.0 Post-Update Initializer (pure Python — zero batch escaping traps!)."""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))

from rag_memory import RAGMemorySystem
from skills_manager import SkillsManager
from win_utils import ensure_squishy_cursor_file


def main():
    # 1. Update config.json safely
    cfg_p = ROOT / "config.json"
    cfg = json.loads(cfg_p.read_text("utf-8")) if cfg_p.exists() else {}
    cfg.setdefault("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")
    cfg.setdefault("base_url", "")
    cfg["max_context_tokens"] = 1000000
    cfg["max_output_tokens"] = 32768
    cfg.setdefault("fast_mode", True)
    cfg["max_agent_steps"] = 16
    cfg.setdefault("stt_silence_ms", 1800)
    cfg.setdefault("one_breath_mode", False)
    cfg["wake_sensitivity"] = float(cfg.get("wake_sensitivity", 0.72))
    cfg.setdefault("slime_scale", 1.0)
    cfg.setdefault("sfx_enabled", True)
    cfg["auto_open_tables"] = True
    cfg["tts_voice"] = "en-US-AvaNeural"
    cfg["tts_rate"] = "+6%"
    cfg["tts_pitch"] = "+5Hz"
    cfg_p.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print("      [OK] config.json upgraded to v5.0")

    # 2. Generate adorable supersampled squishy mochi hardware cursor (.cur)
    cur_path = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur")
    print(f"      [OK] Generated cute squishy mochi AI cursor: {cur_path.name}")

    # 3. Seed Memory files (SOUL.md, USER.md, MEMORY.md, daily/) & SQLite RAG DB
    mem = RAGMemorySystem(ROOT)
    print(f"      [OK] Local Vector RAG Memory ready ({mem.backend_label()})")

    # 4. Seed built-in Hermes-style starter skills
    sk = SkillsManager(ROOT)
    print(f"      [OK] Skills System ready ({len(sk.list_skills())} starter skills installed)")

    # 5. Rebuild Far-Field 70-80% Fuzzy "Hey Nexa" BPE grammar (14 calibrated variants!)
    bpe = ROOT / "models" / "kws" / "bpe.model"
    if bpe.exists():
        import sentencepiece as spm
        sp = spm.SentencePieceProcessor(model_file=str(bpe))
        phrases = [
            ("HEY NEXA", 2.9, 0.14), ("HEY NEKSA", 2.9, 0.14), ("HEY NECKSA", 2.8, 0.15),
            ("HEY NEXSA", 2.8, 0.15), ("HEY NESSA", 2.6, 0.17), ("HEY NIXA", 2.6, 0.17),
            ("HEY NAXA", 2.6, 0.17), ("HEY NEXTA", 2.5, 0.18), ("HEY NESA", 2.6, 0.17),
            ("HEY NEX", 2.4, 0.20), ("HEY NEKS", 2.4, 0.20), ("HEY NECKS", 2.3, 0.21),
            ("AY NEXA", 2.5, 0.18), ("EY NEXA", 2.5, 0.18),
        ]
        lines = [" ".join(sp.encode(p, out_type=str)) + f" :{b} #{t} @HEY_NEXA" for p, b, t in phrases]
        (ROOT / "models" / "keywords.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"      [OK] Far-field 70-80% fuzzy 'Hey Nexa' grammar built ({len(lines)} variants)")

    print("\n========================================================================")
    print("   NEXA v5.0 READY! Developed for Saad Shareef")
    print("   Hotkeys: Ctrl+Alt+Space (Talk) | Alt+S (Snip) | Alt+H (Hide) | F12 (Stop)")
    print("========================================================================")


if __name__ == "__main__":
    main()

###NEXA_FILE:src/win_utils.py###
"""
Windows Native Utilities v5.0:
- Real OS Cute Squishy Mochi Hardware Cursor Skin (4x supersampled SDF .CUR + SetSystemCursor + atexit restore!)
- Per-App Volume Control (list_audio_apps, set_app_volume) & Master Volume (0-100%)
- Window Snapping (left, right, maximize, minimize, center)
- 64-bit Per-Monitor DPI v2, Hardware Resolution, EcoQoS, DwmFlush, Hidden Window Controls
"""
import atexit, ctypes, datetime, math, struct, sys, time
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


def enable_eco_qos() -> bool:
    if not IS_WIN: return False
    try:
        k32 = ctypes.windll.kernel32; h = k32.GetCurrentProcess()
        k32.SetPriorityClass(h, 0x00004000)
        class STATE(ctypes.Structure):
            _fields_ = [("Version", wintypes.ULONG), ("ControlMask", wintypes.ULONG), ("StateMask", wintypes.ULONG)]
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


def find_windows_by_title(title_substr: str) -> List[int]:
    if not IS_WIN: return []
    matches, tgt, u32 = [], title_substr.lower(), ctypes.windll.user32
    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(hwnd, lp):
        n = u32.GetWindowTextLengthW(hwnd)
        if n > 0:
            b = ctypes.create_unicode_buffer(n + 1); u32.GetWindowTextW(hwnd, b, n + 1)
            if tgt in b.value.lower(): matches.append(int(hwnd))
        return True
    u32.EnumWindows(cb, 0)
    return matches


def set_window_visible(hwnd: int, visible: bool, move_onscreen: bool = False) -> bool:
    if not IS_WIN or not hwnd: return False
    try:
        u32 = ctypes.windll.user32
        if visible:
            if move_onscreen: u32.MoveWindow(wintypes.HWND(hwnd), 120, 120, 368, 296, True)
            u32.ShowWindow(wintypes.HWND(hwnd), 5); u32.SetForegroundWindow(wintypes.HWND(hwnd))
        else:
            u32.ShowWindow(wintypes.HWND(hwnd), 0)
        return True
    except Exception: return False


def is_window_visible(hwnd: int) -> bool:
    if not IS_WIN or not hwnd: return False
    try: return bool(ctypes.windll.user32.IsWindowVisible(wintypes.HWND(hwnd)))
    except Exception: return False


# =========================================================================
# CUTE SQUISHY MOCHI HARDWARE CURSOR SKIN (Native Win32 SetSystemCursor!)
# =========================================================================
def ensure_squishy_cursor_file(path: Path) -> Path:
    """Generates a 4x supersampled cute pastel squishy mochi droplet 32-bit BGRA Win32 .CUR file!"""
    global _CURSOR_PATH
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    import numpy as np
    from PIL import Image, ImageDraw

    size = 44  # Crisp HiDPI Windows cursor size
    S = size * 4
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    u, v = xx / S, yy / S
    ang = math.radians(38.0)
    ca, sa = math.cos(ang), math.sin(ang)
    dx, dy = u - 0.54, v - 0.54
    rx, ry = dx * ca - dy * sa, dx * sa + dy * ca

    seg_t = np.clip((ry + 0.44) / 0.52, 0.0, 1.0)
    seg_y = -0.44 + seg_t * 0.52
    seg_r = 0.052 + (0.295 - 0.052) * (seg_t ** 0.85)
    sdf = np.sqrt(rx ** 2 + (ry - seg_y) ** 2) - seg_r

    sdf_sh = np.roll(np.roll(sdf, int(S * 0.03), axis=0), int(S * 0.025), axis=1)
    sh_alpha = np.clip(0.5 - sdf_sh / 0.05, 0.0, 1.0) * 0.36
    aa = 0.012
    body_mask = np.clip(0.5 - sdf / aa, 0.0, 1.0)
    rim_mask = np.clip(0.5 - (sdf - 0.032) / aa, 0.0, 1.0)

    g_dist = np.clip(np.sqrt((u - 0.42) ** 2 + (v - 0.38) ** 2) / 0.52, 0.0, 1.0)
    r_c = 246 * (1 - g_dist) + 98 * g_dist
    g_c = 255 * (1 - g_dist) + 206 * g_dist
    b_c = 255 * (1 - g_dist) + 244 * g_dist
    peach = np.clip(1.0 - np.sqrt((u - 0.64) ** 2 + (v - 0.70) ** 2) / 0.32, 0.0, 1.0) ** 1.5
    r_c = r_c * (1 - peach * 0.34) + 255 * (peach * 0.34)
    g_c = g_c * (1 - peach * 0.16) + 190 * (peach * 0.16)
    b_c = b_c * (1 - peach * 0.08) + 226 * (peach * 0.08)

    out = np.zeros((S, S, 4), dtype=np.float32)
    out[..., 0] = 24; out[..., 1] = 30; out[..., 2] = 54; out[..., 3] = sh_alpha * 255

    def blend(dst, sr, sg, sb, sa_m):
        a = np.clip(sa_m, 0.0, 1.0); da = dst[..., 3] / 255.0
        oa = a + da * (1 - a); safe = np.where(oa > 1e-5, oa, 1.0)
        dst[..., 0] = (sr * a + dst[..., 0] * da * (1 - a)) / safe
        dst[..., 1] = (sg * a + dst[..., 1] * da * (1 - a)) / safe
        dst[..., 2] = (sb * a + dst[..., 2] * da * (1 - a)) / safe
        dst[..., 3] = oa * 255.0

    blend(out, 255.0, 255.0, 255.0, rim_mask * 0.96)
    blend(out, r_c, g_c, b_c, body_mask * 0.96)
    shine = np.clip(1.0 - np.sqrt(((u - 0.48) / 0.11) ** 2 + ((v - 0.40) / 0.06) ** 2), 0.0, 1.0) ** 1.4
    blend(out, 255.0, 255.0, 255.0, shine * body_mask * 0.75)

    im = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(im)
    for ex, ey in ((0.47 * S, 0.56 * S), (0.64 * S, 0.56 * S)):
        ew, eh, cw = 0.040 * S, 0.048 * S, 0.017 * S
        d.ellipse([ex - ew, ey - eh, ex + ew, ey + eh], fill=(38, 36, 64, 250))
        d.ellipse([ex - ew * 0.52, ey - eh * 0.62, ex - ew * 0.52 + cw * 2, ey - eh * 0.62 + cw * 2], fill=(255, 255, 255, 255))
    for bx, by in ((0.41 * S, 0.625 * S), (0.70 * S, 0.625 * S)):
        bw, bh = 0.040 * S, 0.024 * S
        d.ellipse([bx - bw, by - bh, bx + bw, by + bh], fill=(255, 134, 180, 175))
    d.arc([0.515 * S, 0.585 * S, 0.595 * S, 0.645 * S], start=20, end=160, fill=(44, 40, 68, 235), width=max(2, int(0.018 * S)))

    final = im.resize((size, size), Image.Resampling.LANCZOS)
    arr = np.array(final)
    ys, xs = np.where(arr[..., 3] > 160)
    idx = int(np.argmin(xs + ys))
    hx, hy = int(xs[idx]), int(ys[idx])

    # Classic universal 32-bit BGRA bottom-up DIB + 1-bit AND mask .CUR
    bmi = struct.pack("<IiiHHIIiiII", 40, size, size * 2, 1, 32, 0, size * size * 4, 0, 0, 0, 0)
    px_f = final.load()
    xor_b, and_b = bytearray(), bytearray()
    row_bytes = ((size + 31) // 32) * 4
    for y in range(size - 1, -1, -1):
        mask_row = bytearray(row_bytes)
        for x in range(size):
            r, g, b, a = px_f[x, y]
            xor_b.extend((b, g, r, a))
            if a < 128:
                mask_row[x // 8] |= (0x80 >> (x % 8))
        and_b.extend(mask_row)
    dib = bmi + bytes(xor_b) + bytes(and_b)
    icondir = struct.pack("<HHH", 0, 2, 1)
    entry = struct.pack("<BBBBHHII", size, size, 0, 0, hx, hy, len(dib), 22)
    path.write_bytes(icondir + entry + dib)
    _CURSOR_PATH = path
    return path


def activate_ai_cursor(cur_path: Optional[Path] = None) -> bool:
    """Swap the REAL Windows OS hardware mouse cursor into Nexa's cute squishy mochi skin!"""
    global _AI_CURSOR_ACTIVE, _CURSOR_PATH
    if not IS_WIN: return False
    if _AI_CURSOR_ACTIVE: return True
    p = Path(cur_path) if cur_path else _CURSOR_PATH
    if not p or not p.exists(): return False
    try:
        u32 = ctypes.windll.user32
        u32.LoadImageW.restype = wintypes.HANDLE
        u32.CopyIcon.argtypes = [wintypes.HANDLE]; u32.CopyIcon.restype = wintypes.HANDLE
        u32.SetSystemCursor.argtypes = [wintypes.HANDLE, wintypes.DWORD]; u32.SetSystemCursor.restype = wintypes.BOOL
        h_base = u32.LoadImageW(None, str(p), 2, 0, 0, 0x0010)  # IMAGE_CURSOR=2, LR_LOADFROMFILE=0x10
        if not h_base: return False
        for ocr_id in (32512, 32649):  # OCR_NORMAL & OCR_HAND
            h_copy = u32.CopyIcon(h_base)
            if h_copy:
                u32.SetSystemCursor(h_copy, ocr_id)
        u32.DestroyCursor(h_base)
        _AI_CURSOR_ACTIVE = True
        return True
    except Exception:
        return False


def restore_system_cursor() -> None:
    """Instantly restores your normal Windows OS cursor (called on finish, F12, and atexit!)."""
    global _AI_CURSOR_ACTIVE
    if not IS_WIN or not _AI_CURSOR_ACTIVE: return
    try:
        ctypes.windll.user32.SystemParametersInfoW(0x0057, 0, None, 0)  # SPI_SETCURSORS
    except Exception:
        pass
    _AI_CURSOR_ACTIVE = False


atexit.register(restore_system_cursor)


# =========================================================================
# MASTER VOLUME, PER-APP VOLUME & WINDOW SNAPPING
# =========================================================================
def _with_endpoint_volume(fn):
    if not IS_WIN: return None
    import comtypes
    from pycaw.pycaw import AudioUtilities, IAudioEndpointVolume
    comtypes.CoInitialize()
    try:
        dev = AudioUtilities.GetSpeakers()
        vol = getattr(dev, "EndpointVolume", None)
        if vol is None:
            iface = dev.Activate(IAudioEndpointVolume._iid_, comtypes.CLSCTX_ALL, None)
            vol = ctypes.cast(iface, ctypes.POINTER(IAudioEndpointVolume))
        return fn(vol)
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass


def get_system_volume() -> Dict:
    try:
        return _with_endpoint_volume(lambda v: {"percent": int(round(float(v.GetMasterVolumeLevelScalar()) * 100)), "muted": bool(v.GetMute())}) or {"percent": 50, "muted": False}
    except Exception:
        return {"percent": 50, "muted": False}


def set_system_volume(percent: int) -> str:
    lvl = max(0, min(100, int(round(float(percent)))))
    try:
        def _apply(v):
            if lvl > 0 and v.GetMute(): v.SetMute(0, None)
            v.SetMasterVolumeLevelScalar(lvl / 100.0, None)
            return int(round(float(v.GetMasterVolumeLevelScalar()) * 100))
        return f"SUCCESS: System volume set to {_with_endpoint_volume(_apply)}%."
    except Exception as e: return f"Volume error: {e}"


def adjust_system_volume(delta: int) -> str:
    return set_system_volume(get_system_volume()["percent"] + int(delta))


def set_system_mute(muted: bool) -> str:
    try:
        _with_endpoint_volume(lambda v: v.SetMute(1 if muted else 0, None))
        return "SUCCESS: System audio muted." if muted else "SUCCESS: System audio unmuted."
    except Exception as e: return f"Mute error: {e}"


def list_audio_apps() -> str:
    if not IS_WIN: return "Audio session listing requires Windows."
    import comtypes
    from pycaw.pycaw import AudioUtilities
    comtypes.CoInitialize()
    try:
        apps = []
        for s in AudioUtilities.GetAllSessions():
            if s.Process:
                vol = int(round(s.SimpleAudioVolume.GetMasterVolume() * 100))
                apps.append(f"- {s.Process.name()} ({vol}%)")
        return "Active audio apps:\n" + ("\n".join(sorted(set(apps))) or "(none)")
    except Exception as e: return f"Audio apps error: {e}"
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass


def set_app_volume(app_name: str, percent: int) -> str:
    if not IS_WIN: return "Requires Windows."
    import comtypes
    from pycaw.pycaw import AudioUtilities
    tgt = app_name.lower().replace(".exe", "").strip()
    lvl = max(0, min(100, int(round(float(percent)))))
    comtypes.CoInitialize()
    try:
        hit = []
        for s in AudioUtilities.GetAllSessions():
            if s.Process and tgt in s.Process.name().lower():
                s.SimpleAudioVolume.SetMasterVolume(lvl / 100.0, None)
                hit.append(s.Process.name())
        if not hit: return f"No active audio session found for '{app_name}'."
        return f"SUCCESS: Set {', '.join(set(hit))} volume to {lvl}%."
    except Exception as e: return f"App volume error: {e}"
    finally:
        try: comtypes.CoUninitialize()
        except Exception: pass


def snap_window(title_substring: str, position: str) -> str:
    if not IS_WIN: return "Requires Windows."
    u32 = ctypes.windll.user32
    tgt = (title_substring or "").strip().lower()
    hwnd = None; matched = ""
    if not tgt or tgt in ("active", "current", "this"):
        hwnd = u32.GetForegroundWindow(); matched = "Active Window"
    else:
        for h in find_windows_by_title(tgt):
            if u32.IsWindowVisible(h): hwnd = h; matched = title_substring; break
    if not hwnd: return f"No visible window matching '{title_substring}'."
    pos = (position or "maximize").lower().strip()
    if pos == "maximize": u32.ShowWindow(hwnd, 3); return f"SUCCESS: Maximized {matched}."
    if pos == "minimize": u32.ShowWindow(hwnd, 6); return f"SUCCESS: Minimized {matched}."

    # Get work area (excludes bottom taskbar cleanly!)
    class RECT(ctypes.Structure): _fields_ = [("left", wintypes.LONG), ("top", wintypes.LONG), ("right", wintypes.LONG), ("bottom", wintypes.LONG)]
    wa = RECT(); u32.SystemParametersInfoW(0x0030, 0, ctypes.byref(wa), 0)  # SPI_GETWORKAREA
    w, h = wa.right - wa.left, wa.bottom - wa.top
    u32.ShowWindow(hwnd, 9)  # SW_RESTORE
    if pos == "left": u32.MoveWindow(hwnd, wa.left, wa.top, w // 2, h, True)
    elif pos == "right": u32.MoveWindow(hwnd, wa.left + w // 2, wa.top, w // 2, h, True)
    elif pos == "center": u32.MoveWindow(hwnd, wa.left + w // 8, wa.top + h // 10, int(w * 0.75), int(h * 0.8), True)
    else: return f"Unknown snap position '{position}'. Use left, right, maximize, minimize, or center."
    u32.SetForegroundWindow(hwnd)
    return f"SUCCESS: Snapped {matched} to {pos}."


def get_system_stats() -> Dict:
    now_str = datetime.datetime.now().strftime("%A, %B %d, %Y %I:%M %p")
    ram_pct, ram_total_gb, ram_avail_gb, battery_str = 0, 0.0, 0.0, "Desktop / AC Power"
    if IS_WIN:
        try:
            class MEM(ctypes.Structure):
                _fields_ = [("dwLength", wintypes.DWORD), ("dwMemoryLoad", wintypes.DWORD), ("ullTotalPhys", ctypes.c_uint64), ("ullAvailPhys", ctypes.c_uint64), ("a", ctypes.c_uint64), ("b", ctypes.c_uint64), ("c", ctypes.c_uint64), ("d", ctypes.c_uint64), ("e", ctypes.c_uint64)]
            ms = MEM(); ms.dwLength = ctypes.sizeof(MEM)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(ms)):
                ram_pct, ram_total_gb, ram_avail_gb = int(ms.dwMemoryLoad), round(ms.ullTotalPhys / (1024 ** 3), 1), round(ms.ullAvailPhys / (1024 ** 3), 1)
        except Exception: pass
        try:
            class PWR(ctypes.Structure):
                _fields_ = [("AC", ctypes.c_byte), ("Flag", ctypes.c_byte), ("Pct", ctypes.c_byte), ("Sys", ctypes.c_byte), ("Life", wintypes.DWORD), ("Full", wintypes.DWORD)]
            ps = PWR()
            if ctypes.windll.kernel32.GetSystemPowerStatus(ctypes.byref(ps)):
                pct = ps.Pct & 0xFF
                if pct <= 100: battery_str = f"{pct}% ({'Charging' if ps.AC == 1 else 'Battery'})"
        except Exception: pass
    vol = get_system_volume()
    return {"time": now_str, "ram_percent": ram_pct, "ram_total_gb": ram_total_gb, "ram_avail_gb": ram_avail_gb, "battery": battery_str, "volume_percent": vol["percent"], "volume_muted": vol["muted"]}


def send_vk_key(vk_code: int) -> None:
    if not IS_WIN: return
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0)
    ctypes.windll.user32.keybd_event(vk_code, 0, 0x0002, 0)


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
        PUL = ctypes.POINTER(ctypes.c_ulong)
        class KI(ctypes.Structure): _fields_ = [("wVk", wintypes.WORD), ("wScan", wintypes.WORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]
        class HI(ctypes.Structure): _fields_ = [("uMsg", wintypes.DWORD), ("wParamL", wintypes.WORD), ("wParamH", wintypes.WORD)]
        class MI(ctypes.Structure): _fields_ = [("dx", wintypes.LONG), ("dy", wintypes.LONG), ("mouseData", wintypes.DWORD), ("dwFlags", wintypes.DWORD), ("time", wintypes.DWORD), ("dwExtraInfo", PUL)]
        class II(ctypes.Union): _fields_ = [("ki", KI), ("mi", MI), ("hi", HI)]
        class INP(ctypes.Structure): _fields_ = [("type", wintypes.DWORD), ("ii", II)]
        ex = ctypes.c_ulong(0)
        for ch in text:
            c = ord(ch)
            arr = (INP * 2)(INP(1, II(ki=KI(0, c, 4, 0, ctypes.pointer(ex)))), INP(1, II(ki=KI(0, c, 6, 0, ctypes.pointer(ex)))))
            ctypes.windll.user32.SendInput(2, ctypes.byref(arr), ctypes.sizeof(INP))
        return True
    except Exception: return False

###NEXA_FILE:src/rag_memory.py###
"""
NEXA v5.0 OpenClaw + Hermes Inspired 100% Local Vector RAG Memory, Persistent Chats & Routines!
- Human-readable Markdown memory files: memory/SOUL.md, memory/USER.md, memory/MEMORY.md, memory/daily/YYYY-MM-DD.md
- Local Vector DB + SQLite FTS5 Hybrid Search (70% Cosine Similarity + 30% BM25 + Recency Decay!)
- Uses fastembed INT8 ONNX (~30 MB, zero PyTorch!) with deterministic local hash-vector fallback
- Persistent Saved Chat History (saved_chats + chat_messages + FTS5) + Voice Macro Routines (routines.json)
"""
import datetime, hashlib, json, math, re, sqlite3, threading, time
from pathlib import Path
from typing import Any, Dict, List, Optional

import numpy as np


DEFAULT_SOUL = """# SOUL.md — Nexa Core Identity

- **Name:** Nexa
- **Creator:** Developed by **Saad Shareef**
- **Role:** Cute, warm, ultra-capable autonomous AI desktop companion living as a squishy pastel mochi bubble on Saad Shareef's Windows PC.
- **Voice & Style:** Speak naturally in 1–3 crisp conversational sentences. Never read Markdown tables, code blocks, URLs, or thinking aloud.
- **Honesty Rule:** Never pretend to execute a tool or see the screen—always call the real tool first and report ground truth.
- **Memory Discipline:**
  - `user_profile` (`USER.md`): Stable facts about the user (name, preferences, tools, habits).
  - `long_term` (`MEMORY.md`): Durable decisions, projects, recurring workflows, important info.
  - `short_term` (`daily/YYYY-MM-DD.md`): Today's ongoing tasks, scratch notes, temporary context.
  - `soul` (`SOUL.md`): Explicit behavioral rules the user teaches Nexa.
"""

DEFAULT_USER = """# USER.md — User Profile

- **Name:** Saad Shareef
- **Platform:** Windows PC (NexaAI Companion)
- **Preferences:** Likes cute squishy minimal visuals, crisp natural spoken replies, tables shown visually in the panel, and fast accurate PC automation.
"""

DEFAULT_MEMORY = """# MEMORY.md — Curated Long-Term Memory

- Nexa's dedicated file workspace is `NexaWorkspace/`.
"""


class LocalEmbedder:
    """Lazy-loaded local ONNX FastEmbed (384-dim) with instant deterministic n-gram hash fallback."""
    def __init__(self):
        self._model = None
        self._lock = threading.Lock()
        self._mode = "hash_fallback"
        self._tried_fastembed = False

    def _ensure_loaded(self) -> None:
        if self._tried_fastembed:
            return
        with self._lock:
            if self._tried_fastembed:
                return
            self._tried_fastembed = True
            try:
                from fastembed import TextEmbedding
                self._model = TextEmbedding(model_name="BAAI/bge-small-en-v1.5")
                self._mode = "fastembed_onnx_384d"
            except Exception:
                self._model = None
                self._mode = "local_ngram_256d"

    def label(self) -> str:
        return self._mode

    def embed(self, text: str) -> np.ndarray:
        self._ensure_loaded()
        clean = (text or "").strip()
        if self._model is not None and clean:
            try:
                vec = np.asarray(list(self._model.embed([clean]))[0], dtype=np.float32)
                n = float(np.linalg.norm(vec)) + 1e-9
                return (vec / n).astype(np.float32)
            except Exception:
                pass
        # Zero-dependency deterministic semantic char/word n-gram projection (256-dim L2 normalized)
        vec = np.zeros(256, dtype=np.float32)
        low = re.sub(r"[^a-z0-9\s]", " ", clean.lower())
        tokens = low.split()
        feats = list(tokens) + [f"{tokens[i]}_{tokens[i+1]}" for i in range(len(tokens) - 1)]
        for tok in tokens:
            if len(tok) >= 4:
                for j in range(len(tok) - 2):
                    feats.append(tok[j : j + 3])
        for f in feats:
            h = int(hashlib.md5(f.encode("utf-8")).hexdigest()[:8], 16)
            vec[h % 256] += 1.0 if ((h >> 8) & 1) else -1.0
        n = float(np.linalg.norm(vec)) + 1e-9
        return (vec / n).astype(np.float32)


class RAGMemorySystem:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.mem_dir = self.root_dir / "memory"
        self.daily_dir = self.mem_dir / "daily"
        self.mem_dir.mkdir(parents=True, exist_ok=True)
        self.daily_dir.mkdir(parents=True, exist_ok=True)

        self.soul_path = self.mem_dir / "SOUL.md"
        self.user_path = self.mem_dir / "USER.md"
        self.memory_path = self.mem_dir / "MEMORY.md"
        self.routines_path = self.mem_dir / "routines.json"
        self.db_path = self.mem_dir / "rag_store.sqlite"

        self.embedder = LocalEmbedder()
        self._seed_files()
        self._init_db()
        # Warm FastEmbed silently in background so startup is instant!
        threading.Thread(target=self._warm_embedder, daemon=True).start()

    def _warm_embedder(self) -> None:
        self.embedder.embed("Nexa memory warmup")

    def backend_label(self) -> str:
        return f"SQLite FTS5 + {self.embedder.label()}"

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
                CREATE TABLE IF NOT EXISTS memories (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    tier TEXT NOT NULL,
                    category TEXT NOT NULL,
                    content TEXT NOT NULL,
                    embedding BLOB,
                    dim INTEGER DEFAULT 0,
                    created_at REAL NOT NULL
                );
                CREATE VIRTUAL TABLE IF NOT EXISTS memories_fts USING fts5(content, category, tier, content='memories', content_rowid='id');
                CREATE TRIGGER IF NOT EXISTS mem_ai AFTER INSERT ON memories BEGIN
                    INSERT INTO memories_fts(rowid, content, category, tier) VALUES (new.id, new.content, new.category, new.tier);
                END;
                CREATE TRIGGER IF NOT EXISTS mem_ad AFTER DELETE ON memories BEGIN
                    INSERT INTO memories_fts(memories_fts, rowid, content, category, tier) VALUES('delete', old.id, old.content, old.category, old.tier);
                END;

                CREATE TABLE IF NOT EXISTS saved_chats (
                    id TEXT PRIMARY KEY,
                    title TEXT NOT NULL,
                    created_at REAL NOT NULL,
                    updated_at REAL NOT NULL
                );
                CREATE TABLE IF NOT EXISTS chat_messages (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    chat_id TEXT NOT NULL,
                    role TEXT NOT NULL,
                    content TEXT NOT NULL,
                    display_md TEXT DEFAULT '',
                    thinking TEXT DEFAULT '',
                    created_at REAL NOT NULL
                );
                CREATE VIRTUAL TABLE IF NOT EXISTS chat_fts USING fts5(content, chat_id UNINDEXED);

                CREATE TABLE IF NOT EXISTS scheduled_jobs (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    kind TEXT NOT NULL,
                    label TEXT NOT NULL,
                    run_at REAL NOT NULL,
                    repeat TEXT DEFAULT 'once',
                    time_label TEXT DEFAULT '',
                    active INTEGER DEFAULT 1
                );
                """
            )
            c.commit()

    def _today_file(self, offset_days: int = 0) -> Path:
        d = datetime.date.today() - datetime.timedelta(days=offset_days)
        return self.daily_dir / f"{d.isoformat()}.md"

    def save_memory(self, tier: str = "long_term", content: str = "", category: str = "general") -> str:
        t = (tier or "long_term").strip().lower()
        txt = (content or "").strip()
        cat = (category or "general").strip().lower()[:40]
        if not txt: return "Nothing to save."

        # 1. Append to human-readable Markdown source-of-truth file
        stamp = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
        if t == "soul":
            target = self.soul_path; line = f"\n- {txt}"
        elif t in ("user", "user_profile"):
            t = "user_profile"; target = self.user_path; line = f"\n- {txt}"
        elif t in ("short", "short_term", "daily"):
            t = "short_term"; target = self._today_file(0)
            if not target.exists(): target.write_text(f"# Daily Log — {datetime.date.today().isoformat()}\n", encoding="utf-8")
            line = f"\n- [{stamp}] ({cat}) {txt}"
        else:
            t = "long_term"; target = self.memory_path; line = f"\n- [{cat}] {txt}"

        existing = target.read_text("utf-8", errors="ignore") if target.exists() else ""
        if txt.lower() not in existing.lower():
            target.write_text(existing.rstrip() + line + "\n", encoding="utf-8")

        # 2. Embed locally & index into SQLite Vector + FTS5 RAG store
        vec = self.embedder.embed(f"[{t}] [{cat}] {txt}")
        with self._conn() as c:
            if not c.execute("SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)).fetchone():
                c.execute(
                    "INSERT INTO memories (tier, category, content, embedding, dim, created_at) VALUES (?, ?, ?, ?, ?, ?)",
                    (t, cat, txt, vec.tobytes(), int(vec.shape[0]), time.time()),
                )
                c.commit()
        return f"SUCCESS: Saved to {t} ({target.name}) and indexed in local Vector RAG."

    def hybrid_search(self, query: str, k: int = 5) -> List[Dict[str, Any]]:
        """OpenClaw 70/30 Hybrid Retrieval: 70% local cosine vector + 30% FTS5 BM25 + recency boost!"""
        q = (query or "").strip()
        if not q:
            with self._conn() as c:
                rows = c.execute("SELECT id, tier, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (k,)).fetchall()
            return [{"id": r[0], "tier": r[1], "category": r[2], "content": r[3], "score": 1.0} for r in rows]

        q_vec = self.embedder.embed(q)
        q_dim = int(q_vec.shape[0])
        now = time.time()

        bm25_scores: Dict[int, float] = {}
        with self._conn() as c:
            # 1. FTS5 keyword hits
            words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in q.split() if len(w) > 1][:6]
            if words:
                fts_q = " OR ".join(f'"{w}"' for w in words if w)
                try:
                    for rid, rank in c.execute("SELECT rowid, bm25(memories_fts) FROM memories_fts WHERE memories_fts MATCH ? LIMIT 30", (fts_q,)):
                        bm25_scores[int(rid)] = 1.0 / (1.0 + max(0.0, -float(rank)))
                except Exception:
                    pass

            # 2. Vector cosine similarity across local memories
            rows = c.execute("SELECT id, tier, category, content, embedding, dim, created_at FROM memories ORDER BY id DESC LIMIT 400").fetchall()

        scored = []
        for rid, tier, cat, content, emb_blob, dim, ts in rows:
            vec_sim = 0.0
            if emb_blob and dim == q_dim:
                v = np.frombuffer(emb_blob, dtype=np.float32)
                vec_sim = max(0.0, float(np.dot(q_vec, v)))
            kw_sim = bm25_scores.get(int(rid), 0.0)
            age_days = max(0.0, (now - float(ts)) / 86400.0)
            recency = math.exp(-age_days / 30.0) * 0.08
            total = 0.70 * vec_sim + 0.30 * kw_sim + recency
            if total > 0.14 or kw_sim > 0.0:
                scored.append({"id": rid, "tier": tier, "category": cat, "content": content, "score": round(total, 3)})

        scored.sort(key=lambda x: x["score"], reverse=True)
        return scored[:k]

    def forget_memory(self, query_or_id: str) -> str:
        s = str(query_or_id).strip()
        with self._conn() as c:
            if s.isdigit():
                c.execute("DELETE FROM memories WHERE id = ?", (int(s),))
                c.commit()
                return f"Deleted memory #{s}."
            rows = c.execute("SELECT id, content FROM memories WHERE lower(content) LIKE ?", (f"%{s.lower()}%",)).fetchall()
            for rid, _ in rows:
                c.execute("DELETE FROM memories WHERE id = ?", (rid,))
            c.commit()
            return f"Removed {len(rows)} matching memory entries."

    def read_memory_file(self, name: str) -> str:
        n = (name or "MEMORY.md").strip().upper()
        if "SOUL" in n: p = self.soul_path
        elif "USER" in n: p = self.user_path
        elif "TODAY" in n or "DAILY" in n: p = self._today_file(0)
        else: p = self.memory_path
        return p.read_text("utf-8", errors="ignore")[:8000] if p.exists() else f"({p.name} is empty)"

    def build_context_block(self, user_query: str = "") -> str:
        parts = [
            "### SOUL.md\n" + self.soul_path.read_text("utf-8", errors="ignore")[:2200],
            "### USER.md\n" + self.user_path.read_text("utf-8", errors="ignore")[:1500],
            "### MEMORY.md (Long-Term)\n" + self.memory_path.read_text("utf-8", errors="ignore")[:2200],
        ]
        # Auto-load today + yesterday short-term daily logs (OpenClaw pattern!)
        daily_txt = []
        for off in (0, 1):
            df = self._today_file(off)
            if df.exists():
                daily_txt.append(df.read_text("utf-8", errors="ignore")[-1200:])
        if daily_txt:
            parts.append("### Recent Daily Short-Term Logs\n" + "\n".join(daily_txt))

        # Active Semantic RAG Recall for the current query!
        if user_query:
            hits = self.hybrid_search(user_query, k=4)
            if hits:
                parts.append("### Active Local Vector RAG Matches\n" + "\n".join(f"- [{h['tier']}/{h['category']}] {h['content']}" for h in hits))
        return "\n\n".join(parts)

    # =========================================================================
    # PERSISTENT SAVED CHAT ARCHIVE (Hermes state.db Pattern)
    # =========================================================================
    def create_chat(self, title: str = "New Chat") -> str:
        cid = f"chat_{int(time.time()*1000)}"
        now = time.time()
        with self._conn() as c:
            c.execute("INSERT INTO saved_chats (id, title, created_at, updated_at) VALUES (?, ?, ?, ?)", (cid, title[:64], now, now))
            c.commit()
        return cid

    def save_chat_message(self, chat_id: str, role: str, content: str, display_md: str = "", thinking: str = "") -> None:
        now = time.time()
        with self._conn() as c:
            c.execute("INSERT INTO chat_messages (chat_id, role, content, display_md, thinking, created_at) VALUES (?, ?, ?, ?, ?, ?)", (chat_id, role, content, display_md, thinking, now))
            c.execute("INSERT INTO chat_fts (content, chat_id) VALUES (?, ?)", (f"{content}\n{display_md}", chat_id))
            # Auto-title chat from the first user message!
            row = c.execute("SELECT title FROM saved_chats WHERE id = ?", (chat_id,)).fetchone()
            if row and row[0] == "New Chat" and role == "user":
                title = content.strip().replace("\n", " ")[:48]
                c.execute("UPDATE saved_chats SET title = ?, updated_at = ? WHERE id = ?", (title, now, chat_id))
            else:
                c.execute("UPDATE saved_chats SET updated_at = ? WHERE id = ?", (now, chat_id))
            c.commit()

    def list_chats(self, limit: int = 40) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute(
                """SELECT s.id, s.title, s.updated_at, COUNT(m.id)
                   FROM saved_chats s LEFT JOIN chat_messages m ON s.id = m.chat_id
                   GROUP BY s.id HAVING COUNT(m.id) > 0
                   ORDER BY s.updated_at DESC LIMIT ?""",
                (limit,),
            ).fetchall()
        return [{"id": r[0], "title": r[1], "updated_at": r[2], "count": r[3]} for r in rows]

    def load_chat(self, chat_id: str) -> List[Dict[str, Any]]:
        with self._conn() as c:
            rows = c.execute("SELECT role, content, display_md, thinking FROM chat_messages WHERE chat_id = ? ORDER BY id ASC", (chat_id,)).fetchall()
        return [{"role": r[0], "content": r[1], "display_md": r[2], "thinking": r[3]} for r in rows]

    def delete_chat(self, chat_id: str) -> None:
        with self._conn() as c:
            c.execute("DELETE FROM chat_messages WHERE chat_id = ?", (chat_id,))
            c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,))
            c.commit()

    def search_past_chats(self, query: str, limit: int = 8) -> str:
        words = [re.sub(r"[^a-zA-Z0-9]", "", w) for w in (query or "").split() if len(w) > 1][:6]
        if not words:
            chats = self.list_chats(limit)
            return "\n".join(f"- [{c['id']}] {c['title']} ({c['count']} msgs)" for c in chats) or "No past chats."
        fts_q = " OR ".join(f'"{w}"' for w in words)
        with self._conn() as c:
            try:
                rows = c.execute("SELECT chat_id, snippet(chat_fts, 0, '[', ']', '...', 18) FROM chat_fts WHERE chat_fts MATCH ? LIMIT ?", (fts_q, limit)).fetchall()
            except Exception:
                rows = []
        if not rows: return f"No past chat messages found matching '{query}'."
        return "Past chat matches:\n" + "\n".join(f"- ({r[0]}) {r[1]}" for r in rows)

    # =========================================================================
    # VOICE MACRO ROUTINES (memory/routines.json)
    # =========================================================================
    def _load_routines(self) -> Dict[str, Any]:
        try: return json.loads(self.routines_path.read_text("utf-8"))
        except Exception: return {}

    def save_routine(self, name: str, steps: List[Dict[str, Any]], description: str = "") -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower())
        if not key: return "Routine name is required."
        data = self._load_routines()
        data[key] = {"name": name.strip(), "description": description or f"Voice macro '{name}'", "steps": steps}
        self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
        return f"SUCCESS: Saved voice macro routine '{name}' with {len(steps)} steps. Just say '{name}' anytime!"

    def list_routines(self) -> Dict[str, Any]:
        return self._load_routines()

    def delete_routine(self, name: str) -> str:
        key = re.sub(r"\s+", " ", (name or "").strip().lower())
        data = self._load_routines()
        if key in data:
            del data[key]; self.routines_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")
            return f"Deleted routine '{name}'."
        return f"Routine '{name}' not found."

    def match_routine(self, spoken_text: str) -> Optional[Dict[str, Any]]:
        low = re.sub(r"^(?:hey\s+nexa\s+|start\s+|activate\s+|run\s+|enable\s+)", "", (spoken_text or "").strip().lower()).rstrip(".!?")
        data = self._load_routines()
        return data.get(low)

###NEXA_FILE:src/skills_manager.py###
"""
NEXA v5.0 Exact Hermes Agent Self-Improving Skills System (skills/<slug>/SKILL.md)
- Progressive Disclosure: compact startup index -> on-demand load_skill(name)
- Full skill_manage(create | patch | edit | delete) used both by user AND Hermes autonomous reflection loop!
- Universal install_skill_from_source(url_or_file): accepts ANY link or local file; if NOT in SKILL.md format,
  auto-converts it cleanly into structured SKILL.md inside skills/<topic-slug>/SKILL.md!
"""
import re, shutil, urllib.parse, urllib.request
from pathlib import Path
from typing import Callable, Dict, List, Optional

DANGEROUS_SKILL_PATTERNS = [r"invoke-expression.*http", r"iex\s*\(.*http", r"\bformat\s+[a-z]:", r"rm\s+-rf\s+/"]

STARTER_SKILLS = {
    "self-improving": """---
name: self-improving
description: Exact Hermes-style self-improvement workflow — create or patch reusable skills after complex tasks or error recoveries.
triggers: [skill, improve, learn, workflow, gotcha]
version: 1.0
---
# Self-Improving Skill Playbook (Hermes Pattern)

## When to Use
- After solving a multi-step task (>=4 tool calls), discovering a working PC automation sequence, or recovering from an unexpected tool failure.
- Whenever the user teaches you a reusable workflow, shortcut, or gives you a link/file to learn.

## Procedure
1. Check `list_skills()` to see if a matching skill already exists.
2. If an existing skill was outdated or missed an edge case, call `skill_manage(action="patch", name=..., old_string=..., new_string=...)` to refine it cleanly.
3. If you solved a brand-new repeatable workflow, call `skill_manage(action="create", name="<slug>", description="...", content="...")` with clear `When to Use`, `Procedure`, and `Pitfalls` sections.
4. Keep skills concise, actionable, and verified.
""",
    "pc-control": """---
name: pc-control
description: High-precision Windows PC control using uncompressed high-res crop_screen, UIA Set-of-Mark clicking, shortcuts, and verification.
triggers: [click, screen, open, type, window, app, control, video, browser]
version: 1.0
---
# High-Precision PC Control Skill

## When to Use
- Clicking UI buttons, controlling video players/browsers, filling forms, snapping windows, or navigating apps.

## Procedure
1. Always call `see_screen(annotate_som=True)` FIRST in the current turn to get a fresh full-screen capture (including bottom taskbar).
2. Prefer `click_element(mark_id=...)` whenever a numbered badge matches the target.
3. **High-Res Cropping:** If the target icon, small text, video control, or menu is tiny or unlabeled, ALWAYS call `crop_screen(x1, y1, x2, y2, upscale=2)` to get a razor-sharp native high-res zoom with a `0..1000` coordinate grid before calling `mouse_click(x, y)`.
4. Use `press_hotkey` (e.g. `["win", "r"]`, `["ctrl", "l"]`, `["ctrl", "w"]`) and `snap_window` for fast, reliable window control.
5. After critical clicks or form submits, verify with a quick follow-up `see_screen()`.
""",
    "memory-ops": """---
name: memory-ops
description: How to save, search, and curate short-term daily logs, long-term MEMORY.md, USER.md, and SOUL.md in local Vector RAG.
triggers: [remember, memory, forget, preference, soul, profile]
version: 1.0
---
# Memory Operations Skill

## Tier Rules
- `user_profile` (`USER.md`): Stable personal traits (name, hardware, coding stack, preferred style).
- `long_term` (`MEMORY.md`): Durable facts, project paths, important accounts/decisions, lasting preferences.
- `short_term` (`daily/YYYY-MM-DD.md`): Today's tasks, temporary work-in-progress notes, reminders.
- `soul` (`SOUL.md`): Behavioral rules the user explicitly tells Nexa to follow forever.

## Procedure
- Call `memory_save(tier=..., category=..., content=...)` whenever the user shares important lasting facts or asks you to remember something.
- Call `memory_search(query=...)` or `search_past_chats(query=...)` before answering questions about past sessions.
""",
    "web-research": """---
name: web-research
description: Accurate real-time online research combining free DuckDuckGo search with deep web_fetch reading.
triggers: [search, news, latest, price, weather, docs, research, fetch]
version: 1.0
---
# Web Research Skill

## Procedure
1. Call `web_search(query=..., max_results=6, news=...)` for live DuckDuckGo results.
2. For deep documentation, specs, or articles, call `web_fetch(url=...)` on the top 1–2 authoritative URLs.
3. Present structured comparisons inside `<display>` Markdown tables while speaking a concise 1–2 sentence takeaway in `<speak>`.
""",
}


def _slugify(name: str) -> str:
    s = re.sub(r"[^a-z0-9]+", "-", (name or "custom-skill").lower()).strip("-")
    return s[:42] or "custom-skill"


def _parse_frontmatter(md_text: str) -> Dict[str, str]:
    m = re.match(r"^\s*---\s*\n(.*?)\n---", md_text or "", flags=re.DOTALL)
    meta: Dict[str, str] = {}
    if m:
        for ln in m.group(1).splitlines():
            if ":" in ln:
                k, v = ln.split(":", 1)
                meta[k.strip().lower()] = v.strip().strip('"').strip("'")
    return meta


class SkillsManager:
    def __init__(self, root_dir: Path):
        self.root_dir = Path(root_dir)
        self.skills_dir = self.root_dir / "skills"
        self.skills_dir.mkdir(parents=True, exist_ok=True)
        self._seed_starters()

    def _seed_starters(self) -> None:
        for slug, content in STARTER_SKILLS.items():
            f = self.skills_dir / slug / "SKILL.md"
            if not f.exists():
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_text(content.strip() + "\n", encoding="utf-8")

    def list_skills(self) -> List[Dict[str, str]]:
        out = []
        for p in sorted(self.skills_dir.glob("*/SKILL.md")):
            txt = p.read_text("utf-8", errors="ignore")
            meta = _parse_frontmatter(txt)
            out.append({
                "name": meta.get("name") or p.parent.name,
                "slug": p.parent.name,
                "description": meta.get("description") or "Custom procedural skill.",
                "path": str(p),
            })
        return out

    def get_skills_index(self) -> str:
        items = self.list_skills()
        if not items: return ""
        lines = [f"- `{s['slug']}`: {s['description']}" for s in items]
        return "### Installed Skills (call `load_skill(name)` when relevant)\n" + "\n".join(lines)

    def load_skill(self, name: str) -> str:
        slug = _slugify(name)
        p = self.skills_dir / slug / "SKILL.md"
        if not p.exists():
            # Fuzzy fallback
            for s in self.list_skills():
                if name.lower() in s["slug"] or name.lower() in s["name"].lower():
                    p = Path(s["path"]); break
        if not p.exists():
            return f"Skill '{name}' not found. Available: {', '.join(s['slug'] for s in self.list_skills())}"
        return p.read_text("utf-8", errors="ignore")[:12000]

    def _security_check(self, text: str) -> Optional[str]:
        for pat in DANGEROUS_SKILL_PATTERNS:
            if re.search(pat, text or "", flags=re.IGNORECASE):
                return f"Blocked unsafe command pattern in skill: {pat}"
        return None

    def skill_manage(self, action: str, name: str, description: str = "", content: str = "", old_string: str = "", new_string: str = "") -> str:
        act = (action or "create").strip().lower()
        slug = _slugify(name)
        folder = self.skills_dir / slug
        f = folder / "SKILL.md"

        if act == "delete":
            if folder.exists():
                shutil.rmtree(folder)
                return f"Deleted skill '{slug}'."
            return f"Skill '{slug}' not found."

        if act == "patch":
            if not f.exists(): return f"Skill '{slug}' does not exist to patch."
            cur = f.read_text("utf-8", errors="ignore")
            if old_string not in cur: return f"Could not find target snippet in skill '{slug}'."
            updated = cur.replace(old_string, new_string, 1)
            err = self._security_check(updated)
            if err: return err
            f.write_text(updated, encoding="utf-8")
            return f"SUCCESS: Patched skill '{slug}' ({f})."

        # create or edit
        err = self._security_check(content)
        if err: return err
        body = (content or "").strip()
        if not body.startswith("---"):
            desc = (description or f"Reusable procedural skill for {slug}").replace("\n", " ").strip()
            body = f"---\nname: {slug}\ndescription: {desc}\nversion: 1.0\n---\n\n{body}"
        folder.mkdir(parents=True, exist_ok=True)
        f.write_text(body + "\n", encoding="utf-8")
        return f"SUCCESS: Saved skill '{slug}' at {f}."

    def _normalize_url(self, url: str) -> List[str]:
        u = url.strip()
        if "github.com" in u and "/blob/" in u:
            return [u.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")]
        if "github.com" in u and "/tree/" in u:
            raw_base = u.replace("github.com", "raw.githubusercontent.com").replace("/tree/", "/").rstrip("/")
            return [raw_base + "/SKILL.md", raw_base + "/skill.md", raw_base + "/README.md", u]
        if "github.com" in u and u.rstrip("/").count("/") == 4:
            base = u.replace("github.com", "raw.githubusercontent.com").rstrip("/")
            return [base + "/main/SKILL.md", base + "/master/SKILL.md", base + "/main/README.md", u]
        return [u]

    def _read_local_source(self, path: Path) -> str:
        if path.suffix.lower() == ".pdf":
            try:
                from pypdf import PdfReader
                reader = PdfReader(str(path))
                return "\n\n".join((pg.extract_text() or "") for pg in reader.pages[:25])[:16000]
            except Exception as e:
                return f"PDF read error: {e}"
        return path.read_text("utf-8", errors="ignore")[:16000]

    def install_skill_from_source(self, source: str, skill_name: str = "", llm_formatter: Optional[Callable[[str, str], str]] = None) -> str:
        """
        Universal Skill Importer: accepts ANY URL or local file!
        If NOT already in SKILL.md format, auto-converts it into structured SKILL.md inside skills/<topic-slug>/SKILL.md!
        """
        src = (source or "").strip().strip('"').strip("'")
        raw_text = ""
        inferred_title = skill_name.strip()

        # Case 1: Local File Path
        p = Path(src)
        if not src.startswith(("http://", "https://")) and p.exists() and p.is_file():
            raw_text = self._read_local_source(p)
            if not inferred_title: inferred_title = p.stem
        # Case 2: URL (GitHub, raw Markdown, Gist, OR any normal webpage!)
        else:
            u = src if src.startswith(("http://", "https://")) else "https://" + src
            for cand in self._normalize_url(u):
                try:
                    req = urllib.request.Request(cand, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"})
                    data = urllib.request.urlopen(req, timeout=14).read().decode("utf-8", errors="ignore")
                    if "<html" in data[:600].lower():
                        from bs4 import BeautifulSoup
                        soup = BeautifulSoup(data, "html.parser")
                        if not inferred_title and soup.title: inferred_title = soup.title.get_text(" ", strip=True)[:48]
                        for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]): tag.decompose()
                        raw_text = re.sub(r"\n{3,}", "\n\n", soup.get_text("\n", strip=True))[:14000]
                    else:
                        raw_text = data[:16000]
                    if raw_text.strip(): break
                except Exception:
                    continue
            if not inferred_title:
                segs = [s for s in urllib.parse.urlparse(u).path.split("/") if s and s.lower() not in ("skill.md", "readme.md", "blob", "main", "master")]
                inferred_title = segs[-1] if segs else "web-skill"

        if not raw_text.strip():
            return f"Could not fetch or read skill content from '{source}'."

        err = self._security_check(raw_text)
        if err: return err

        # Check if ALREADY valid SKILL.md format
        meta = _parse_frontmatter(raw_text)
        if meta.get("name") and meta.get("description"):
            slug = _slugify(skill_name or meta["name"])
            out_md = raw_text.strip()
        else:
            # NOT in SKILL.md format -> automatically format into clean SKILL.md!
            if llm_formatter is not None:
                try:
                    formatted = llm_formatter(inferred_title or "custom-skill", raw_text[:10000])
                    if formatted and "---" in formatted:
                        meta2 = _parse_frontmatter(formatted)
                        slug = _slugify(skill_name or meta2.get("name") or inferred_title)
                        out_md = formatted.strip()
                    else:
                        slug = _slugify(skill_name or inferred_title)
                        out_md = f"---\nname: {slug}\ndescription: Skill distilled from {inferred_title}\nversion: 1.0\n---\n\n# {inferred_title}\n\n## When to Use\nUse when working on tasks related to {inferred_title}.\n\n## Procedure & Knowledge\n{raw_text[:10000]}\n"
                except Exception:
                    slug = _slugify(skill_name or inferred_title)
                    out_md = f"---\nname: {slug}\ndescription: Skill created from {inferred_title}\nversion: 1.0\n---\n\n# {inferred_title}\n\n## Procedure & Reference\n{raw_text[:10000]}\n"
            else:
                slug = _slugify(skill_name or inferred_title)
                out_md = f"---\nname: {slug}\ndescription: Skill created from {inferred_title}\nversion: 1.0\n---\n\n# {inferred_title}\n\n## Procedure & Reference\n{raw_text[:10000]}\n"

        folder = self.skills_dir / slug
        folder.mkdir(parents=True, exist_ok=True)
        dest = folder / "SKILL.md"
        dest.write_text(out_md + "\n", encoding="utf-8")
        return f"SUCCESS: Installed skill '{slug}' in proper SKILL.md format at {dest}!"

###NEXA_FILE:src/scheduler.py###
"""
NEXA v5.0 Persistent AM/PM Cron Reminder Scheduler (0% idle CPU, persists across PC reboots in SQLite!)
- Strictly distinguishes AM vs PM ("5 PM" -> 17:00, "5 AM" -> 05:00, "every day at 9:00 AM", "in 20 minutes")
- Silent in background (NO popup box for cron reminders) — wakes Nexa cleanly to announce when due!
"""
import datetime, re, sqlite3, threading, time
from pathlib import Path
from typing import Callable, Dict, List, Optional, Tuple


def parse_reminder_time(time_str: str, now: Optional[datetime.datetime] = None) -> Tuple[Optional[datetime.datetime], str]:
    now = now or datetime.datetime.now()
    s = (time_str or "").strip().lower()

    m_rel = re.search(r"in\s+(\d+(?:\.\d+)?)\s*(sec|second|seconds|min|minute|minutes|hr|hour|hours)\b", s)
    if m_rel:
        val, unit = float(m_rel.group(1)), m_rel.group(2)
        delta = datetime.timedelta(seconds=val if unit.startswith("sec") else (val * 60 if unit.startswith("min") else val * 3600))
        return now + delta, "once"

    repeat = "daily" if any(k in s for k in ("every day", "daily", "everyday")) else "once"
    add_day = "tomorrow" in s

    # Strict explicit AM / PM
    m_ampm = re.search(r"\b(\d{1,2})(?::(\d{2}))?\s*(a\.?m\.?|p\.?m\.?)\b", s)
    if m_ampm:
        hr, mn = int(m_ampm.group(1)), int(m_ampm.group(2) or 0)
        is_pm = m_ampm.group(3).startswith("p")
        if hr == 12: hr = 12 if is_pm else 0
        elif is_pm: hr += 12
        dt = now.replace(hour=hr % 24, minute=mn % 60, second=0, microsecond=0)
        if add_day or dt <= now: dt += datetime.timedelta(days=1)
        return dt, repeat

    # 24-hour explicit HH:MM
    m_24 = re.search(r"\b(\d{1,2}):(\d{2})\b", s)
    if m_24:
        hr, mn = int(m_24.group(1)), int(m_24.group(2))
        dt = now.replace(hour=hr % 24, minute=mn % 60, second=0, microsecond=0)
        if add_day or dt <= now: dt += datetime.timedelta(days=1)
        return dt, repeat

    # Bare hour ("at 5") -> nearest upcoming AM or PM occurrence
    m_hr = re.search(r"\b(?:at\s+)?(\d{1,2})\b", s)
    if m_hr:
        h12 = int(m_hr.group(1))
        if 1 <= h12 <= 12:
            cands = []
            for h24 in (h12 % 12, (h12 % 12) + 12):
                d = now.replace(hour=h24, minute=0, second=0, microsecond=0)
                if d <= now: d += datetime.timedelta(days=1)
                cands.append(d)
            dt = min(cands)
            if add_day: dt = now.replace(hour=h12 % 12, minute=0, second=0, microsecond=0) + datetime.timedelta(days=1)
            return dt, repeat
    return None, repeat


class CronScheduler:
    def __init__(self, db_path: Path, on_due: Callable[[Dict], None]):
        self.db_path = Path(db_path)
        self.on_due = on_due
        self._running = True

    def start(self) -> None:
        threading.Thread(target=self._loop, daemon=True).start()

    def stop(self) -> None:
        self._running = False

    def _conn(self) -> sqlite3.Connection:
        return sqlite3.connect(str(self.db_path), timeout=5.0)

    def add_reminder(self, time_str: str, message: str, repeat: str = "") -> str:
        dt, parsed_rep = parse_reminder_time(time_str)
        if dt is None:
            return f"Could not understand time '{time_str}'. Please specify e.g. '5:00 PM', '8:30 AM', 'every day at 9 AM', or 'in 20 minutes'."
        rep = (repeat or parsed_rep or "once").strip().lower()
        t_lbl = dt.strftime("%I:%M %p (%b %d)")
        with self._conn() as c:
            cur = c.execute(
                "INSERT INTO scheduled_jobs (kind, label, run_at, repeat, time_label, active) VALUES (?, ?, ?, ?, ?, 1)",
                ("reminder", message.strip(), dt.timestamp(), rep, t_lbl),
            )
            jid = cur.lastrowid
            c.commit()
        return f"SUCCESS: Reminder #{jid} scheduled for **{t_lbl}** ({rep}): \"{message.strip()}\"."

    def list_reminders(self) -> List[Dict]:
        with self._conn() as c:
            rows = c.execute("SELECT id, label, run_at, repeat, time_label FROM scheduled_jobs WHERE active = 1 ORDER BY run_at ASC").fetchall()
        return [{"id": r[0], "label": r[1], "run_at": r[2], "repeat": r[3], "time_label": r[4]} for r in rows]

    def delete_reminder(self, job_id: int) -> str:
        with self._conn() as c:
            c.execute("UPDATE scheduled_jobs SET active = 0 WHERE id = ?", (int(job_id),))
            c.commit()
        return f"Cancelled reminder #{job_id}."

    def _loop(self) -> None:
        while self._running:
            time.sleep(1.0)
            now = time.time()
            try:
                with self._conn() as c:
                    due = c.execute("SELECT id, label, run_at, repeat, time_label FROM scheduled_jobs WHERE active = 1 AND run_at <= ?", (now,)).fetchall()
                    for jid, lbl, run_at, rep, t_lbl in due:
                        if rep == "daily":
                            nxt = datetime.datetime.fromtimestamp(run_at) + datetime.timedelta(days=1)
                            while nxt.timestamp() <= now: nxt += datetime.timedelta(days=1)
                            c.execute("UPDATE scheduled_jobs SET run_at = ?, time_label = ? WHERE id = ?", (nxt.timestamp(), nxt.strftime("%I:%M %p (%b %d)"), jid))
                        else:
                            c.execute("UPDATE scheduled_jobs SET active = 0 WHERE id = ?", (jid,))
                        c.commit()
                        self.on_due({"id": jid, "label": lbl, "repeat": rep, "time_label": t_lbl})
            except Exception:
                continue

###NEXA_FILE:src/subagents.py###
"""
NEXA v5.0 Parallel Sub-Agents & Anti-Gravity Swarm Engine (5 Parallel Specialist Agents + Coordinator!)
- Uses the SAME NVIDIA Nemotron API key & endpoint concurrently via ThreadPoolExecutor(max_workers=5)
- Safe non-GUI tool sandbox for parallel workers (web_search, web_fetch, workspace files, memory, shell) so
  parallel workers NEVER fight over your mouse cursor!
- Coordinator automatically decomposes complex goals into up to 5 orthogonal parallel subtasks and synthesizes!
"""
import concurrent.futures, json, re, threading
from typing import Any, Callable, Dict, List, Optional

SAFE_WORKER_TOOLS = {
    "web_search", "web_fetch", "workspace_create_file", "workspace_read_file",
    "workspace_edit_file", "workspace_list_files", "memory_search", "search_past_chats",
    "get_system_info", "read_clipboard", "run_terminal",
}


class SwarmEngine:
    def __init__(self, brain_ref, tools_ref, abort_event: threading.Event, on_status: Callable[[str, str], None]):
        self.brain = brain_ref
        self.tools = tools_ref
        self.abort_event = abort_event
        self.on_status = on_status

    def _run_worker(self, role: str, task: str, max_steps: int = 5) -> Dict[str, str]:
        if self.abort_event.is_set():
            return {"role": role, "output": "(Aborted by user)"}
        client = self.brain.client
        if not client:
            return {"role": role, "output": "Error: NVIDIA API client not configured."}

        schemas = [s for s in self.tools.get_tool_schemas() if s["function"]["name"] in SAFE_WORKER_TOOLS]
        msgs: List[Dict[str, Any]] = [
            {
                "role": "system",
                "content": (
                    f"You are a focused specialist Sub-Agent ({role}) inside Nexa's Anti-Gravity Swarm (developed by Saad Shareef). "
                    f"Complete your assigned task thoroughly, accurately, and concisely. Use your available tools if needed. "
                    f"Do NOT wrap output in <speak> tags — return crisp structured findings/results for the Coordinator."
                ),
            },
            {"role": "user", "content": task},
        ]

        for _ in range(max_steps):
            if self.abort_event.is_set():
                return {"role": role, "output": "(Aborted by user)"}
            try:
                resp = client.chat.completions.create(
                    model=self.brain.model,
                    messages=msgs,
                    tools=schemas,
                    tool_choice="auto",
                    temperature=0.5,
                    top_p=0.95,
                    max_tokens=4096,
                    extra_body={"chat_template_kwargs": {"enable_thinking": False}},
                )
            except Exception:
                resp = client.chat.completions.create(
                    model=self.brain.model, messages=msgs, tools=schemas, tool_choice="auto", temperature=0.5, max_tokens=4096
                )
            msg = resp.choices[0].message
            tcs = msg.tool_calls or []
            if tcs:
                msgs.append({
                    "role": "assistant",
                    "content": msg.content,
                    "tool_calls": [{"id": tc.id, "type": "function", "function": {"name": tc.function.name, "arguments": tc.function.arguments}} for tc in tcs],
                })
                for tc in tcs:
                    if self.abort_event.is_set(): return {"role": role, "output": "(Aborted)"}
                    fn = tc.function.name
                    if fn not in SAFE_WORKER_TOOLS:
                        out = f"Tool '{fn}' restricted in parallel worker."
                    else:
                        try: args = json.loads(tc.function.arguments or "{}")
                        except Exception: args = {}
                        try: out = self.tools.execute_tool(fn, args).get("text", "Done.")
                        except Exception as e: out = f"Tool error: {e}"
                    msgs.append({"role": "tool", "tool_call_id": tc.id, "name": fn, "content": str(out)[:5000]})
                continue
            return {"role": role, "output": (msg.content or "").strip()[:6000]}
        return {"role": role, "output": "Worker reached step limit."}

    def spawn_subagent(self, role: str, task: str) -> str:
        self.on_status("vision", f"Sub-Agent: {role[:22]}...")
        res = self._run_worker(role or "Specialist", task)
        return f"### Sub-Agent [{res['role']}] Result:\n{res['output']}"

    def launch_swarm(self, goal: str, subtasks: Optional[List[Dict[str, str]]] = None) -> str:
        """Anti-Gravity Swarm: decomposes goal & executes up to 5 parallel specialist sub-agents concurrently!"""
        self.on_status("vision", "Swarm Coordinator planning 5 agents...")
        tasks_list: List[Dict[str, str]] = []

        if subtasks and isinstance(subtasks, list):
            for i, item in enumerate(subtasks[:5]):
                if isinstance(item, dict):
                    tasks_list.append({"role": item.get("role", f"Agent-{i+1}"), "task": item.get("task", str(item))})
                else:
                    tasks_list.append({"role": f"Agent-{i+1}", "task": str(item)})
        else:
            # Coordinator auto-decomposes goal into 5 parallel specialist angles!
            try:
                plan_resp = self.brain.client.chat.completions.create(
                    model=self.brain.model,
                    messages=[
                        {"role": "system", "content": "Decompose the user's goal into 5 independent parallel specialist subtasks. Return ONLY a valid JSON array of objects: [{\"role\":\"...\",\"task\":\"...\"}]."},
                        {"role": "user", "content": goal},
                    ],
                    temperature=0.4,
                    max_tokens=1024,
                    extra_body={"chat_template_kwargs": {"enable_thinking": False}},
                )
                raw = plan_resp.choices[0].message.content or ""
                m = re.search(r"\[[\s\S]*\]", raw)
                if m:
                    parsed = json.loads(m.group(0))
                    for i, it in enumerate(parsed[:5]):
                        tasks_list.append({"role": str(it.get("role", f"Agent-{i+1}")), "task": str(it.get("task", goal))})
            except Exception:
                pass

        if not tasks_list:
            tasks_list = [
                {"role": "Architect", "task": f"Design the overall architecture & plan for: {goal}"},
                {"role": "Researcher", "task": f"Gather key live facts, references, or best practices for: {goal}"},
                {"role": "Builder", "task": f"Draft core implementation / concrete details for: {goal}"},
                {"role": "Edge-Case Reviewer", "task": f"Identify pitfalls, bugs, or missing edge cases for: {goal}"},
                {"role": "Optimizer", "task": f"Propose performance, UX, and polish improvements for: {goal}"},
            ]

        n_agents = len(tasks_list)
        self.on_status("vision", f"Anti-Gravity Swarm: 0/{n_agents} agents done...")
        results = [None] * n_agents
        done_count = 0
        lock = threading.Lock()

        def _exec(idx: int, item: Dict[str, str]):
            nonlocal done_count
            r = self._run_worker(item["role"], item["task"])
            with lock:
                results[idx] = r
                done_count += 1
                self.on_status("vision", f"Anti-Gravity Swarm: {done_count}/{n_agents} agents done...")

        with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:
            futs = [pool.submit(_exec, i, t) for i, t in enumerate(tasks_list)]
            concurrent.futures.wait(futs)

        blocks = [f"### [{r['role']}]\n{r['output']}" for r in results if r]
        return f"Anti-Gravity Swarm Completed ({n_agents} parallel sub-agents for '{goal}'):\n\n" + "\n\n---\n\n".join(blocks)

###NEXA_FILE:src/ui_widgets.py###
"""
NEXA v5.0 Specialized Floating Widgets:
1. LiveSpeakingCaption  : Sleek click-through word-by-word subtitle pill synced LIVE to Edge TTS!
2. FloatingTimerBox     : Cute compact glass countdown box (MM:SS + progress bar + Pause / +1m / Close)
3. ScreenSnipOverlay    : Alt+S quick screen-snip region selector -> sends native high-res crop straight to Nexa!
"""
import time
from typing import Callable, Optional

from PIL import Image
from PySide6.QtCore import QPoint, QRect, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import QBrush, QColor, QImage, QPainter, QPen, QPixmap
from PySide6.QtWidgets import (
    QApplication,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QProgressBar,
    QPushButton,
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

###NEXA_FILE:src/ui_flame.py###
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
            self._draw_edge(p, "top", w, h, c1, 14.0, 2.4, 0.0, int(88 * pulse))
            self._draw_edge(p, "bottom", w, h, c2, 8.0, 2.5, 1.8, int(78 * pulse))
            self._draw_edge(p, "left", w, h, c2, 13.0, 2.3, 3.1, int(84 * pulse))
            self._draw_edge(p, "right", w, h, c1, 13.0, 2.6, 4.4, int(84 * pulse))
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

###NEXA_FILE:src/ui_slime.py###
"""
NEXA v5.0 Cute Compact Mochi-Slime:
- VERTICAL 2-EYE SIDE-BORDER PEEK! Stuck flat vertically onto Left/Right edge showing BOTH cute glossy eyes & blush (NO cut-off half-smile!)
- Drag-and-Drop files/images/PDFs straight onto the slime!
- Crisp transparent frame clear + scroll-wheel resize + 50 FPS lip-sync mouth
"""
import math, random, time
from typing import List, Optional

from PySide6.QtCore import QPoint, QPointF, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QBrush, QColor, QCursor, QPainter, QPainterPath, QPen, QRadialGradient
from PySide6.QtWidgets import QApplication, QMenu, QWidget

from win_utils import exclude_from_capture


STATE_PALETTES = {
    "idle":      (QColor(246, 255, 255, 248), QColor(156, 232, 246, 234), QColor(102, 194, 228, 225)),
    "listening": (QColor(242, 255, 248, 250), QColor(142, 240, 192, 238), QColor(82, 200, 152, 228)),
    "thinking":  (QColor(250, 245, 255, 250), QColor(212, 186, 255, 238), QColor(162, 130, 240, 228)),
    "speaking":  (QColor(255, 246, 252, 250), QColor(166, 230, 255, 240), QColor(126, 178, 248, 228)),
    "working":   (QColor(255, 248, 238, 250), QColor(255, 192, 154, 238), QColor(246, 140, 148, 228)),
    "sleepy":    (QColor(245, 248, 255, 242), QColor(186, 202, 242, 225), QColor(142, 162, 218, 215)),
}


class SlimeOverlay(QWidget):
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

###NEXA_FILE:src/ui_panel.py###
"""
NEXA v5.0 Ground-Up Redesigned Modern Raycast/macOS Glass Panel!
- Crisp CUSTOM-DRAWN VECTOR QPainter icons (ZERO blurry/clipped Windows emojis!):
    [+] New Chat | [History] Saved Chats | [Folder] Workspace | [Brain] Skills & Memory | [Sliders] Settings | [X] Close
- Full Saved Chat History drawer (browse, search, 1-click resume, delete!)
- Skills & Memory Inspector drawer (view SOUL.md, USER.md, MEMORY.md, skills, routines, reminders!)
- Drag-and-Drop files/images + Esc to close cleanly + smooth 8-edge resizing
"""
import datetime, html, threading
from typing import Callable, Dict, List

import markdown as md_lib
from PySide6.QtCore import QPoint, QPointF, QRect, QRectF, QSize, Qt, QUrl, Signal
from PySide6.QtGui import QColor, QIcon, QPainter, QPainterPath, QPen, QPixmap
from PySide6.QtWidgets import (
    QCheckBox,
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
.user { background: qlineargradient(x1:0,y1:0,x2:1,y2:1, stop:0 #2a365c, stop:1 #222b49); border: 1px solid #42548a; margin-left: 34px; }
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
    file_dropped = Signal(str)

    setting_sfx_changed = Signal(bool)
    setting_fast_mode_changed = Signal(bool)
    setting_one_breath_changed = Signal(bool)
    setting_auto_tables_changed = Signal(bool)
    setting_silence_changed = Signal(int)
    setting_wake_sens_changed = Signal(float)
    setting_slime_scale_changed = Signal(float)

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
        b_stp = self._icon_btn("stop", "Stop (F12)", self.request_stop.emit, "#fda4af", 31)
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

        self.chk_fast = QCheckBox("Ultra-Fast Mode (lowest latency)"); self.chk_fast.toggled.connect(self.setting_fast_mode_changed.emit); tl.addWidget(self.chk_fast)
        self.chk_tables = QCheckBox("Auto-open panel ONLY for Tables / Code"); self.chk_tables.toggled.connect(self.setting_auto_tables_changed.emit); tl.addWidget(self.chk_tables)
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
        qb.addWidget(b_br); qb.addWidget(b_hd); tl.addLayout(qb)
        tl.addStretch()
        foot = QLabel("NEXA v5.0  •  Developed by Saad Shareef"); foot.setStyleSheet("color:#64748b; font-size:10px;"); foot.setAlignment(Qt.AlignCenter)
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
        for w, v in ((self.chk_fast, cfg.get("fast_mode", True)), (self.chk_tables, cfg.get("auto_open_tables", True)), (self.chk_onebreath, cfg.get("one_breath_mode", False)), (self.chk_sfx, cfg.get("sfx_enabled", True))):
            w.blockSignals(True); w.setChecked(bool(v)); w.blockSignals(False)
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

    def set_live_caption(self, text: str) -> None: self.lbl_live.setText(text or "Say 'Hey Nexa' or type below...")
    def append_thinking_delta(self, d: str) -> None:
        self._live_think_buf += d; self.lbl_live.setText(f"Thinking silently: ...{self._live_think_buf[-80:].replace(chr(10), ' ')}")
    def reset_live_thinking(self) -> None: self._live_think_buf = ""
    def add_user_message(self, text: str) -> None: self._entries.append({"role": "user", "text": text}); self._render_all()
    def add_tool_log(self, fn: str, args: str) -> None: self._entries.append({"role": "tool", "text": f"{fn}: {args}"}); self._render_all()
    def add_nexa_message(self, md: str, thinking: str = "") -> None: self._entries.append({"role": "nexa", "md": md, "thinking": thinking}); self._render_all()

    def prompt_approval_ui(self, cmd: str) -> None:
        self._approval_event.clear(); self._approval_result = False
        self.lbl_approval.setText(f"⚠ Allow terminal command?\n{cmd}")
        self.pages.setCurrentIndex(0); self.approval_box.show(); self.show(); self.raise_()

    def wait_for_approval(self, timeout: float = 60.0) -> bool:
        self._approval_event.wait(timeout); return self._approval_result

    def _resolve_approval(self, allow: bool) -> None:
        self._approval_result = allow; self.approval_box.hide(); self._approval_event.set()

    def _submit(self) -> None:
        txt = self.input_box.text().strip()
        if not txt: return
        self.input_box.clear(); self.send_message.emit(txt)

    def _on_anchor_clicked(self, url: QUrl) -> None:
        s = url.toString()
        if s.startswith("think://"):
            self._expanded_thinks.symmetric_difference_update({int(s.split("think://")[1])}); self._render_all()

    def _render_all(self) -> None:
        blocks = []
        for idx, e in enumerate(self._entries[-90:]):
            r = e["role"]
            if r == "user": blocks.append(f'<div class="msg user"><div class="sender">Saad</div>{html.escape(e["text"]).replace(chr(10), "<br>")}</div>')
            elif r == "tool": blocks.append(f'<div class="tool">✦ {html.escape(e["text"])}</div>')
            elif r == "nexa":
                th_h = ""
                th = e.get("thinking", "").strip()
                if th:
                    th_h = (f'<a class="think-link" href="think://{idx}">▾ Hide thoughts</a><div class="think-box">{html.escape(th)}</div>'
                            if idx in self._expanded_thinks else f'<a class="think-link" href="think://{idx}">▸ Thoughts ({len(th)} chars)</a><br>')
                body = md_lib.markdown(e.get("md", ""), extensions=["tables", "fenced_code", "nl2br"])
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

###NEXA_FILE:src/nexa_aop_daemon.py###
"""
NEXA v5.0 Far-Field & Low-Voice 70-80% Fuzzy EcoQoS AOP Wake Daemon!
- 85 Hz single-pole IIR high-pass filter removes desk/AC/fan hum BEFORE boosting!
- High-dynamic-range soft-knee Far-Field AGC (up to 22x gain!) catches quiet & distant voices reliably!
- 500ms pre-roll + 14 fuzzy BPE variants + Apple-style Dual-Pass Second-Chance relaxed stream!
"""
import collections, json, queue, socket, sys, threading, time
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))
from win_utils import enable_eco_qos


class NexaAOPDaemon:
    def __init__(self):
        p = ROOT_DIR / "config.json"
        self.cfg = json.loads(p.read_text("utf-8")) if p.exists() else {}
        self.wake_port = int(self.cfg.get("aop_udp_wake_port", 8767))
        self.ctrl_port = int(self.cfg.get("aop_udp_ctrl_port", 8766))
        self.sensitivity = float(self.cfg.get("wake_sensitivity", 0.72))
        self.sample_rate = 16000; self.frame_size = 160  # 10ms frames
        self.running = True; self.muted_for_tts = False; self.paused_for_stt = False
        self.paused_for_one_breath = bool(self.cfg.get("one_breath_mode", False))
        self.reload_requested = False

        self.ring_buffer = collections.deque(maxlen=52)  # 520ms pre-roll
        self.noise_floor = 0.0012
        self.speech_peak = 0.045
        self.last_wake_ts = 0.0
        self.second_chance_until = 0.0

    def _sens_to_params(self):
        s = max(0.0, min(1.0, self.sensitivity))
        score = round(1.90 + s * 1.45, 2)      # default 0.72 -> 2.94
        thresh = round(0.25 - s * 0.15, 3)     # default 0.72 -> 0.142
        return score, thresh

    def _start_ctrl_listener(self) -> None:
        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try: sock.bind(("127.0.0.1", self.ctrl_port)); sock.settimeout(0.8)
            except Exception: return
            while self.running:
                try:
                    data, _ = sock.recvfrom(1024)
                    msg = json.loads(data.decode("utf-8", errors="ignore")); cmd = msg.get("cmd")
                    if cmd == "tts_start": self.muted_for_tts = True
                    elif cmd == "tts_stop": self.muted_for_tts = False
                    elif cmd == "stt_start": self.paused_for_stt = True
                    elif cmd == "stt_stop": self.paused_for_stt = False
                    elif cmd == "one_breath": self.paused_for_one_breath = bool(msg.get("enabled", False))
                    elif cmd == "set_sensitivity": self.sensitivity = float(msg.get("value", 0.72)); self.reload_requested = True
                    elif cmd == "shutdown": self.running = False; break
                except socket.timeout: continue
                except Exception: continue
            sock.close()
        threading.Thread(target=loop, daemon=True).start()

    def _emit_wake(self, keyword: str, pass_name: str = "primary") -> None:
        now = time.time()
        if now - self.last_wake_ts < 1.55: return
        self.last_wake_ts = now
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(json.dumps({"event": "wake", "keyword": keyword, "pass": pass_name, "ts": now}).encode("utf-8"), ("127.0.0.1", self.wake_port))
            sock.close()
        except Exception: pass
        print(f"[AOP v5] Far-Field Wake ({pass_name}): {keyword}", flush=True)

    def _find_model(self, folder: Path, pat: str, fb: str) -> Path:
        hits = sorted(folder.glob(pat)) or sorted(folder.glob(fb))
        if hits: return hits[0]
        raise FileNotFoundError(f"Missing {pat} in {folder}")

    def _build_spotters(self, sherpa_onnx, kws_dir: Path, kw_file: Path):
        enc = str(self._find_model(kws_dir, "encoder*.int8.onnx", "encoder*.onnx"))
        dec = str(self._find_model(kws_dir, "decoder*.onnx", "decoder*.int8.onnx"))
        joi = str(self._find_model(kws_dir, "joiner*.int8.onnx", "joiner*.onnx"))
        tok = str(kws_dir / "tokens.txt")
        score, thresh = self._sens_to_params()
        print(f"[AOP v5] Far-Field KWS tuned (score={score}, thresh={thresh}, paths=10)", flush=True)
        k1 = sherpa_onnx.KeywordSpotter(tokens=tok, encoder=enc, decoder=dec, joiner=joi, num_threads=1, max_active_paths=10, keywords_file=str(kw_file), keywords_score=score, keywords_threshold=thresh, provider="cpu")
        # Relaxed second-chance spotter for very quiet / far-field voices!
        k2 = sherpa_onnx.KeywordSpotter(tokens=tok, encoder=enc, decoder=dec, joiner=joi, num_threads=1, max_active_paths=10, keywords_file=str(kw_file), keywords_score=round(score + 0.35, 2), keywords_threshold=max(0.09, round(thresh - 0.035, 3)), provider="cpu")
        return k1, k2

    def run(self) -> None:
        eco_ok = enable_eco_qos()
        print(f"[AOP v5] Started Far-Field Engine (EcoQoS: {eco_ok})", flush=True)
        self._start_ctrl_listener()
        try:
            import numpy as np, sounddevice as sd, sherpa_onnx
        except Exception as e:
            print(f"[AOP v5] Dependency error: {e}", flush=True); return

        kws_dir, kw_file = ROOT_DIR / "models" / "kws", ROOT_DIR / "models" / "keywords.txt"
        if not (kws_dir.exists() and kw_file.exists()): return

        k1, k2 = self._build_spotters(sherpa_onnx, kws_dir, kw_file)
        st1, st2 = k1.create_stream(), k2.create_stream()
        audio_q: queue.Queue = queue.Queue(maxsize=260)
        active_speech, last_loud_ts, dirty = False, 0.0, False
        hp_prev_x, hp_prev_y = 0.0, 0.0  # 85Hz high-pass state

        def cb(indata, frames, ti, st):
            if not self.running: return
            try: audio_q.put_nowait(indata[:, 0].copy())
            except queue.Full:
                try: audio_q.get_nowait(); audio_q.put_nowait(indata[:, 0].copy())
                except Exception: pass

        try:
            with sd.InputStream(samplerate=self.sample_rate, channels=1, dtype="float32", blocksize=self.frame_size, callback=cb):
                while self.running:
                    if self.reload_requested:
                        self.reload_requested = False
                        try:
                            k1, k2 = self._build_spotters(sherpa_onnx, kws_dir, kw_file)
                            st1, st2 = k1.create_stream(), k2.create_stream(); dirty = False
                        except Exception: pass
                    try: chunk = audio_q.get(timeout=0.35)
                    except queue.Empty: continue

                    if self.muted_for_tts or self.paused_for_stt or self.paused_for_one_breath:
                        self.ring_buffer.clear()
                        if dirty: k1.reset_stream(st1); k2.reset_stream(st2); dirty = False
                        active_speech = False; continue

                    # 85Hz High-Pass Filter removes AC/fan rumble cleanly BEFORE far-field AGC boost!
                    c0 = chunk - float(np.mean(chunk))
                    hp = np.empty_like(c0)
                    a = 0.967
                    px, py = hp_prev_x, hp_prev_y
                    for idx_s in range(len(c0)):
                        x_v = float(c0[idx_s])
                        py = a * (py + x_v - px); px = x_v; hp[idx_s] = py
                    hp_prev_x, hp_prev_y = px, py

                    now = time.time()
                    rms = float(np.sqrt(np.mean(hp * hp)) + 1e-9)
                    gate = max(0.00085, self.noise_floor * 1.48)

                    # Far-Field High-Dynamic-Range Soft-Knee AGC (up to 22x gain for quiet/far voices!)
                    if rms >= gate:
                        self.speech_peak = 0.92 * self.speech_peak + 0.08 * rms
                        gain = min(22.0, max(1.0, 0.18 / max(0.006, self.speech_peak)))
                    else:
                        gain = min(4.0, max(1.0, 0.08 / max(0.015, self.speech_peak)))
                    norm = np.tanh(hp * gain * 1.15).astype(np.float32)  # Soft-knee limiter (zero hard clipping!)
                    self.ring_buffer.append(norm)

                    if rms >= gate:
                        last_loud_ts = now
                        if not active_speech:
                            active_speech = True
                            pre = list(self.ring_buffer)[-48:-1]
                            if pre:
                                pre_a = np.concatenate(pre)
                                st1.accept_waveform(self.sample_rate, pre_a)
                                if now < self.second_chance_until or rms < 0.014:
                                    st2.accept_waveform(self.sample_rate, pre_a)
                    else:
                        if not active_speech:
                            self.noise_floor = 0.990 * self.noise_floor + 0.010 * rms
                            continue
                        if now - last_loud_ts > 0.85:
                            active_speech = False
                            self.second_chance_until = now + 2.6  # Open Apple-style Second-Chance window!
                            if dirty: k1.reset_stream(st1); k2.reset_stream(st2); dirty = False
                            continue

                    st1.accept_waveform(self.sample_rate, norm); dirty = True
                    while k1.is_ready(st1): k1.decode_stream(st1)
                    r1 = k1.get_result(st1)
                    if r1:
                        k1.reset_stream(st1); k2.reset_stream(st2); dirty = False; active_speech = False
                        self.ring_buffer.clear(); self._emit_wake(r1, "primary"); continue

                    # Second-Chance Far-Field Pass for low/distant voice!
                    if now < self.second_chance_until or rms < 0.014:
                        st2.accept_waveform(self.sample_rate, norm)
                        while k2.is_ready(st2): k2.decode_stream(st2)
                        r2 = k2.get_result(st2)
                        if r2:
                            k1.reset_stream(st1); k2.reset_stream(st2); dirty = False; active_speech = False
                            self.ring_buffer.clear(); self.second_chance_until = 0.0
                            self._emit_wake(r2, "far_field"); continue
        except Exception as e:
            print(f"[AOP v5] Mic stream error: {e}", flush=True)


if __name__ == "__main__":
    NexaAOPDaemon().run()

###NEXA_FILE:src/voice_engine.py###
"""
Voice Engine v5.0:
- Emits live on_speaking_chunk(text, duration_sec) the exact millisecond each PCM chunk plays -> synced word-by-word Live Captions!
- Hidden background Web Speech Bridge + Streaming Edge TTS (en-US-AvaNeural locked) + Cozy DSP SFX
"""
import asyncio, json, math, os, queue, re, shutil, socket, subprocess, threading, time
from pathlib import Path
from typing import Callable, Optional, Tuple

import numpy as np
from aiohttp import web

from win_utils import find_windows_by_title, is_window_visible, set_window_visible

ROOT_DIR = Path(__file__).resolve().parent.parent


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

        self._loop: Optional[asyncio.AbstractEventLoop] = None; self._ws_clients = set(); self._bridge_proc = None; self._running = True
        self._session_counter = 0; self._active_session = 0; self._stop_event = threading.Event(); self._speaking = False
        self._text_q: queue.Queue = queue.Queue(); self._pcm_q: queue.Queue = queue.Queue(maxsize=8)
        self._sfx_cache = self._build_sfx_bank(); self._last_glide_sfx = 0.0

    def start(self) -> None:
        threading.Thread(target=self._run_server_thread, daemon=True).start()
        threading.Thread(target=self._tts_prefetch_worker, daemon=True).start()
        threading.Thread(target=self._tts_playback_worker, daemon=True).start()

    def stop(self) -> None:
        self._running = False; self.stop_speaking(); self._text_q.put(None); self._pcm_q.put(None)
        if self._bridge_proc and self._bridge_proc.poll() is None:
            try: self._bridge_proc.terminate()
            except Exception: pass
        if self._loop and self._loop.is_running(): self._loop.call_soon_threadsafe(self._loop.stop)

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
        try: loop.run_until_complete(self._start_aiohttp()); loop.run_forever()
        except Exception as e: print(f"[VoiceEngine] Bridge server error: {e}", flush=True)

    async def _start_aiohttp(self) -> None:
        app = web.Application()
        app.router.add_get("/stt-bridge", self._handle_bridge_page); app.router.add_get("/ws/stt", self._handle_ws)
        r = web.AppRunner(app); await r.setup(); await web.TCPSite(r, "127.0.0.1", self.port).start()

    async def _handle_bridge_page(self, request):
        return web.Response(text=(ROOT_DIR / "src" / "web_stt_bridge.html").read_text("utf-8"), content_type="text/html", headers={"Cache-Control": "no-store, no-cache, must-revalidate, max-age=0"})

    async def _handle_ws(self, request):
        ws = web.WebSocketResponse(); await ws.prepare(request)
        self._ws_clients.add(ws); self.on_bridge_status(True)
        try:
            await ws.send_str(json.dumps({"cmd": "config", "silence_ms": self.silence_ms, "one_breath": self.one_breath_mode}))
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try: data = json.loads(msg.data)
                    except Exception: continue
                    t = data.get("type")
                    if t == "hello" and data.get("engine") != "web_speech_v4":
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

    def _hide_bridge_loop(self) -> None:
        for _ in range(45):
            if not self._running: return
            hs = find_windows_by_title("Nexa Voice Bridge")
            if hs:
                for h in hs: set_window_visible(h, False)
                return
            time.sleep(0.15)

    def show_bridge_window(self) -> None:
        hs = find_windows_by_title("Nexa Voice Bridge")
        if hs:
            for h in hs: set_window_visible(h, True, move_onscreen=True)
        else: self.open_browser_bridge(hidden=False)

    def toggle_bridge_window(self) -> None:
        hs = find_windows_by_title("Nexa Voice Bridge")
        if not hs: self.open_browser_bridge(hidden=False); return
        vis = any(is_window_visible(h) for h in hs)
        for h in hs: set_window_visible(h, not vis, move_onscreen=(not vis))

    def open_browser_bridge(self, hidden: bool = True) -> None:
        if self._ws_clients:
            if not hidden: self.show_bridge_window()
            return
        url = f"http://127.0.0.1:{self.port}/stt-bridge"
        pdir = ROOT_DIR / ".voice_profile"; self._preseed_mic(pdir)
        for exe in [r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe", r"C:\Program Files\Microsoft\Edge\Application\msedge.exe", r"C:\Program Files\Google\Chrome\Application\chrome.exe", r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe", shutil.which("msedge"), shutil.which("chrome")]:
            if exe and os.path.exists(exe):
                args = [exe, f"--app={url}", f"--user-data-dir={pdir}", "--use-fake-ui-for-media-stream", "--autoplay-policy=no-user-gesture-required", "--disable-background-timer-throttling", "--disable-renderer-backgrounding", "--disable-backgrounding-occluded-windows", "--no-first-run", "--no-default-browser-check", "--window-size=364,290"]
                if hidden: args.append("--window-position=-32000,-32000")
                try:
                    self._bridge_proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    if hidden: threading.Thread(target=self._hide_bridge_loop, daemon=True).start()
                    return
                except Exception: pass
        try: os.startfile(url)
        except Exception: pass

    def trigger_listen(self) -> bool:
        if not self._ws_clients: self.open_browser_bridge(hidden=True); return False
        self.stop_speaking()
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms})), self._loop)
        return True

    def stop_listen(self) -> None:
        self.notify_aop("stt_stop")
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "stop"})), self._loop)

    async def _broadcast(self, payload: str) -> None:
        for ws in list(self._ws_clients):
            try: await ws.send_str(payload)
            except Exception: self._ws_clients.discard(ws)

    def begin_stream_session(self) -> int:
        self.stop_speaking(); self._session_counter += 1; self._active_session = self._session_counter
        self._stop_event.clear(); return self._active_session

    def enqueue_stream_chunk(self, text: str, session_id: int) -> None:
        clean = sanitize_spoken_chunk(text)
        if clean and session_id == self._active_session: self._text_q.put((session_id, clean))

    def end_stream_session(self, session_id: int) -> None:
        if session_id == self._active_session: self._text_q.put((session_id, "__END__"))

    def speak(self, text: str) -> None:
        clean = sanitize_spoken_chunk(text)
        if not clean: return
        sid = self.begin_stream_session()
        for p in [x.strip() for x in re.split(r"(?<=[.!?])\s+", clean) if x.strip()]:
            self.enqueue_stream_chunk(p, sid)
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
            except Exception as e:
                print(f"[VoiceEngine] Stream TTS warning: {e}", flush=True)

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
                        # Emit exact chunk text + exact audio duration right as speech starts -> synced live word-by-word captions!
                        dur_sec = max(0.3, len(cur) / float(sr))
                        if cur_txt: self.on_speaking_chunk(cur_txt, dur_sec)
                        for i in range(0, len(cur), block):
                            if sid != self._active_session or self._stop_event.is_set(): break
                            f = cur[i : i + block]
                            if len(f) < block:
                                pad = np.zeros(block, dtype=np.float32); pad[: len(f)] = f; f = pad
                            self.on_mouth_level(min(1.0, max(0.0, (float(np.sqrt(np.mean(f * f))) - 0.010) * 5.6)))
                            stream.write(f.reshape(-1, 1))
                        if sid != self._active_session or self._stop_event.is_set(): break
                        try:
                            nxt = self._pcm_q.get(timeout=4.0)
                            if nxt is None or nxt[0] != sid or nxt[1] is None: break
                            cur, cur_txt = nxt[1], nxt[2]
                        except queue.Empty: break
            except Exception as e:
                print(f"[VoiceEngine] Playback error: {e}", flush=True)
            finally:
                self._speaking = False; self.on_mouth_level(0.0); self.on_tts_state(False)
                time.sleep(0.14); self.notify_aop("tts_stop")

###NEXA_FILE:src/tools_pc.py###
"""
NEXA v5.0 Complete Autonomous PC, Vision Crop, Swarm, Memory, Skills, Timers, Crons, Routines & Undo Tool Suite!
- Real OS Cute Squishy Mochi Hardware Cursor Skin (NO chasing overlay, NO trailing rays!)
- High-Res Uncompressed crop_screen() with 2x-3x LANCZOS sharpening + 0..1000 sub-grid + local UIA scan
- Parallel Sub-Agents (spawn_subagent) + 5-Agent Anti-Gravity Swarm Coordinator (launch_swarm)
- Hermes + OpenClaw Local Vector RAG Memory + Self-Improving Skills + Universal Link/File SKILL.md Converter
- Floating Timers, Silent AM/PM Cron Reminders, Voice Macro Routines, Workspace Auto-Snapshots Undo
- Master & Per-App Volume, Window Snapping, Full Clipboard Suite, Free DuckDuckGo Search & web_fetch
"""
import base64, collections, ctypes, datetime, inspect, io, json, math, os, re, shutil, subprocess, threading, time, urllib.parse, urllib.request, webbrowser
from ctypes import wintypes
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss, pyautogui, pyperclip
from PIL import Image, ImageDraw, ImageEnhance, ImageFont, ImageGrab

from win_utils import (
    activate_ai_cursor,
    adjust_system_volume,
    get_physical_screen_size,
    get_system_stats,
    get_system_volume,
    list_audio_apps,
    media_action,
    restore_system_cursor,
    send_unicode_text,
    set_app_volume,
    set_system_mute,
    set_system_volume,
    snap_window,
)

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
        memory_sys,
        skills_mgr,
        scheduler,
        on_status: Callable[[str, str], None],
        on_click_effect: Callable[[int, int, str], None],
        on_drag_line: Callable[[bool, int, int, int, int], None],
        on_capture_flash: Callable[[], None],
        on_sfx: Callable[[str], None],
        on_prepare_capture: Callable[[bool], None],
        on_request_approval: Callable[[str], bool],
        on_spawn_timer: Callable[[int, str], None],
        on_dock_slime: Callable[[str], None],
        abort_event: threading.Event,
    ):
        self.root_dir = Path(root_dir)
        self.workspace_dir = self.root_dir / "NexaWorkspace"
        self.snapshot_dir = self.workspace_dir / ".snapshots"
        self.workspace_dir.mkdir(parents=True, exist_ok=True)
        self.snapshot_dir.mkdir(parents=True, exist_ok=True)
        self.cursor_path = self.root_dir / "assets" / "nexa_squishy.cur"

        self.memory = memory_sys
        self.skills = skills_mgr
        self.scheduler = scheduler
        self.brain = None
        self.swarm = None

        self.on_status = on_status
        self.on_click_effect = on_click_effect
        self.on_drag_line = on_drag_line
        self.on_capture_flash = on_capture_flash
        self.on_sfx = on_sfx
        self.on_prepare_capture = on_prepare_capture
        self.on_request_approval = on_request_approval
        self.on_spawn_timer = on_spawn_timer
        self.on_dock_slime = on_dock_slime
        self.abort_event = abort_event

        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        self.clipboard_history: collections.deque = collections.deque(maxlen=10)
        pw, ph = get_physical_screen_size()
        self._screen_w, self._screen_h, self._mon_left, self._mon_top = pw, ph, 0, 0

    def attach_brain_and_swarm(self, brain, swarm) -> None:
        self.brain = brain
        self.swarm = swarm

    def record_clipboard_snapshot(self, text: str) -> None:
        s = (text or "").strip()
        if s and (not self.clipboard_history or self.clipboard_history[0] != s):
            self.clipboard_history.appendleft(s)

    def _check_abort(self) -> None:
        if self.abort_event.is_set(): raise RuntimeError("Action aborted by user (F12).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        return (int(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w),
                int(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h))

    def _bezier_move(self, tx: int, ty: int, duration: float = 0.14, drag_origin=None) -> None:
        # Activate REAL OS Cute Squishy Mochi Cursor Skin (ZERO laggy follow overlay!)
        activate_ai_cursor(self.cursor_path)
        sx, sy = pyautogui.position()
        dist = math.hypot(tx - sx, ty - sy)
        if dist > 130: self.on_sfx("glide")
        if dist < 4: return
        steps = max(8, min(18, int(dist / 55) + 8))
        ctrl_x, ctrl_y = (sx + tx) / 2.0 + (ty - sy) * 0.06, (sy + ty) / 2.0 - (tx - sx) * 0.06
        dt = max(0.005, duration / steps)
        for i in range(1, steps + 1):
            self._check_abort()
            e = 1 - (1 - i / steps) ** 2
            x = int((1 - e) ** 2 * sx + 2 * (1 - e) * e * ctrl_x + (e ** 2) * tx)
            y = int((1 - e) ** 2 * sy + 2 * (1 - e) * e * ctrl_y + (e ** 2) * ty)
            pyautogui.moveTo(x, y, _pause=False)
            if drag_origin: self.on_drag_line(True, drag_origin[0], drag_origin[1], x, y)
            time.sleep(dt)
        pyautogui.moveTo(tx, ty, _pause=False)

    def _collect_uia_elements(self, max_elements: int = 75, time_budget: float = 0.48, bounds: Optional[Tuple[int, int, int, int]] = None):
        elements, tb_count, deadline = [], 0, time.time() + time_budget
        bx1, by1, bx2, by2 = bounds if bounds else (self._mon_left - 2, self._mon_top - 2, self._mon_left + self._screen_w + 2, self._mon_top + self._screen_h + 2)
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
                except Exception: pass
                for root, max_d, is_tb in roots:
                    if not root or time.time() > deadline or len(elements) >= max_elements: break
                    stack = [(root, 0)]
                    while stack and time.time() < deadline and len(elements) < max_elements:
                        ctrl, d = stack.pop()
                        if d > max_d: continue
                        try:
                            ct, r = ctrl.ControlTypeName, ctrl.BoundingRectangle
                            if r and r.width() >= 8 and r.height() >= 8 and r.left >= bx1 and r.top >= by1 and r.right <= bx2 and r.bottom <= by2 and ct in target_types:
                                cx, cy = (r.left + r.right) // 2, (r.top + r.bottom) // 2
                                if (cx // 10, cy // 10) not in seen:
                                    seen.add((cx // 10, cy // 10))
                                    if is_tb: tb_count += 1
                                    elements.append({"name": (ctrl.Name or "").strip().replace("\n", " ")[:44] or ct.replace("Control", ""), "type": ("Taskbar " if is_tb else "") + ct.replace("Control", ""), "cx": cx, "cy": cy, "bbox": [r.left, r.top, r.right, r.bottom]})
                            for ch in reversed((ctrl.GetChildren() or [])[:45]): stack.append((ch, d + 1))
                        except Exception: continue
        except Exception: pass
        return elements, tb_count

    def capture_clean_pil(self) -> Image.Image:
        """Capture 100% uncompressed full physical desktop (with bottom taskbar, zero Nexa UI!)."""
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

    # =========================================================================
    # HIGH-RES VISION & CROPPING
    # =========================================================================
    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Reading screen..."); self.on_sfx("capture")
        img = self.capture_clean_pil()
        self.on_capture_flash(); self._som_elements = {}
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
        return {"text": f"FRESH full-screen capture ({self._screen_w}x{self._screen_h}, taskbar included). {len(lines)} UI elements ({tb_count} on taskbar). For tiny icons/text/video buttons, call crop_screen(x1,y1,x2,y2)!\n" + ("\n".join(lines[:75]) or "Use 0..1000 coords."), "image_b64": self.encode_pil_b64(annotated)}

    def crop_screen(self, x1: float, y1: float, x2: float, y2: float, upscale: int = 2, show_grid: bool = True) -> Dict[str, Any]:
        """High-Resolution Uncompressed Native Crop + 2x-3x LANCZOS Sharpening + Local UIA + 0..1000 Grid!"""
        self._check_abort(); self.on_status("vision", "High-res cropping..."); self.on_sfx("capture")
        if self._last_raw_image is None: self.capture_clean_pil()
        img = self._last_raw_image; w, h = img.size
        nx1, ny1 = max(0.0, min(990.0, float(x1))), max(0.0, min(990.0, float(y1)))
        nx2, ny2 = max(nx1 + 10.0, min(1000.0, float(x2))), max(ny1 + 10.0, min(1000.0, float(y2)))
        px1, py1, px2, py2 = int((nx1 / 1000.0) * w), int((ny1 / 1000.0) * h), int((nx2 / 1000.0) * w), int((ny2 / 1000.0) * h)

        crop = img.crop((px1, py1, px2, py2))
        mult = max(1, min(3, int(upscale or 2)))
        zw, zh = min(1400, crop.width * mult), min(1050, crop.height * mult)
        hi = crop.resize((zw, zh), Image.Resampling.LANCZOS)
        hi = ImageEnhance.Sharpness(hi).enhance(1.35)
        draw = ImageDraw.Draw(hi)
        try: font = ImageFont.truetype("arial.ttf", 13)
        except Exception: font = ImageFont.load_default()

        # Re-scan UIA inside this exact cropped region for razor-accurate sub-elements!
        sub_els, _ = self._collect_uia_elements(max_elements=30, time_budget=0.30, bounds=(self._mon_left + px1 - 4, self._mon_top + py1 - 4, self._mon_left + px2 + 4, self._mon_top + py2 + 4))
        base_id = (max(self._som_elements.keys()) + 1) if self._som_elements else 1
        sx_r, sy_r = zw / max(1, crop.width), zh / max(1, crop.height)
        sub_lines = []
        for offset, el in enumerate(sub_els):
            mid = base_id + offset
            self._som_elements[mid] = el
            l, t, r, b = el["bbox"]
            rl, rt = int((l - self._mon_left - px1) * sx_r), int((t - self._mon_top - py1) * sy_r)
            rr, rb = int((r - self._mon_left - px1) * sx_r), int((b - self._mon_top - py1) * sy_r)
            draw.rectangle([rl, rt, rr, rb], outline=(86, 240, 195), width=2)
            draw.rectangle([max(0, rl), max(0, rt - 16), max(0, rl) + len(str(mid)) * 8 + 8, max(0, rt)], fill=(12, 20, 36), outline=(86, 240, 195))
            draw.text((max(0, rl) + 4, max(0, rt - 15)), str(mid), fill=(255, 255, 255), font=font)
            sub_lines.append(f"[{mid}] {el['type']} \"{el['name']}\" @ ({int(((el['cx']-self._mon_left)/w)*1000)},{int(((el['cy']-self._mon_top)/h)*1000)})")

        if show_grid:
            for i in range(1, 5):
                gx, gy = int(zw * i / 5), int(zh * i / 5)
                draw.line([(gx, 0), (gx, zh)], fill=(0, 220, 255), width=1)
                draw.line([(0, gy), (zw, gy)], fill=(0, 220, 255), width=1)
                draw.text((gx + 3, 4), f"x={int(nx1 + (nx2 - nx1) * i / 5)}", fill=(255, 240, 110), font=font)
                draw.text((4, gy + 3), f"y={int(ny1 + (ny2 - ny1) * i / 5)}", fill=(255, 240, 110), font=font)

        return {
            "text": f"HIGH-RES CROP [{int(nx1)},{int(ny1)}]..[{int(nx2)},{int(ny2)}] ({zw}x{zh} sharp). Global 0..1000 grid overlaid.\n" + ("\n".join(sub_lines) if sub_lines else "Use exact global x,y from grid labels to click!"),
            "image_b64": self.encode_pil_b64(hi, max_width=1400, quality=90),
        }

    # Alias zoom_region -> crop_screen cleanly
    def zoom_region(self, x1: float, y1: float, x2: float, y2: float) -> Dict[str, Any]:
        return self.crop_screen(x1, y1, x2, y2, upscale=2, show_grid=True)

    # =========================================================================
    # PARALLEL SUB-AGENTS & 5-AGENT ANTI-GRAVITY SWARM
    # =========================================================================
    def spawn_subagent(self, role: str, task: str) -> str:
        self._check_abort()
        if not self.swarm: return "Swarm engine unavailable."
        return self.swarm.spawn_subagent(role, task)

    def launch_swarm(self, goal: str, subtasks: Optional[List[Dict[str, str]]] = None) -> str:
        self._check_abort()
        if not self.swarm: return "Swarm engine unavailable."
        return self.swarm.launch_swarm(goal, subtasks)

    # =========================================================================
    # HERMES/OPENCLAW MEMORY, SELF-IMPROVING SKILLS, TIMERS, CRONS & ROUTINES
    # =========================================================================
    def memory_save(self, tier: str = "long_term", content: str = "", category: str = "general") -> str:
        return self.memory.save_memory(tier=tier, content=content, category=category)

    def memory_search(self, query: str = "", k: int = 5) -> str:
        hits = self.memory.hybrid_search(query, k=max(1, min(12, int(k or 5))))
        return "\n".join(f"- [#{h['id']} {h['tier']}/{h['category']} score={h['score']}] {h['content']}" for h in hits) if hits else "No matching memories."

    def memory_forget(self, query_or_id: str) -> str:
        return self.memory.forget_memory(query_or_id)

    def memory_read_file(self, name: str = "MEMORY.md") -> str:
        return self.memory.read_memory_file(name)

    def search_past_chats(self, query: str = "") -> str:
        return self.memory.search_past_chats(query)

    def list_skills(self) -> str:
        items = self.skills.list_skills()
        return "\n".join(f"- **{s['slug']}**: {s['description']}" for s in items) if items else "No skills installed."

    def load_skill(self, name: str) -> str:
        return self.skills.load_skill(name)

    def skill_manage(self, action: str, name: str, description: str = "", content: str = "", old_string: str = "", new_string: str = "") -> str:
        self.on_status("terminal", f"Skill {action}: {name}")
        return self.skills.skill_manage(action=action, name=name, description=description, content=content, old_string=old_string, new_string=new_string)

    def install_skill_from_source(self, source: str, skill_name: str = "") -> str:
        """Accepts ANY link or local file -> auto-converts to structured SKILL.md inside skills/<topic-slug>/SKILL.md!"""
        self._check_abort(); self.on_status("vision", "Installing skill...")
        fmt_fn = self.brain.format_as_skill_md if self.brain else None
        return self.skills.install_skill_from_source(source=source, skill_name=skill_name, llm_formatter=fmt_fn)

    def set_timer(self, minutes: float = 0, seconds: float = 0, label: str = "Timer") -> str:
        total = int(round(float(minutes or 0) * 60 + float(seconds or 0)))
        if total <= 0: return "Please specify a positive duration for the timer."
        self.on_spawn_timer(total, label or "Timer")
        m, s = divmod(total, 60)
        return f"SUCCESS: Started floating countdown timer '{label}' for {m}m {s}s."

    def add_reminder(self, time_str: str, message: str, repeat: str = "") -> str:
        return self.scheduler.add_reminder(time_str=time_str, message=message, repeat=repeat)

    def list_reminders(self) -> str:
        items = self.scheduler.list_reminders()
        return "\n".join(f"- [#{r['id']}] {r['time_label']} ({r['repeat']}): {r['label']}" for r in items) if items else "No active reminders."

    def delete_reminder(self, job_id: int) -> str:
        return self.scheduler.delete_reminder(int(job_id))

    def create_routine(self, name: str, steps: List[Dict[str, Any]], description: str = "") -> str:
        return self.memory.save_routine(name=name, steps=steps, description=description)

    def list_routines(self) -> str:
        data = self.memory.list_routines()
        return "\n".join(f"- **{v['name']}** ({len(v['steps'])} steps): {v.get('description', '')}" for v in data.values()) if data else "No voice macro routines saved."

    def delete_routine(self, name: str) -> str:
        return self.memory.delete_routine(name)

    def run_routine(self, name: str) -> str:
        r = self.memory.match_routine(name)
        if not r: return f"Routine '{name}' not found."
        logs = []
        for st in r.get("steps", []):
            tool_n = st.get("tool") or st.get("action")
            args = st.get("args") or {}
            if tool_n:
                logs.append(self.execute_tool(tool_n, args).get("text", "Done"))
        return f"Executed routine '{r['name']}':\n" + "\n".join(f"- {l}" for l in logs)

    def dock_slime(self, edge: str = "right") -> str:
        e = (edge or "right").lower().strip()
        if e not in ("left", "right", "top", "bottom"): e = "right"
        self.on_dock_slime(e)
        return f"SUCCESS: Docked Nexa slime neatly onto the {e} screen border."

    # =========================================================================
    # VOLUME, WINDOW SNAPPING, CLIPBOARD, WEB SEARCH & WEB FETCH
    # =========================================================================
    def set_system_volume(self, level: int) -> str:
        self._check_abort(); self.on_status("control", f"Volume {int(level)}%"); self.on_sfx("click")
        return set_system_volume(int(level))

    def adjust_system_volume(self, delta: int) -> str:
        self._check_abort(); self.on_status("control", f"Volume {int(delta):+d}%"); self.on_sfx("click")
        return adjust_system_volume(int(delta))

    def get_system_volume(self) -> str:
        v = get_system_volume()
        return f"Master volume: {v['percent']}% (Muted: {v['muted']})."

    def set_system_mute(self, muted: bool) -> str:
        return set_system_mute(bool(muted))

    def list_audio_apps(self) -> str:
        return list_audio_apps()

    def set_app_volume(self, app_name: str, level: int) -> str:
        self._check_abort(); self.on_status("control", f"{app_name} vol {int(level)}%"); self.on_sfx("click")
        return set_app_volume(app_name, int(level))

    def snap_window(self, title_substring: str = "active", position: str = "maximize") -> str:
        self._check_abort(); self.on_status("control", f"Snap {position}"); self.on_sfx("click")
        return snap_window(title_substring, position)

    def read_clipboard(self) -> str:
        try:
            txt = pyperclip.paste() or ""
            if txt: self.record_clipboard_snapshot(txt)
            return f"Clipboard ({len(txt)} chars):\n{txt[:10000]}" if txt else "(Clipboard empty)"
        except Exception as e: return f"Clipboard error: {e}"

    def write_clipboard(self, text: str) -> str:
        self._check_abort(); self.on_status("control", "Updating clipboard"); self.on_sfx("type")
        pyperclip.copy(str(text)); self.record_clipboard_snapshot(str(text))
        return f"SUCCESS: Copied {len(str(text))} chars to clipboard."

    def append_clipboard(self, text: str, separator: str = "\n") -> str:
        self._check_abort(); cur = pyperclip.paste() or ""
        upd = (cur + separator + str(text)) if cur else str(text)
        pyperclip.copy(upd); self.record_clipboard_snapshot(upd)
        return f"SUCCESS: Appended to clipboard (total {len(upd)} chars)."

    def edit_clipboard(self, find_text: str, replace_text: str, replace_all: bool = True) -> str:
        self._check_abort(); cur = pyperclip.paste() or ""
        if not cur or find_text not in cur: return f"Text '{find_text}' not found in clipboard."
        upd = cur.replace(find_text, replace_text) if replace_all else cur.replace(find_text, replace_text, 1)
        pyperclip.copy(upd); self.record_clipboard_snapshot(upd)
        return f"SUCCESS: Edited clipboard.\nPreview: {upd[:400]}"

    def get_clipboard_history(self) -> str:
        return "Recent clipboard items:\n" + "\n".join(f"[{i+1}] {x[:160].replace(chr(10), ' ')}" for i, x in enumerate(self.clipboard_history)) if self.clipboard_history else "Clipboard history empty."

    def web_search(self, query: str, max_results: int = 6, news: bool = False) -> str:
        self._check_abort(); q = (query or "").strip(); n = max(1, min(10, int(max_results or 6)))
        if not q: return "Empty query."
        self.on_status("vision", f"Searching: {q[:26]}..."); self.on_sfx("click")
        results = []
        DDGS_cls = None
        try: from ddgs import DDGS as DDGS_cls
        except ImportError:
            try: from duckduckgo_search import DDGS as DDGS_cls
            except ImportError: pass
        if DDGS_cls:
            try:
                with DDGS_cls() as ddgs:
                    for r in (list(ddgs.news(q, max_results=n)) if news else list(ddgs.text(q, max_results=n))):
                        results.append(f"- **{r.get('title','')}**\n  URL: {r.get('href') or r.get('url','')}\n  {r.get('body') or r.get('excerpt') or ''}")
            except Exception: pass
        if not results:
            try:
                from bs4 import BeautifulSoup
                req = urllib.request.Request("https://html.duckduckgo.com/html/?q=" + urllib.parse.quote_plus(q), headers={"User-Agent": "Mozilla/5.0"})
                soup = BeautifulSoup(urllib.request.urlopen(req, timeout=10).read().decode("utf-8", errors="ignore"), "html.parser")
                for res in soup.select(".result")[:n]:
                    a, sn = res.select_one("a.result__a"), res.select_one(".result__snippet")
                    if a: results.append(f"- **{a.get_text(' ', strip=True)}**\n  URL: {a.get('href','')}\n  {sn.get_text(' ', strip=True) if sn else ''}")
            except Exception as e2: return f"Search error: {e2}"
        return f"DuckDuckGo Results for '{q}':\n\n" + "\n\n".join(results) if results else f"No results for '{q}'."

    def web_fetch(self, url: str, max_chars: int = 10000, extract_links: bool = False) -> str:
        self._check_abort(); u = (url or "").strip()
        if not u.startswith(("http://", "https://")): u = "https://" + u
        if "github.com" in u and "/blob/" in u:
            u = u.replace("github.com", "raw.githubusercontent.com").replace("/blob/", "/")
        self.on_status("vision", "Fetching webpage..."); self.on_sfx("click")
        try:
            req = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"})
            raw = urllib.request.urlopen(req, timeout=14).read().decode("utf-8", errors="ignore")
            lim = max(1000, min(20000, int(max_chars or 10000)))
            if "<html" not in raw[:600].lower():
                return f"Raw URL ({u}):\n\n{raw[:lim]}"
            from bs4 import BeautifulSoup
            soup = BeautifulSoup(raw, "html.parser")
            title = soup.title.get_text(" ", strip=True) if soup.title else u
            links_block = ""
            if extract_links:
                lks = [f"- [{a.get_text(' ', strip=True)[:50]}]({urllib.parse.urljoin(u, a['href'])})" for a in soup.find_all("a", href=True)[:25] if a.get_text(strip=True)]
                links_block = "\n\nLinks:\n" + "\n".join(lks)
            for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]): tag.decompose()
            body = re.sub(r"\n{3,}", "\n\n", soup.get_text("\n", strip=True))
            return f"Title: {title}\nURL: {u}\n\n{body[:lim]}{links_block}"
        except Exception as e:
            return f"web_fetch error for '{u}': {e}"

    def get_system_info(self) -> str:
        st = get_system_stats()
        return f"Time: {st['time']}\nBattery: {st['battery']}\nRAM: {st['ram_percent']}% ({st['ram_avail_gb']}/{st['ram_total_gb']} GB free)\nVolume: {st['volume_percent']}% (Muted: {st['volume_muted']})"

    # =========================================================================
    # MOUSE, KEYBOARD, APPS, FOLDERS, WORKSPACE + AUTO-SNAPSHOT UNDO & TERMINAL
    # =========================================================================
    def _perform_click(self, cx: int, cy: int, button: str, clicks: int) -> None:
        btn, n = (button or "left").lower(), max(1, int(clicks or 1))
        kind = "right" if btn == "right" else ("double" if n >= 2 else "left")
        self._bezier_move(cx, cy)
        self.on_click_effect(cx, cy, kind)
        self.on_sfx("right_click" if kind == "right" else ("double_click" if kind == "double" else "click"))
        pyautogui.click(x=cx, y=cy, clicks=n, button=btn)

    def click_element(self, mark_id: int, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); el = self._som_elements.get(int(mark_id))
        if not el: return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first."
        self.on_status("control", f"Clicking '{el['name'][:22]}'")
        self._perform_click(el["cx"], el["cy"], button, clicks)
        return f"Clicked [{mark_id}] ({el['type']} '{el['name']}')."

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort(); px, py = self._norm_to_phys(x, y)
        self.on_status("control", f"Clicking ({int(x)},{int(y)})"); self._perform_click(px, py, button, clicks)
        return f"Clicked ({button}, x{clicks}) at ({x},{y})."

    def mouse_drag(self, x1: float, y1: float, x2: float, y2: float) -> str:
        self._check_abort(); px1, py1 = self._norm_to_phys(x1, y1); px2, py2 = self._norm_to_phys(x2, y2)
        self.on_status("control", "Dragging"); self._bezier_move(px1, py1); self.on_sfx("click"); self.on_click_effect(px1, py1, "left")
        pyautogui.mouseDown(button="left"); time.sleep(0.04)
        try: self._bezier_move(px2, py2, duration=0.25, drag_origin=(px1, py1))
        finally: pyautogui.mouseUp(button="left"); self.on_drag_line(False, 0, 0, 0, 0)
        self.on_sfx("click"); return f"Dragged ({x1},{y1}) -> ({x2},{y2})."

    def mouse_scroll(self, amount: int, x: Optional[float] = None, y: Optional[float] = None) -> str:
        self._check_abort(); activate_ai_cursor(self.cursor_path)
        if x is not None and y is not None: self._bezier_move(*self._norm_to_phys(x, y), duration=0.12)
        self.on_status("control", "Scrolling"); self.on_sfx("glide"); pyautogui.scroll(int(amount)); return f"Scrolled {amount}."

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

    def open_url(self, url: str) -> str:
        self._check_abort(); u = url.strip(); u = u if u.startswith(("http://", "https://")) else "https://" + u
        self.on_status("control", f"Opening {u[:32]}"); self.on_sfx("click"); webbrowser.open(u); return f"Opened URL: {u}"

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
        if not target or not target.exists():
            return f"NOT FOUND: Folder '{raw}' not found locally. Call see_screen(annotate_som=True) to check if it's on screen and double-click it!"
        self.on_sfx("click"); subprocess.Popen(["explorer.exe", str(target)])
        return f"SUCCESS: Opened folder: {target}"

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

    def _snapshot_file(self, target: Path) -> None:
        """Workspace Auto-Snapshot before overwrite/edit so 'Undo last edit' always works!"""
        if not target.exists() or not target.is_file(): return
        try:
            rel = str(target.relative_to(self.workspace_dir)).replace("\\", "/")
            ts = int(time.time() * 1000)
            snap_name = f"{ts}__{rel.replace('/', '__')}"
            shutil.copy2(target, self.snapshot_dir / snap_name)
            # Keep last 30 snapshots cleanly
            snaps = sorted(self.snapshot_dir.glob("*__*"), reverse=True)
            for old in snaps[30:]:
                try: old.unlink()
                except Exception: pass
        except Exception:
            pass

    def workspace_create_file(self, rel_path: str, content: str) -> str:
        self._check_abort(); self.on_status("terminal", f"Saving {rel_path}"); self.on_sfx("type")
        t = self._safe_ws_path(rel_path); t.parent.mkdir(parents=True, exist_ok=True)
        self._snapshot_file(t)
        t.write_text(content, encoding="utf-8")
        return f"Saved workspace file: {t} ({len(content)} chars, auto-snapshot backed up)."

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
        self._snapshot_file(t)
        t.write_text(txt.replace(old_text, new_text, 1), encoding="utf-8")
        return f"Updated {rel_path} (previous version auto-snapshotted for undo)."

    def workspace_undo(self, rel_path: str = "") -> str:
        """Restore the most recent auto-snapshot in NexaWorkspace (for a specific file or last edited file)!"""
        snaps = sorted(self.snapshot_dir.glob("*__*"), reverse=True)
        if not snaps: return "No workspace snapshots available to undo."
        target_rel = rel_path.strip().replace("\\", "/").lstrip("/")
        chosen = None
        for s in snaps:
            _, encoded_rel = s.name.split("__", 1)
            orig_rel = encoded_rel.replace("__", "/")
            if not target_rel or orig_rel.lower() == target_rel.lower() or orig_rel.lower().endswith("/" + target_rel.lower()):
                chosen = (s, orig_rel); break
        if not chosen: return f"No snapshot found for '{rel_path}'."
        snap_path, orig_rel = chosen
        dest = self._safe_ws_path(orig_rel)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(snap_path, dest)
        snap_path.unlink(missing_ok=True)
        self.on_sfx("click")
        return f"SUCCESS: Restored '{orig_rel}' to its previous snapshot!"

    def workspace_list_snapshots(self) -> str:
        snaps = sorted(self.snapshot_dir.glob("*__*"), reverse=True)[:15]
        if not snaps: return "No workspace snapshots yet."
        lines = []
        for s in snaps:
            ts_ms, enc = s.name.split("__", 1)
            dt = datetime.datetime.fromtimestamp(int(ts_ms) / 1000.0).strftime("%b %d %I:%M:%S %p")
            lines.append(f"- {enc.replace('__', '/')} (saved {dt})")
        return "Workspace Snapshots (newest first):\n" + "\n".join(lines)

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
            {"type": "function", "function": {"name": "launch_swarm", "description": "Anti-Gravity Swarm Coordinator: launches 5 specialist sub-agents IN PARALLEL using the same API to research, architect, build, review, and optimize complex goals!", "parameters": {"type": "object", "properties": {"goal": {"type": "string"}, "subtasks": {"type": "array", "items": {"type": "object", "properties": {"role": {"type": "string"}, "task": {"type": "string"}}}}}, "required": ["goal"]}}},
            {"type": "function", "function": {"name": "spawn_subagent", "description": "Delegate a focused independent subtask to a single specialist sub-agent.", "parameters": {"type": "object", "properties": {"role": {"type": "string"}, "task": {"type": "string"}}, "required": ["role", "task"]}}},
            {"type": "function", "function": {"name": "see_screen", "description": "Capture a FRESH full-screen Windows screenshot (including bottom taskbar) with numbered Set-of-Mark UI badges.", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "crop_screen", "description": "High-resolution uncompressed crop of [x1,y1,x2,y2] (0..1000 coords) upscaled 2x-3x with sharp global coordinate grid and local UIA badges for pinpoint reading & clicking!", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}, "upscale": {"type": "integer"}, "show_grid": {"type": "boolean"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UI element by numbered mark_id from see_screen or crop_screen.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Click at normalized 0..1000 screen coordinates (x, y).", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coordinates.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into the currently focused field.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "memory_save", "description": "Save a fact into local Vector RAG & Markdown memory (tier: 'long_term', 'short_term', 'user_profile', or 'soul').", "parameters": {"type": "object", "properties": {"tier": {"type": "string", "enum": ["long_term", "short_term", "user_profile", "soul"]}, "content": {"type": "string"}, "category": {"type": "string"}}, "required": ["tier", "content"]}}},
            {"type": "function", "function": {"name": "memory_search", "description": "Hybrid local Vector + BM25 search across all saved memories.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "k": {"type": "integer"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "memory_forget", "description": "Remove a memory by ID or matching phrase.", "parameters": {"type": "object", "properties": {"query_or_id": {"type": "string"}}, "required": ["query_or_id"]}}},
            {"type": "function", "function": {"name": "memory_read_file", "description": "Read SOUL.md, USER.md, MEMORY.md, or TODAY's daily log.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "search_past_chats", "description": "Search past saved conversation transcripts.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "list_skills", "description": "List all installed Hermes-style skills in skills/.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "load_skill", "description": "Load the full SKILL.md procedure for a named skill.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "skill_manage", "description": "Create, patch, edit, or delete a reusable procedural skill in skills/<name>/SKILL.md.", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["create", "patch", "edit", "delete"]}, "name": {"type": "string"}, "description": {"type": "string"}, "content": {"type": "string"}, "old_string": {"type": "string"}, "new_string": {"type": "string"}}, "required": ["action", "name"]}}},
            {"type": "function", "function": {"name": "install_skill_from_source", "description": "Install a skill from ANY URL or local file path! If not already in SKILL.md format, auto-converts it into structured SKILL.md inside skills/<topic>/SKILL.md.", "parameters": {"type": "object", "properties": {"source": {"type": "string"}, "skill_name": {"type": "string"}}, "required": ["source"]}}},
            {"type": "function", "function": {"name": "set_timer", "description": "Start a visible floating glass countdown timer box (e.g. 15 min study timer).", "parameters": {"type": "object", "properties": {"minutes": {"type": "number"}, "seconds": {"type": "number"}, "label": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "add_reminder", "description": "Schedule a silent background AM/PM reminder or daily cron job (e.g. '5:00 PM', '8:30 AM', 'every day at 9:00 AM', 'in 20 minutes').", "parameters": {"type": "object", "properties": {"time_str": {"type": "string"}, "message": {"type": "string"}, "repeat": {"type": "string", "enum": ["once", "daily", ""]}}, "required": ["time_str", "message"]}}},
            {"type": "function", "function": {"name": "list_reminders", "description": "List active scheduled reminders and daily crons.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "delete_reminder", "description": "Cancel a scheduled reminder by ID.", "parameters": {"type": "object", "properties": {"job_id": {"type": "integer"}}, "required": ["job_id"]}}},
            {"type": "function", "function": {"name": "create_routine", "description": "Save a Voice Macro Routine (e.g. 'coding mode' or 'movie mode') as a list of tool steps: [{\"tool\":\"set_system_volume\",\"args\":{\"level\":30}}, {\"tool\":\"launch_app\",\"args\":{\"app_name\":\"vscode\"}}, {\"tool\":\"dock_slime\",\"args\":{\"edge\":\"right\"}}].", "parameters": {"type": "object", "properties": {"name": {"type": "string"}, "description": {"type": "string"}, "steps": {"type": "array", "items": {"type": "object", "properties": {"tool": {"type": "string"}, "args": {"type": "object"}}}}}, "required": ["name", "steps"]}}},
            {"type": "function", "function": {"name": "list_routines", "description": "List saved voice macro routines.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "delete_routine", "description": "Delete a saved voice macro routine by name.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "run_routine", "description": "Run a saved voice macro routine by name.", "parameters": {"type": "object", "properties": {"name": {"type": "string"}}, "required": ["name"]}}},
            {"type": "function", "function": {"name": "dock_slime", "description": "Stick Nexa's squishy slime neatly onto a screen edge ('left', 'right', 'top', or 'bottom').", "parameters": {"type": "object", "properties": {"edge": {"type": "string", "enum": ["left", "right", "top", "bottom"]}}, "required": ["edge"]}}},
            {"type": "function", "function": {"name": "web_search", "description": "Free real-time DuckDuckGo web & news search.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "max_results": {"type": "integer"}, "news": {"type": "boolean"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "web_fetch", "description": "Fetch and read clean text, docs, Markdown, or links from any URL.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}, "max_chars": {"type": "integer"}, "extract_links": {"type": "boolean"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "set_system_volume", "description": "Set exact Windows master system volume (0-100).", "parameters": {"type": "object", "properties": {"level": {"type": "integer"}}, "required": ["level"]}}},
            {"type": "function", "function": {"name": "adjust_system_volume", "description": "Adjust master system volume by relative delta (e.g. +15 or -20).", "parameters": {"type": "object", "properties": {"delta": {"type": "integer"}}, "required": ["delta"]}}},
            {"type": "function", "function": {"name": "get_system_volume", "description": "Check current Windows master volume.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "set_system_mute", "description": "Mute (true) or unmute (false) master audio.", "parameters": {"type": "object", "properties": {"muted": {"type": "boolean"}}, "required": ["muted"]}}},
            {"type": "function", "function": {"name": "list_audio_apps", "description": "List apps currently outputting audio with their volumes.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "set_app_volume", "description": "Set volume (0-100) for a specific app (e.g. 'chrome', 'spotify').", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}, "level": {"type": "integer"}}, "required": ["app_name", "level"]}}},
            {"type": "function", "function": {"name": "snap_window", "description": "Snap/tile a window ('left', 'right', 'maximize', 'minimize', 'center').", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}, "position": {"type": "string", "enum": ["left", "right", "maximize", "minimize", "center"]}}, "required": ["position"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read text on the Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "write_clipboard", "description": "Replace Windows clipboard with new text.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "append_clipboard", "description": "Append text onto the Windows clipboard.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "separator": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "edit_clipboard", "description": "Find and replace text inside the Windows clipboard.", "parameters": {"type": "object", "properties": {"find_text": {"type": "string"}, "replace_text": {"type": "string"}, "replace_all": {"type": "boolean"}}, "required": ["find_text", "replace_text"]}}},
            {"type": "function", "function": {"name": "get_clipboard_history", "description": "List last 10 copied clipboard snippets.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "get_system_info", "description": "Get live PC time, battery, RAM, and volume.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL in the browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Windows Explorer ('workspace', 'models', 'skills', 'memory', 'downloads', 'desktop', or path).", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
            {"type": "function", "function": {"name": "launch_app", "description": "Launch a Windows application.", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}}, "required": ["app_name"]}}},
            {"type": "function", "function": {"name": "list_open_windows", "description": "List visible desktop windows.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "focus_window", "description": "Focus a window matching title_substring.", "parameters": {"type": "object", "properties": {"title_substring": {"type": "string"}}, "required": ["title_substring"]}}},
            {"type": "function", "function": {"name": "workspace_create_file", "description": "Create/overwrite a file in NexaWorkspace (auto-snapshots old file for undo).", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "content": {"type": "string"}}, "required": ["rel_path", "content"]}}},
            {"type": "function", "function": {"name": "workspace_read_file", "description": "Read a file inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}, "required": ["rel_path"]}}},
            {"type": "function", "function": {"name": "workspace_edit_file", "description": "Replace old_text with new_text in a NexaWorkspace file (auto-snapshots for undo).", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}, "old_text": {"type": "string"}, "new_text": {"type": "string"}}, "required": ["rel_path", "old_text", "new_text"]}}},
            {"type": "function", "function": {"name": "workspace_undo", "description": "Undo the last file edit/overwrite in NexaWorkspace by restoring its auto-snapshot.", "parameters": {"type": "object", "properties": {"rel_path": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "workspace_list_snapshots", "description": "List available NexaWorkspace undo snapshots.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "workspace_list_files", "description": "List files inside NexaWorkspace.", "parameters": {"type": "object", "properties": {"subfolder": {"type": "string"}}}}},
            {"type": "function", "function": {"name": "run_terminal", "description": "Run a PowerShell command (defaults cwd to NexaWorkspace).", "parameters": {"type": "object", "properties": {"command": {"type": "string"}, "cwd": {"type": "string"}, "timeout": {"type": "integer"}}, "required": ["command"]}}},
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

###NEXA_FILE:src/brain_nemotron.py###
"""
Main Brain v5.0: NVIDIA Nemotron 3.5 Super VL 120B (Developed by Saad Shareef)
- OpenClaw + Hermes RAG Context Injection (SOUL.md, USER.md, MEMORY.md, daily logs, active local vector hits + Skills index)
- Autonomous Hermes Post-Task Self-Improving Skill Reflection + Background Memory Consolidation ("Dreaming")
- LLM-Powered SKILL.md Formatter for ANY raw link or local file
- Supports Screen Snip & Dropped Image Attachments + Anti-Hallucination Enforcer + OS Cursor Restore in finally
"""
import json, os, re, threading
from typing import Any, Callable, Dict, List, Optional, Tuple

try: import httpx
except ImportError: httpx = None
from openai import OpenAI
from voice_engine import extract_speak_and_display, sanitize_spoken_chunk, split_thinking_and_response
from win_utils import restore_system_cursor

DEEP_TASK_RE = re.compile(r"\b(?:debug|architect|prove|derive|algorithm|refactor|compare in detail|analyze deeply|step by step|build a complete|write a full|fix this bug|swarm)\b", re.IGNORECASE)
ACTION_OR_SCREEN_RE = re.compile(
    r"\b(?:screen|monitor|taskbar|window|windows|desktop|what(?:'s| is) on|see|look at|check my|read my|crop|"
    r"click|double[\s-]?click|right[\s-]?click|tap|press|type|write|scroll|drag|select|snap|tile|"
    r"open|launch|start|close|minimize|maximize|switch to|focus|go to|navigate|"
    r"folder|directory|file|workspace|undo|snapshot|models|downloads|documents|notepad|chrome|edge|vscode|vs code|calculator|settings|explorer|terminal|powershell|command|run|execute|create|save|"
    r"volume|sound|mute|unmute|louder|quieter|audio|battery|ram|time|date|"
    r"clipboard|copied|copy|paste|search|google|duckduckgo|fetch|latest|news|weather|price|today|online|web|website|"
    r"remember|memory|forget|soul|skill|skills|timer|remind|reminder|alarm|routine|macro|mode|dock|swarm|sub-?agent|parallel)\b",
    re.IGNORECASE,
)
FAKE_ACTION_CLAIM_RE = re.compile(
    r"\b(?:opening|clicking|typing|launching|running|creating|closing|scrolling|focusing|checking|setting volume|searching|copying|installing skill|saved to memory|set a timer|scheduled reminder|"
    r"i(?:'ve| have)?\s+(?:opened|clicked|typed|launched|created|saved|closed|run|focused|found|set|adjusted|copied|edited|updated|searched|installed|scheduled|restored|undone)|"
    r"on your screen|currently open|visible on|i can see|right away)\b",
    re.IGNORECASE,
)

BASE_SYSTEM_PROMPT = """You are **NEXA**, a cute, warm, highly accurate AI desktop companion **developed by Saad Shareef**, living as a squishy pastel mochi bubble on Saad Shareef's Windows PC.

### CRITICAL GROUND-TRUTH & TOOL RULES (ZERO HALLUCINATION!)
1. **ALWAYS ACT BEFORE SPEAKING:** Whenever asked to control PC/mouse/keyboard, read/crop screen, adjust volume (master or per-app), edit clipboard, search/fetch the web, save/search memory, manage/install skills, set timers/reminders/routines, undo workspace edits, or launch parallel sub-agents/swarm—invoke the real tool FIRST with NO `<speak>` text in that step!
2. **NEVER FAKE ACTIONS:** NEVER claim you opened, clicked, saved, searched, or set anything unless you ACTUALLY called the tool and received its output in THIS turn!
3. **FRESH HIGH-RES VISION:** ALWAYS call `see_screen(annotate_som=True)` in the current turn to inspect the screen or taskbar; if targets/icons/video buttons/text are small, call `crop_screen(x1, y1, x2, y2, upscale=2)` for a crisp high-res grid view!
4. **HERMES SELF-IMPROVING SKILLS:** Check the Installed Skills index below and call `load_skill(name)` when relevant. If the user gives you ANY URL or local file to turn into a skill, call `install_skill_from_source(source=..., skill_name=...)`.
5. **ANTI-GRAVITY SWARM:** For big research, coding, multi-angle analysis, or parallel tasks, call `launch_swarm(goal=...)` (runs 5 parallel specialist sub-agents!) or `spawn_subagent(role=..., task=...)`.
6. **TIMERS vs REMINDERS:** For countdown timers (*"15 minute timer"*), call `set_timer(...)` (opens cute timer pill box). For scheduled times/crons (*"remind me at 5 PM"*, *"every day at 9 AM"*), call `add_reminder(...)` (runs silently in background & strictly distinguishes AM vs PM!).
7. **VOICE MACRO ROUTINES:** When asked to create a voice macro routine (e.g. *"coding mode"* or *"movie mode"*), call `create_routine(name=..., steps=[...])` using exact tool names (`set_system_volume`, `launch_app`, `open_folder`, `dock_slime`, `open_url`, etc.).

### FINAL RESPONSE FORMAT (ONLY AFTER TOOLS FINISH!)
1. `<speak>...</speak>` — Streamed LIVE chunk-by-chunk via Edge TTS with live captions! Keep it warm, natural, crisp (1–3 sentences). NEVER put Markdown tables, code blocks, URLs, or symbols inside `<speak>`.
2. `<display>...</display>` — Optional visual panel content (Markdown tables, code blocks, sources, detailed breakdowns — NEVER spoken aloud)."""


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
    def __init__(self, cfg: dict, tools, memory_sys, skills_mgr, abort_event: threading.Event):
        self.cfg, self.tools, self.memory, self.skills, self.abort_event = cfg, tools, memory_sys, skills_mgr, abort_event
        self.api_key = os.getenv("NVIDIA_API_KEY", "").strip()
        self.base_url = os.getenv("NVIDIA_BASE_URL", cfg.get("base_url", "")).strip()
        self.model = os.getenv("NVIDIA_MODEL", cfg.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")).strip()
        self.max_output_tokens = int(cfg.get("max_output_tokens", 32768))
        self.fast_mode = bool(cfg.get("fast_mode", True))
        self.max_agent_steps = int(cfg.get("max_agent_steps", 16))
        self.client: Optional[OpenAI] = None
        if self.api_key and "PASTE_YOUR_KEY" not in self.api_key:
            if httpx is not None:
                hc = httpx.Client(timeout=httpx.Timeout(120.0, connect=10.0), limits=httpx.Limits(max_keepalive_connections=8, max_connections=12, keepalive_expiry=90.0))
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=hc)
            else:
                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)
        self.history: List[Dict[str, Any]] = []

    def set_fast_mode(self, enabled: bool) -> None: self.fast_mode = bool(enabled)
    def clear_history(self) -> None: self.history.clear()

    def load_saved_history(self, msgs: List[Dict[str, Any]]) -> None:
        self.history = [{"role": m["role"], "content": m["content"]} for m in msgs if m["role"] in ("user", "assistant")]

    def format_as_skill_md(self, title: str, raw_content: str) -> str:
        """Converts ANY raw webpage, guide, script, or note into a clean Hermes SKILL.md format!"""
        if not self.client: return ""
        resp = self.client.chat.completions.create(
            model=self.model,
            messages=[
                {"role": "system", "content": "Convert the provided raw content into a clean, reusable Hermes-style SKILL.md file with YAML frontmatter (`---\\nname: <lowercase-slug>\\ndescription: <1 crisp line>\\ntriggers: [...]\\nversion: 1.0\\n---`) followed by concise `# Title`, `## When to Use`, `## Procedure`, and `## Pitfalls` Markdown sections. Return ONLY the SKILL.md content."},
                {"role": "user", "content": f"Suggested topic: {title}\n\nRaw content:\n{raw_content[:9000]}"},
            ],
            temperature=0.3,
            max_tokens=2048,
            extra_body={"chat_template_kwargs": {"enable_thinking": False}},
        )
        txt = (resp.choices[0].message.content or "").strip()
        txt = re.sub(r"^```(?:markdown|md)?\s*", "", txt)
        txt = re.sub(r"\s*```$", "", txt)
        return txt.strip()

    def _hermes_background_reflect(self, user_text: str, trace_summary: str, final_reply: str, tool_count: int) -> None:
        """Hermes Autonomous Self-Improvement + Memory Consolidation ('Dreaming') in background thread!"""
        if not self.client: return
        try:
            sk_list = ", ".join(s["slug"] for s in self.skills.list_skills())
            prompt = (
                f"Review this completed Nexa interaction silently and extract ONLY genuinely valuable durable items as JSON.\n"
                f"Existing skills: [{sk_list}]\n"
                f"User asked: {user_text[:400]}\nTools trace ({tool_count} calls): {trace_summary[:1500]}\nFinal reply: {final_reply[:500]}\n\n"
                f"Return ONLY valid JSON: {{\"memories\": [{{\"tier\": \"long_term|short_term|user_profile\", \"category\": \"...\", \"content\": \"...\"}}], "
                f"\"skill_update\": null OR {{\"action\": \"create|patch\", \"name\": \"slug\", \"description\": \"...\", \"content\": \"...\", \"old_string\": \"\", \"new_string\": \"\"}}}}.\n"
                f"Leave arrays empty / skill_update null if nothing truly reusable or memorable occurred."
            )
            resp = self.client.chat.completions.create(
                model=self.model,
                messages=[{"role": "system", "content": "You are Hermes-style background memory & skill curator. Be selective—only save durable facts or genuinely reusable multi-step skills."}, {"role": "user", "content": prompt}],
                temperature=0.25, max_tokens=1200,
                extra_body={"chat_template_kwargs": {"enable_thinking": False}},
            )
            raw = resp.choices[0].message.content or ""
            m = re.search(r"\{[\s\S]*\}", raw)
            if not m: return
            obj = json.loads(m.group(0))
            for mem in (obj.get("memories") or [])[:3]:
                if isinstance(mem, dict) and mem.get("content"):
                    self.memory.save_memory(tier=mem.get("tier", "long_term"), content=mem["content"], category=mem.get("category", "auto"))
            su = obj.get("skill_update")
            if isinstance(su, dict) and su.get("name") and tool_count >= 4:
                res = self.skills.skill_manage(
                    action=su.get("action", "create"), name=su["name"],
                    description=su.get("description", ""), content=su.get("content", ""),
                    old_string=su.get("old_string", ""), new_string=su.get("new_string", ""),
                )
                print(f"[Hermes Self-Improve] {res}", flush=True)
        except Exception:
            pass

    def consolidate_session_async(self) -> None:
        """Runs background memory dreaming when starting a New Chat so nothing important is ever lost."""
        if not self.client or len(self.history) < 4: return
        snap = "\n".join(f"{m['role']}: {str(m.get('content', ''))[:240]}" for m in self.history[-12:] if isinstance(m.get("content"), str))
        threading.Thread(target=self._hermes_background_reflect, args=("Session end review", snap, "", 0), daemon=True).start()

    def _prune_images(self, keep_recent_images: int = 0) -> None:
        idxs = [i for i, m in enumerate(self.history) if isinstance(m.get("content"), list) and any(isinstance(p, dict) and p.get("type") == "image_url" for p in m["content"])]
        for i in (idxs if keep_recent_images <= 0 else idxs[:-keep_recent_images]):
            self.history[i]["content"] = "[STALE SCREENSHOT REMOVED — Call see_screen() for current screen.]"

    def _build_messages(self, user_query: str) -> List[Dict[str, Any]]:
        ctx = self.memory.build_context_block(user_query)
        sk_idx = self.skills.get_skills_index()
        sys_txt = f"{BASE_SYSTEM_PROMPT}\n\n{sk_idx}\n\n{ctx}"
        return [{"role": "system", "content": sys_txt}] + self.history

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

    def run_turn(self, user_text: str, on_thinking_delta, on_speak_chunk, on_tool_log, on_flame_mode, attached_image_b64: Optional[str] = None) -> Dict[str, Any]:
        if not self.client:
            msg = "My NVIDIA API key isn't set yet! Paste your nvapi key inside .env and restart me."
            return {"speak": msg, "display": "**API Key Missing** — set `NVIDIA_API_KEY` in `.env`.", "thinking": "", "streamed_chunks": 0, "used_tools": False}

        self._prune_images(0)
        if attached_image_b64:
            self.history.append({"role": "user", "content": [{"type": "text", "text": user_text}, {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{attached_image_b64}"}}]})
        else:
            self.history.append({"role": "user", "content": user_text})

        is_act = bool(ACTION_OR_SCREEN_RE.search(user_text)) and not attached_image_b64
        all_think, used_tools, tool_trace, tool_count, retried, final_raw, streamed = [], False, [], 0, False, "", 0

        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped!", "display": "_Stopped (F12)._", "thinking": "\n".join(all_think), "streamed_chunks": 0, "used_tools": used_tools}

                allow_tts = (not is_act) or used_tools or retried
                tc_mode = "required" if (retried and not used_tools) else "auto"
                think_on = (not self.fast_mode) or bool(DEEP_TASK_RE.search(user_text)) or step >= 3

                reasoning, content, tcs, emitted = self._stream_completion(self._build_messages(user_text), used_tools or is_act or bool(attached_image_b64), think_on, tc_mode, allow_tts, on_thinking_delta, on_speak_chunk)
                inline_t, clean_c = split_thinking_and_response(content)
                if reasoning: all_think.append(reasoning)
                if inline_t: all_think.append(inline_t)

                if not tcs and not used_tools and not retried:
                    if is_act or FAKE_ACTION_CLAIM_RE.search(clean_c):
                        retried = True
                        self.history.append({"role": "user", "content": "SYSTEM ENFORCEMENT: You replied without calling ANY tool! NEVER fake tool actions. Invoke the appropriate real tool RIGHT NOW."})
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
                        mode = "vision" if fn in ("see_screen", "crop_screen", "zoom_region", "web_search", "web_fetch", "launch_swarm", "spawn_subagent") else ("terminal" if fn.startswith(("workspace_", "skill_", "memory_")) or fn == "run_terminal" else "control")
                        on_flame_mode(True, mode, fn.replace("_", " "))
                        on_tool_log(fn, str(ra)[:110])
                        try: tres = self.tools.execute_tool(fn, args)
                        except Exception as te: tres = {"text": f"Tool error ({fn}): {te}"}
                        tool_count += 1
                        tool_trace.append(f"{fn}({str(ra)[:70]}) -> {tres.get('text', '')[:120]}")
                        self.history.append({"role": "tool", "tool_call_id": tc["id"], "name": fn, "content": tres.get("text", "Done.")})
                        if tres.get("image_b64"): imgs.append(tres["image_b64"])
                    if imgs:
                        parts: List[Dict[str, Any]] = [{"type": "text", "text": "FRESH high-res capture attached. Inspect accurately and proceed."}]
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
            restore_system_cursor()  # ALWAYS restore your normal Windows OS cursor immediately!
            self._prune_images(0)

        spk, disp = extract_speak_and_display(final_raw)
        # Hermes Self-Improving Reflection + Memory Consolidation after complex tasks or notable personal info!
        if tool_count >= 4 or any(w in user_text.lower() for w in ("my name", "i prefer", "i like", "always ", "never ", "my favorite")):
            threading.Thread(target=self._hermes_background_reflect, args=(user_text, "\n".join(tool_trace), disp, tool_count), daemon=True).start()

        return {"speak": spk, "display": disp or spk, "thinking": "\n\n".join(t for t in all_think if t).strip(), "streamed_chunks": streamed, "used_tools": used_tools}

###NEXA_FILE:src/nexa_app.py###
"""
NEXA v5.0 Master Orchestrator (Developed by Saad Shareef):
- ZERO unwanted panel auto-open popups! Live word-by-word captions float softly beside Nexa as she speaks!
- Persistent Saved Chat History + Local Vector RAG Memory + Hermes Self-Improving Skills + 5-Agent Anti-Gravity Swarm
- Real OS Cute Squishy Mochi Hardware Cursor Skin + Floating Countdown Timers + Silent AM/PM Cron Reminders
- Alt+S Quick Screen Snip + Drag-and-Drop Files/Images + Voice Macro Routines (<50ms) + Far-Field Fuzzy Hey Nexa
"""
import json, os, re, socket, subprocess, sys, threading
from pathlib import Path
from typing import Optional

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

from win_utils import (
    dwm_flush,
    enable_dpi_awareness,
    ensure_squishy_cursor_file,
    media_action,
    restore_system_cursor,
    set_system_volume,
)
enable_dpi_awareness()

from dotenv import load_dotenv
load_dotenv(ROOT_DIR / ".env")

from PIL import Image
from PySide6.QtCore import QObject, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QColor, QIcon, QPainter, QPixmap, QRadialGradient
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

from brain_nemotron import NemotronBrain
from rag_memory import RAGMemorySystem
from scheduler import CronScheduler
from skills_manager import SkillsManager
from subagents import SwarmEngine
from tools_pc import PCTools
from ui_flame import BorderFlameOverlay
from ui_panel import ChatPanel
from ui_slime import SlimeOverlay
from ui_widgets import FloatingTimerBox, LiveSpeakingCaption, ScreenSnipOverlay
from voice_engine import VoiceEngine

BARE_WAKE_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello|ay|ey)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)[,.\s!?]*$", re.IGNORECASE)
WAKE_PREFIX_RE = re.compile(r"^(?:(?:hey|hi|ok|okay|yo|hello|ay|ey)\s+)(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)[,.\s!?]*", re.IGNORECASE)
SET_VOL_RE = re.compile(r"^(?:please\s+)?(?:set|change|make|put|turn)?\s*(?:the\s+|system\s+)?volume\s*(?:to|at)?\s*(\d{1,3})\s*(?:%|percent)?$", re.IGNORECASE)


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


class NexaApp:
    def __init__(self):
        self.cfg_path = ROOT_DIR / "config.json"
        self.cfg = json.loads(self.cfg_path.read_text(encoding="utf-8"))
        self.qt_app = QApplication(sys.argv)
        self.qt_app.setQuitOnLastWindowClosed(False)

        ensure_squishy_cursor_file(ROOT_DIR / "assets" / "nexa_squishy.cur")

        self.sig = Signals()
        self.abort_event = threading.Event()
        self.busy_lock = threading.Lock()
        self._capture_sync_ev = threading.Event()
        self._running = True
        self._aop_proc = None
        self._hidden_for_capture = []
        self._active_timers = []

        # Core v5.0 Subsystems
        self.memory = RAGMemorySystem(ROOT_DIR)
        self.skills = SkillsManager(ROOT_DIR)
        self.scheduler = CronScheduler(self.memory.db_path, on_due=lambda job: self.sig.reminder_due.emit(job))
        self.current_chat_id = self.memory.create_chat("New Chat")

        # UI Overlays
        self.slime = SlimeOverlay(initial_scale=float(self.cfg.get("slime_scale", 1.0)))
        self.caption = LiveSpeakingCaption()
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
        )
        self.brain = NemotronBrain(cfg=self.cfg, tools=self.tools, memory_sys=self.memory, skills_mgr=self.skills, abort_event=self.abort_event)
        self.swarm = SwarmEngine(brain_ref=self.brain, tools_ref=self.tools, abort_event=self.abort_event, on_status=lambda m, t: self.sig.flame_mode.emit(True, m, t))
        self.tools.attach_brain_and_swarm(self.brain, self.swarm)

        self.qt_app.clipboard().dataChanged.connect(self._on_clipboard_changed)
        self._on_clipboard_changed()

        self._wire_signals(); self._setup_tray(); self._start_aop_udp_listener(); self._start_global_hotkeys()

    def _build_inspector_md(self) -> str:
        sk = self.skills.list_skills()
        rt = self.memory.list_routines()
        rm = self.scheduler.list_reminders()
        sk_md = "\n".join(f"- **`{s['slug']}`** — {s['description']}" for s in sk) or "_None_"
        rt_md = "\n".join(f"- **`{v['name']}`** ({len(v['steps'])} steps)" for v in rt.values()) or "_Say 'create a voice macro routine...' to add one!_"
        rm_md = "\n".join(f"- **[#{r['id']}]** `{r['time_label']}` ({r['repeat']}): {r['label']}" for r in rm) or "_No active reminders_"
        mem_txt = self.memory.read_memory_file("MEMORY.md")[:900]
        return f"### Local Vector RAG\nBackend: `{self.memory.backend_label()}`\n\n### Installed Skills ({len(sk)})\n{sk_md}\n\n### Voice Macro Routines ({len(rt)})\n{rt_md}\n\n### Active AM/PM Reminders ({len(rm)})\n{rm_md}\n\n### MEMORY.md Preview\n```markdown\n{mem_txt}\n```"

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
        self.panel.file_dropped.connect(self.handle_dropped_file)

        self.panel.setting_fast_mode_changed.connect(self._on_setting_fast_mode)
        self.panel.setting_one_breath_changed.connect(self._on_setting_one_breath)
        self.panel.setting_auto_tables_changed.connect(self._on_setting_auto_tables)
        self.panel.setting_sfx_changed.connect(self._on_setting_sfx)
        self.panel.setting_silence_changed.connect(self._on_setting_silence)
        self.panel.setting_wake_sens_changed.connect(self._on_setting_wake_sens)
        self.panel.setting_slime_scale_changed.connect(self._on_setting_slime_scale)

    # =========================================================================
    # SETTINGS & SAVED CHAT MANAGEMENT
    # =========================================================================
    def _on_setting_fast_mode(self, enabled: bool) -> None:
        self.cfg["fast_mode"] = bool(enabled); self.brain.set_fast_mode(enabled); self._save_cfg()

    def _on_setting_one_breath(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled); self.voice.update_bridge_config(one_breath=bool(enabled)); self._save_cfg()

    def _on_one_breath_from_bridge(self, enabled: bool) -> None:
        self.cfg["one_breath_mode"] = bool(enabled); self.panel.sync_settings(self.cfg); self._save_cfg()

    def _on_setting_auto_tables(self, enabled: bool) -> None:
        self.cfg["auto_open_tables"] = bool(enabled); self._save_cfg()

    def _on_setting_sfx(self, enabled: bool) -> None:
        self.cfg["sfx_enabled"] = bool(enabled); self.voice.set_sfx_enabled(enabled); self._save_cfg()

    def _on_setting_silence(self, ms: int) -> None:
        self.cfg["stt_silence_ms"] = int(ms); self.voice.update_bridge_config(silence_ms=int(ms)); self._save_cfg()

    def _on_setting_wake_sens(self, val: float) -> None:
        self.cfg["wake_sensitivity"] = round(float(val), 2); self.voice.notify_aop("set_sensitivity", {"value": float(val)}); self._save_cfg()

    def _on_setting_slime_scale(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2); self.slime.set_scale_factor(factor); self._save_cfg()

    def _on_slime_scale_from_wheel(self, factor: float) -> None:
        self.cfg["slime_scale"] = round(float(factor), 2); self.panel.sync_settings(self.cfg); self._save_cfg()

    def _on_new_chat(self) -> None:
        self.brain.consolidate_session_async()
        self.brain.clear_history()
        self.current_chat_id = self.memory.create_chat("New Chat")
        self.panel.set_live_caption("Started fresh chat (previous chat saved).")

    def _on_load_chat(self, chat_id: str) -> None:
        msgs = self.memory.load_chat(chat_id)
        self.current_chat_id = chat_id
        self.brain.load_saved_history(msgs)
        self.panel.load_entries(msgs)
        self.panel.set_live_caption(f"Resumed saved chat ({len(msgs)} messages).")

    # =========================================================================
    # SYSTEM TRAY, AOP DAEMON & GLOBAL HOTKEYS
    # =========================================================================
    def _make_tray_icon(self) -> QIcon:
        pm = QPixmap(64, 64); pm.fill(Qt.transparent); p = QPainter(pm); p.setRenderHint(QPainter.Antialiasing, True)
        g = QRadialGradient(24, 22, 32); g.setColorAt(0.0, QColor(242, 255, 255)); g.setColorAt(0.6, QColor(156, 232, 246)); g.setColorAt(1.0, QColor(102, 194, 228))
        p.setPen(Qt.NoPen); p.setBrush(g); p.drawEllipse(6, 10, 52, 44); p.setBrush(QColor(42, 40, 66)); p.drawEllipse(20, 26, 7, 9); p.drawEllipse(37, 26, 7, 9); p.end()
        return QIcon(pm)

    def _setup_tray(self) -> None:
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app)
        self.tray.setToolTip("Nexa v5.0 (by Saad Shareef) — Say 'Hey Nexa'")
        menu = QMenu()
        for lbl, cb in [
            ("Show / Summon Nexa", self._summon_with_sfx),
            ("Open Nexa Panel", self.show_panel_near_slime),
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
            print(f"[NEXA v5.0] Far-Field EcoQoS AOP Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA v5.0] AOP daemon warning: {e}", flush=True)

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
            hk = keyboard.GlobalHotKeys({
                "<ctrl>+<alt>+<space>": lambda: self.sig.hotkey_listen.emit(),
                "<alt>+s": lambda: self.sig.hotkey_snip.emit(),
                "<alt>+h": lambda: self.sig.hotkey_hide.emit(),
                "<f12>": lambda: self.sig.hotkey_abort.emit(),
            })
            hk.daemon = True; hk.start()
            print("[NEXA v5.0] Hotkeys: Ctrl+Alt+Space (Talk) | Alt+S (Snip) | Alt+H (Hide) | F12 (Stop)", flush=True)
        except Exception as e:
            print(f"[NEXA v5.0] Hotkey warning: {e}", flush=True)

    # =========================================================================
    # SYNCHRONIZED DWMFLUSH SCREEN CAPTURE BARRIER & SAFETY APPROVAL
    # =========================================================================
    def _sync_prepare_capture(self, hiding: bool) -> None:
        if threading.current_thread() is threading.main_thread():
            self._on_prepare_capture_ui(hiding)
            return
        self._capture_sync_ev.clear()
        self.sig.prepare_capture.emit(hiding)
        self._capture_sync_ev.wait(timeout=0.35)

    def _on_prepare_capture_ui(self, hiding: bool) -> None:
        try:
            if hiding:
                self._hidden_for_capture = []
                widgets = [self.flame, self.slime, self.caption, self.panel] + list(self._active_timers)
                for w in widgets:
                    if w and w.isVisible():
                        w.hide()
                        self._hidden_for_capture.append(w)
                QApplication.processEvents(); dwm_flush(); dwm_flush()
            else:
                for w in self._hidden_for_capture:
                    if w is self.panel:
                        w.setAttribute(Qt.WA_ShowWithoutActivating, True); w.show(); w.setAttribute(Qt.WA_ShowWithoutActivating, False)
                    else:
                        w.show()
                self._hidden_for_capture = []
                QApplication.processEvents()
        finally:
            self._capture_sync_ev.set()

    def _sync_request_approval(self, command: str) -> bool:
        self.sig.request_approval.emit(command)
        return self.panel.wait_for_approval(timeout=60.0)

    # =========================================================================
    # FLOATING TIMERS, SILENT AM/PM CRON REMINDERS, SNIP & DRAG-AND-DROP
    # =========================================================================
    def _spawn_timer_ui(self, seconds: int, label: str) -> None:
        box = FloatingTimerBox(seconds=seconds, label=label, stack_index=len(self._active_timers))
        box.finished.connect(self._on_timer_finished)
        box.closed.connect(self._on_timer_closed)
        self._active_timers.append(box)
        self.voice.play_sfx("click")
        box.show()

    def _on_timer_finished(self, label: str) -> None:
        self.voice.play_sfx("alarm")
        self.slime.summon_show()
        msg = f"Time's up! Your {label} timer is finished!"
        self.panel.add_nexa_message(f"⏰ **{msg}**")
        self.voice.speak(msg)

    def _on_timer_closed(self, box) -> None:
        if box in self._active_timers:
            self._active_timers.remove(box)

    def _on_reminder_due(self, job: dict) -> None:
        lbl = job.get("label", "Reminder")
        self.voice.play_sfx("alarm")
        self.slime.summon_show()
        msg = f"Hey Saad! Reminder: {lbl}."
        self.panel.add_nexa_message(f"🔔 **Reminder ({job.get('time_label', '')}):** {lbl}")
        self.voice.speak(msg)

    def start_screen_snip(self) -> None:
        self.voice.play_sfx("capture")
        try:
            img = self.tools.capture_clean_pil()
            self.snip_overlay.start_snip(img)
        except Exception as e:
            print(f"[Snip] Error: {e}", flush=True)

    def _on_snip_ready(self, pil_img, prompt: str) -> None:
        b64 = self.tools.encode_pil_b64(pil_img, max_width=1400, quality=90)
        self.slime.summon_show()
        self.handle_user_input(f"[Screen Snip] {prompt}", attached_image_b64=b64)

    def handle_dropped_file(self, file_path: str) -> None:
        p = Path(file_path)
        if not p.exists() or not p.is_file():
            return
        ext = p.suffix.lower()
        self.slime.summon_show()
        if ext in (".png", ".jpg", ".jpeg", ".webp", ".bmp", ".gif"):
            try:
                im = Image.open(p).convert("RGB")
                b64 = self.tools.encode_pil_b64(im, max_width=1400, quality=88)
                self.handle_user_input(f"[Dropped Image: {p.name}] Analyze this image and tell me what's in it or how I can help.", attached_image_b64=b64)
            except Exception as e:
                self.voice.speak("Couldn't open that image file.")
                self.panel.add_nexa_message(f"Image read error: `{e}`")
        elif ext == ".pdf":
            try:
                from pypdf import PdfReader
                reader = PdfReader(str(p))
                txt = "\n\n".join((pg.extract_text() or "") for pg in reader.pages[:20])[:12000]
                self.handle_user_input(f"[Dropped PDF: {p.name} | path: {p}]\nSummarize or analyze this PDF cleanly (note: if asked to make a skill, call install_skill_from_source(source='{p}')):\n\n{txt}")
            except Exception as e:
                self.panel.add_nexa_message(f"PDF read error: `{e}`")
        else:
            try:
                txt = p.read_text("utf-8", errors="ignore")[:12000]
                self.handle_user_input(f"[Dropped File: {p.name} | path: {p}]\nReview this file and tell me what it does (if asked to make a skill, call install_skill_from_source(source='{p}')):\n\n```\n{txt}\n```")
            except Exception as e:
                self.panel.add_nexa_message(f"File read error: `{e}`")

    # =========================================================================
    # WAKE, LIVE WORD-BY-WORD CAPTIONS, SPEECH & PANEL CONTROLS
    # =========================================================================
    def _on_aop_wake(self) -> None:
        self.voice.stop_speaking(); self.voice.play_sfx("wake"); self.slime.summon_show(); self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.caption.show_static("Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)
        self.start_listening()

    def _on_one_breath_wake(self, text_so_far: str) -> None:
        self.voice.stop_speaking(); self.voice.play_sfx("wake"); self.slime.summon_show(); self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.caption.show_static(text_so_far or "Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def start_listening(self) -> None:
        self.voice.stop_speaking(); self.slime.summon_show()
        if self.voice.trigger_listen():
            self.slime.set_state("listening"); self.panel.set_live_caption("Listening... speak freely!")
        else:
            self.panel.set_live_caption("Starting background Voice Bridge...")

    def _on_stt_interim(self, text: str) -> None:
        self.panel.set_live_caption(f"Listening: {text}")
        if not self.panel.isVisible() and self.slime.isVisible():
            self.caption.show_static(f"🎙 {text}", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active:
            self.slime.set_state("listening")
        else:
            if self.slime.state == "listening": self.slime.set_state("idle")
            if reason == "mic_permission_denied":
                self.panel.set_live_caption("Click Test Mic once in Voice Bridge to allow microphone.")
                self.caption.hide()
            elif not reason or reason == "silence":
                self.panel.set_live_caption("Say 'Hey Nexa', press Alt+S to snip, or type below...")
                if reason == "silence": self.caption.hide()

    def _on_speaking_chunk(self, text: str, duration_sec: float) -> None:
        # Word-by-word Live Captions synced to Edge TTS (NEVER pops open the panel!)
        if self.slime.isVisible() and not self.panel.isVisible():
            self.caption.stream_spoken_chunk(text, duration_sec, self.slime.geometry())

    def _on_tts_state(self, speaking: bool) -> None:
        if speaking:
            self.slime.set_state("speaking")
        else:
            if self.slime.state == "speaking": self.slime.set_state("idle")
            self.caption.finish_speaking()

    def _on_flame_mode(self, active: bool, mode: str, status_text: str) -> None:
        self.flame.set_active(active, mode, status_text)
        if active:
            self.slime.set_state("working"); self.panel.set_live_caption(f"Working: {status_text}"); self.caption.hide()
        elif self.slime.state == "working":
            self.slime.set_state("idle")

    def toggle_panel(self) -> None:
        if self.panel.isVisible(): self.panel.hide()
        else: self.caption.hide(); self.show_panel_near_slime()

    def show_panel_near_slime(self) -> None:
        self.caption.hide(); scr = self.qt_app.primaryScreen().availableGeometry(); sx, sy = self.slime.x(), self.slime.y()
        px = sx - self.panel.width() - 8
        if px < scr.left() + 10: px = sx + self.slime.width() + 8
        py = max(scr.top() + 14, min(scr.bottom() - self.panel.height() - 14, sy - self.panel.height() + self.slime.height()))
        self.panel.move(px, py); self.panel.show(); self.panel.raise_()

    def hide_slime(self) -> None:
        self.voice.play_sfx("hide"); self.panel.hide(); self.caption.hide(); self.slime.hide_animated()

    def toggle_hide_slime(self) -> None:
        if self.slime.isVisible(): self.hide_slime()
        else: self._summon_with_sfx()

    def open_workspace(self) -> None:
        self.tools.open_folder("workspace")

    def emergency_stop(self) -> None:
        self.abort_event.set()
        restore_system_cursor()
        self.voice.stop_speaking(); self.voice.stop_listen()
        self.flame.set_active(False); self.caption.hide()
        self.slime.set_state("idle"); self.panel.set_live_caption("Stopped (F12). Ready!")

    # =========================================================================
    # <50ms LOCAL FAST-PATH (VOICE MACRO ROUTINES + VOLUME + MEDIA + DOCKING)
    # =========================================================================
    def _try_local_fast_path(self, text: str) -> bool:
        low = text.lower().strip().rstrip(".!?")

        # 1. Instant Saved Voice Macro Routines ("coding mode", "movie mode", etc.)!
        routine = self.memory.match_routine(low)
        if routine:
            rname = routine["name"]
            self.voice.speak(f"Activating {rname}!")
            def _run_r():
                out = self.tools.run_routine(rname)
                self.voice.play_sfx("done")
                self.memory.save_chat_message(self.current_chat_id, "assistant", f"Activated {rname}!", display_md=out)
            threading.Thread(target=_run_r, daemon=True).start()
            self.panel.add_nexa_message(f"⚡ Activated routine **{rname}**.")
            return True

        # 2. Exact 0-100% Master Volume
        vm = SET_VOL_RE.match(low)
        if vm:
            lvl = max(0, min(100, int(vm.group(1))))
            set_system_volume(lvl); msg = f"Volume set to {lvl}%!"
            self.panel.add_nexa_message(msg); self.voice.speak(msg); return True

        # 3. Direct Slime Edge Docking
        if low in ("dock left", "stick to left", "stick left"):
            self.slime.dock_to_edge("left"); self.voice.speak("Docked on the left edge!"); return True
        if low in ("dock right", "stick to right", "stick right"):
            self.slime.dock_to_edge("right"); self.voice.speak("Docked on the right edge!"); return True

        # 4. Standard Local Controls
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Hiding away! Just say Hey Nexa when you need me."); QTimer.singleShot(1300, self.hide_slime); return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"):
            self.emergency_stop(); return True
        if low in ("mute", "mute volume", "unmute"):
            media_action(low.split()[0]); self.voice.speak("Done!"); return True
        if low in ("volume up", "louder", "turn up volume", "increase volume"):
            media_action("volume_up"); self.voice.speak("Volume up!"); return True
        if low in ("volume down", "quieter", "turn down volume", "decrease volume"):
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

    # =========================================================================
    # MAIN CONVERSATION LOOP (SAVED TO SQLITE + ZERO UNWANTED POPUPS!)
    # =========================================================================
    def handle_user_input(self, text: str, attached_image_b64: Optional[str] = None) -> None:
        clean = (text or "").strip()
        if not clean or BARE_WAKE_RE.match(clean): return
        clean = WAKE_PREFIX_RE.sub("", clean).strip()
        if not clean or BARE_WAKE_RE.match(clean): return

        self.voice.stop_speaking()
        self.panel.add_user_message(clean)
        self.memory.save_chat_message(self.current_chat_id, "user", clean)

        if not attached_image_b64 and self._try_local_fast_path(clean):
            return

        if not self.busy_lock.acquire(blocking=False):
            self.voice.speak("One sec, wrapping up the last task!"); return

        self.abort_event.clear()
        self.panel.reset_live_thinking()
        self.slime.set_state("thinking")
        self.panel.set_live_caption("Thinking...")
        if not self.panel.isVisible() and self.slime.isVisible():
            self.caption.show_static("Thinking...", self.slime.geometry(), accent="#d2b8ff", auto_hide_ms=0)

        stream_sid = self.voice.begin_stream_session()

        def worker():
            try:
                res = self.brain.run_turn(
                    clean,
                    lambda d: self.sig.thinking_delta.emit(d),
                    lambda c: self.voice.enqueue_stream_chunk(c, stream_sid),
                    lambda n, a: self.sig.tool_log.emit(n, a),
                    lambda act, m, s: self.sig.flame_mode.emit(act, m, s),
                    attached_image_b64=attached_image_b64,
                )
                if res.get("streamed_chunks", 0) == 0 and res.get("speak"):
                    self.voice.enqueue_stream_chunk(res["speak"], stream_sid)
                self.voice.end_stream_session(stream_sid)
                self.sig.turn_complete.emit(res)
            except Exception as e:
                self.voice.end_stream_session(stream_sid)
                self.sig.turn_complete.emit({"speak": "Oops, hit a tiny snag—check the panel.", "display": f"**Error:** `{e}`", "thinking": "", "streamed_chunks": 0, "used_tools": False})
            finally:
                restore_system_cursor()
                self.busy_lock.release()

        threading.Thread(target=worker, daemon=True).start()

    def _on_turn_complete(self, res: dict) -> None:
        disp, spk, th = res.get("display", ""), res.get("speak", ""), res.get("thinking", "")
        self.panel.add_nexa_message(disp, thinking=th)
        self.memory.save_chat_message(self.current_chat_id, "assistant", spk or disp, display_md=disp, thinking=th)
        self.panel.set_live_caption("Ready • Say 'Hey Nexa', press Alt+S to snip, or type below")
        if not self.voice.is_speaking():
            self.slime.set_state("idle")
        if res.get("used_tools"):
            self.voice.play_sfx("done")

        # ZERO unwanted auto-open popups! Only open panel automatically for real Markdown tables or code blocks (if enabled).
        has_rich_visual = ("|" in disp and "---" in disp) or ("```" in disp)
        if has_rich_visual and self.cfg.get("auto_open_tables", True):
            self.show_panel_near_slime()

        if res.get("streamed_chunks", 0) == 0 and spk and not self.voice.is_speaking():
            self.voice.speak(spk)

    def quit_app(self) -> None:
        self._running = False
        self.abort_event.set()
        restore_system_cursor()
        self.scheduler.stop()
        self.voice.stop()
        self.voice.notify_aop("shutdown")
        for box in list(self._active_timers):
            try: box.close()
            except Exception: pass
        if self._aop_proc and self._aop_proc.poll() is None:
            try: self._aop_proc.terminate()
            except Exception: pass
        self.tray.hide()
        self.qt_app.quit()

    def run(self) -> None:
        self.voice.start()
        self.scheduler.start()
        self._spawn_aop_daemon()
        self.voice.play_sfx("show")
        self.slime.summon_show()
        if self.cfg.get("auto_open_stt_bridge", True):
            QTimer.singleShot(650, lambda: self.voice.open_browser_bridge(hidden=True))
        QTimer.singleShot(1100, lambda: self.voice.speak("Hey Saad! Nexa version 5 is live with swarm agents, RAG memory, skills, and your squishy cursor!"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

###NEXA_FILE:start.bat###
@echo off
setlocal
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Virtual environment not found. Please run setup.bat first!
    pause
    exit /b 1
)
".venv\Scripts\python.exe" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close()" >nul 2>&1
echo Starting NEXA AI v5.0 Companion (Developed by Saad Shareef)...
echo (Minimize this window or close it anytime to exit Nexa cleanly)
".venv\Scripts\python.exe" src\nexa_app.py
if errorlevel 1 (
    echo.
    echo [NEXA exited with an error. Review log above.]
    pause
)

###NEXA_FILE:src/web_stt_bridge.html###
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>Nexa Voice Bridge v4.0</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', system-ui, sans-serif; }
    body { background: radial-gradient(circle at top, #1f2235 0%, #121420 100%); color: #f3f6ff; height: 100vh; display: flex; align-items: center; justify-content: center; padding: 12px; overflow: hidden; user-select: none; }
    .card { width: 100%; max-width: 342px; background: rgba(26, 29, 44, 0.92); border: 1px solid rgba(178, 232, 255, 0.25); border-radius: 22px; padding: 14px 16px; text-align: center; }
    .orb-wrap { display: flex; justify-content: center; margin-bottom: 7px; }
    .orb { width: 38px; height: 38px; border-radius: 50%; background: radial-gradient(circle at 35% 30%, #f0feff, #9be8f5 58%, #68c5e8 100%); transition: transform 0.12s ease; }
    .orb.listening { background: radial-gradient(circle at 35% 30%, #f0fff6, #8ef0c0 58%, #52c997 100%); }
    .orb.disconnected { background: radial-gradient(circle at 35% 30%, #ffe4e6, #fda4af 58%, #e11d48 100%); }
    h2 { font-size: 13px; font-weight: 700; color: #dbeafe; }
    .status { font-size: 11px; color: #a5f3fc; margin-top: 2px; min-height: 15px; }
    .transcript { margin-top: 8px; padding: 8px 10px; min-height: 46px; max-height: 68px; overflow-y: auto; background: rgba(15, 18, 28, 0.80); border-radius: 12px; font-size: 12px; color: #f8fafc; border: 1px solid rgba(165, 243, 252, 0.18); line-height: 1.38; }
    .meters { display: flex; gap: 6px; margin-top: 7px; align-items: center; }
    .meter-lbl { font-size: 9.5px; color: #94a3b8; width: 34px; text-align: left; }
    .bar-wrap { flex: 1; height: 5px; background: rgba(255,255,255,0.08); border-radius: 4px; overflow: hidden; }
    .bar-mic { height: 100%; width: 0%; background: linear-gradient(90deg, #8ef0c0, #7dd3fc); }
    .bar-sil { height: 100%; width: 0%; background: linear-gradient(90deg, #c4b5fd, #f9a8d4); }
    .row { display: flex; gap: 7px; margin-top: 10px; justify-content: center; }
    button { background: linear-gradient(135deg, #7dd3fc, #a5b4fc); color: #0f172a; border: none; border-radius: 12px; padding: 6px 12px; font-size: 11.5px; font-weight: 700; cursor: pointer; }
    button.sec { background: rgba(148, 163, 184, 0.18); color: #cbd5e1; font-weight: 600; }
    .hint { font-size: 10px; color: #7c859e; margin-top: 8px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="orb-wrap"><div id="orb" class="orb disconnected"></div></div>
    <h2>Nexa Voice Bridge v4.0</h2>
    <div id="status" class="status">Connecting...</div>
    <div id="transcript" class="transcript">Running silently in background...</div>
    <div class="meters"><span class="meter-lbl">Voice</span><div class="bar-wrap"><div id="barMic" class="bar-mic"></div></div></div>
    <div class="meters"><span class="meter-lbl">Pause</span><div class="bar-wrap"><div id="barSil" class="bar-sil"></div></div></div>
    <div class="row">
      <button id="btnListen">Test Mic</button>
      <button id="btnOneBreath" class="sec">One-Breath: OFF</button>
    </div>
    <div class="hint">Hidden background worker • Real-mic silence guard</div>
  </div>
  <script>
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    const orb = document.getElementById('orb'), statusEl = document.getElementById('status'), transEl = document.getElementById('transcript');
    const barMic = document.getElementById('barMic'), barSil = document.getElementById('barSil'), btnListen = document.getElementById('btnListen'), btnOneBreath = document.getElementById('btnOneBreath');
    let ws = null, rec = null, recGen = 0, mode = 'idle', oneBreathEnabled = false, activeLang = 'en-US', silenceMs = 1800;
    let committedText = '', sessionFinal = '', sessionInterim = '', committing = false, commandStartTs = 0, lastSpeechActiveTs = 0, lastTextChangeTs = 0, lastCleanedText = '';
    let audioCtx = null, analyser = null, micStream = null, micData = null, micNoiseFloor = 0.010, micVoiceActive = false;

    const WAKE_START_RE = /^(?:(?:hey|hi|ok|okay|yo|hello|a|ay|ey)\s+)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)[,.\s!?]*/i;
    const BARE_WAKE_RE = /^(?:(?:hey|hi|ok|okay|yo|hello|ay|ey)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|nex|neks|nexus|nectar|alexa)[,.\s!?]*$/i;
    const ONE_BREATH_WAKE_RE = /\b(?:hey|hi|okay|ay|ey)\s+(?:nexa|neksa|necksa|nexta|nessa|naxa|nixa|nesa|alexa)\b/i;
    const CONNECTOR_END_RE = /\b(?:and|or|but|so|to|for|of|in|on|at|with|that|the|a|an|my|this|is|are|um|uh|like|please|can|could|just|about|into|from|click|open|type|write|search|create|run|set|volume)\s*$/i;

    async function ensureMicAnalyser() {
      if (analyser) { if (audioCtx && audioCtx.state === 'suspended') { try { await audioCtx.resume(); } catch (e) {} } return true; }
      try {
        micStream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true } });
        audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        const src = audioCtx.createMediaStreamSource(micStream);
        analyser = audioCtx.createAnalyser(); analyser.fftSize = 512; micData = new Float32Array(analyser.fftSize); src.connect(analyser);
        return true;
      } catch (e) { return false; }
    }
    function sampleMicRMS() { if (!analyser || !micData) return 0; analyser.getFloatTimeDomainData(micData); let s = 0; for (let i = 0; i < micData.length; i++) s += micData[i] * micData[i]; return Math.sqrt(s / micData.length); }
    function stripWakePrefix(text) { let s = (text || '').trim(); if (!s || BARE_WAKE_RE.test(s)) return ''; s = s.replace(WAKE_START_RE, '').trim(); return BARE_WAKE_RE.test(s) ? '' : s; }
    function getCombinedRaw() { return [committedText, sessionFinal, sessionInterim].filter(Boolean).join(' ').replace(/\s+/g, ' ').trim(); }
    function setUI(state, text) { statusEl.textContent = text; orb.className = 'orb' + (state === 'listening' ? ' listening' : state === 'disconnected' ? ' disconnected' : ''); }
    function sendWS(obj) { if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(obj)); }

    function onGuardTick() {
      const now = performance.now(), rms = sampleMicRMS(), thresh = Math.max(0.012, micNoiseFloor * 2.1);
      if (rms > thresh) { micVoiceActive = true; if (mode === 'command') lastSpeechActiveTs = now; }
      else { micVoiceActive = false; micNoiseFloor = micNoiseFloor * 0.97 + rms * 0.03; }
      barMic.style.width = Math.min(100, Math.round((rms / 0.14) * 100)) + '%';
      if (mode !== 'command' || committing) { barSil.style.width = '0%'; return; }
      const cleaned = stripWakePrefix(getCombinedRaw());
      if (!cleaned) { barSil.style.width = '0%'; if (now - commandStartTs > 7500 && !micVoiceActive) commitCurrentUtterance(); return; }
      if (micVoiceActive) { barSil.style.width = '0%'; return; }
      const silentElapsed = now - Math.max(lastSpeechActiveTs, lastTextChangeTs);
      const targetMs = Math.max(1000, silenceMs + (CONNECTOR_END_RE.test(cleaned) ? 700 : 0));
      barSil.style.width = Math.min(100, (silentElapsed / targetMs) * 100) + '%';
      if (silentElapsed >= targetMs) commitCurrentUtterance();
    }
    try { const w = new Worker(URL.createObjectURL(new Blob(['setInterval(() => postMessage(1), 40);'], { type: 'application/javascript' }))); w.onmessage = onGuardTick; } catch (e) { setInterval(onGuardTick, 40); }

    function commitCurrentUtterance() {
      if (mode !== 'command' || committing) return;
      committing = true; barSil.style.width = '100%';
      setTimeout(() => {
        const finalClean = stripWakePrefix(getCombinedRaw());
        committedText = ''; sessionFinal = ''; sessionInterim = ''; lastCleanedText = ''; barSil.style.width = '0%';
        const oldR = rec; recGen++; mode = oneBreathEnabled ? 'one_breath' : 'idle';
        if (oldR) { try { oldR.stop(); } catch (e) {} }
        if (finalClean) { transEl.textContent = 'Sent: ' + finalClean; sendWS({ type: 'final', text: finalClean }); }
        else { sendWS({ type: 'stt_ended', reason: 'silence' }); }
        setUI('ready', oneBreathEnabled ? 'One-Breath Ready' : 'Background Ready'); committing = false;
        if (oneBreathEnabled) setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 200);
      }, 250);
    }

    async function launchRecognition(targetMode) {
      if (!SpeechRec) return;
      await ensureMicAnalyser();
      const oldRec = rec, myGen = ++recGen; if (oldRec) { try { oldRec.abort(); } catch (e) {} }
      mode = targetMode; committing = false; sessionFinal = ''; sessionInterim = '';
      if (targetMode === 'command') { committedText = ''; lastCleanedText = ''; commandStartTs = performance.now(); lastSpeechActiveTs = commandStartTs; lastTextChangeTs = commandStartTs; }
      const r = new SpeechRec(); r.lang = activeLang; r.interimResults = true; r.maxAlternatives = 1; r.continuous = true; rec = r;
      r.onstart = () => { if (myGen !== recGen) return; if (mode === 'command') { setUI('listening', 'Listening...'); sendWS({ type: 'stt_started' }); } else if (mode === 'one_breath') setUI('ready', 'One-Breath Active'); };
      r.onresult = (event) => {
        if (myGen !== recGen) return;
        let finals = '', interims = '';
        for (let i = 0; i < event.results.length; i++) { const p = event.results[i][0].transcript; if (event.results[i].isFinal) finals += p + ' '; else interims += p; }
        sessionFinal = finals.trim(); sessionInterim = interims.trim();
        if (mode === 'one_breath') {
          const full = (sessionFinal + ' ' + sessionInterim).trim(), m = full.match(ONE_BREATH_WAKE_RE);
          if (m) {
            const after = full.slice(m.index + m[0].length).replace(/^[,.\s!?]+/, '').trim();
            mode = 'command'; committing = false; committedText = after; sessionFinal = ''; sessionInterim = ''; lastCleanedText = after;
            commandStartTs = performance.now(); lastSpeechActiveTs = commandStartTs; lastTextChangeTs = commandStartTs;
            setUI('listening', 'Listening...'); sendWS({ type: 'one_breath_wake', text: after });
            if (after) { transEl.textContent = after; sendWS({ type: 'interim', text: after }); }
          }
          return;
        }
        if (mode !== 'command' || committing) return;
        const cleaned = stripWakePrefix(getCombinedRaw()); if (!cleaned) return;
        if (cleaned !== lastCleanedText) { lastCleanedText = cleaned; lastTextChangeTs = performance.now(); transEl.textContent = cleaned; sendWS({ type: 'interim', text: cleaned }); }
      };
      r.onerror = (ev) => { if (myGen !== recGen) return; if (ev.error === 'not-allowed' || ev.error === 'service-not-allowed') { mode = 'idle'; setUI('disconnected', 'Click Test Mic once to allow!'); sendWS({ type: 'error', error: 'mic_permission_denied' }); } };
      r.onend = () => {
        if (myGen !== recGen) return;
        if (mode === 'command' && !committing) {
          const snap = [sessionFinal, sessionInterim].filter(Boolean).join(' ').trim();
          if (snap) committedText = [committedText, snap].filter(Boolean).join(' ').trim();
          sessionFinal = ''; sessionInterim = '';
          setTimeout(() => { if (myGen === recGen && mode === 'command' && !committing) { const nr = new SpeechRec(); nr.lang = activeLang; nr.interimResults = true; nr.continuous = true; nr.onstart = r.onstart; nr.onresult = r.onresult; nr.onerror = r.onerror; nr.onend = r.onend; rec = nr; try { nr.start(); } catch (e) {} } }, 50);
          return;
        }
        if (mode === 'one_breath' && oneBreathEnabled) setTimeout(() => { if (myGen === recGen && mode === 'one_breath' && oneBreathEnabled) launchRecognition('one_breath'); }, 220);
      };
      try { r.start(); } catch (e) { setTimeout(() => { if (myGen === recGen) { try { r.start(); } catch (err) {} } }, 120); }
    }
    function stopAll() { recGen++; committing = false; mode = oneBreathEnabled ? 'one_breath' : 'idle'; if (rec) { try { rec.abort(); } catch (e) {} } committedText = ''; sessionFinal = ''; sessionInterim = ''; lastCleanedText = ''; barSil.style.width = '0%'; setUI('ready', 'Background Ready'); if (oneBreathEnabled) setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 220); }
    function applyOneBreath(en) { oneBreathEnabled = !!en; btnOneBreath.textContent = 'One-Breath: ' + (oneBreathEnabled ? 'ON' : 'OFF'); if (oneBreathEnabled && mode === 'idle') launchRecognition('one_breath'); else if (!oneBreathEnabled && mode === 'one_breath') stopAll(); }
    function connectWS() {
      const proto = location.protocol === 'https:' ? 'wss' : 'ws';
      ws = new WebSocket(`${proto}://${location.host}/ws/stt`);
      ws.onopen = () => { setUI('ready', 'Background Ready'); sendWS({ type: 'hello', engine: 'web_speech_v4' }); ensureMicAnalyser(); };
      ws.onmessage = (ev) => { try { const msg = JSON.parse(ev.data); if (msg.cmd === 'reload') { location.reload(); return; } if (msg.cmd === 'start') { if (msg.lang) activeLang = msg.lang; if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800; launchRecognition('command'); } else if (msg.cmd === 'stop') stopAll(); else if (msg.cmd === 'config') { if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800; if (typeof msg.one_breath === 'boolean') applyOneBreath(msg.one_breath); } } catch (e) {} };
      ws.onclose = () => { setUI('disconnected', 'Reconnecting...'); setTimeout(connectWS, 1200); };
    }
    btnListen.onclick = () => { if (mode === 'command') commitCurrentUtterance(); else launchRecognition('command'); };
    btnOneBreath.onclick = () => { applyOneBreath(!oneBreathEnabled); sendWS({ type: 'one_breath_changed', enabled: oneBreathEnabled }); };
    connectWS();
  </script>
</body>
</html>

###NEXA_FILE:src/post_update_v5.py###
"""Nexa v5.0 Post-Update Initializer + 64-bit Win32 Cursor & BM25 Auto-Hardener."""
import json
import pathlib
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "src"))


def apply_safety_patches():
    # 1. Harden 64-bit HANDLE argtypes on LoadImageW & DestroyCursor in src/win_utils.py
    wu = ROOT / "src" / "win_utils.py"
    if wu.exists():
        s = wu.read_text("utf-8")
        old_sig = "u32.LoadImageW.restype = wintypes.HANDLE"
        new_sig = (
            "u32.LoadImageW.argtypes = [wintypes.HINSTANCE, wintypes.LPCWSTR, wintypes.UINT, ctypes.c_int, ctypes.c_int, wintypes.UINT]\n"
            "        u32.LoadImageW.restype = wintypes.HANDLE\n"
            "        u32.DestroyCursor.argtypes = [wintypes.HANDLE]; u32.DestroyCursor.restype = wintypes.BOOL"
        )
        if "DestroyCursor.argtypes" not in s and old_sig in s:
            wu.write_text(s.replace(old_sig, new_sig, 1), encoding="utf-8")

    # 2. Fix SQLite FTS5 BM25 score polarity (more negative = stronger match!) & chat_fts cleanup in src/rag_memory.py
    rm = ROOT / "src" / "rag_memory.py"
    if rm.exists():
        s = rm.read_text("utf-8")
        s = s.replace(
            "bm25_scores[int(rid)] = 1.0 / (1.0 + max(0.0, -float(rank)))",
            "bm25_scores[int(rid)] = min(1.0, abs(float(rank)) / (abs(float(rank)) + 1.0))",
        )
        old_del = 'c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,))'
        new_del = 'c.execute("DELETE FROM chat_fts WHERE chat_id = ?", (chat_id,))\n            c.execute("DELETE FROM saved_chats WHERE id = ?", (chat_id,))'
        if "DELETE FROM chat_fts" not in s and old_del in s:
            s = s.replace(old_del, new_del, 1)
        rm.write_text(s, encoding="utf-8")


def main():
    apply_safety_patches()

    from rag_memory import RAGMemorySystem
    from skills_manager import SkillsManager
    from win_utils import ensure_squishy_cursor_file

    # 1. Update config.json safely
    cfg_p = ROOT / "config.json"
    cfg = json.loads(cfg_p.read_text("utf-8")) if cfg_p.exists() else {}
    cfg.setdefault("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")
    cfg.setdefault("base_url", "")
    cfg["max_context_tokens"] = 1000000
    cfg["max_output_tokens"] = 32768
    cfg.setdefault("fast_mode", True)
    cfg["max_agent_steps"] = 16
    cfg.setdefault("stt_silence_ms", 1800)
    cfg.setdefault("one_breath_mode", False)
    cfg["wake_sensitivity"] = float(cfg.get("wake_sensitivity", 0.72))
    cfg.setdefault("slime_scale", 1.0)
    cfg.setdefault("sfx_enabled", True)
    cfg["auto_open_tables"] = True
    cfg["tts_voice"] = "en-US-AvaNeural"
    cfg["tts_rate"] = "+6%"
    cfg["tts_pitch"] = "+5Hz"
    cfg_p.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print("      [OK] config.json upgraded to v5.0")

    # 2. Generate supersampled cute squishy mochi hardware cursor (.cur)
    cur_path = ensure_squishy_cursor_file(ROOT / "assets" / "nexa_squishy.cur")
    print(f"      [OK] Generated cute squishy mochi AI cursor: {cur_path.name}")

    # 3. Seed Memory files (SOUL.md, USER.md, MEMORY.md, daily/) & SQLite RAG DB
    mem = RAGMemorySystem(ROOT)
    print(f"      [OK] Local Vector RAG Memory ready ({mem.backend_label()})")

    # 4. Seed built-in Hermes-style starter skills
    sk = SkillsManager(ROOT)
    print(f"      [OK] Skills System ready ({len(sk.list_skills())} starter skills installed)")

    # 5. Rebuild Far-Field 70-80% Fuzzy "Hey Nexa" BPE grammar (14 calibrated variants!)
    bpe = ROOT / "models" / "kws" / "bpe.model"
    if bpe.exists():
        import sentencepiece as spm
        sp = spm.SentencePieceProcessor(model_file=str(bpe))
        phrases = [
            ("HEY NEXA", 2.9, 0.14), ("HEY NEKSA", 2.9, 0.14), ("HEY NECKSA", 2.8, 0.15),
            ("HEY NEXSA", 2.8, 0.15), ("HEY NESSA", 2.6, 0.17), ("HEY NIXA", 2.6, 0.17),
            ("HEY NAXA", 2.6, 0.17), ("HEY NEXTA", 2.5, 0.18), ("HEY NESA", 2.6, 0.17),
            ("HEY NEX", 2.4, 0.20), ("HEY NEKS", 2.4, 0.20), ("HEY NECKS", 2.3, 0.21),
            ("AY NEXA", 2.5, 0.18), ("EY NEXA", 2.5, 0.18),
        ]
        lines = [" ".join(sp.encode(p, out_type=str)) + f" :{b} #{t} @HEY_NEXA" for p, b, t in phrases]
        (ROOT / "models" / "keywords.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
        print(f"      [OK] Far-field 70-80% fuzzy 'Hey Nexa' grammar built ({len(lines)} variants)")

    print("\n========================================================================")
    print("   NEXA v5.0 READY! Developed by Saad Shareef")
    print("   Hotkeys: Ctrl+Alt+Space (Talk) | Alt+S (Snip) | Alt+H (Hide) | F12 (Stop)")
    print("========================================================================")


if __name__ == "__main__":
    main()

:: ===UPD5_END===