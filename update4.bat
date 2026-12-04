@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v4.0 STAGE 4 UPGRADE (update4.bat)
echo    - Shy One-Eye Border-Peeking Squishy Slime (Left/Right/Top/Bottom!)
echo    - Invisible Background Voice Bridge (zero window, zero taskbar icon!)
echo    - Exact 0-100%% System Volume Control (pycaw + 25ms local fast-path)
echo    - Full Clipboard Suite (Read, Write, Append, Edit + 10-Item History)
echo    - Free DuckDuckGo Web Search + Webpage Reader + System Info
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%". Run update4.bat next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"
set "VENV_PIP=%CD%\.venv\Scripts\pip.exe"

echo [1/4] Stopping any running Nexa background processes cleanly...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close()" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/4] Writing v4.0 upgraded modules (preserving .env, Workspace and Memory)...
"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===UPD4_'+'START==='; m2=':: ===UPD4_'+'END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All v4.0 modules written cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to write updated files!
    pause
    exit /b 1
)

echo [3/4] Installing lightweight Stage 4 wheels (pycaw, comtypes, ddgs, beautifulsoup4)...
"%VENV_PIP%" install --prefer-binary pycaw comtypes ddgs beautifulsoup4 --quiet
if errorlevel 1 (
    echo       Retrying with fallback duckduckgo-search if needed...
    "%VENV_PIP%" install --prefer-binary pycaw comtypes duckduckgo-search beautifulsoup4 --quiet
)

echo [4/4] Running quick Stage 4 self-test (Volume + DuckDuckGo + Hidden Bridge)...
"%VENV_PY%" -c "import sys; sys.path.insert(0,'src'); from win_utils import get_system_volume, get_system_stats; v=get_system_volume(); st=get_system_stats(); print(f'      [OK] Master Volume : {v[\"percent\"]}%% (Muted: {v[\"muted\"]})'); print(f'      [OK] System Info   : RAM {st[\"ram_percent\"]}%% | Battery {st[\"battery\"]}'); ok_ddg=False; exec('try:\n from ddgs import DDGS\n ok_ddg=True\nexcept Exception:\n try:\n  from duckduckgo_search import DDGS\n  ok_ddg=True\n except Exception: pass'); print(f'      [OK] DuckDuckGo    : {\"Ready\" if ok_ddg else \"Fallback Instant API\"}')"

echo.
echo ========================================================================
echo    NEXA v4.0 UPGRADE COMPLETE!
echo    - Drag Nexa to ANY screen edge to see her shy 1-eye border peek!
echo    - Voice Bridge now runs silently in the background (no window!)
echo    - Try: "Set volume to 45%%", "Search latest AI news", "Edit my clipboard"
echo ========================================================================
echo.
set /p "RUN_NOW=Launch Nexa v4.0 right now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===UPD4_START===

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
aiohttp>=3.10.0
markdown>=3.6
pynput>=1.7.7
python-dotenv>=1.0.1

###NEXA_FILE:src/win_utils.py###
"""Windows native utilities v4.0: Exact 0-100% Volume (pycaw), Hidden Window Controls, System Stats, DPI v2, EcoQoS."""
import ctypes
from ctypes import wintypes
import datetime
import sys
import time
from typing import Dict, List, Tuple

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


def find_windows_by_title(title_substr: str) -> List[int]:
    """Find all top-level HWNDs (visible OR hidden) whose title contains title_substr."""
    if not IS_WIN: return []
    matches: List[int] = []
    tgt = title_substr.lower()
    u32 = ctypes.windll.user32

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def cb(hwnd, lp):
        n = u32.GetWindowTextLengthW(hwnd)
        if n > 0:
            b = ctypes.create_unicode_buffer(n + 1)
            u32.GetWindowTextW(hwnd, b, n + 1)
            if tgt in b.value.lower():
                matches.append(int(hwnd))
        return True

    u32.EnumWindows(cb, 0)
    return matches


def set_window_visible(hwnd: int, visible: bool, move_onscreen: bool = False) -> bool:
    if not IS_WIN or not hwnd: return False
    try:
        u32 = ctypes.windll.user32
        if visible:
            if move_onscreen:
                u32.MoveWindow(wintypes.HWND(hwnd), 120, 120, 368, 296, True)
            u32.ShowWindow(wintypes.HWND(hwnd), 5)  # SW_SHOW
            u32.SetForegroundWindow(wintypes.HWND(hwnd))
        else:
            u32.ShowWindow(wintypes.HWND(hwnd), 0)  # SW_HIDE (removed from screen, taskbar & Alt+Tab!)
        return True
    except Exception:
        return False


def is_window_visible(hwnd: int) -> bool:
    if not IS_WIN or not hwnd: return False
    try:
        return bool(ctypes.windll.user32.IsWindowVisible(wintypes.HWND(hwnd)))
    except Exception:
        return False


# =========================================================================
# EXACT WINDOWS MASTER VOLUME CONTROL (0 - 100%, COM-SAFE UNIVERSAL PYCAW)
# =========================================================================
def _with_endpoint_volume(fn):
    if not IS_WIN:
        return None
    import comtypes
    from pycaw.pycaw import AudioUtilities, IAudioEndpointVolume

    comtypes.CoInitialize()
    try:
        dev = AudioUtilities.GetSpeakers()
        # Universal support for both 2025/2026 pycaw (dev.EndpointVolume) and classic pycaw (dev.Activate)
        vol = getattr(dev, "EndpointVolume", None)
        if vol is None:
            iface = dev.Activate(IAudioEndpointVolume._iid_, comtypes.CLSCTX_ALL, None)
            vol = ctypes.cast(iface, ctypes.POINTER(IAudioEndpointVolume))
        return fn(vol)
    finally:
        try:
            comtypes.CoUninitialize()
        except Exception:
            pass


def get_system_volume() -> Dict:
    try:
        return _with_endpoint_volume(
            lambda v: {"percent": int(round(float(v.GetMasterVolumeLevelScalar()) * 100)), "muted": bool(v.GetMute())}
        ) or {"percent": 50, "muted": False}
    except Exception:
        return {"percent": 50, "muted": False}


def set_system_volume(percent: int) -> str:
    lvl = max(0, min(100, int(round(float(percent)))))
    try:
        def _apply(v):
            if lvl > 0 and v.GetMute():
                v.SetMute(0, None)
            v.SetMasterVolumeLevelScalar(lvl / 100.0, None)
            return int(round(float(v.GetMasterVolumeLevelScalar()) * 100))
        actual = _with_endpoint_volume(_apply)
        return f"SUCCESS: System volume set to {actual}%."
    except Exception as e:
        return f"Volume error: {e}"


def adjust_system_volume(delta: int) -> str:
    cur = get_system_volume()["percent"]
    return set_system_volume(cur + int(delta))


def set_system_mute(muted: bool) -> str:
    try:
        _with_endpoint_volume(lambda v: v.SetMute(1 if muted else 0, None))
        return "SUCCESS: System audio muted." if muted else "SUCCESS: System audio unmuted."
    except Exception as e:
        return f"Mute error: {e}"


def get_system_stats() -> Dict:
    now_str = datetime.datetime.now().strftime("%A, %B %d, %Y %I:%M %p")
    ram_pct, ram_total_gb, ram_avail_gb = 0, 0.0, 0.0
    battery_str = "Desktop / AC Power"
    if IS_WIN:
        try:
            class MEMORYSTATUSEX(ctypes.Structure):
                _fields_ = [
                    ("dwLength", wintypes.DWORD), ("dwMemoryLoad", wintypes.DWORD),
                    ("ullTotalPhys", ctypes.c_uint64), ("ullAvailPhys", ctypes.c_uint64),
                    ("ullTotalPageFile", ctypes.c_uint64), ("ullAvailPageFile", ctypes.c_uint64),
                    ("ullTotalVirtual", ctypes.c_uint64), ("ullAvailVirtual", ctypes.c_uint64),
                    ("ullAvailExtendedVirtual", ctypes.c_uint64),
                ]
            ms = MEMORYSTATUSEX(); ms.dwLength = ctypes.sizeof(MEMORYSTATUSEX)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(ms)):
                ram_pct = int(ms.dwMemoryLoad)
                ram_total_gb = round(ms.ullTotalPhys / (1024 ** 3), 1)
                ram_avail_gb = round(ms.ullAvailPhys / (1024 ** 3), 1)
        except Exception:
            pass
        try:
            class SYSTEM_POWER_STATUS(ctypes.Structure):
                _fields_ = [
                    ("ACLineStatus", ctypes.c_byte), ("BatteryFlag", ctypes.c_byte),
                    ("BatteryLifePercent", ctypes.c_byte), ("SystemStatusFlag", ctypes.c_byte),
                    ("BatteryLifeTime", wintypes.DWORD), ("BatteryFullLifeTime", wintypes.DWORD),
                ]
            ps = SYSTEM_POWER_STATUS()
            if ctypes.windll.kernel32.GetSystemPowerStatus(ctypes.byref(ps)):
                pct = ps.BatteryLifePercent & 0xFF
                if pct <= 100:
                    plugged = "Charging / Plugged in" if ps.ACLineStatus == 1 else "On Battery"
                    battery_str = f"{pct}% ({plugged})"
        except Exception:
            pass
    vol = get_system_volume()
    return {
        "time": now_str,
        "ram_percent": ram_pct,
        "ram_total_gb": ram_total_gb,
        "ram_avail_gb": ram_avail_gb,
        "battery": battery_str,
        "volume_percent": vol["percent"],
        "volume_muted": vol["muted"],
    }


def send_vk_key(vk_code: int) -> None:
    if not IS_WIN: return
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0)
    ctypes.windll.user32.keybd_event(vk_code, 0, 0x0002, 0)


def media_action(action: str) -> str:
    act = action.lower().strip()
    if act == "volume_up": return adjust_system_volume(+10)
    if act == "volume_down": return adjust_system_volume(-10)
    if act == "mute":
        cur = get_system_volume()
        return set_system_mute(not cur["muted"])
    if act == "unmute": return set_system_mute(False)
    vk_map = {"next": 0xB0, "previous": 0xB1, "stop_media": 0xB2, "play_pause": 0xB3}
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
    const orb = document.getElementById('orb');
    const statusEl = document.getElementById('status');
    const transEl = document.getElementById('transcript');
    const barMic = document.getElementById('barMic');
    const barSil = document.getElementById('barSil');
    const btnListen = document.getElementById('btnListen');
    const btnOneBreath = document.getElementById('btnOneBreath');

    let ws = null, rec = null, recGen = 0, mode = 'idle';
    let oneBreathEnabled = false, activeLang = 'en-US', silenceMs = 1800;
    let committedText = '', sessionFinal = '', sessionInterim = '', committing = false;
    let commandStartTs = 0, lastSpeechActiveTs = 0, lastTextChangeTs = 0, lastCleanedText = '';

    let audioCtx = null, analyser = null, micStream = null, micData = null;
    let micNoiseFloor = 0.010, micVoiceActive = false;

    const WAKE_START_RE = /^(?:(?:hey|hi|ok|okay|yo|hello|a)\s+)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*/i;
    const BARE_WAKE_RE = /^(?:(?:hey|hi|ok|okay|yo|hello)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*$/i;
    const ONE_BREATH_WAKE_RE = /\b(?:hey|hi|okay)\s+(?:nexa|neksa|necksa|nexta|nessa|naxa|alexa)\b/i;
    const CONNECTOR_END_RE = /\b(?:and|or|but|so|to|for|of|in|on|at|with|that|the|a|an|my|this|is|are|um|uh|like|please|can|could|just|about|into|from|click|open|type|write|search|create|run|set|volume)\s*$/i;

    async function ensureMicAnalyser() {
      if (analyser) {
        if (audioCtx && audioCtx.state === 'suspended') { try { await audioCtx.resume(); } catch (e) {} }
        return true;
      }
      try {
        micStream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true } });
        audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        const src = audioCtx.createMediaStreamSource(micStream);
        analyser = audioCtx.createAnalyser();
        analyser.fftSize = 512;
        micData = new Float32Array(analyser.fftSize);
        src.connect(analyser);
        return true;
      } catch (e) { return false; }
    }

    function sampleMicRMS() {
      if (!analyser || !micData) return 0;
      analyser.getFloatTimeDomainData(micData);
      let sum = 0;
      for (let i = 0; i < micData.length; i++) sum += micData[i] * micData[i];
      return Math.sqrt(sum / micData.length);
    }

    function stripWakePrefix(text) {
      let s = (text || '').trim();
      if (!s || BARE_WAKE_RE.test(s)) return '';
      s = s.replace(WAKE_START_RE, '').trim();
      return BARE_WAKE_RE.test(s) ? '' : s;
    }

    function getCombinedRaw() { return [committedText, sessionFinal, sessionInterim].filter(Boolean).join(' ').replace(/\s+/g, ' ').trim(); }
    function setUI(state, text) { statusEl.textContent = text; orb.className = 'orb' + (state === 'listening' ? ' listening' : state === 'disconnected' ? ' disconnected' : ''); }
    function sendWS(obj) { if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(obj)); }

    function onGuardTick() {
      const now = performance.now();
      const rms = sampleMicRMS();
      const thresh = Math.max(0.014, micNoiseFloor * 2.2);
      if (rms > thresh) {
        micVoiceActive = true;
        if (mode === 'command') lastSpeechActiveTs = now;
      } else {
        micVoiceActive = false;
        micNoiseFloor = micNoiseFloor * 0.97 + rms * 0.03;
      }
      barMic.style.width = Math.min(100, Math.round((rms / 0.14) * 100)) + '%';

      if (mode !== 'command' || committing) { barSil.style.width = '0%'; return; }
      const cleaned = stripWakePrefix(getCombinedRaw());
      if (!cleaned) {
        barSil.style.width = '0%';
        if (now - commandStartTs > 7500 && !micVoiceActive) commitCurrentUtterance();
        return;
      }
      if (micVoiceActive) { barSil.style.width = '0%'; return; }
      const silentElapsed = now - Math.max(lastSpeechActiveTs, lastTextChangeTs);
      const targetMs = Math.max(1000, silenceMs + (CONNECTOR_END_RE.test(cleaned) ? 700 : 0));
      barSil.style.width = Math.min(100, (silentElapsed / targetMs) * 100) + '%';
      if (silentElapsed >= targetMs) commitCurrentUtterance();
    }

    // Inline Web Worker 40ms ticker — NEVER throttled by Chrome/Edge even when window is SW_HIDE!
    try {
      const wBlob = new Blob(['setInterval(() => postMessage(1), 40);'], { type: 'application/javascript' });
      const tickWorker = new Worker(URL.createObjectURL(wBlob));
      tickWorker.onmessage = onGuardTick;
    } catch (e) {
      setInterval(onGuardTick, 40);
    }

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
        setUI('ready', oneBreathEnabled ? 'One-Breath Ready' : 'Background Ready');
        committing = false;
        if (oneBreathEnabled) setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 200);
      }, 250);
    }

    async function launchRecognition(targetMode) {
      if (!SpeechRec) return;
      await ensureMicAnalyser();
      const oldRec = rec; const myGen = ++recGen;
      if (oldRec) { try { oldRec.abort(); } catch (e) {} }
      mode = targetMode; committing = false; sessionFinal = ''; sessionInterim = '';
      if (targetMode === 'command') {
        committedText = ''; lastCleanedText = '';
        commandStartTs = performance.now(); lastSpeechActiveTs = commandStartTs; lastTextChangeTs = commandStartTs;
      }
      const r = new SpeechRec();
      r.lang = activeLang; r.interimResults = true; r.maxAlternatives = 1; r.continuous = true;
      rec = r;

      r.onstart = () => {
        if (myGen !== recGen) return;
        if (mode === 'command') { setUI('listening', 'Listening...'); sendWS({ type: 'stt_started' }); }
        else if (mode === 'one_breath') { setUI('ready', 'One-Breath Active'); }
      };
      r.onresult = (event) => {
        if (myGen !== recGen) return;
        let finals = '', interims = '';
        for (let i = 0; i < event.results.length; i++) {
          const piece = event.results[i][0].transcript;
          if (event.results[i].isFinal) finals += piece + ' '; else interims += piece;
        }
        sessionFinal = finals.trim(); sessionInterim = interims.trim();
        if (mode === 'one_breath') {
          const full = (sessionFinal + ' ' + sessionInterim).trim();
          const m = full.match(ONE_BREATH_WAKE_RE);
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
        const cleaned = stripWakePrefix(getCombinedRaw());
        if (!cleaned) return;
        if (cleaned !== lastCleanedText) {
          lastCleanedText = cleaned; lastTextChangeTs = performance.now();
          transEl.textContent = cleaned; sendWS({ type: 'interim', text: cleaned });
        }
      };
      r.onerror = (ev) => {
        if (myGen !== recGen) return;
        if (ev.error === 'not-allowed' || ev.error === 'service-not-allowed') {
          mode = 'idle'; setUI('disconnected', 'Click Test Mic once to allow!');
          sendWS({ type: 'error', error: 'mic_permission_denied' });
        }
      };
      r.onend = () => {
        if (myGen !== recGen) return;
        if (mode === 'command' && !committing) {
          const snap = [sessionFinal, sessionInterim].filter(Boolean).join(' ').trim();
          if (snap) committedText = [committedText, snap].filter(Boolean).join(' ').trim();
          sessionFinal = ''; sessionInterim = '';
          setTimeout(() => {
            if (myGen === recGen && mode === 'command' && !committing) {
              const nr = new SpeechRec(); nr.lang = activeLang; nr.interimResults = true; nr.continuous = true;
              nr.onstart = r.onstart; nr.onresult = r.onresult; nr.onerror = r.onerror; nr.onend = r.onend;
              rec = nr; try { nr.start(); } catch (e) {}
            }
          }, 50);
          return;
        }
        if (mode === 'one_breath' && oneBreathEnabled) setTimeout(() => { if (myGen === recGen && mode === 'one_breath' && oneBreathEnabled) launchRecognition('one_breath'); }, 220);
      };
      try { r.start(); } catch (e) { setTimeout(() => { if (myGen === recGen) { try { r.start(); } catch (err) {} } }, 120); }
    }

    function stopAll() {
      recGen++; committing = false; mode = oneBreathEnabled ? 'one_breath' : 'idle';
      if (rec) { try { rec.abort(); } catch (e) {} }
      committedText = ''; sessionFinal = ''; sessionInterim = ''; lastCleanedText = ''; barSil.style.width = '0%';
      setUI('ready', 'Background Ready');
      if (oneBreathEnabled) setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 220);
    }

    function applyOneBreath(en) {
      oneBreathEnabled = !!en; btnOneBreath.textContent = 'One-Breath: ' + (oneBreathEnabled ? 'ON' : 'OFF');
      if (oneBreathEnabled && mode === 'idle') launchRecognition('one_breath');
      else if (!oneBreathEnabled && mode === 'one_breath') stopAll();
    }

    function connectWS() {
      const proto = location.protocol === 'https:' ? 'wss' : 'ws';
      ws = new WebSocket(`${proto}://${location.host}/ws/stt`);
      ws.onopen = () => {
        setUI('ready', 'Background Ready');
        sendWS({ type: 'hello', engine: 'web_speech_v4' });
        ensureMicAnalyser();
      };
      ws.onmessage = (ev) => {
        try {
          const msg = JSON.parse(ev.data);
          if (msg.cmd === 'reload') { location.reload(); return; }
          if (msg.cmd === 'start') {
            if (msg.lang) activeLang = msg.lang;
            if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800;
            launchRecognition('command');
          } else if (msg.cmd === 'stop') stopAll();
          else if (msg.cmd === 'config') {
            if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800;
            if (typeof msg.one_breath === 'boolean') applyOneBreath(msg.one_breath);
          }
        } catch (e) {}
      };
      ws.onclose = () => { setUI('disconnected', 'Reconnecting...'); setTimeout(connectWS, 1200); };
    }

    btnListen.onclick = () => { if (mode === 'command') commitCurrentUtterance(); else launchRecognition('command'); };
    btnOneBreath.onclick = () => { applyOneBreath(!oneBreathEnabled); sendWS({ type: 'one_breath_changed', enabled: oneBreathEnabled }); };
    connectWS();
  </script>
</body>
</html>

###NEXA_FILE:src/voice_engine.py###
"""
Voice Engine v4.0:
- Runs Nexa Voice Bridge as a 100% INVISIBLE BACKGROUND PROCESS (isolated .voice_profile + pre-seeded Mic ALLOW + SW_HIDE!)
- Zero visible browser window & zero taskbar icon! (Optional Tray toggle to show/hide anytime)
- Concurrent Chunked Streaming Edge TTS (en-US-AvaNeural locked) + Cozy DSP Sound Effects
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
    def __init__(self, cfg: dict, on_stt_interim, on_stt_final, on_stt_state, on_bridge_status, on_mouth_level, on_tts_state, on_one_breath_wake, on_one_breath_toggled):
        self.cfg = cfg
        self.port = int(cfg.get("stt_bridge_port", 8765))
        self.aop_ctrl_port = int(cfg.get("aop_udp_ctrl_port", 8766))
        self.stt_lang = cfg.get("stt_lang", "en-US")
        self.silence_ms = int(cfg.get("stt_silence_ms", 1800))
        self.one_breath_mode = bool(cfg.get("one_breath_mode", False))
        self.sfx_enabled = bool(cfg.get("sfx_enabled", True))
        self.voice = cfg.get("tts_voice", "en-US-AvaNeural")
        self.rate = cfg.get("tts_rate", "+6%")
        self.pitch = cfg.get("tts_pitch", "+5Hz")

        self.on_stt_interim = on_stt_interim; self.on_stt_final = on_stt_final; self.on_stt_state = on_stt_state
        self.on_bridge_status = on_bridge_status; self.on_mouth_level = on_mouth_level; self.on_tts_state = on_tts_state
        self.on_one_breath_wake = on_one_breath_wake; self.on_one_breath_toggled = on_one_breath_toggled

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._ws_clients = set()
        self._bridge_proc = None
        self._running = True

        self._session_counter = 0; self._active_session = 0
        self._stop_event = threading.Event(); self._speaking = False
        self._text_q: queue.Queue = queue.Queue(); self._pcm_q: queue.Queue = queue.Queue(maxsize=8)
        self._sfx_cache = self._build_sfx_bank(); self._last_glide_sfx = 0.0

    def start(self) -> None:
        threading.Thread(target=self._run_server_thread, daemon=True).start()
        threading.Thread(target=self._tts_prefetch_worker, daemon=True).start()
        threading.Thread(target=self._tts_playback_worker, daemon=True).start()

    def stop(self) -> None:
        self._running = False
        self.stop_speaking()
        self._text_q.put(None); self._pcm_q.put(None)
        if self._bridge_proc and self._bridge_proc.poll() is None:
            try: self._bridge_proc.terminate()
            except Exception: pass
        if self._loop and self._loop.is_running():
            self._loop.call_soon_threadsafe(self._loop.stop)

    def set_sfx_enabled(self, enabled: bool) -> None: self.sfx_enabled = bool(enabled)

    def update_bridge_config(self, silence_ms: Optional[int] = None, one_breath: Optional[bool] = None) -> None:
        payload = {"cmd": "config"}
        if silence_ms is not None:
            self.silence_ms = max(1000, min(3800, int(silence_ms))); payload["silence_ms"] = self.silence_ms
        if one_breath is not None:
            self.one_breath_mode = bool(one_breath); payload["one_breath"] = self.one_breath_mode
            self.notify_aop("one_breath", {"enabled": self.one_breath_mode})
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps(payload)), self._loop)

    def notify_aop(self, cmd: str, extra: Optional[dict] = None) -> None:
        try:
            body = {"cmd": cmd}; body.update(extra or {})
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(json.dumps(body).encode("utf-8"), ("127.0.0.1", self.aop_ctrl_port))
            sock.close()
        except Exception: pass

    def _build_sfx_bank(self) -> dict:
        sr = 24000; bank = {}
        def env_sine(f0, f1, dur, amp=0.13):
            n = int(sr * dur); t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
            phase = 2 * math.pi * np.cumsum(np.linspace(f0, f1, n, dtype=np.float32)) / sr
            return (amp * (np.sin(math.pi * t / dur) ** 1.3) * np.sin(phase)).astype(np.float32)
        bank["wake"] = np.concatenate([env_sine(690, 770, 0.028, 0.13), env_sine(1040, 1120, 0.036, 0.15)])
        bank["click"] = env_sine(720, 340, 0.038, 0.13)
        bank["double_click"] = np.concatenate([env_sine(700, 360, 0.034, 0.13), np.zeros(int(sr * 0.034), dtype=np.float32), env_sine(860, 430, 0.038, 0.14)])
        bank["right_click"] = env_sine(460, 230, 0.046, 0.14)
        rng = np.random.default_rng(42)
        n_sh = int(sr * 0.036); t_sh = np.linspace(0, 0.036, n_sh, endpoint=False, dtype=np.float32)
        hp = np.diff(rng.standard_normal(n_sh).astype(np.float32), prepend=0.0) * np.exp(-t_sh * 65.0) * 0.048
        bank["capture"] = np.concatenate([env_sine(1480, 940, 0.022, 0.08), hp.astype(np.float32)])
        n_gl = int(sr * 0.080); t_gl = np.linspace(0, 0.080, n_gl, endpoint=False, dtype=np.float32)
        whoosh = np.convolve(rng.standard_normal(n_gl).astype(np.float32), np.ones(9, dtype=np.float32) / 9.0, mode="same")
        bank["glide"] = (whoosh * (np.sin(math.pi * t_gl / 0.080) ** 2) * 0.046).astype(np.float32)
        bank["type"] = env_sine(580, 420, 0.024, 0.07)
        bank["done"] = np.concatenate([env_sine(784, 784, 0.058, 0.11), env_sine(1046, 1060, 0.082, 0.13)])
        bank["show"] = env_sine(390, 760, 0.082, 0.12)
        bank["hide"] = env_sine(640, 300, 0.078, 0.11)
        bank["dock"] = env_sine(520, 740, 0.055, 0.10)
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
                with sd.OutputStream(samplerate=24000, channels=1, dtype="float32") as st:
                    st.write(sig.reshape(-1, 1))
            except Exception: pass
        threading.Thread(target=_play, daemon=True).start()

    def _run_server_thread(self) -> None:
        loop = asyncio.new_event_loop(); asyncio.set_event_loop(loop); self._loop = loop
        try: loop.run_until_complete(self._start_aiohttp()); loop.run_forever()
        except Exception as e: print(f"[VoiceEngine] Bridge server error: {e}", flush=True)

    async def _start_aiohttp(self) -> None:
        app = web.Application()
        app.router.add_get("/stt-bridge", self._handle_bridge_page)
        app.router.add_get("/ws/stt", self._handle_ws)
        runner = web.AppRunner(app); await runner.setup()
        await web.TCPSite(runner, "127.0.0.1", self.port).start()
        print(f"[VoiceEngine v4] Hidden Web Speech Bridge server ready on :{self.port}", flush=True)

    async def _handle_bridge_page(self, request):
        return web.Response(
            text=(ROOT_DIR / "src" / "web_stt_bridge.html").read_text(encoding="utf-8"),
            content_type="text/html",
            headers={"Cache-Control": "no-store, no-cache, must-revalidate, max-age=0"},
        )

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
                        if err == "mic_permission_denied":
                            self.show_bridge_window()  # Reveal ONLY if mic prompt needed once!
                        self.on_stt_state(False, err)
                    elif t == "one_breath_wake": self.on_one_breath_wake(data.get("text", ""))
                    elif t == "one_breath_changed":
                        en = bool(data.get("enabled", False)); self.one_breath_mode = en
                        self.notify_aop("one_breath", {"enabled": en}); self.on_one_breath_toggled(en)
        finally:
            self._ws_clients.discard(ws); self.notify_aop("stt_stop")
            self.on_bridge_status(len(self._ws_clients) > 0)
        return ws

    def _preseed_mic_permission(self, profile_dir: Path) -> None:
        """Pre-authorize microphone for http://127.0.0.1:8765 inside isolated profile (zero popups!)."""
        try:
            default_dir = profile_dir / "Default"
            default_dir.mkdir(parents=True, exist_ok=True)
            prefs_path = default_dir / "Preferences"
            prefs = {}
            if prefs_path.exists():
                try: prefs = json.loads(prefs_path.read_text("utf-8"))
                except Exception: prefs = {}
            origin = f"http://127.0.0.1:{self.port},*"
            exc = prefs.setdefault("profile", {}).setdefault("content_settings", {}).setdefault("exceptions", {})
            exc.setdefault("media_stream_mic", {})[origin] = {"last_modified": "13380000000000000", "setting": 1}
            prefs_path.write_text(json.dumps(prefs), encoding="utf-8")
        except Exception:
            pass

    def _hide_bridge_window_loop(self) -> None:
        """Immediately SW_HIDE the Nexa Voice Bridge window so zero window or taskbar icon appears!"""
        for _ in range(45):
            if not self._running: return
            hwnds = find_windows_by_title("Nexa Voice Bridge")
            if hwnds:
                for h in hwnds:
                    set_window_visible(h, False)
                print("[VoiceEngine v4] Voice Bridge hidden cleanly in background (zero window/taskbar!).", flush=True)
                return
            time.sleep(0.15)

    def show_bridge_window(self) -> None:
        hwnds = find_windows_by_title("Nexa Voice Bridge")
        if hwnds:
            for h in hwnds: set_window_visible(h, True, move_onscreen=True)
        else:
            self.open_browser_bridge(hidden=False)

    def toggle_bridge_window(self) -> None:
        hwnds = find_windows_by_title("Nexa Voice Bridge")
        if not hwnds:
            self.open_browser_bridge(hidden=False); return
        any_vis = any(is_window_visible(h) for h in hwnds)
        for h in hwnds: set_window_visible(h, not any_vis, move_onscreen=(not any_vis))

    def open_browser_bridge(self, hidden: bool = True) -> None:
        """Launch Chromium/Edge in an isolated profile silently in the background (no window shown!)."""
        if self._ws_clients:
            if not hidden: self.show_bridge_window()
            return
        url = f"http://127.0.0.1:{self.port}/stt-bridge"
        profile_dir = ROOT_DIR / ".voice_profile"
        self._preseed_mic_permission(profile_dir)

        candidates = [
            r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
            r"C:\Program Files\Google\Chrome\Application\chrome.exe",
            r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
            shutil.which("msedge"),
            shutil.which("chrome"),
        ]
        for exe in candidates:
            if exe and os.path.exists(exe):
                args = [
                    exe,
                    f"--app={url}",
                    f"--user-data-dir={profile_dir}",
                    "--use-fake-ui-for-media-stream",
                    "--autoplay-policy=no-user-gesture-required",
                    "--disable-background-timer-throttling",
                    "--disable-renderer-backgrounding",
                    "--disable-backgrounding-occluded-windows",
                    "--no-first-run",
                    "--no-default-browser-check",
                    "--window-size=364,290",
                ]
                if hidden:
                    args.append("--window-position=-32000,-32000")
                try:
                    self._bridge_proc = subprocess.Popen(args, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    if hidden:
                        threading.Thread(target=self._hide_bridge_window_loop, daemon=True).start()
                    return
                except Exception:
                    pass
        try: os.startfile(url)
        except Exception: pass

    def trigger_listen(self) -> bool:
        if not self._ws_clients:
            self.open_browser_bridge(hidden=True); return False
        self.stop_speaking()
        payload = json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms})
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(payload), self._loop)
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
            if chunk_text == "__END__": self._pcm_q.put((sid, None)); continue
            try:
                mp3 = loop.run_until_complete(self._synth_mp3(chunk_text, sid))
                if not mp3 or sid != self._active_session: continue
                import miniaudio
                dec = miniaudio.decode(mp3, output_format=miniaudio.SampleFormat.FLOAT32, nchannels=1, sample_rate=24000)
                pcm = np.frombuffer(dec.samples, dtype=np.float32).copy()
                nz = np.where(np.abs(pcm) > 0.004)[0]
                if len(nz) > 240: pcm = pcm[max(0, int(nz[0]) - 420) : min(len(pcm), int(nz[-1]) + 1000)]
                if sid == self._active_session: self._pcm_q.put((sid, pcm))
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
            sid, pcm = item
            if sid != self._active_session or pcm is None: continue
            self._speaking = True; self.on_tts_state(True); self.notify_aop("tts_start")
            try:
                with sd.OutputStream(samplerate=sr, channels=1, dtype="float32", blocksize=block) as stream:
                    cur = pcm
                    while cur is not None and sid == self._active_session and not self._stop_event.is_set():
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
                            cur = nxt[1]
                        except queue.Empty: break
            except Exception as e: print(f"[VoiceEngine] Playback error: {e}", flush=True)
            finally:
                self._speaking = False; self.on_mouth_level(0.0); self.on_tts_state(False)
                time.sleep(0.14); self.notify_aop("tts_stop")

###NEXA_FILE:src/ui_slime.py###
"""
NEXA v4.0 Cozy Pastel Mochi-Slime with SHY ONE-EYE BORDER PEEK!
- Drag or flick Nexa onto ANY screen border (Left / Right / Top / Bottom) -> she squishes flat
  and sticks to the edge, shyly peeking out with ONE adorable glossy cursor-tracking eye + rosy cheek!
- Hover, click, speak, or say 'Hey Nexa' -> she springs smoothly right back out into full squishy form!
"""
import math
import random
import time
from typing import List, Optional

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
        super().showEvent(event); exclude_from_capture(int(self.winId()))

    def show_bubble(self, text: str, slime_geo, accent: str = "#9be8f5", auto_hide_ms: int = 4500) -> None:
        clean = (text or "").strip()
        if not clean: self.hide(); return
        if len(clean) > 145: clean = clean[:142].rstrip() + "..."
        self.lbl.setStyleSheet(f"QLabel {{ background: rgba(22, 25, 38, 228); color: #f8fafc; border: 1.3px solid {accent}; border-radius: 14px; padding: 7px 11px; font-family: 'Segoe UI', system-ui, sans-serif; font-size: 11.5px; }}")
        self.lbl.setText(clean); self.adjustSize()
        scr = QApplication.primaryScreen().availableGeometry()
        bx = slime_geo.left() - self.width() - 4
        if bx < scr.left() + 8: bx = slime_geo.right() + 4
        by = max(scr.top() + 8, min(scr.bottom() - self.height() - 8, slime_geo.top() + 18))
        self.move(bx, by); self.show()
        self._hide_timer.stop()
        if auto_hide_ms > 0: self._hide_timer.start(auto_hide_ms)


class SlimeOverlay(QWidget):
    clicked_toggle_panel = Signal()
    clicked_listen = Signal()
    clicked_hide = Signal()
    clicked_open_workspace = Signal()
    clicked_toggle_bridge = Signal()
    clicked_quit = Signal()
    scale_changed = Signal(float)
    docked_to_edge = Signal(str)

    def __init__(self, initial_scale: float = 1.0):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setMouseTracking(True)

        self.user_scale = max(0.72, min(1.38, float(initial_scale)))
        self._apply_canvas_size()
        scr = QApplication.primaryScreen().availableGeometry()
        self.move(scr.right() - self.width() - 18, scr.bottom() - self.height() - 18)

        self.capture_excluded = False
        self.state = "idle"
        self.mouth_level = 0.0; self.target_mouth = 0.0
        self.scale_anim = 0.02; self.target_scale = 1.0; self.hiding_out = False

        # Shy Edge-Peeking Dock State ('left' | 'right' | 'top' | 'bottom' | None)
        self.dock_edge: Optional[str] = None
        self.peek_progress = 0.0  # 0.0 = full slime, 1.0 = tucked into edge showing 1 cute eye!
        self.dock_ready_ts = 0.0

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
        if abs(clamped - self.user_scale) < 0.01: return
        center = self.geometry().center()
        self.user_scale = clamped; self._apply_canvas_size()
        self.move(center.x() - self.width() // 2, center.y() - self.height() // 2)
        if self.dock_edge: self._snap_to_dock_edge(self.dock_edge)
        self.impulse_jiggle(4.2); self.update()

    def showEvent(self, event):
        super().showEvent(event); self.capture_excluded = exclude_from_capture(int(self.winId()))

    def set_state(self, state: str) -> None:
        if state in STATE_PALETTES:
            self.state = state; self.last_active_ts = time.time()
            if state in ("listening", "working", "thinking", "speaking"):
                self.dock_ready_ts = time.time() + 2.8
            if state in ("listening", "working"): self.impulse_jiggle(4.5)
            self._adjust_fps()

    def set_mouth_level(self, level: float) -> None:
        self.target_mouth = max(0.0, min(1.0, float(level)))
        if self.target_mouth > 0.02:
            self.last_active_ts = time.time(); self.dock_ready_ts = time.time() + 2.5
            if self.state in ("idle", "sleepy"): self.state = "speaking"

    def trigger_happy(self, duration: float = 1.45) -> None:
        self.last_active_ts = time.time(); self.happy_until = time.time() + duration
        self.impulse_jiggle(6.8); self._spawn_cute_particles(6)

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

    def _snap_to_dock_edge(self, edge: str) -> None:
        scr = QApplication.primaryScreen().availableGeometry()
        self.dock_edge = edge
        self.dock_ready_ts = time.time() + 0.45
        if edge == "left":
            self.move(scr.left(), max(scr.top(), min(scr.bottom() - self.height(), self.y())))
        elif edge == "right":
            self.move(scr.right() - self.width() + 1, max(scr.top(), min(scr.bottom() - self.height(), self.y())))
        elif edge == "top":
            self.move(max(scr.left(), min(scr.right() - self.width(), self.x())), scr.top())
        elif edge == "bottom":
            self.move(max(scr.left(), min(scr.right() - self.width(), self.x())), scr.bottom() - self.height() + 1)
        self.vx = 0.0; self.vy = 0.0
        self.impulse_jiggle(6.8)
        self.docked_to_edge.emit(edge)

    def _check_edge_dock(self) -> None:
        scr = QApplication.primaryScreen().availableGeometry()
        cx = self.x() + self.width() // 2
        cy = self.y() + int(self.height() * 0.45)
        margin = int(42 * self.user_scale)
        if cx <= scr.left() + margin: self._snap_to_dock_edge("left")
        elif cx >= scr.right() - margin: self._snap_to_dock_edge("right")
        elif cy <= scr.top() + margin: self._snap_to_dock_edge("top")
        elif cy >= scr.bottom() - margin: self._snap_to_dock_edge("bottom")
        else: self.dock_edge = None

    def _adjust_fps(self) -> None:
        active = (
            self.dragging or self.hovering or self.state not in ("idle", "sleepy")
            or self.mouth_level > 0.02 or abs(self.vx) > 0.25 or abs(self.vy) > 0.25
            or time.time() < self.happy_until or len(self.particles) > 0
            or abs(self.scale_anim - self.target_scale) > 0.02
            or (0.01 < self.peek_progress < 0.99)
        )
        iv = 20 if active else 45
        if self.timer.interval() != iv: self.timer.setInterval(iv)

    def _spawn_cute_particles(self, count: int = 5) -> None:
        cx, cy = self.width() / 2.0, self.height() * 0.45
        for i in range(count):
            ang, spd = random.uniform(0, math.tau), random.uniform(0.9, 2.2)
            self.particles.append([cx + math.cos(ang) * 20 * self.user_scale, cy + math.sin(ang) * 18 * self.user_scale, math.cos(ang) * spd, math.sin(ang) * spd - 1.0, 1.0, random.uniform(2.6, 4.6), i % 2])

    def _tick(self) -> None:
        dt = 0.032; self.t += dt; now = time.time()
        self.scale_anim += (self.target_scale - self.scale_anim) * 0.25
        if self.hiding_out and self.scale_anim < 0.05:
            self.hide(); self.timer.stop(); return

        self.mouth_level += (self.target_mouth - self.mouth_level) * 0.45
        if self.mouth_level < 0.008: self.mouth_level = 0.0
        self.hover_alpha += ((1.0 if (self.hovering and self.peek_progress < 0.4) else 0.0) - self.hover_alpha) * 0.24

        # Smooth shy 1-eye border peek interpolation!
        should_peek = (
            self.dock_edge is not None
            and not self.dragging
            and not self.hovering
            and self.state in ("idle", "sleepy")
            and self.mouth_level < 0.02
            and now >= self.dock_ready_ts
        )
        target_peek = 1.0 if should_peek else 0.0
        self.peek_progress += (target_peek - self.peek_progress) * 0.17
        if abs(target_peek - self.peek_progress) < 0.008:
            self.peek_progress = target_peek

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
            else:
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
        self.eye_look_x += ((dx / dist) * min(3.6, dist / 52.0) - self.eye_look_x) * 0.2
        self.eye_look_y += ((dy / dist) * min(3.6, dist / 52.0) - self.eye_look_y) * 0.2
        self.blink_timer -= dt
        if self.blink_timer <= 0: self.blink_progress = 1.0; self.blink_timer = random.uniform(2.8, 5.2)
        if self.blink_progress > 0: self.blink_progress = max(0.0, self.blink_progress - 0.19)
        self.particles = [[pt[0] + pt[2], pt[1] + pt[3], pt[2], pt[3] - 0.02, pt[4] - 0.045, pt[5], pt[6]] for pt in self.particles if pt[4] > 0.05]
        self._adjust_fps(); self.update()

    def _build_mochi_path(self, cx: float, cy: float, sc: float, pk: float) -> QPainterPath:
        pts: List[QPointF] = []
        breathe = 1.0 + 0.040 * math.sin(self.t * 2.7) + 0.050 * self.mouth_level
        inv_b = 1.0 / breathe
        w, h = float(self.width()), float(self.height())

        for i in range(self.n_nodes):
            ang = (i / self.n_nodes) * math.tau; ca, sa = math.cos(ang), math.sin(ang)
            rx = (self.base_radius * breathe * (1.08 if sa > 0.1 else 0.98) + self.offsets[i] * 0.70) * sc
            ry = (self.base_radius * inv_b * (0.92 if sa > 0.25 else 0.98) + self.offsets[i] * 0.70) * sc
            px = cx + ca * rx - self.stretch_x * (0.42 if ca * self.stretch_x < 0 else -0.14) * self.user_scale
            py = cy + sa * ry - self.stretch_y * (0.42 if sa * self.stretch_y < 0 else -0.14) * self.user_scale

            # Squish flat & sticky right against the docked screen border!
            if pk > 0.05 and self.dock_edge:
                if self.dock_edge == "left":
                    px = max(0.5, px)
                    if px <= 4.0: py += (py - cy) * 0.18 * pk  # Sticky mochi flare along wall!
                elif self.dock_edge == "right":
                    px = min(w - 0.5, px)
                    if px >= w - 4.0: py += (py - cy) * 0.18 * pk
                elif self.dock_edge == "top":
                    py = max(0.5, py)
                    if py <= 4.0: px += (px - cx) * 0.18 * pk
                elif self.dock_edge == "bottom":
                    py = min(h - 0.5, py)
                    if py >= h - 4.0: px += (px - cx) * 0.18 * pk
            pts.append(QPointF(px, py))

        path = QPainterPath(); n = len(pts)
        path.moveTo(QPointF((pts[-1].x() + pts[0].x()) / 2, (pts[-1].y() + pts[0].y()) / 2))
        for i in range(n):
            p0, p1 = pts[i], pts[(i + 1) % n]
            path.quadTo(p0, QPointF((p0.x() + p1.x()) / 2, (p0.y() + p1.y()) / 2))
        path.closeSubpath()
        return path

    def _draw_single_eye(self, p: QPainter, ex: float, ey: float, sc: float, is_happy: bool, big: bool = False) -> None:
        m = 1.18 if big else 1.0
        if is_happy:
            p.setPen(QPen(QColor(46, 44, 68, 235), 2.1 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            arc = QPainterPath(); arc.moveTo(ex - 4.2 * sc * m, ey + 1.4 * sc); arc.quadTo(ex, ey - 4.6 * sc * m, ex + 4.2 * sc * m, ey + 1.4 * sc); p.drawPath(arc)
        elif self.blink_progress > 0.35:
            p.setPen(QPen(QColor(46, 44, 68, 225), 2.0 * sc, Qt.SolidLine, Qt.RoundCap))
            p.drawLine(QPointF(ex - 3.8 * sc * m, ey), QPointF(ex + 3.8 * sc * m, ey))
        else:
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(42, 40, 66, 244))
            p.drawEllipse(QPointF(ex, ey), 3.7 * sc * m, 4.5 * sc * m)
            p.setBrush(QColor(255, 255, 255, 252))
            p.drawEllipse(QPointF(ex - 1.15 * sc * m, ey - 1.55 * sc * m), 1.5 * sc * m, 1.6 * sc * m)
            p.drawEllipse(QPointF(ex + 1.2 * sc * m, ey + 1.25 * sc * m), 0.72 * sc * m, 0.72 * sc * m)

    def paintEvent(self, event):
        p = QPainter(self)
        p.setCompositionMode(QPainter.CompositionMode_Source)
        p.fillRect(self.rect(), Qt.transparent)
        p.setCompositionMode(QPainter.CompositionMode_SourceOver)
        p.setRenderHint(QPainter.Antialiasing, True)

        w, h = float(self.width()), float(self.height())
        sc = max(0.01, self.scale_anim) * self.user_scale
        pk = self.peek_progress
        bob = math.sin(self.t * 2.4) * 2.2 * self.user_scale * (1.0 - pk * 0.65)

        base_cx, base_cy = w / 2.0, h * 0.45 + bob
        cx, cy = base_cx, base_cy
        # Smoothly slide center toward the docked border so half the mochi hides & 1 eye peeks out!
        if pk > 0.005 and self.dock_edge:
            if self.dock_edge == "left":   cx = base_cx * (1.0 - pk) + (4.0 * sc) * pk
            elif self.dock_edge == "right": cx = base_cx * (1.0 - pk) + (w - 4.0 * sc) * pk
            elif self.dock_edge == "top":   cy = base_cy * (1.0 - pk) + (4.0 * sc) * pk
            elif self.dock_edge == "bottom": cy = base_cy * (1.0 - pk) + (h - 4.0 * sc) * pk

        c_hi, c_mid, c_deep = STATE_PALETTES.get(self.state, STATE_PALETTES["idle"])

        # Soft pastel aura
        aura_r = (40.0 + 8.0 * self.mouth_level + 2.5 * math.sin(self.t * 3.0)) * sc
        aura = QRadialGradient(cx, cy, aura_r)
        aura.setColorAt(0.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 88))
        aura.setColorAt(0.65, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 30))
        aura.setColorAt(1.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 0))
        p.setPen(Qt.NoPen); p.setBrush(QBrush(aura)); p.drawEllipse(QPointF(cx, cy), aura_r, aura_r)

        if self.state == "listening":
            prog = (self.t * 0.85) % 1.0
            p.setPen(QPen(QColor(142, 240, 192, int((1.0 - prog) * 145)), 1.8)); p.setBrush(Qt.NoBrush)
            p.drawEllipse(QPointF(cx, cy), (30.0 + prog * 22.0) * sc, (30.0 + prog * 22.0) * sc)

        # Squishy Mochi Body (flattens & sticks smoothly to border when peeking!)
        mochi = self._build_mochi_path(cx, cy, sc, pk)
        grad = QRadialGradient(cx - 8 * sc, cy - 10 * sc, 42 * sc)
        grad.setColorAt(0.0, c_hi); grad.setColorAt(0.58, c_mid); grad.setColorAt(1.0, c_deep)
        p.setBrush(QBrush(grad)); p.setPen(QPen(QColor(255, 255, 255, 175), 1.4)); p.drawPath(mochi)

        # Glossy jelly drop shine
        p.setPen(Qt.NoPen); p.setBrush(QColor(255, 255, 255, 155))
        shine_x = cx + (10 * sc if (pk > 0.5 and self.dock_edge == "left") else (-10 * sc))
        shine_y = cy + (9 * sc if (pk > 0.5 and self.dock_edge == "top") else (-12 * sc))
        p.save(); p.translate(shine_x, shine_y); p.rotate(-25); p.drawEllipse(QPointF(0, 0), 7.2 * sc, 3.5 * sc); p.restore()

        is_happy = time.time() < self.happy_until

        # =====================================================================
        # FACE RENDERING: SHY ONE-EYE BORDER PEEK vs FULL EXPRESSION!
        # =====================================================================
        if pk > 0.45 and self.dock_edge in ("left", "right"):
            # Adorable ONE-EYE shy peek from the left or right screen border!
            sgn = 1.0 if self.dock_edge == "left" else -1.0
            eye_x = cx + sgn * 12.5 * sc + self.eye_look_x * 0.75 * sc
            eye_y = cy - 2.0 * sc + self.eye_look_y * 0.75 * sc
            # Soft shy rosy cheek right below the peeking eye
            p.setPen(Qt.NoPen); p.setBrush(QColor(255, 146, 184, 135))
            p.drawEllipse(QPointF(eye_x + sgn * 2.5 * sc, eye_y + 7.2 * sc), 4.8 * sc, 2.8 * sc)
            # ONE big cute glossy eye watching your cursor!
            self._draw_single_eye(p, eye_x, eye_y, sc, is_happy, big=True)
            # Tiny shy peek-a-boo half smile
            p.setPen(QPen(QColor(48, 44, 68, 210), 1.6 * sc, Qt.SolidLine, Qt.RoundCap)); p.setBrush(Qt.NoBrush)
            sm = QPainterPath()
            sm.moveTo(cx + sgn * 4.5 * sc, cy + 7.2 * sc)
            sm.quadTo(cx + sgn * 8.5 * sc, cy + 10.2 * sc, cx + sgn * 11.5 * sc, cy + 7.4 * sc)
            p.drawPath(sm)

        elif pk > 0.45 and self.dock_edge in ("top", "bottom"):
            # Cute shy peek down from top border or up over the bottom taskbar!
            sgn = 1.0 if self.dock_edge == "top" else -1.0
            ey = cy + sgn * 12.5 * sc + self.eye_look_y * 0.6 * sc
            p.setPen(Qt.NoPen); p.setBrush(QColor(255, 146, 184, 125))
            p.drawEllipse(QPointF(cx - 12.5 * sc, ey + sgn * 4.0 * sc), 4.4 * sc, 2.5 * sc)
            p.drawEllipse(QPointF(cx + 12.5 * sc, ey + sgn * 4.0 * sc), 4.4 * sc, 2.5 * sc)
            self._draw_single_eye(p, cx - 8.2 * sc + self.eye_look_x * 0.7 * sc, ey, sc, is_happy, big=True)
            self._draw_single_eye(p, cx + 8.2 * sc + self.eye_look_x * 0.7 * sc, ey, sc, is_happy, big=True)

        else:
            # Full cute squishy mochi face!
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
                self._draw_single_eye(p, ex_l, ey, sc, is_happy)
                self._draw_single_eye(p, ex_r, ey, sc, is_happy)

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
        self.hovering = True
        if self.peek_progress > 0.35: self.impulse_jiggle(4.2)
        self._adjust_fps(); super().enterEvent(event)

    def leaveEvent(self, event):
        self.hovering = False
        if self.dock_edge: self.dock_ready_ts = time.time() + 1.1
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
            # Detach cleanly when user drags her back inward!
            if (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength() > 24:
                self.dock_edge = None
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
        menu.setStyleSheet("QMenu { background:#1c1e2e; color:#f1f5f9; border:1px solid #9be8f5; border-radius:12px; padding:5px; } QMenu::item { padding:5px 12px; border-radius:7px; } QMenu::item:selected { background:#2d3654; }")
        for lbl, sig in [("Open Mini Panel", self.clicked_toggle_panel), ("Listen (Ctrl+Alt+Space)", self.clicked_listen), (None, None), ("Open NexaWorkspace", self.clicked_open_workspace), ("Show / Hide Voice Bridge", self.clicked_toggle_bridge), ("Hide Nexa (Alt+H)", self.clicked_hide), (None, None), ("Quit Nexa", self.clicked_quit)]:
            if lbl is None: menu.addSeparator()
            else: a = QAction(lbl, self); a.triggered.connect(sig.emit); menu.addAction(a)
        menu.exec(global_pos)

###NEXA_FILE:src/tools_pc.py###
"""
High-Precision Autonomous PC Control v4.0:
- Exact 0-100% System Volume Control (set_system_volume, adjust_system_volume, get_system_volume, set_system_mute)
- Full Clipboard Control (read, write, append, edit, get_clipboard_history)
- Free DuckDuckGo Web & News Search (ddgs) + Clean Webpage Reader (fetch_webpage)
- System Info (battery, RAM, time, volume) + Full Taskbar Vision + Smart open_folder + Workspace Sandbox
"""
import base64, collections, ctypes, inspect, io, json, math, os, re, subprocess, threading, time, urllib.parse, urllib.request, webbrowser
from ctypes import wintypes
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss, pyautogui, pyperclip
from PIL import Image, ImageDraw, ImageFont, ImageGrab

from win_utils import (
    adjust_system_volume,
    get_physical_screen_size,
    get_system_stats,
    get_system_volume,
    media_action,
    send_unicode_text,
    set_system_mute,
    set_system_volume,
)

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
        self.clipboard_history: collections.deque = collections.deque(maxlen=10)
        pw, ph = get_physical_screen_size()
        self._screen_w, self._screen_h, self._mon_left, self._mon_top = pw, ph, 0, 0

    def record_clipboard_snapshot(self, text: str) -> None:
        s = (text or "").strip()
        if not s: return
        if not self.clipboard_history or self.clipboard_history[0] != s:
            self.clipboard_history.appendleft(s)

    def _check_abort(self) -> None:
        if self.abort_event.is_set(): raise RuntimeError("Action aborted by user (F12).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        return (int(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w),
                int(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h))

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
            pyautogui.moveTo(x, y, _pause=False); self.on_cursor_move(x, y, label)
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
                except Exception: pass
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
                        except Exception: continue
        except Exception: pass
        return elements, tb_count

    def _capture_full_physical_screen(self) -> Image.Image:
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
        return img

    def _encode_image(self, img: Image.Image, max_width: int = 1280, quality: int = 82) -> str:
        if img.width > max_width:
            img = img.resize((max_width, int(img.height * (max_width / img.width))), Image.Resampling.LANCZOS)
        buf = io.BytesIO(); img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    # =========================================================================
    # NEW STAGE 4 TOOLS: VOLUME, FULL CLIPBOARD, DUCKDUCKGO WEB SEARCH, SYSINFO
    # =========================================================================
    def set_system_volume(self, level: int) -> str:
        self._check_abort(); self.on_status("control", f"Setting volume {int(level)}%"); self.on_sfx("click")
        return set_system_volume(int(level))

    def adjust_system_volume(self, delta: int) -> str:
        self._check_abort(); self.on_status("control", f"Volume {int(delta):+d}%"); self.on_sfx("click")
        return adjust_system_volume(int(delta))

    def get_system_volume(self) -> str:
        v = get_system_volume()
        return f"Current system volume: {v['percent']}% (Muted: {v['muted']})."

    def set_system_mute(self, muted: bool) -> str:
        self._check_abort(); self.on_status("control", "Muting" if muted else "Unmuting")
        return set_system_mute(bool(muted))

    def read_clipboard(self) -> str:
        try:
            txt = pyperclip.paste() or ""
            if txt: self.record_clipboard_snapshot(txt)
            return f"Clipboard ({len(txt)} chars):\n{txt[:10000]}" if txt else "(Clipboard is currently empty)"
        except Exception as e: return f"Clipboard read error: {e}"

    def write_clipboard(self, text: str) -> str:
        self._check_abort(); self.on_status("control", "Updating clipboard"); self.on_sfx("type")
        try:
            pyperclip.copy(str(text)); self.record_clipboard_snapshot(str(text))
            return f"SUCCESS: Copied {len(str(text))} characters to Windows clipboard."
        except Exception as e: return f"Clipboard write error: {e}"

    def append_clipboard(self, text: str, separator: str = "\n") -> str:
        self._check_abort(); self.on_status("control", "Appending to clipboard"); self.on_sfx("type")
        try:
            cur = pyperclip.paste() or ""
            updated = (cur + separator + str(text)) if cur else str(text)
            pyperclip.copy(updated); self.record_clipboard_snapshot(updated)
            return f"SUCCESS: Appended to clipboard (new total: {len(updated)} chars)."
        except Exception as e: return f"Clipboard append error: {e}"

    def edit_clipboard(self, find_text: str, replace_text: str, replace_all: bool = True) -> str:
        self._check_abort(); self.on_status("control", "Editing clipboard"); self.on_sfx("type")
        try:
            cur = pyperclip.paste() or ""
            if not cur: return "Clipboard is empty — nothing to edit."
            if find_text not in cur: return f"Could not find '{find_text}' in current clipboard."
            updated = cur.replace(find_text, replace_text) if replace_all else cur.replace(find_text, replace_text, 1)
            pyperclip.copy(updated); self.record_clipboard_snapshot(updated)
            return f"SUCCESS: Edited clipboard cleanly (new length: {len(updated)} chars).\nPreview: {updated[:400]}"
        except Exception as e: return f"Clipboard edit error: {e}"

    def get_clipboard_history(self) -> str:
        if not self.clipboard_history: return "Clipboard history is empty."
        lines = [f"[{i+1}] {item[:180].replace(chr(10), ' ')}" for i, item in enumerate(self.clipboard_history)]
        return "Recent clipboard items (newest first):\n" + "\n".join(lines)

    def web_search(self, query: str, max_results: int = 6, news: bool = False) -> str:
        """Free DuckDuckGo web & news search via ddgs (no API key, automatic engine fallback!)."""
        self._check_abort()
        q = (query or "").strip()
        if not q: return "Empty search query."
        n = max(1, min(10, int(max_results or 6)))
        self.on_status("vision", f"Searching: {q[:28]}..."); self.on_sfx("click")
        results = []

        # Primary: official 2026 'ddgs' package (or legacy duckduckgo_search)
        DDGS_cls = None
        try:
            from ddgs import DDGS as DDGS_cls
        except ImportError:
            try:
                from duckduckgo_search import DDGS as DDGS_cls
            except ImportError:
                DDGS_cls = None

        if DDGS_cls is not None:
            try:
                with DDGS_cls() as ddgs:
                    raw = list(ddgs.news(q, max_results=n) if news else ddgs.text(q, max_results=n))
                for r in raw:
                    title = r.get("title", "")
                    href = r.get("href") or r.get("url", "")
                    body = r.get("body") or r.get("excerpt") or r.get("snippet", "")
                    date = r.get("date", "")
                    results.append(f"- **{title}**" + (f" ({date})" if date else "") + f"\n  URL: {href}\n  {body}")
            except Exception as e:
                print(f"[WebSearch] DDGS warning ({e}), using DuckDuckGo HTML fallback...", flush=True)

        # Fallback: direct DuckDuckGo HTML Lite endpoint (100% free, zero API keys)
        if not results:
            try:
                from bs4 import BeautifulSoup
                url = "https://html.duckduckgo.com/html/?q=" + urllib.parse.quote_plus(q)
                req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"})
                html_body = urllib.request.urlopen(req, timeout=10).read().decode("utf-8", errors="ignore")
                soup = BeautifulSoup(html_body, "html.parser")
                for res in soup.select(".result")[:n]:
                    a = res.select_one("a.result__a")
                    sn = res.select_one(".result__snippet")
                    if a:
                        results.append(f"- **{a.get_text(' ', strip=True)}**\n  URL: {a.get('href', '')}\n  {sn.get_text(' ', strip=True) if sn else ''}")
            except Exception as e2:
                return f"Web search error: {e2}"

        if not results:
            return f"No web results found for '{q}'."
        return f"DuckDuckGo {'News ' if news else ''}Results for '{q}':\n\n" + "\n\n".join(results)

    def fetch_webpage(self, url: str) -> str:
        """Fetch & extract clean readable text from a webpage URL."""
        self._check_abort()
        u = (url or "").strip()
        if not u.startswith(("http://", "https://")): u = "https://" + u
        self.on_status("vision", f"Reading page..."); self.on_sfx("click")
        try:
            from bs4 import BeautifulSoup
            req = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"})
            raw = urllib.request.urlopen(req, timeout=12).read().decode("utf-8", errors="ignore")
            soup = BeautifulSoup(raw, "html.parser")
            for tag in soup(["script", "style", "nav", "footer", "header", "noscript", "svg"]):
                tag.decompose()
            title = soup.title.get_text(" ", strip=True) if soup.title else u
            text = re.sub(r"\n{3,}", "\n\n", soup.get_text("\n", strip=True))
            return f"Title: {title}\nURL: {u}\n\n{text[:7000]}"
        except Exception as e:
            return f"Failed to read webpage '{u}': {e}"

    def get_system_info(self) -> str:
        st = get_system_stats()
        return (
            f"Time: {st['time']}\n"
            f"Battery: {st['battery']}\n"
            f"RAM Usage: {st['ram_percent']}% ({st['ram_avail_gb']} GB free / {st['ram_total_gb']} GB total)\n"
            f"Master Volume: {st['volume_percent']}% (Muted: {st['volume_muted']})"
        )

    # =========================================================================
    # CORE VISION, MOUSE, KEYBOARD, WORKSPACE & SHELL TOOLS
    # =========================================================================
    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort(); self.on_status("vision", "Reading screen..."); self.on_sfx("capture")
        self.on_prepare_capture(True)
        try: img = self._capture_full_physical_screen()
        finally: self.on_prepare_capture(False)
        self.on_capture_flash(); self._last_raw_image = img.copy(); self._som_elements = {}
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
        return {"text": f"FRESH full-screen capture ({self._screen_w}x{self._screen_h}, including taskbar). {len(lines)} clickable UI elements ({tb_count} on taskbar):\n" + ("\n".join(lines[:75]) or "Use normalized [0..1000] coords."), "image_b64": self._encode_image(annotated)}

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
        self._bezier_move(cx, cy, label=tag[:20]); self.on_click_effect(cx, cy, kind)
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
            return f"NOT FOUND: Folder '{raw}' not found locally. Call see_screen(annotate_som=True) to check if it's visible on screen and double-click it!"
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
            {"type": "function", "function": {"name": "web_search", "description": "Search the live internet using DuckDuckGo (free, real-time web & news search). Use whenever asked for current events, facts, prices, weather, tutorials, or online info.", "parameters": {"type": "object", "properties": {"query": {"type": "string"}, "max_results": {"type": "integer"}, "news": {"type": "boolean"}}, "required": ["query"]}}},
            {"type": "function", "function": {"name": "fetch_webpage", "description": "Read and extract clean text from a webpage URL (e.g. a top result from web_search).", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "set_system_volume", "description": "Set exact Windows master system volume percentage (0 to 100).", "parameters": {"type": "object", "properties": {"level": {"type": "integer"}}, "required": ["level"]}}},
            {"type": "function", "function": {"name": "adjust_system_volume", "description": "Increase or decrease Windows system volume by a relative percentage delta (e.g. +15 or -20).", "parameters": {"type": "object", "properties": {"delta": {"type": "integer"}}, "required": ["delta"]}}},
            {"type": "function", "function": {"name": "get_system_volume", "description": "Check the current Windows master volume percentage and mute state.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "set_system_mute", "description": "Mute (true) or unmute (false) Windows system audio.", "parameters": {"type": "object", "properties": {"muted": {"type": "boolean"}}, "required": ["muted"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read what is currently copied on the user's Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "write_clipboard", "description": "Replace the Windows clipboard with new text.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "append_clipboard", "description": "Add/append text onto the end of the user's existing Windows clipboard.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "separator": {"type": "string"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "edit_clipboard", "description": "Find and replace specific text inside the user's current Windows clipboard.", "parameters": {"type": "object", "properties": {"find_text": {"type": "string"}, "replace_text": {"type": "string"}, "replace_all": {"type": "boolean"}}, "required": ["find_text", "replace_text"]}}},
            {"type": "function", "function": {"name": "get_clipboard_history", "description": "View the last 10 items copied to the user's clipboard during this session.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "get_system_info", "description": "Get live PC time, battery level, RAM usage, and master volume.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "see_screen", "description": "Capture a FRESH full-screen Windows screenshot (including bottom taskbar) with numbered UI badges.", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "zoom_region", "description": "Magnify normalized [x1,y1,x2,y2] (0..1000) region for precise clicking.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UI element by numbered mark_id from the latest see_screen.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Click at normalized 0..1000 screen coordinates (x, y).", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coordinates.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into the currently focused field.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL directly in the default browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Explorer ('workspace', 'models', 'downloads', 'desktop', 'documents', or folder name/path).", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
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
            {"type": "function", "function": {"name": "system_media_control", "description": "Control media playback (play_pause, next, previous, mute, volume_up, volume_down).", "parameters": {"type": "object", "properties": {"action": {"type": "string", "enum": ["volume_up", "volume_down", "mute", "play_pause", "next", "previous"]}}, "required": ["action"]}}},
        ]

    def execute_tool(self, name: str, args: Dict[str, Any]) -> Dict[str, Any]:
        fn = getattr(self, name, None)
        if not callable(fn): return {"text": f"Unknown tool: {name}"}
        raw = dict(args or {})
        aliases = {
            "open_folder": {"path": "folder", "folder_name": "folder", "name": "folder", "dir": "folder"},
            "click_element": {"id": "mark_id", "element_id": "mark_id"},
            "launch_app": {"app": "app_name", "name": "app_name", "application": "app_name"},
            "focus_window": {"title": "title_substring", "window": "title_substring"},
            "set_system_volume": {"volume": "level", "percent": "level", "value": "level"},
            "adjust_system_volume": {"change": "delta", "amount": "delta"},
            "write_clipboard": {"content": "text", "value": "text"},
            "append_clipboard": {"content": "text", "value": "text"},
            "edit_clipboard": {"old_text": "find_text", "find": "find_text", "new_text": "replace_text", "replace": "replace_text"},
            "web_search": {"q": "query", "search": "query"},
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
"""Main Brain v4.0: Zero Stale Screenshots + Anti-Hallucination + Volume, Clipboard & DuckDuckGo Search Awareness."""
import json, os, re, threading
from typing import Any, Callable, Dict, List, Optional, Tuple

try: import httpx
except ImportError: httpx = None
from openai import OpenAI
from voice_engine import extract_speak_and_display, sanitize_spoken_chunk, split_thinking_and_response

DEEP_TASK_RE = re.compile(r"\b(?:debug|architect|prove|derive|algorithm|refactor|compare in detail|analyze deeply|step by step|build a complete|write a full|fix this bug)\b", re.IGNORECASE)
ACTION_OR_SCREEN_RE = re.compile(
    r"\b(?:screen|monitor|taskbar|window|windows|desktop|what(?:'s| is) on|see|look at|check my|read my|"
    r"click|double[\s-]?click|right[\s-]?click|tap|press|type|write|scroll|drag|select|hover|"
    r"open|launch|start|close|minimize|maximize|switch to|focus|go to|navigate|"
    r"folder|directory|file|workspace|models|downloads|documents|notepad|chrome|edge|vscode|vs code|calculator|settings|explorer|terminal|powershell|command|run|execute|create|make a file|save|"
    r"volume|sound|mute|unmute|louder|quieter|audio|battery|ram|memory usage|time|date|"
    r"clipboard|copied|copy|paste|search|google|duckduckgo|look up|latest|news|weather|price|today|current|online|web|website)\b",
    re.IGNORECASE,
)
FAKE_ACTION_CLAIM_RE = re.compile(
    r"\b(?:opening|clicking|typing|launching|running|creating|closing|scrolling|focusing|checking|setting volume|searching|copying|updated your clipboard|"
    r"i(?:'ve| have)?\s+(?:opened|clicked|typed|launched|created|saved|closed|run|focused|found|set|adjusted|copied|edited|updated|searched)|"
    r"on your screen|currently open|visible on|i can see|right away)\b",
    re.IGNORECASE,
)

SYSTEM_PROMPT = """You are NEXA, a cute, warm, highly accurate AI desktop companion living on the user's Windows PC.

### CRITICAL GROUND-TRUTH & TOOL RULES (ZERO HALLUCINATION!)
1. **ALWAYS ACT BEFORE SPEAKING:** Whenever asked to adjust system volume, read/edit/append/write the clipboard, search the web, check PC stats, open a folder/app, click, type, run a command, or check the screen—invoke the real tool FIRST with NO `<speak>` text in that step.
2. **NEVER FAKE ACTIONS:** NEVER claim *"Set volume to 50%"*, *"Updated your clipboard"*, *"Opening folder"*, or *"I searched the web"* unless you ACTUALLY called the real tool AND saw its output in THIS exact turn!
3. **ALWAYS TAKE A FRESH SCREENSHOT:** NEVER assume anything from earlier turns is still on screen—ALWAYS call `see_screen(annotate_som=True)` in the current turn whenever inspecting the screen, taskbar, or clicking!
4. **WEB SEARCH (DUCKDUCKGO):** For current news, real-time info, weather, prices, scores, or anything requiring online lookup, ALWAYS call `web_search(query=...)` (and `fetch_webpage(url=...)` if deep page reading helps).
5. **CLIPBOARD & VOLUME:** Use `set_system_volume` / `adjust_system_volume` / `get_system_volume` for exact audio control, and `read_clipboard` / `write_clipboard` / `append_clipboard` / `edit_clipboard` / `get_clipboard_history` for clipboard tasks.
6. **WORKSPACE:** Save newly created user files inside `NexaWorkspace` via `workspace_create_file` unless asked otherwise.

### FINAL RESPONSE FORMAT (ONLY AFTER TOOLS FINISH!)
1. `<speak>...</speak>` — Streamed LIVE via Edge TTS (1–3 warm, natural sentences; NO Markdown tables, code blocks, URLs, or symbols).
2. `<display>...</display>` — Optional visual panel content (Markdown tables, sources/links, code blocks, details — NEVER spoken aloud)."""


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
                        self.history.append({"role": "user", "content": "SYSTEM ENFORCEMENT: You answered without calling ANY tool! NEVER fake volume/clipboard/web search/folder/screen actions. Invoke the real tool RIGHT NOW."})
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
                        mode = "vision" if fn in ("see_screen", "zoom_region", "web_search", "fetch_webpage") else ("terminal" if fn.startswith("workspace_") or fn == "run_terminal" else "control")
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
"""
NEXA v4.0 Main Orchestrator:
- Hidden background Voice Bridge (no window shown; optional Show/Hide toggle in System Tray!)
- Shy One-Eye Border-Peeking Mochi Slime with soft dock chime
- Instant <25ms exact volume fast-path ("set volume to 40%", "volume 80") + Automatic 10-item Clipboard History Tracker!
"""
import json, os, re, socket, subprocess, sys, threading
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

from win_utils import dwm_flush, enable_dpi_awareness, media_action, set_system_volume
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

        # Lightweight event-driven clipboard history tracker (0% CPU!)
        self.qt_app.clipboard().dataChanged.connect(self._on_clipboard_changed)
        self._on_clipboard_changed()

        self._wire_signals(); self._setup_tray(); self._start_aop_udp_listener(); self._start_global_hotkeys()

    def _on_clipboard_changed(self) -> None:
        try:
            txt = self.qt_app.clipboard().text()
            if txt: self.tools.record_clipboard_snapshot(txt)
        except Exception:
            pass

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
        self.slime.clicked_toggle_bridge.connect(self.voice.toggle_bridge_window)
        self.slime.clicked_quit.connect(self.quit_app)
        self.slime.scale_changed.connect(self._on_slime_scale_from_wheel)
        self.slime.docked_to_edge.connect(lambda edge: self.voice.play_sfx("dock"))

        self.panel.send_message.connect(self.handle_user_input)
        self.panel.request_listen.connect(self.start_listening)
        self.panel.request_stop.connect(self.emergency_stop)
        self.panel.request_clear.connect(self.brain.clear_history)
        self.panel.request_open_workspace.connect(self.open_workspace)
        self.panel.request_open_bridge.connect(self.voice.toggle_bridge_window)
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
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app); self.tray.setToolTip("Nexa v4.0 — Say 'Hey Nexa'")
        menu = QMenu()
        for lbl, cb in [
            ("Show / Summon Nexa", self._summon_with_sfx),
            ("Open Mini Panel", self.show_panel_near_slime),
            ("Listen Now (Ctrl+Alt+Space)", self.start_listening),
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
            print(f"[NEXA v4.0] EcoQoS AOP Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA v4.0] AOP daemon warning: {e}", flush=True)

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
            print(f"[NEXA v4.0] Hotkey warning: {e}", flush=True)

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
            self.panel.set_live_caption("Starting background Voice Bridge...")

    def _on_stt_interim(self, text: str) -> None:
        self.panel.set_live_caption(f"Listening: {text}")
        if not self.panel.isVisible() and self.slime.isVisible(): self.bubble.show_bubble(f"🎙 {text}", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active: self.slime.set_state("listening")
        else:
            if self.slime.state == "listening": self.slime.set_state("idle")
            if reason == "mic_permission_denied": self.panel.set_live_caption("Click Test Mic once in the Voice Bridge window to allow mic."); self.bubble.hide()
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
        # Instant <25ms exact percentage volume control ("set volume to 45%", "volume 80")!
        vm = SET_VOL_RE.match(low)
        if vm:
            lvl = max(0, min(100, int(vm.group(1))))
            set_system_volume(lvl)
            msg = f"Volume set to {lvl}%!"
            self.panel.add_nexa_message(msg)
            self.voice.speak(msg)
            return True
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Hiding away! Just say Hey Nexa when you need me."); QTimer.singleShot(1300, self.hide_slime); return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"): self.emergency_stop(); return True
        if low in ("mute", "mute volume", "unmute"): media_action(low.split()[0]); self.voice.speak("Done!"); return True
        if low in ("volume up", "louder", "turn up volume", "increase volume"): media_action("volume_up"); self.voice.speak("Volume up!"); return True
        if low in ("volume down", "quieter", "turn down volume", "decrease volume"): media_action("volume_down"); self.voice.speak("Volume down!"); return True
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
        if self.cfg.get("auto_open_stt_bridge", True):
            QTimer.singleShot(700, lambda: self.voice.open_browser_bridge(hidden=True))
        QTimer.singleShot(1100, lambda: self.voice.speak("Stage 4 upgrade ready! Try sticking me to a screen border!"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

:: ===UPD4_END===
```

---