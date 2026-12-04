@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI - Living Squishy Desktop Companion (One-Click Installer)
echo    Brain: NVIDIA Nemotron 3.5 Super VL 120B ^| STT: Web Speech Bridge
echo    TTS: Edge TTS (AvaNeural) ^| Wake: EcoQoS AOP "Hey Nexa"
echo ========================================================================
echo.

:: ------------------------------------------------------------------------
:: STEP 1: Locate or Automatically Install Python 3.10 - 3.13 (Zero manual steps)
:: ------------------------------------------------------------------------
set "PY_CMD="

for %%P in ("py -3.12" "py -3.11" "py -3.10" "py -3.13" "python") do (
    if not defined PY_CMD (
        %%~P -c "import sys; assert (3,10) <= sys.version_info[:2] <= (3,13)" >nul 2>&1
        if not errorlevel 1 set "PY_CMD=%%~P"
    )
)

if not defined PY_CMD (
    for %%D in (
        "%LocalAppData%\Programs\Python\Python312\python.exe"
        "%LocalAppData%\Programs\Python\Python311\python.exe"
        "%ProgramFiles%\Python312\python.exe"
        "%ProgramFiles%\Python311\python.exe"
    ) do (
        if not defined PY_CMD if exist %%D (
            set "PY_CMD=%%~D"
        )
    )
)

if not defined PY_CMD (
    echo [1/6] Python 3.10-3.13 not found. Installing Python 3.12 automatically...
    where winget >nul 2>&1
    if not errorlevel 1 (
        winget install -e --id Python.Python.3.12 --scope user --silent --accept-package-agreements --accept-source-agreements
    )
    if exist "%LocalAppData%\Programs\Python\Python312\python.exe" (
        set "PY_CMD=%LocalAppData%\Programs\Python\Python312\python.exe"
    ) else (
        echo       Downloading official Python 3.12.8 installer directly...
        curl.exe -L --fail -o "%TEMP%\nexa_py312.exe" "https://www.python.org/ftp/python/3.12.8/python-3.12.8-amd64.exe"
        if errorlevel 1 (
            echo [ERROR] Could not download Python automatically. Please check your internet connection.
            pause
            exit /b 1
        )
        echo       Installing Python 3.12 silently for current user...
        "%TEMP%\nexa_py312.exe" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0 Include_pip=1
        del /f /q "%TEMP%\nexa_py312.exe" >nul 2>&1
        if exist "%LocalAppData%\Programs\Python\Python312\python.exe" (
            set "PY_CMD=%LocalAppData%\Programs\Python\Python312\python.exe"
        ) else (
            set "PY_CMD=python"
        )
    )
)

echo [1/6] Using Python: %PY_CMD%

:: ------------------------------------------------------------------------
:: STEP 2: Create Isolated Virtual Environment
:: ------------------------------------------------------------------------
echo [2/6] Setting up isolated virtual environment (.venv)...
if not exist ".venv\Scripts\python.exe" (
    %PY_CMD% -m venv .venv
    if errorlevel 1 (
        echo [ERROR] Failed to create .venv!
        pause
        exit /b 1
    )
)
set "VENV_PY=%CD%\.venv\Scripts\python.exe"
set "VENV_PIP=%CD%\.venv\Scripts\pip.exe"

:: ------------------------------------------------------------------------
:: STEP 3: Extract All Project Source Files Cleanly From This setup.bat
:: ------------------------------------------------------------------------
echo [3/6] Generating project folder layout, source files, and start.bat...
if not exist "NexaWorkspace" mkdir "NexaWorkspace"
if not exist "models" mkdir "models"
if not exist "src" mkdir "src"

"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===NEXA_'+'PAYLOAD_START==='; m2=':: ===NEXA_'+'PAYLOAD_END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All project files created successfully!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to unpack project files!
    pause
    exit /b 1
)

:: ------------------------------------------------------------------------
:: STEP 4: Install Prebuilt Python Dependencies
:: ------------------------------------------------------------------------
echo [4/6] Installing dependencies (prebuilt Windows wheels, no compiler needed)...
"%VENV_PY%" -m pip install --upgrade pip --quiet
"%VENV_PIP%" install --prefer-binary -r requirements.txt
if errorlevel 1 (
    echo [WARN] Some optional packages had issues; retrying core packages individually...
    for /f "usebackq tokens=* delims=" %%L in ("requirements.txt") do (
        "%VENV_PIP%" install --prefer-binary %%L
    )
)

:: ------------------------------------------------------------------------
:: STEP 5: Download Featherweight AOP Wake-Word Models (~5.3 MB Total)
:: ------------------------------------------------------------------------
echo [5/6] Downloading lightweight offline AOP wake-word models (~5.3 MB)...
if not exist "models\silero_vad.onnx" (
    echo       Downloading Silero VAD (Stage 0B gate, ~1.8 MB)...
    curl.exe -L --fail -o "models\silero_vad.onnx" "https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/silero_vad.onnx"
)

if not exist "models\kws\tokens.txt" (
    echo       Downloading Sherpa-ONNX Zipformer 3.3M INT8 English KWS (~3.5 MB)...
    curl.exe -L --fail -o "models\kws_model.tar.bz2" "https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2"
    if exist "models\kws_model.tar.bz2" (
        tar.exe -xjf "models\kws_model.tar.bz2" -C "models"
        if exist "models\sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01" (
            if exist "models\kws" rmdir /s /q "models\kws"
            move "models\sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01" "models\kws" >nul
        )
        del /f /q "models\kws_model.tar.bz2" >nul 2>&1
    )
)

echo       Building BPE wake-word grammar for "Hey Nexa"...
"%VENV_PY%" -c "import pathlib, sentencepiece as spm; bpe = pathlib.Path('models/kws/bpe.model'); sp = spm.SentencePieceProcessor(model_file=str(bpe)); phrases = [('HEY NEXA', 2.4, 0.20), ('HEY NEKSA', 2.4, 0.20), ('HEY NEXUS', 2.0, 0.24), ('OKAY NEXA', 2.3, 0.22)]; lines = [' '.join(sp.encode(p, out_type=str)) + f' :{b} #{t} @HEY_NEXA' for p,b,t in phrases]; pathlib.Path('models/keywords.txt').write_text('\n'.join(lines) + '\n', encoding='utf-8'); print('      Wake grammar written:\n      ' + '\n      '.join(lines))"

:: ------------------------------------------------------------------------
:: STEP 6: Configure NVIDIA API Key (.env)
:: ------------------------------------------------------------------------
echo [6/6] Configuring NVIDIA Nemotron API key...
if not exist ".env" (
    echo.
    echo   Paste your NVIDIA NIM API Key (nvapi-...) from https://build.nvidia.com
    echo   (Or press ENTER to configure it later in .env)
    set /p "USER_NV_KEY=  NVIDIA_API_KEY: "
    "%VENV_PY%" -c "import os, pathlib; k = os.environ.get('USER_NV_KEY','').strip() or ''; pathlib.Path('.env').write_text(f'NVIDIA_API_KEY={k}\nNVIDIA_BASE_URL=\nNVIDIA_MODEL=nvidia/nemotron-3.5-super-vl-120b-a12b\n', encoding='utf-8')"
) else (
    echo       Existing .env preserved.
)

echo.
echo ========================================================================
echo    NEXA SETUP COMPLETE!
echo    - Workspace Folder : %CD%\NexaWorkspace
echo    - Launcher         : %CD%\start.bat
echo    - Wake Word        : "Hey Nexa" (EcoQoS AOP Daemon)
echo    - Hotkeys          : Ctrl+Alt+Space (Talk) ^| Alt+H (Hide) ^| F12 (Stop)
echo ========================================================================
echo.
set /p "LAUNCH_NOW=Launch Nexa right now? (Y/N): "
if /i "%LAUNCH_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===NEXA_PAYLOAD_START===

###NEXA_FILE:requirements.txt###
PySide6>=6.7.0
openai>=1.55.0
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
aiohttp>=3.10.0
markdown>=3.6
pynput>=1.7.7
python-dotenv>=1.0.1

###NEXA_FILE:config.json###
{
  "assistant_name": "Nexa",
  "wake_word": "Hey Nexa",
  "model": "nvidia/nemotron-3.5-super-vl-120b-a12b",
  "base_url": "",
  "max_context_tokens": 1000000,
  "max_output_tokens": 32768,
  "enable_thinking": true,
  "max_agent_steps": 15,
  "stt_mode": "web_speech_bridge",
  "stt_lang": "en-US",
  "stt_bridge_port": 8765,
  "aop_udp_wake_port": 8767,
  "aop_udp_ctrl_port": 8766,
  "auto_open_stt_bridge": true,
  "tts_voice": "en-US-AvaNeural",
  "tts_rate": "+6%",
  "tts_pitch": "+5Hz",
  "enable_aop_daemon": true,
  "workspace_dir": "NexaWorkspace"
}

###NEXA_FILE:start.bat###
@echo off
setlocal
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Virtual environment not found. Please run setup.bat first!
    pause
    exit /b 1
)
echo Starting NEXA AI Companion...
echo (Keep this console minimized or close it to stop Nexa cleanly)
".venv\Scripts\python.exe" src\nexa_app.py
if errorlevel 1 (
    echo.
    echo [NEXA exited with an error. Review log above.]
    pause
)

###NEXA_FILE:src/win_utils.py###
"""Windows native utilities: Per-Monitor DPI v2, EcoQoS E-Core pinning, Capture Exclusion, Media keys."""
import ctypes
from ctypes import wintypes
import sys

IS_WIN = sys.platform == "win32"


def enable_dpi_awareness() -> None:
    if not IS_WIN:
        return
    try:
        # DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2 = -4
        ctypes.windll.user32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))
    except Exception:
        try:
            ctypes.windll.user32.SetProcessDPIAware()
        except Exception:
            pass


def enable_eco_qos() -> bool:
    """Pin process to Windows 10/11 EcoQoS Efficiency Cores (closest user-space analog to iPhone AOP)."""
    if not IS_WIN:
        return False
    ok = False
    try:
        kernel32 = ctypes.windll.kernel32
        handle = kernel32.GetCurrentProcess()
        # BELOW_NORMAL_PRIORITY_CLASS = 0x00004000
        kernel32.SetPriorityClass(handle, 0x00004000)

        class PROCESS_POWER_THROTTLING_STATE(ctypes.Structure):
            _fields_ = [
                ("Version", wintypes.ULONG),
                ("ControlMask", wintypes.ULONG),
                ("StateMask", wintypes.ULONG),
            ]

        state = PROCESS_POWER_THROTTLING_STATE(
            Version=1,
            ControlMask=0x1,  # PROCESS_POWER_THROTTLING_EXECUTION_SPEED
            StateMask=0x1,
        )
        # ProcessPowerThrottling = 4
        res = kernel32.SetProcessInformation(
            handle, 4, ctypes.byref(state), ctypes.sizeof(state)
        )
        ok = bool(res)
    except Exception:
        pass
    return ok


def exclude_from_capture(hwnd: int) -> bool:
    """Make Nexa overlays invisible to screenshots (WDA_EXCLUDEFROMCAPTURE = 0x11)."""
    if not IS_WIN or not hwnd:
        return False
    try:
        res = ctypes.windll.user32.SetWindowDisplayAffinity(
            wintypes.HWND(int(hwnd)), wintypes.DWORD(0x00000011)
        )
        return bool(res)
    except Exception:
        return False


def send_vk_key(vk_code: int) -> None:
    if not IS_WIN:
        return
    KEYEVENTF_KEYUP = 0x0002
    ctypes.windll.user32.keybd_event(vk_code, 0, 0, 0)
    ctypes.windll.user32.keybd_event(vk_code, 0, KEYEVENTF_KEYUP, 0)


def media_action(action: str) -> str:
    act = action.lower().strip()
    vk_map = {
        "mute": 0xAD,
        "unmute": 0xAD,
        "volume_down": 0xAE,
        "volume_up": 0xAF,
        "next": 0xB0,
        "previous": 0xB1,
        "stop_media": 0xB2,
        "play_pause": 0xB3,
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
    """Accurate layout-independent Win32 SendInput Unicode typing."""
    if not IS_WIN:
        return False
    try:
        PUL = ctypes.POINTER(ctypes.c_ulong)

        class KeyBdInput(ctypes.Structure):
            _fields_ = [
                ("wVk", wintypes.WORD),
                ("wScan", wintypes.WORD),
                ("dwFlags", wintypes.DWORD),
                ("time", wintypes.DWORD),
                ("dwExtraInfo", PUL),
            ]

        class HardwareInput(ctypes.Structure):
            _fields_ = [
                ("uMsg", wintypes.DWORD),
                ("wParamL", wintypes.WORD),
                ("wParamH", wintypes.WORD),
            ]

        class MouseInput(ctypes.Structure):
            _fields_ = [
                ("dx", wintypes.LONG),
                ("dy", wintypes.LONG),
                ("mouseData", wintypes.DWORD),
                ("dwFlags", wintypes.DWORD),
                ("time", wintypes.DWORD),
                ("dwExtraInfo", PUL),
            ]

        class Input_I(ctypes.Union):
            _fields_ = [("ki", KeyBdInput), ("mi", MouseInput), ("hi", HardwareInput)]

        class Input(ctypes.Structure):
            _fields_ = [("type", wintypes.DWORD), ("ii", Input_I)]

        KEYEVENTF_UNICODE = 0x0004
        KEYEVENTF_KEYUP = 0x0002
        INPUT_KEYBOARD = 1
        extra = ctypes.c_ulong(0)

        for ch in text:
            code = ord(ch)
            inp_down = Input(
                type=INPUT_KEYBOARD,
                ii=Input_I(ki=KeyBdInput(0, code, KEYEVENTF_UNICODE, 0, ctypes.pointer(extra))),
            )
            inp_up = Input(
                type=INPUT_KEYBOARD,
                ii=Input_I(ki=KeyBdInput(0, code, KEYEVENTF_UNICODE | KEYEVENTF_KEYUP, 0, ctypes.pointer(extra))),
            )
            arr = (Input * 2)(inp_down, inp_up)
            ctypes.windll.user32.SendInput(2, ctypes.byref(arr), ctypes.sizeof(Input))
        return True
    except Exception:
        return False

###NEXA_FILE:src/memory_store.py###
"""Lightweight SQLite persistent episodic memory for Nexa (zero heavy vector-DB RAM)."""
import sqlite3
import time
from pathlib import Path
from typing import List, Dict


class MemoryStore:
    def __init__(self, db_path: Path):
        self.db_path = Path(db_path)
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        return sqlite3.connect(str(self.db_path), timeout=5.0)

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS memories (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    category TEXT NOT NULL,
                    content TEXT NOT NULL,
                    created_at REAL NOT NULL
                )
                """
            )
            conn.commit()

    def save(self, category: str, content: str) -> str:
        cat = (category or "general").strip().lower()[:40]
        txt = (content or "").strip()
        if not txt:
            return "Nothing to save."
        with self._connect() as conn:
            cur = conn.execute(
                "SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)
            )
            if cur.fetchone():
                return f"Already remembered: {txt}"
            conn.execute(
                "INSERT INTO memories (category, content, created_at) VALUES (?, ?, ?)",
                (cat, txt, time.time()),
            )
            conn.commit()
        return f"Saved to long-term memory [{cat}]: {txt}"

    def search(self, query: str = "", limit: int = 12) -> List[Dict]:
        q = (query or "").strip().lower()
        with self._connect() as conn:
            if not q:
                rows = conn.execute(
                    "SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?",
                    (limit,),
                ).fetchall()
            else:
                words = [w for w in q.split() if len(w) > 1][:5]
                if not words:
                    rows = conn.execute(
                        "SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?",
                        (limit,),
                    ).fetchall()
                else:
                    cond = " OR ".join(["lower(content) LIKE ? OR lower(category) LIKE ?" for _ in words])
                    params = []
                    for w in words:
                        params.extend([f"%{w}%", f"%{w}%"])
                    params.append(limit)
                    rows = conn.execute(
                        f"SELECT id, category, content, created_at FROM memories WHERE {cond} ORDER BY id DESC LIMIT ?",
                        params,
                    ).fetchall()
        return [{"id": r[0], "category": r[1], "content": r[2], "created_at": r[3]} for r in rows]

    def get_prompt_summary(self, limit: int = 10) -> str:
        items = self.search("", limit=limit)
        if not items:
            return ""
        lines = [f"- [{m['category']}] {m['content']}" for m in items]
        return "Known long-term user memories:\n" + "\n".join(lines)

###NEXA_FILE:src/nexa_aop_daemon.py###
"""
NEXA Software-AOP Daemon (iPhone 'Hey Siri' Cascaded Architecture for Windows)
- Pinned to Windows EcoQoS Efficiency Cores (~0.1-0.5% idle CPU, ~30-45 MB RAM)
- Stage 0A: Adaptive RMS Acoustic Floor Gate (skips neural nets when quiet)
- Stage 0B: Silero VAD INT8 ONNX (drops fan hum, typing, music, ambient noise)
- Stage 1 : Sherpa-ONNX Zipformer 3.3M INT8 KWS ("HEY NEXA") + Apple-style Second-Chance window
- Echo Suppression: Mutes wake detection automatically while Nexa speaks via Edge TTS
"""
import collections
import json
import os
import queue
import socket
import sys
import threading
import time
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

from win_utils import enable_eco_qos


def load_config() -> dict:
    cfg_path = ROOT_DIR / "config.json"
    if cfg_path.exists():
        return json.loads(cfg_path.read_text(encoding="utf-8"))
    return {}


class NexaAOPDaemon:
    def __init__(self):
        self.cfg = load_config()
        self.wake_port = int(self.cfg.get("aop_udp_wake_port", 8767))
        self.ctrl_port = int(self.cfg.get("aop_udp_ctrl_port", 8766))
        self.sample_rate = 16000
        self.frame_size = 512  # 32ms frame (native Silero VAD window)
        self.running = True
        self.muted_for_tts = False
        self.audio_q: queue.Queue = queue.Queue(maxsize=120)
        self.ring_buffer = collections.deque(maxlen=64)  # ~2.0 seconds rolling audio (64 KB)
        self.noise_floor = 0.008
        self.last_wake_ts = 0.0
        self.second_chance_until = 0.0
        self.speech_hangover_until = 0.0

    def _start_ctrl_listener(self) -> None:
        """Listen for ultra-lightweight UDP mute/unmute signals from Nexa main app."""
        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try:
                sock.bind(("127.0.0.1", self.ctrl_port))
                sock.settimeout(1.0)
            except Exception as e:
                print(f"[AOP] Control socket warning: {e}", flush=True)
                return
            while self.running:
                try:
                    data, _ = sock.recvfrom(1024)
                    msg = json.loads(data.decode("utf-8", errors="ignore"))
                    cmd = msg.get("cmd")
                    if cmd == "tts_start":
                        self.muted_for_tts = True
                    elif cmd == "tts_stop":
                        self.muted_for_tts = False
                    elif cmd == "shutdown":
                        self.running = False
                        break
                except socket.timeout:
                    continue
                except Exception:
                    continue
            sock.close()

        threading.Thread(target=loop, daemon=True).start()

    def _emit_wake(self, keyword: str, mode: str = "primary") -> None:
        now = time.time()
        if now - self.last_wake_ts < 1.8:
            return
        self.last_wake_ts = now
        payload = json.dumps({"event": "wake", "keyword": keyword, "mode": mode, "ts": now}).encode("utf-8")
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(payload, ("127.0.0.1", self.wake_port))
            sock.close()
        except Exception:
            pass
        print(f"[AOP] WAKE TRIGGERED ({mode}): {keyword}", flush=True)

    def _find_model_file(self, folder: Path, pattern: str, fallback: str) -> Path:
        hits = sorted(folder.glob(pattern))
        if hits:
            return hits[0]
        hits = sorted(folder.glob(fallback))
        if hits:
            return hits[0]
        raise FileNotFoundError(f"Model file matching {pattern} not found in {folder}")

    def run(self) -> None:
        eco_ok = enable_eco_qos()
        print(f"[AOP] Started (EcoQoS E-Core Pinning: {eco_ok})", flush=True)
        self._start_ctrl_listener()

        try:
            import numpy as np
            import sounddevice as sd
            import sherpa_onnx
        except Exception as e:
            print(f"[AOP] Missing dependency: {e}", flush=True)
            return

        kws_dir = ROOT_DIR / "models" / "kws"
        vad_file = ROOT_DIR / "models" / "silero_vad.onnx"
        kw_file = ROOT_DIR / "models" / "keywords.txt"

        if not (kws_dir.exists() and kw_file.exists()):
            print("[AOP] KWS models missing. Re-run setup.bat to download.", flush=True)
            return

        # Load Stage 0B: Silero VAD (optional if file missing, falls back to RMS gate)
        vad = None
        if vad_file.exists():
            try:
                vad_cfg = sherpa_onnx.VadModelConfig()
                vad_cfg.silero_vad.model = str(vad_file)
                vad_cfg.silero_vad.threshold = 0.42
                vad_cfg.silero_vad.min_silence_duration = 0.35
                vad_cfg.silero_vad.min_speech_duration = 0.12
                vad_cfg.silero_vad.window_size = self.frame_size
                vad_cfg.sample_rate = self.sample_rate
                vad = sherpa_onnx.VoiceActivityDetector(vad_cfg, buffer_size_in_seconds=5)
                print("[AOP] Stage 0B Silero VAD loaded.", flush=True)
            except Exception as e:
                print(f"[AOP] Silero VAD warning (using RMS gate): {e}", flush=True)

        # Load Stage 1: Primary KWS + Relaxed Second-Chance KWS
        enc = self._find_model_file(kws_dir, "encoder*.int8.onnx", "encoder*.onnx")
        dec = self._find_model_file(kws_dir, "decoder*.onnx", "decoder*.int8.onnx")
        joi = self._find_model_file(kws_dir, "joiner*.int8.onnx", "joiner*.onnx")
        tok = kws_dir / "tokens.txt"

        kws_primary = sherpa_onnx.KeywordSpotter(
            tokens=str(tok),
            encoder=str(enc),
            decoder=str(dec),
            joiner=str(joi),
            num_threads=1,
            max_active_paths=4,
            keywords_file=str(kw_file),
            keywords_score=2.2,
            keywords_threshold=0.22,
            provider="cpu",
        )
        # Apple-style Second-Chance relaxed spotter (only consulted inside 3s near-miss window)
        kws_second = sherpa_onnx.KeywordSpotter(
            tokens=str(tok),
            encoder=str(enc),
            decoder=str(dec),
            joiner=str(joi),
            num_threads=1,
            max_active_paths=4,
            keywords_file=str(kw_file),
            keywords_score=2.8,
            keywords_threshold=0.14,
            provider="cpu",
        )

        stream_primary = kws_primary.create_stream()
        stream_second = kws_second.create_stream()
        was_in_speech = False

        def audio_callback(indata, frames, time_info, status):
            if not self.running:
                return
            chunk = indata[:, 0].copy()
            try:
                self.audio_q.put_nowait(chunk)
            except queue.Full:
                try:
                    self.audio_q.get_nowait()
                    self.audio_q.put_nowait(chunk)
                except Exception:
                    pass

        print("[AOP] Listening silently for 'Hey Nexa'...", flush=True)
        try:
            with sd.InputStream(
                samplerate=self.sample_rate,
                channels=1,
                dtype="float32",
                blocksize=self.frame_size,
                callback=audio_callback,
            ):
                while self.running:
                    try:
                        chunk = self.audio_q.get(timeout=0.4)
                    except queue.Empty:
                        continue

                    if self.muted_for_tts:
                        self.ring_buffer.clear()
                        continue

                    self.ring_buffer.append(chunk)
                    now = time.time()

                    # Stage 0A: Ultra-cheap RMS acoustic gate
                    rms = float(np.sqrt(np.mean(chunk * chunk)) + 1e-9)
                    gate_thresh = max(0.0055, self.noise_floor * 2.1)
                    if rms < gate_thresh and now > self.speech_hangover_until:
                        # Adapt noise floor gently while room is quiet
                        self.noise_floor = 0.992 * self.noise_floor + 0.008 * rms
                        was_in_speech = False
                        continue

                    # Stage 0B: Silero VAD human-speech check
                    speech_active = True
                    if vad is not None:
                        vad.accept_waveform(chunk)
                        if vad.is_speech_detected():
                            self.speech_hangover_until = now + 0.9
                        elif now > self.speech_hangover_until:
                            speech_active = False
                        while not vad.empty():
                            vad.pop()
                    else:
                        self.speech_hangover_until = now + 0.75

                    if not speech_active:
                        if was_in_speech:
                            # Short burst ended without wake -> open 3s Second-Chance window
                            self.second_chance_until = now + 3.0
                            was_in_speech = False
                        continue

                    # On rising edge of speech, feed pre-roll ring buffer (captures clipped "Hey")
                    if not was_in_speech:
                        was_in_speech = True
                        pre_chunks = list(self.ring_buffer)[-10:-1]
                        if pre_chunks:
                            pre_audio = np.concatenate(pre_chunks)
                            stream_primary.accept_waveform(self.sample_rate, pre_audio)
                            if now < self.second_chance_until:
                                stream_second.accept_waveform(self.sample_rate, pre_audio)

                    # Stage 1: Primary KWS
                    stream_primary.accept_waveform(self.sample_rate, chunk)
                    while kws_primary.is_ready(stream_primary):
                        kws_primary.decode_stream(stream_primary)
                    res = kws_primary.get_result(stream_primary)
                    if res:
                        kws_primary.reset_stream(stream_primary)
                        kws_second.reset_stream(stream_second)
                        self.second_chance_until = 0.0
                        self._emit_wake(res, mode="primary")
                        continue

                    # Apple-style Second-Chance Pass (only within 3s after a near-miss burst)
                    if now < self.second_chance_until:
                        stream_second.accept_waveform(self.sample_rate, chunk)
                        while kws_second.is_ready(stream_second):
                            kws_second.decode_stream(stream_second)
                        res2 = kws_second.get_result(stream_second)
                        if res2:
                            kws_primary.reset_stream(stream_primary)
                            kws_second.reset_stream(stream_second)
                            self.second_chance_until = 0.0
                            self._emit_wake(res2, mode="second_chance")
        except Exception as e:
            print(f"[AOP] Microphone stream error: {e}", flush=True)


if __name__ == "__main__":
    NexaAOPDaemon().run()

###NEXA_FILE:src/web_stt_bridge.html###
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>Nexa Voice Bridge (Web Speech API)</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', system-ui, sans-serif; }
    body {
      background: radial-gradient(circle at top, #122134 0%, #090e18 100%);
      color: #e6f4ff;
      height: 100vh;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: 14px;
      overflow: hidden;
      user-select: none;
    }
    .card {
      width: 100%;
      max-width: 340px;
      background: rgba(18, 30, 48, 0.85);
      border: 1px solid rgba(72, 229, 255, 0.28);
      border-radius: 18px;
      padding: 14px 16px;
      box-shadow: 0 10px 30px rgba(0, 0, 0, 0.45);
      text-align: center;
    }
    .orb-wrap { display: flex; justify-content: center; margin-bottom: 8px; }
    .orb {
      width: 44px; height: 44px; border-radius: 50%;
      background: radial-gradient(circle at 35% 30%, #99f6ff, #22d3ee 60%, #0284c7 100%);
      box-shadow: 0 0 18px rgba(34, 211, 238, 0.6);
      transition: transform 0.18s ease, box-shadow 0.2s ease, background 0.2s ease;
    }
    .orb.listening {
      background: radial-gradient(circle at 35% 30%, #bbf7d0, #34d399 60%, #059669 100%);
      box-shadow: 0 0 26px rgba(52, 211, 153, 0.9);
      transform: scale(1.14);
    }
    .orb.disconnected {
      background: radial-gradient(circle at 35% 30%, #fecaca, #f87171 60%, #b91c1c 100%);
      box-shadow: 0 0 14px rgba(248, 113, 113, 0.5);
    }
    h2 { font-size: 14px; font-weight: 600; letter-spacing: 0.3px; color: #bae6fd; }
    .status { font-size: 12px; color: #7dd3fc; margin-top: 3px; min-height: 16px; }
    .transcript {
      margin-top: 10px; padding: 8px 10px; min-height: 44px; max-height: 58px; overflow-y: auto;
      background: rgba(8, 15, 28, 0.72); border-radius: 10px;
      font-size: 12px; color: #f0f9ff; border: 1px solid rgba(125, 211, 252, 0.16);
    }
    .row { display: flex; gap: 8px; margin-top: 10px; justify-content: center; }
    button {
      background: linear-gradient(135deg, #06b6d4, #2563eb);
      color: #fff; border: none; border-radius: 10px;
      padding: 6px 12px; font-size: 12px; font-weight: 600; cursor: pointer;
    }
    button.sec { background: rgba(148, 163, 184, 0.18); color: #cbd5e1; }
    button:hover { filter: brightness(1.1); }
    .hint { font-size: 10px; color: #64748b; margin-top: 8px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="orb-wrap"><div id="orb" class="orb disconnected"></div></div>
    <h2>NEXA Web Speech Bridge</h2>
    <div id="status" class="status">Connecting to Nexa...</div>
    <div id="transcript" class="transcript">Say "Hey Nexa" or click Listen...</div>
    <div class="row">
      <button id="btnListen">Test / Grant Mic</button>
      <button id="btnWakeMode" class="sec">Browser Wake: OFF</button>
    </div>
    <div class="hint">Keep minimized in taskbar. Mic permission is remembered automatically.</div>
  </div>

  <script>
    const SpeechRec = window.SpeechRecognition || window.webkitSpeechRecognition;
    const orb = document.getElementById('orb');
    const statusEl = document.getElementById('status');
    const transEl = document.getElementById('transcript');
    const btnListen = document.getElementById('btnListen');
    const btnWakeMode = document.getElementById('btnWakeMode');

    let ws = null;
    let rec = null;
    let isListening = false;
    let mode = 'idle'; // 'idle' | 'command' | 'wake_standby'
    let browserWakeEnabled = false;
    let activeLang = 'en-US';
    let silenceTimer = null;
    let finalBuffer = '';
    let gotFinal = false;

    function setUI(state, text) {
      statusEl.textContent = text;
      orb.className = 'orb' + (state === 'listening' ? ' listening' : state === 'disconnected' ? ' disconnected' : '');
    }

    function sendWS(obj) {
      if (ws && ws.readyState === WebSocket.OPEN) {
        ws.send(JSON.stringify(obj));
      }
    }

    function initRecognition() {
      if (!SpeechRec) {
        setUI('disconnected', 'Web Speech API unsupported in this browser. Use Edge or Chrome.');
        return null;
      }
      const r = new SpeechRec();
      r.lang = activeLang;
      r.interimResults = true;
      r.maxAlternatives = 1;
      r.continuous = false;

      r.onstart = () => {
        isListening = true;
        gotFinal = false;
        finalBuffer = '';
        if (mode === 'command') {
          setUI('listening', 'Listening to your command...');
          sendWS({ type: 'stt_started' });
          clearTimeout(silenceTimer);
          silenceTimer = setTimeout(() => {
            if (isListening && mode === 'command') {
              try { r.stop(); } catch (e) {}
            }
          }, 12000);
        } else if (mode === 'wake_standby') {
          setUI('ready', 'Browser Wake Standby ("Hey Nexa")');
        }
      };

      r.onresult = (event) => {
        let interim = '';
        let finals = '';
        for (let i = event.resultIndex; i < event.results.length; i++) {
          const t = event.results[i][0].transcript;
          if (event.results[i].isFinal) {
            finals += t + ' ';
          } else {
            interim += t;
          }
        }
        const combined = (finalBuffer + finals + interim).trim();
        if (finals) finalBuffer += finals;

        if (mode === 'wake_standby') {
          const low = combined.toLowerCase();
          if (low.includes('hey nexa') || low.includes('hey nexus') || low.includes('okay nexa')) {
            transEl.textContent = 'Wake detected: ' + combined;
            const after = low.split(/hey nexa|hey nexus|okay nexa/).pop().trim();
            sendWS({ type: 'browser_wake', inline_command: after });
            try { r.stop(); } catch (e) {}
          }
          return;
        }

        if (combined) {
          transEl.textContent = combined;
          sendWS({ type: 'interim', text: combined });
        }
        clearTimeout(silenceTimer);
        silenceTimer = setTimeout(() => {
          if (isListening && mode === 'command') {
            try { r.stop(); } catch (e) {}
          }
        }, 2200);

        if (finals.trim()) {
          gotFinal = true;
        }
      };

      r.onerror = (ev) => {
        clearTimeout(silenceTimer);
        isListening = false;
        if (ev.error === 'not-allowed' || ev.error === 'service-not-allowed') {
          setUI('disconnected', 'Click "Test / Grant Mic" to allow microphone!');
          sendWS({ type: 'error', error: 'mic_permission_denied' });
          mode = 'idle';
          return;
        }
        if (mode === 'command') {
          if (finalBuffer.trim()) {
            sendWS({ type: 'final', text: finalBuffer.trim() });
          } else {
            sendWS({ type: 'stt_ended', reason: ev.error });
          }
          mode = browserWakeEnabled ? 'wake_standby' : 'idle';
          setUI('ready', 'Ready • Connected to Nexa');
        }
      };

      r.onend = () => {
        clearTimeout(silenceTimer);
        isListening = false;
        if (mode === 'command') {
          const out = finalBuffer.trim();
          if (out) {
            sendWS({ type: 'final', text: out });
          } else {
            sendWS({ type: 'stt_ended', reason: 'silence' });
          }
          mode = browserWakeEnabled ? 'wake_standby' : 'idle';
          setUI('ready', 'Ready • Connected to Nexa');
        }
        if (mode === 'wake_standby' && browserWakeEnabled) {
          setTimeout(() => {
            if (mode === 'wake_standby' && !isListening) startRec('wake_standby');
          }, 350);
        }
      };
      return r;
    }

    function startRec(targetMode) {
      if (!SpeechRec) return;
      mode = targetMode;
      if (isListening && rec) {
        try { rec.abort(); } catch (e) {}
      }
      rec = initRecognition();
      if (!rec) return;
      rec.lang = activeLang;
      rec.continuous = (targetMode === 'wake_standby');
      try {
        rec.start();
      } catch (e) {
        setTimeout(() => {
          try { rec.start(); } catch (err) {}
        }, 250);
      }
    }

    function stopRec() {
      mode = browserWakeEnabled ? 'wake_standby' : 'idle';
      if (rec && isListening) {
        try { rec.stop(); } catch (e) {}
      }
      setUI('ready', 'Ready • Connected to Nexa');
    }

    function connectWS() {
      const proto = location.protocol === 'https:' ? 'wss' : 'ws';
      ws = new WebSocket(`${proto}://${location.host}/ws/stt`);
      ws.onopen = () => {
        setUI('ready', 'Ready • Connected to Nexa');
        sendWS({ type: 'hello', engine: 'web_speech_api' });
      };
      ws.onmessage = (ev) => {
        try {
          const msg = JSON.parse(ev.data);
          if (msg.cmd === 'start') {
            if (msg.lang) activeLang = msg.lang;
            startRec('command');
          } else if (msg.cmd === 'stop') {
            stopRec();
          } else if (msg.cmd === 'ping') {
            sendWS({ type: 'pong' });
          }
        } catch (e) {}
      };
      ws.onclose = () => {
        setUI('disconnected', 'Reconnecting to Nexa...');
        setTimeout(connectWS, 1500);
      };
      ws.onerror = () => {};
    }

    btnListen.onclick = () => {
      if (isListening && mode === 'command') {
        stopRec();
      } else {
        startRec('command');
      }
    };

    btnWakeMode.onclick = () => {
      browserWakeEnabled = !browserWakeEnabled;
      btnWakeMode.textContent = 'Browser Wake: ' + (browserWakeEnabled ? 'ON' : 'OFF');
      if (browserWakeEnabled && mode === 'idle') {
        startRec('wake_standby');
      } else if (!browserWakeEnabled && mode === 'wake_standby') {
        mode = 'idle';
        if (rec) { try { rec.abort(); } catch (e) {} }
        setUI('ready', 'Ready • Connected to Nexa');
      }
    };

    connectWS();
  </script>
</body>
</html>

###NEXA_FILE:src/voice_engine.py###
"""
Voice Engine:
- Path A: Exact Browser Web Speech API Bridge (aiohttp HTTP + WebSocket on 127.0.0.1:8765)
- Edge TTS locked to a single cute warm female voice (en-US-AvaNeural, +6% rate, +5Hz pitch)
- Live audio RMS amplitude envelope for real-time squishy slime mouth lip-sync
- Dual-track Speech Sanitizer (NEVER speaks Thinking blocks, Markdown tables, or code blocks)
- Cute synthesized audio chimes (wake, pop, done) with zero external audio files
"""
import asyncio
import json
import math
import os
import re
import shutil
import socket
import subprocess
import tempfile
import threading
import time
from pathlib import Path
from typing import Callable, Optional, Tuple

import numpy as np
from aiohttp import web

ROOT_DIR = Path(__file__).resolve().parent.parent


def split_thinking_and_response(raw_text: str) -> Tuple[str, str]:
    """Separate any inline <think>...</think> blocks so thinking is NEVER spoken."""
    if not raw_text:
        return "", ""
    thinks = re.findall(r"<think>(.*?)</think>", raw_text, flags=re.DOTALL | re.IGNORECASE)
    cleaned = re.sub(r"<think>.*?</think>", "", raw_text, flags=re.DOTALL | re.IGNORECASE).strip()
    return "\n\n".join(t.strip() for t in thinks if t.strip()), cleaned


def extract_speak_and_display(raw_text: str) -> Tuple[str, str]:
    """
    Dual-track extractor:
    - Returns (spoken_text_for_edge_tts, rich_markdown_for_panel)
    - Guarantees tables, fenced code blocks, raw URLs, and thinking are NEVER spoken aloud.
    """
    _, cleaned = split_thinking_and_response(raw_text)
    if not cleaned:
        return "", ""

    speak_match = re.search(r"<speak>(.*?)</speak>", cleaned, flags=re.DOTALL | re.IGNORECASE)
    display_match = re.search(r"<display>(.*?)</display>", cleaned, flags=re.DOTALL | re.IGNORECASE)

    if speak_match:
        spoken_raw = speak_match.group(1).strip()
        if display_match:
            disp_body = display_match.group(1).strip()
            display_md = f"{spoken_raw}\n\n{disp_body}" if disp_body else spoken_raw
        else:
            remainder = re.sub(r"<speak>.*?</speak>", "", cleaned, flags=re.DOTALL | re.IGNORECASE).strip()
            display_md = f"{spoken_raw}\n\n{remainder}" if remainder else spoken_raw
    else:
        spoken_raw = cleaned
        display_md = cleaned

    # Hard Speech Sanitizer (Safety net so tables/code NEVER get read aloud)
    has_table = bool(re.search(r"(?m)^\s*\|.+\|\s*$", spoken_raw))
    has_code = "```" in spoken_raw

    s = re.sub(r"```[\s\S]*?```", " ", spoken_raw)
    s = re.sub(r"(?m)^\s*\|.*\|\s*$", " ", s)
    s = re.sub(r"(?m)^\s*[-:| ]{3,}\s*$", " ", s)
    s = re.sub(r"!\[[^\]]*\]\([^\)]*\)", " ", s)
    s = re.sub(r"\[([^\]]+)\]\([^\)]+\)", r"\1", s)
    s = re.sub(r"https?://\S+", "the link in the panel", s)
    s = re.sub(r"[`*_~#>]+", "", s)
    s = re.sub(r"\s+", " ", s).strip()

    if has_table and "table" not in s.lower():
        s = (s + " You can see the full table right here on your screen.").strip()
    elif has_code and "code" not in s.lower() and "panel" not in s.lower():
        s = (s + " I've put the code in your panel.").strip()

    if not s and (has_table or has_code):
        s = "Here you go! You can see the full details right here in the panel."

    if len(s) > 460:
        cut = s[:440]
        last_dot = max(cut.rfind("."), cut.rfind("!"), cut.rfind("?"))
        if last_dot > 180:
            s = cut[: last_dot + 1] + " The full details are in the panel."
        else:
            s = cut.rstrip() + "... Check the panel for the full details."

    return s, display_md


class VoiceEngine:
    def __init__(
        self,
        cfg: dict,
        on_stt_interim: Callable[[str], None],
        on_stt_final: Callable[[str], None],
        on_stt_state: Callable[[bool, str], None],
        on_bridge_status: Callable[[bool], None],
        on_mouth_level: Callable[[float], None],
        on_tts_state: Callable[[bool], None],
        on_browser_wake: Callable[[str], None],
    ):
        self.cfg = cfg
        self.port = int(cfg.get("stt_bridge_port", 8765))
        self.aop_ctrl_port = int(cfg.get("aop_udp_ctrl_port", 8766))
        self.stt_lang = cfg.get("stt_lang", "en-US")

        # Locked single cute female voice matching the squishy theme
        self.voice = cfg.get("tts_voice", "en-US-AvaNeural")
        self.rate = cfg.get("tts_rate", "+6%")
        self.pitch = cfg.get("tts_pitch", "+5Hz")

        self.on_stt_interim = on_stt_interim
        self.on_stt_final = on_stt_final
        self.on_stt_state = on_stt_state
        self.on_bridge_status = on_bridge_status
        self.on_mouth_level = on_mouth_level
        self.on_tts_state = on_tts_state
        self.on_browser_wake = on_browser_wake

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._ws_clients = set()
        self._tts_stop_event = threading.Event()
        self._tts_lock = threading.Lock()
        self._speaking = False
        self._running = True

    def start(self) -> None:
        threading.Thread(target=self._run_server_thread, daemon=True).start()

    def stop(self) -> None:
        self._running = False
        self.stop_speaking()
        if self._loop and self._loop.is_running():
            self._loop.call_soon_threadsafe(self._loop.stop)

    def _notify_aop_tts(self, active: bool) -> None:
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            msg = json.dumps({"cmd": "tts_start" if active else "tts_stop"}).encode("utf-8")
            sock.sendto(msg, ("127.0.0.1", self.aop_ctrl_port))
            sock.close()
        except Exception:
            pass

    def _run_server_thread(self) -> None:
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        self._loop = loop
        try:
            loop.run_until_complete(self._start_aiohttp())
            loop.run_forever()
        except Exception as e:
            print(f"[VoiceEngine] Bridge server error: {e}", flush=True)

    async def _start_aiohttp(self) -> None:
        app = web.Application()
        app.router.add_get("/stt-bridge", self._handle_bridge_page)
        app.router.add_get("/ws/stt", self._handle_ws)
        runner = web.AppRunner(app)
        await runner.setup()
        site = web.TCPSite(runner, "127.0.0.1", self.port)
        await site.start()
        print(f"[VoiceEngine] Web Speech Bridge ready at http://127.0.0.1:{self.port}/stt-bridge", flush=True)

    async def _handle_bridge_page(self, request):
        html_path = ROOT_DIR / "src" / "web_stt_bridge.html"
        return web.Response(text=html_path.read_text(encoding="utf-8"), content_type="text/html")

    async def _handle_ws(self, request):
        ws = web.WebSocketResponse()
        await ws.prepare(request)
        self._ws_clients.add(ws)
        self.on_bridge_status(True)
        try:
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try:
                        data = json.loads(msg.data)
                    except Exception:
                        continue
                    t = data.get("type")
                    if t == "stt_started":
                        self.on_stt_state(True, "Listening...")
                    elif t == "interim":
                        self.on_stt_interim(data.get("text", ""))
                    elif t == "final":
                        self.on_stt_state(False, "")
                        txt = data.get("text", "").strip()
                        if txt:
                            self.on_stt_final(txt)
                    elif t == "stt_ended":
                        self.on_stt_state(False, data.get("reason", ""))
                    elif t == "error":
                        self.on_stt_state(False, data.get("error", "error"))
                    elif t == "browser_wake":
                        self.on_browser_wake(data.get("inline_command", ""))
        finally:
            self._ws_clients.discard(ws)
            self.on_bridge_status(len(self._ws_clients) > 0)
        return ws

    def open_browser_bridge(self) -> None:
        """Auto-launch Path A Web Speech API Bridge in minimal Edge/Chrome app window."""
        url = f"http://127.0.0.1:{self.port}/stt-bridge"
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
                try:
                    subprocess.Popen(
                        [exe, f"--app={url}", "--window-size=380,275"],
                        stdout=subprocess.DEVNULL,
                        stderr=subprocess.DEVNULL,
                    )
                    return
                except Exception:
                    pass
        try:
            os.startfile(url)
        except Exception:
            pass

    def is_bridge_connected(self) -> bool:
        return len(self._ws_clients) > 0

    def trigger_listen(self) -> bool:
        if not self._ws_clients:
            self.open_browser_bridge()
            return False
        self.stop_speaking()
        payload = json.dumps({"cmd": "start", "lang": self.stt_lang})
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(payload), self._loop)
        return True

    def stop_listen(self) -> None:
        if not self._ws_clients or not self._loop:
            return
        payload = json.dumps({"cmd": "stop"})
        if self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(payload), self._loop)

    async def _broadcast(self, payload: str) -> None:
        dead = []
        for ws in list(self._ws_clients):
            try:
                await ws.send_str(payload)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self._ws_clients.discard(ws)

    def play_chime(self, kind: str = "wake") -> None:
        """Play tiny synthesized cute chime without external audio files."""
        def _tone():
            try:
                import sounddevice as sd
                sr = 24000
                if kind == "wake":
                    notes = [(587.3, 0.08), (880.0, 0.13)]
                elif kind == "hide":
                    notes = [(660.0, 0.07), (440.0, 0.09)]
                else:
                    notes = [(784.0, 0.07)]
                waves = []
                for freq, dur in notes:
                    t = np.linspace(0, dur, int(sr * dur), endpoint=False, dtype=np.float32)
                    env = np.sin(np.pi * t / dur).astype(np.float32)
                    waves.append(0.16 * env * np.sin(2 * math.pi * freq * t))
                sig = np.concatenate(waves).astype(np.float32)
                sd.play(sig, sr, blocking=True)
            except Exception:
                pass
        threading.Thread(target=_tone, daemon=True).start()

    def stop_speaking(self) -> None:
        self._tts_stop_event.set()
        self.on_mouth_level(0.0)

    def is_speaking(self) -> bool:
        return self._speaking

    def speak(self, text: str) -> None:
        """Speak asynchronously using Edge TTS AvaNeural with live lip-sync RMS."""
        clean = (text or "").strip()
        if not clean:
            return
        self.stop_speaking()
        threading.Thread(target=self._speak_worker, args=(clean,), daemon=True).start()

    def _speak_worker(self, text: str) -> None:
        with self._tts_lock:
            self._tts_stop_event.clear()
            self._speaking = True
            self.on_tts_state(True)
            self._notify_aop_tts(True)
            try:
                mp3_bytes = asyncio.run(self._synthesize_edge_tts(text))
                if not mp3_bytes or self._tts_stop_event.is_set():
                    return
                self._play_mp3_with_lipsync(mp3_bytes)
            except Exception as e:
                print(f"[VoiceEngine] Edge TTS error: {e}", flush=True)
            finally:
                self._speaking = False
                self.on_mouth_level(0.0)
                self.on_tts_state(False)
                time.sleep(0.18)
                self._notify_aop_tts(False)

    async def _synthesize_edge_tts(self, text: str) -> bytes:
        import edge_tts
        comm = edge_tts.Communicate(text, voice=self.voice, rate=self.rate, pitch=self.pitch)
        chunks = []
        async for item in comm.stream():
            if self._tts_stop_event.is_set():
                return b""
            if item["type"] == "audio":
                chunks.append(item["data"])
        return b"".join(chunks)

    def _play_mp3_with_lipsync(self, mp3_bytes: bytes) -> None:
        try:
            import miniaudio
            import sounddevice as sd

            decoded = miniaudio.decode(
                mp3_bytes,
                output_format=miniaudio.SampleFormat.FLOAT32,
                nchannels=1,
                sample_rate=24000,
            )
            samples = np.frombuffer(decoded.samples, dtype=np.float32)
            sr = decoded.sample_rate
            block = 480  # 20ms chunks -> 50 FPS lip-sync updates!

            with sd.OutputStream(samplerate=sr, channels=1, dtype="float32", blocksize=block) as stream:
                for i in range(0, len(samples), block):
                    if self._tts_stop_event.is_set():
                        break
                    chunk = samples[i : i + block]
                    if len(chunk) < block:
                        padded = np.zeros(block, dtype=np.float32)
                        padded[: len(chunk)] = chunk
                        chunk = padded
                    rms = float(np.sqrt(np.mean(chunk * chunk)))
                    level = min(1.0, max(0.0, (rms - 0.012) * 5.2))
                    self.on_mouth_level(level)
                    stream.write(chunk.reshape(-1, 1))
        except Exception as e:
            print(f"[VoiceEngine] Primary playback fallback ({e})", flush=True)
            self._fallback_playback(mp3_bytes)

    def _fallback_playback(self, mp3_bytes: bytes) -> None:
        tmp = Path(tempfile.gettempdir()) / f"nexa_tts_{int(time.time()*1000)}.mp3"
        try:
            tmp.write_bytes(mp3_bytes)
            import miniaudio
            with miniaudio.PlaybackDevice() as dev:
                stream = miniaudio.stream_file(str(tmp))
                dev.start(stream)
                t0 = time.time()
                info = miniaudio.get_file_info(str(tmp))
                while time.time() - t0 < info.duration and not self._tts_stop_event.is_set():
                    self.on_mouth_level(0.35 + 0.45 * abs(math.sin((time.time() - t0) * 14.0)))
                    time.sleep(0.04)
        except Exception:
            pass
        finally:
            try:
                tmp.unlink(missing_ok=True)
            except Exception:
                pass

###NEXA_FILE:src/tools_pc.py###
"""
High-Precision Autonomous PC Control & Tool Suite:
- Per-Monitor DPI v2 physical capture (mss)
- Windows UI Automation (UIA) + Set-of-Mark (SoM) numbered element grounding
- Zoom-region inspector for tiny UI icons (Nemotron 3.5 Super VL specialty)
- Smooth human-like cubic Bezier mouse motion + live click-ripple callbacks
- Layout-independent Win32 Unicode SendInput + clipboard-preserving paste typing
- Windows hotkeys (Win+R, Ctrl+C, Alt+Tab, etc.)
- Dedicated NexaWorkspace sandbox for all created files
- Terminal runner with destructive command safety confirmation gate
"""
import base64
import ctypes
from ctypes import wintypes
import io
import math
import os
import re
import subprocess
import threading
import time
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss
import pyautogui
import pyperclip
from PIL import Image, ImageDraw, ImageFont

from win_utils import media_action, send_unicode_text

pyautogui.FAILSAFE = True
pyautogui.PAUSE = 0.02

DANGEROUS_CMD_PATTERNS = [
    r"\brm\s+-[rf]",
    r"\brmdir\s+/s",
    r"\bdel\s+/[sfq]",
    r"\berase\s+/[sfq]",
    r"\bformat\s+[a-z]:",
    r"\bdiskpart\b",
    r"\bshutdown\b",
    r"\brestart-computer\b",
    r"\breg\s+delete\b",
    r"\bbcdedit\b",
    r"\bremove-item\b.*-recurse",
    r"\bcipher\s+/w",
]


class PCTools:
    def __init__(
        self,
        root_dir: Path,
        memory_store,
        on_status: Callable[[str, str], None],
        on_click_ripple: Callable[[int, int], None],
        on_prepare_capture: Callable[[bool], None],
        on_request_approval: Callable[[str], bool],
        abort_event: threading.Event,
    ):
        self.root_dir = Path(root_dir)
        self.workspace_dir = self.root_dir / "NexaWorkspace"
        self.workspace_dir.mkdir(parents=True, exist_ok=True)
        self.memory = memory_store
        self.on_status = on_status
        self.on_click_ripple = on_click_ripple
        self.on_prepare_capture = on_prepare_capture
        self.on_request_approval = on_request_approval
        self.abort_event = abort_event

        self._som_elements: Dict[int, Dict[str, Any]] = {}
        self._last_raw_image: Optional[Image.Image] = None
        self._screen_w = 1920
        self._screen_h = 1080
        self._mon_left = 0
        self._mon_top = 0

    def _check_abort(self) -> None:
        if self.abort_event.is_set():
            raise RuntimeError("Action aborted by user (Emergency Stop).")

    def _norm_to_phys(self, x: float, y: float) -> Tuple[int, int]:
        px = int(self._mon_left + (max(0.0, min(1000.0, float(x))) / 1000.0) * self._screen_w)
        py = int(self._mon_top + (max(0.0, min(1000.0, float(y))) / 1000.0) * self._screen_h)
        return px, py

    def _bezier_move(self, tx: int, ty: int, duration: float = 0.22) -> None:
        sx, sy = pyautogui.position()
        dist = math.hypot(tx - sx, ty - sy)
        if dist < 4:
            return
        steps = max(8, min(26, int(dist / 35) + 10))
        ctrl_x = (sx + tx) / 2.0 + (ty - sy) * 0.08
        ctrl_y = (sy + ty) / 2.0 - (tx - sx) * 0.08
        dt = max(0.005, duration / steps)
        for i in range(1, steps + 1):
            self._check_abort()
            t = i / steps
            # Smooth ease-out quadratic Bezier
            e = 1 - (1 - t) * (1 - t)
            x = (1 - e) ** 2 * sx + 2 * (1 - e) * e * ctrl_x + (e ** 2) * tx
            y = (1 - e) ** 2 * sy + 2 * (1 - e) * e * ctrl_y + (e ** 2) * ty
            pyautogui.moveTo(int(x), int(y), _pause=False)
            time.sleep(dt)
        pyautogui.moveTo(tx, ty, _pause=False)

    def _collect_uia_elements(self, max_elements: int = 60, time_budget: float = 0.65) -> List[Dict[str, Any]]:
        """Collect clickable Windows UI Automation controls for 99%-accurate Set-of-Mark grounding."""
        elements: List[Dict[str, Any]] = []
        deadline = time.time() + time_budget
        try:
            import uiautomation as auto

            target_types = {
                "ButtonControl", "EditControl", "MenuItemControl", "TabItemControl",
                "HyperlinkControl", "ListItemControl", "CheckBoxControl", "ComboBoxControl",
                "TreeItemControl", "RadioButtonControl", "DocumentControl", "SplitButtonControl",
            }
            seen_centers = set()

            with auto.UIAutomationInitializerInThread():
                fg = auto.GetForegroundControl()
                roots = [fg] if fg else []
                try:
                    taskbar = auto.WindowControl(searchDepth=1, ClassName="Shell_TrayWnd")
                    if taskbar.Exists(0.05):
                        roots.append(taskbar)
                except Exception:
                    pass

                for root in roots:
                    if not root or time.time() > deadline or len(elements) >= max_elements:
                        break
                    stack = [(root, 0)]
                    while stack and time.time() < deadline and len(elements) < max_elements:
                        ctrl, depth = stack.pop()
                        if depth > 6:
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
                                        cx = (rect.left + rect.right) // 2
                                        cy = (rect.top + rect.bottom) // 2
                                        key = (cx // 12, cy // 12)
                                        if key not in seen_centers:
                                            seen_centers.add(key)
                                            name = (ctrl.Name or "").strip().replace("\n", " ")[:48]
                                            elements.append(
                                                {
                                                    "name": name or ctype.replace("Control", ""),
                                                    "type": ctype.replace("Control", ""),
                                                    "cx": cx,
                                                    "cy": cy,
                                                    "bbox": [rect.left, rect.top, rect.right, rect.bottom],
                                                }
                                            )
                            children = ctrl.GetChildren()
                            if children:
                                for ch in reversed(children[:45]):
                                    stack.append((ch, depth + 1))
                        except Exception:
                            continue
        except Exception:
            pass
        return elements

    def _encode_image(self, img: Image.Image, max_width: int = 1440, quality: int = 84) -> str:
        w, h = img.size
        if w > max_width:
            nh = int(h * (max_width / w))
            img = img.resize((max_width, nh), Image.Resampling.LANCZOS)
        buf = io.BytesIO()
        img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    # =========================================================================
    # TOOL IMPLEMENTATIONS
    # =========================================================================
    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Reading your screen...")
        self.on_prepare_capture(True)
        time.sleep(0.03)
        try:
            with mss.mss() as sct:
                mon = sct.monitors[1]
                self._mon_left = mon["left"]
                self._mon_top = mon["top"]
                self._screen_w = mon["width"]
                self._screen_h = mon["height"]
                raw = sct.grab(mon)
                img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")
        finally:
            self.on_prepare_capture(False)

        self._last_raw_image = img.copy()
        self._som_elements = {}
        annotated = img.copy()
        element_lines = []

        if annotate_som:
            found = self._collect_uia_elements()
            draw = ImageDraw.Draw(annotated)
            try:
                font = ImageFont.truetype("arial.ttf", 14)
            except Exception:
                font = ImageFont.load_default()

            for idx, el in enumerate(found, start=1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]
                lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                draw.rectangle([lx, ty, rx, by], outline=(0, 235, 255), width=2)
                tag = str(idx)
                tw = len(tag) * 9 + 8
                bx1 = max(0, lx)
                by1 = max(0, ty - 18)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 18], fill=(10, 20, 38), outline=(0, 235, 255), width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000)
                ny = int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                element_lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny})")

        b64 = self._encode_image(annotated)
        summary = (
            f"Captured screen ({self._screen_w}x{self._screen_h}). "
            f"Detected {len(element_lines)} interactive UI elements.\n"
            + ("\n".join(element_lines[:60]) if element_lines else "Use normalized [0..1000] coordinates or zoom_region.")
        )
        return {"text": summary, "image_b64": b64}

    def zoom_region(self, x1: float, y1: float, x2: float, y2: float) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Zooming into region for precision...")
        if self._last_raw_image is None:
            self.see_screen(annotate_som=False)
        img = self._last_raw_image
        w, h = img.size
        px1 = int(max(0, min(w - 10, (float(x1) / 1000.0) * w)))
        py1 = int(max(0, min(h - 10, (float(y1) / 1000.0) * h)))
        px2 = int(max(px1 + 10, min(w, (float(x2) / 1000.0) * w)))
        py2 = int(max(py1 + 10, min(h, (float(y2) / 1000.0) * h)))
        crop = img.crop((px1, py1, px2, py2))
        cw, ch = crop.size
        zoomed = crop.resize((min(1200, cw * 2), min(900, ch * 2)), Image.Resampling.LANCZOS)
        draw = ImageDraw.Draw(zoomed)
        zw, zh = zoomed.size
        for i in range(1, 5):
            gx = int(zw * i / 5)
            gy = int(zh * i / 5)
            draw.line([(gx, 0), (gx, zh)], fill=(0, 230, 255), width=1)
            draw.line([(0, gy), (zw, gy)], fill=(0, 230, 255), width=1)
            nx = int(x1 + (x2 - x1) * i / 5)
            ny = int(y1 + (y2 - y1) * i / 5)
            draw.text((gx + 3, 4), f"x={nx}", fill=(255, 240, 100))
            draw.text((4, gy + 3), f"y={ny}", fill=(255, 240, 100))
        b64 = self._encode_image(zoomed, max_width=1200, quality=88)
        return {
            "text": f"Zoomed region [{x1},{y1}] to [{x2},{y2}] with global 0..1000 grid markers.",
            "image_b64": b64,
        }

    def click_element(self, mark_id: int, button: str = "left", clicks: int = 1) -> str:
        self._check_abort()
        el = self._som_elements.get(int(mark_id))
        if not el:
            return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first."
        cx, cy = el["cx"], el["cy"]
        self.on_status("control", f"Clicking [{mark_id}] {el['name']}...")
        self._bezier_move(cx, cy)
        self.on_click_ripple(cx, cy)
        pyautogui.click(x=cx, y=cy, clicks=int(clicks), button=button)
        return f"Clicked element [{mark_id}] ({el['type']} '{el['name']}') at ({cx}, {cy})."

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort()
        px, py = self._norm_to_phys(x, y)
        self.on_status("control", f"Clicking ({int(x)}, {int(y)})...")
        self._bezier_move(px, py)
        self.on_click_ripple(px, py)
        pyautogui.click(x=px, y=py, clicks=int(clicks), button=button)
        return f"Clicked ({button}, x{clicks}) at normalized ({x}, {y}) -> physical ({px}, {py})."

    def mouse_drag(self, x1: float, y1: float, x2: float, y2: float) -> str:
        self._check_abort()
        px1, py1 = self._norm_to_phys(x1, y1)
        px2, py2 = self._norm_to_phys(x2, y2)
        self.on_status("control", "Dragging mouse...")
        self._bezier_move(px1, py1)
        pyautogui.mouseDown(button="left")
        time.sleep(0.06)
        self._bezier_move(px2, py2, duration=0.35)
        pyautogui.mouseUp(button="left")
        return f"Dragged from ({x1},{y1}) to ({x2},{y2})."

    def mouse_scroll(self, amount: int, x: Optional[float] = None, y: Optional[float] = None) -> str:
        self._check_abort()
        if x is not None and y is not None:
            px, py = self._norm_to_phys(x, y)
            self._bezier_move(px, py, duration=0.15)
        self.on_status("control", "Scrolling...")
        pyautogui.scroll(int(amount))
        return f"Scrolled by {amount}."

    def type_text(self, text: str, press_enter: bool = False, clear_first: bool = False) -> str:
        self._check_abort()
        self.on_status("control", "Typing text...")
        if clear_first:
            pyautogui.hotkey("ctrl", "a")
            time.sleep(0.05)
            pyautogui.press("backspace")
            time.sleep(0.05)

        if len(text) <= 42 and "\n" not in text and "\r" not in text:
            ok = send_unicode_text(text)
            if not ok:
                pyautogui.write(text, interval=0.015)
        else:
            prev_clip = None
            try:
                prev_clip = pyperclip.paste()
            except Exception:
                pass
            try:
                pyperclip.copy(text)
                time.sleep(0.05)
                pyautogui.hotkey("ctrl", "v")
                time.sleep(0.10)
            finally:
                if prev_clip is not None:
                    try:
                        pyperclip.copy(prev_clip)
                    except Exception:
                        pass

        if press_enter:
            time.sleep(0.05)
            pyautogui.press("enter")
        return f"Typed {len(text)} characters" + (" and pressed Enter." if press_enter else ".")

    def press_hotkey(self, keys: List[str]) -> str:
        self._check_abort()
        norm_map = {
            "windows": "win", "winleft": "win", "cmd": "win", "super": "win",
            "control": "ctrl", "return": "enter", "escape": "esc", "del": "delete",
        }
        clean = [norm_map.get(str(k).lower().strip(), str(k).lower().strip()) for k in keys]
        self.on_status("control", f"Pressing {' + '.join(clean).upper()}...")
        pyautogui.hotkey(*clean)
        return f"Pressed hotkey: {' + '.join(clean)}."

    def press_key(self, key: str, presses: int = 1) -> str:
        self._check_abort()
        k = str(key).lower().strip()
        self.on_status("control", f"Pressing {k}...")
        pyautogui.press(k, presses=max(1, min(20, int(presses))))
        return f"Pressed '{k}' x{presses}."

    def open_folder(self, folder: str) -> str:
        self._check_abort()
        self.on_status("control", f"Opening folder {folder}...")
        home = Path.home()
        aliases = {
            "workspace": self.workspace_dir,
            "nexaworkspace": self.workspace_dir,
            "desktop": home / "Desktop",
            "downloads": home / "Downloads",
            "documents": home / "Documents",
            "pictures": home / "Pictures",
            "music": home / "Music",
            "videos": home / "Videos",
            "home": home,
            "appdata": Path(os.environ.get("APPDATA", str(home))),
        }
        key = folder.strip().lower().replace(" ", "")
        target = aliases.get(key)
        if target is None:
            target = Path(os.path.expandvars(os.path.expanduser(folder)))
            if not target.is_absolute():
                ws_candidate = self.workspace_dir / target
                target = ws_candidate if ws_candidate.exists() else home / target
        if not target.exists():
            return f"Folder does not exist: {target}"
        subprocess.Popen(["explorer.exe", str(target)])
        return f"Opened folder in Explorer: {target}"

    def launch_app(self, app_name: str) -> str:
        self._check_abort()
        self.on_status("control", f"Launching {app_name}...")
        app = app_name.strip()
        low = app.lower()
        shortcuts = {
            "notepad": ["notepad.exe"],
            "calculator": ["calc.exe"],
            "calc": ["calc.exe"],
            "paint": ["mspaint.exe"],
            "explorer": ["explorer.exe"],
            "cmd": ["cmd.exe"],
            "powershell": ["powershell.exe"],
            "vscode": ["cmd", "/c", "code"],
            "vs code": ["cmd", "/c", "code"],
            "code": ["cmd", "/c", "code"],
            "chrome": ["cmd", "/c", "start", "", "chrome"],
            "edge": ["cmd", "/c", "start", "", "msedge"],
            "settings": ["cmd", "/c", "start", "", "ms-settings:"],
            "task manager": ["taskmgr.exe"],
        }
        try:
            if low in shortcuts:
                subprocess.Popen(shortcuts[low], shell=False)
            elif os.path.exists(app):
                os.startfile(app)
            else:
                subprocess.Popen(["cmd", "/c", "start", "", app], shell=False)
            time.sleep(0.5)
            return f"Launched application: {app}"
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
        found_hwnd = [None]
        found_title = [""]

        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
        def enum_cb(hwnd, lparam):
            if user32.IsWindowVisible(hwnd):
                length = user32.GetWindowTextLengthW(hwnd)
                if length > 0:
                    buf = ctypes.create_unicode_buffer(length + 1)
                    user32.GetWindowTextW(hwnd, buf, length + 1)
                    if target in buf.value.lower():
                        found_hwnd[0] = hwnd
                        found_title[0] = buf.value
                        return False
            return True

        user32.EnumWindows(enum_cb, 0)
        if not found_hwnd[0]:
            return f"No visible window matching '{title_substring}'."
        self.on_status("control", f"Focusing {found_title[0][:30]}...")
        user32.ShowWindow(found_hwnd[0], 9)  # SW_RESTORE
        user32.SetForegroundWindow(found_hwnd[0])
        time.sleep(0.2)
        return f"Focused window: {found_title[0]}"

    def _safe_ws_path(self, rel_path: str) -> Path:
        clean = rel_path.strip().lstrip("/\\")
        resolved = (self.workspace_dir / clean).resolve()
        ws_root = self.workspace_dir.resolve()
        if resolved != ws_root and ws_root not in resolved.parents:
            raise ValueError(f"Path '{rel_path}' escapes NexaWorkspace sandbox.")
        return resolved

    def workspace_create_file(self, rel_path: str, content: str) -> str:
        self._check_abort()
        self.on_status("terminal", f"Saving {rel_path} in Workspace...")
        target = self._safe_ws_path(rel_path)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")
        return f"Created/updated workspace file: {target} ({len(content)} chars)."

    def workspace_read_file(self, rel_path: str) -> str:
        target = self._safe_ws_path(rel_path)
        if not target.exists():
            return f"Workspace file not found: {rel_path}"
        txt = target.read_text(encoding="utf-8", errors="replace")
        if len(txt) > 16000:
            txt = txt[:16000] + "\n...[truncated]..."
        return txt

    def workspace_edit_file(self, rel_path: str, old_text: str, new_text: str) -> str:
        self._check_abort()
        target = self._safe_ws_path(rel_path)
        if not target.exists():
            return f"Workspace file not found: {rel_path}"
        txt = target.read_text(encoding="utf-8", errors="replace")
        if old_text not in txt:
            return f"Could not find target text inside {rel_path}."
        updated = txt.replace(old_text, new_text, 1)
        target.write_text(updated, encoding="utf-8")
        return f"Updated {rel_path} inside NexaWorkspace."

    def workspace_list_files(self, subfolder: str = "") -> str:
        base = self._safe_ws_path(subfolder) if subfolder else self.workspace_dir
        if not base.exists():
            return "Workspace folder is empty."
        items = []
        for p in sorted(base.rglob("*"))[:120]:
            rel = p.relative_to(self.workspace_dir)
            kind = "[DIR]" if p.is_dir() else f"{p.stat().st_size} B"
            items.append(f"- {rel} ({kind})")
        return f"NexaWorkspace ({self.workspace_dir}):\n" + ("\n".join(items) if items else "(empty)")

    def run_terminal(self, command: str, cwd: str = "workspace", timeout: int = 30) -> str:
        self._check_abort()
        cmd = command.strip()
        for pat in DANGEROUS_CMD_PATTERNS:
            if re.search(pat, cmd, flags=re.IGNORECASE):
                approved = self.on_request_approval(cmd)
                if not approved:
                    return f"Command blocked by user safety confirmation: {cmd}"
                break

        self.on_status("terminal", f"Running command: {cmd[:40]}...")
        run_cwd = self.workspace_dir if cwd.lower().strip() in ("", "workspace") else Path(os.path.expandvars(cwd))
        if not run_cwd.exists():
            run_cwd = self.workspace_dir

        try:
            proc = subprocess.run(
                ["powershell", "-NoProfile", "-Command", cmd],
                cwd=str(run_cwd),
                capture_output=True,
                text=True,
                timeout=max(5, min(120, int(timeout))),
                creationflags=subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0,
            )
            out = (proc.stdout or "").strip()
            err = (proc.stderr or "").strip()
            combined = f"Exit code: {proc.returncode}\n"
            if out:
                combined += f"STDOUT:\n{out[:9000]}\n"
            if err:
                combined += f"STDERR:\n{err[:3000]}\n"
            return combined.strip()
        except subprocess.TimeoutExpired:
            return f"Command timed out after {timeout}s."
        except Exception as e:
            return f"Terminal execution error: {e}"

    def save_memory(self, category: str, content: str) -> str:
        return self.memory.save(category, content)

    def search_memory(self, query: str = "") -> str:
        items = self.memory.search(query)
        if not items:
            return "No matching memories found."
        return "\n".join(f"- [{m['category']}] {m['content']}" for m in items)

    def system_media_control(self, action: str) -> str:
        return media_action(action)

    # =========================================================================
    # OPENAI FUNCTION-CALLING TOOL SCHEMA
    # =========================================================================
    def get_tool_schemas(self) -> List[Dict[str, Any]]:
        return [
            {
                "type": "function",
                "function": {
                    "name": "see_screen",
                    "description": "Capture the Windows screen with Set-of-Mark numbered badges on clickable UI controls. Always call this before clicking or typing into an app.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "annotate_som": {"type": "boolean", "description": "Overlay numbered clickable UI element badges (default true)."}
                        },
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "zoom_region",
                    "description": "Crop and magnify a region [x1,y1,x2,y2] in 0..1000 normalized screen coordinates for ultra-accurate clicking on small icons or buttons.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "x1": {"type": "number"}, "y1": {"type": "number"},
                            "x2": {"type": "number"}, "y2": {"type": "number"},
                        },
                        "required": ["x1", "y1", "x2", "y2"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "click_element",
                    "description": "Click an exact UI element by its numbered mark_id from the latest see_screen call. Most accurate clicking method.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "mark_id": {"type": "integer"},
                            "button": {"type": "string", "enum": ["left", "right", "middle"]},
                            "clicks": {"type": "integer"},
                        },
                        "required": ["mark_id"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "mouse_click",
                    "description": "Click at normalized 0..1000 screen coordinates (x, y) when an element has no mark_id.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "x": {"type": "number"}, "y": {"type": "number"},
                            "button": {"type": "string", "enum": ["left", "right", "middle"]},
                            "clicks": {"type": "integer"},
                        },
                        "required": ["x", "y"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "mouse_drag",
                    "description": "Drag mouse smoothly from normalized (x1, y1) to (x2, y2) in 0..1000 coordinates.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "x1": {"type": "number"}, "y1": {"type": "number"},
                            "x2": {"type": "number"}, "y2": {"type": "number"},
                        },
                        "required": ["x1", "y1", "x2", "y2"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "mouse_scroll",
                    "description": "Scroll wheel up (positive amount, e.g. 500) or down (negative, e.g. -500).",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "amount": {"type": "integer"},
                            "x": {"type": "number"}, "y": {"type": "number"},
                        },
                        "required": ["amount"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "type_text",
                    "description": "Accurately type text or multi-line code into the currently focused field.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "text": {"type": "string"},
                            "press_enter": {"type": "boolean"},
                            "clear_first": {"type": "boolean"},
                        },
                        "required": ["text"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "press_hotkey",
                    "description": "Press a Windows keyboard shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'], ['win', 'd'].",
                    "parameters": {
                        "type": "object",
                        "properties": {"keys": {"type": "array", "items": {"type": "string"}}},
                        "required": ["keys"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "press_key",
                    "description": "Press a single keyboard key like 'enter', 'tab', 'esc', 'backspace', 'down', 'up'.",
                    "parameters": {
                        "type": "object",
                        "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}},
                        "required": ["key"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "open_folder",
                    "description": "Open a specific folder in Windows Explorer (supports 'workspace', 'downloads', 'desktop', 'documents', or any full path).",
                    "parameters": {
                        "type": "object",
                        "properties": {"folder": {"type": "string"}},
                        "required": ["folder"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "launch_app",
                    "description": "Launch a Windows application (e.g. 'notepad', 'vscode', 'chrome', 'edge', 'calculator', 'settings', or path).",
                    "parameters": {
                        "type": "object",
                        "properties": {"app_name": {"type": "string"}},
                        "required": ["app_name"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "list_open_windows",
                    "description": "List all currently visible desktop windows.",
                    "parameters": {"type": "object", "properties": {}},
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "focus_window",
                    "description": "Bring a window matching title_substring to the foreground.",
                    "parameters": {
                        "type": "object",
                        "properties": {"title_substring": {"type": "string"}},
                        "required": ["title_substring"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "workspace_create_file",
                    "description": "Create or overwrite a file strictly inside Nexa's dedicated NexaWorkspace folder.",
                    "parameters": {
                        "type": "object",
                        "properties": {"rel_path": {"type": "string"}, "content": {"type": "string"}},
                        "required": ["rel_path", "content"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "workspace_read_file",
                    "description": "Read a file inside NexaWorkspace.",
                    "parameters": {
                        "type": "object",
                        "properties": {"rel_path": {"type": "string"}},
                        "required": ["rel_path"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "workspace_edit_file",
                    "description": "Replace old_text with new_text inside a file in NexaWorkspace.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "rel_path": {"type": "string"},
                            "old_text": {"type": "string"},
                            "new_text": {"type": "string"},
                        },
                        "required": ["rel_path", "old_text", "new_text"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "workspace_list_files",
                    "description": "List files and folders inside NexaWorkspace.",
                    "parameters": {
                        "type": "object",
                        "properties": {"subfolder": {"type": "string"}},
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "run_terminal",
                    "description": "Run a Windows PowerShell command (defaults cwd to NexaWorkspace). Dangerous commands trigger user confirmation.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "command": {"type": "string"},
                            "cwd": {"type": "string"},
                            "timeout": {"type": "integer"},
                        },
                        "required": ["command"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "save_memory",
                    "description": "Remember an important user preference, name, project, or recurring folder for future sessions.",
                    "parameters": {
                        "type": "object",
                        "properties": {"category": {"type": "string"}, "content": {"type": "string"}},
                        "required": ["category", "content"],
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "search_memory",
                    "description": "Search Nexa's long-term memory database.",
                    "parameters": {
                        "type": "object",
                        "properties": {"query": {"type": "string"}},
                    },
                },
            },
            {
                "type": "function",
                "function": {
                    "name": "system_media_control",
                    "description": "Control system media and volume: volume_up, volume_down, mute, play_pause, next, previous.",
                    "parameters": {
                        "type": "object",
                        "properties": {
                            "action": {
                                "type": "string",
                                "enum": ["volume_up", "volume_down", "mute", "play_pause", "next", "previous"],
                            }
                        },
                        "required": ["action"],
                    },
                },
            },
        ]

    def execute_tool(self, name: str, args: Dict[str, Any]) -> Dict[str, Any]:
        fn = getattr(self, name, None)
        if not callable(fn):
            return {"text": f"Unknown tool: {name}"}
        res = fn(**(args or {}))
        if isinstance(res, dict):
            return res
        return {"text": str(res)}

###NEXA_FILE:src/brain_nemotron.py###
"""
Main Brain: NVIDIA Nemotron 3.5 Super VL 120B (nvidia/nemotron-3.5-super-vl-120b-a12b)
- 1,000,000-token context window with smart vision frame pruning
- Auto-max output token budgeting (gracefully adapts to endpoint ceiling)
- True Plan -> Act -> See -> Verify autonomous ReAct loop
- Strict separation of reasoning_content / <think> (NEVER sent to Edge TTS)
- Dual-track <speak> + <display> output formatting
"""
import json
import os
import re
import threading
from typing import Any, Callable, Dict, List, Optional, Tuple

from openai import OpenAI

from voice_engine import extract_speak_and_display, split_thinking_and_response

SYSTEM_PROMPT = """You are NEXA, a cute, lively, ultra-capable Jarvis-like AI desktop companion living as a squishy glowing bubble on the user's Windows PC.

### VOICE & RESPONSE FORMAT (STRICT!)
You have TWO output channels:
1. `<speak>...</speak>` — Read aloud via Edge TTS.
   - ALWAYS keep `<speak>` short, warm, natural, and conversational (1 to 3 crisp sentences).
   - Feel like a real companion talking naturally—NEVER sound robotic, NEVER read long bullet lists, NEVER put Markdown tables, code blocks, URLs, or symbols inside `<speak>`.
   - Whenever you create a table, code block, or detailed breakdown, put it in `<display>` and simply say something natural in `<speak>` like: *"I've put the full comparison table right here on your screen!"*
2. `<display>...</display>` — Shown visually in Nexa's panel (OPTIONAL; omit if the short `<speak>` reply is already complete).
   - Put Markdown tables, code blocks, detailed steps, or long structured outputs here. They will NEVER be read aloud.

### AUTONOMOUS PC CONTROL RULES (PLAN -> ACT -> SEE -> VERIFY)
- You can read the user's screen, control the mouse & keyboard, use Windows shortcuts (like `['win', 'r']`), open folders/apps, run PowerShell commands, and create files in your dedicated `NexaWorkspace` folder.
- **File Rule:** ALWAYS create new user files inside `NexaWorkspace` via `workspace_create_file` unless the user explicitly asks for another folder.
- **Vision & Clicking Precision:**
  1. ALWAYS call `see_screen(annotate_som=True)` before clicking or interacting with GUI apps.
  2. Prefer `click_element(mark_id=...)` over raw coordinates whenever an element has a numbered badge—it hits the exact real UI button center!
  3. For small icons or unlabeled canvas areas, call `zoom_region(x1, y1, x2, y2)` before calling `mouse_click(x, y)`.
  4. After critical multi-step GUI clicks, call `see_screen` to verify the action succeeded and self-correct if a popup or focus issue occurred.
- Keep your actions focused, accurate, and safe. When done, respond cleanly using `<speak>` (and `<display>` if helpful)."""


class NemotronBrain:
    def __init__(
        self,
        cfg: dict,
        tools,
        memory_store,
        abort_event: threading.Event,
    ):
        self.cfg = cfg
        self.tools = tools
        self.memory = memory_store
        self.abort_event = abort_event

        self.api_key = os.getenv("NVIDIA_API_KEY", "").strip()
        self.base_url = os.getenv("NVIDIA_BASE_URL", cfg.get("base_url", "")).strip()
        self.model = os.getenv("NVIDIA_MODEL", cfg.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b")).strip()
        self.max_output_tokens = int(cfg.get("max_output_tokens", 32768))
        self.enable_thinking = bool(cfg.get("enable_thinking", True))
        self.max_agent_steps = int(cfg.get("max_agent_steps", 15))

        self.client: Optional[OpenAI] = None
        if self.api_key and "PASTE_YOUR_KEY" not in self.api_key:
            self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)

        self.history: List[Dict[str, Any]] = []

    def clear_history(self) -> None:
        self.history.clear()

    def _prune_old_images(self, keep_recent_images: int = 2) -> None:
        """Keep the 1M-token context fast and lean by pruning older raw base64 screenshots."""
        img_indices = []
        for idx, msg in enumerate(self.history):
            content = msg.get("content")
            if isinstance(content, list) and any(p.get("type") == "image_url" for p in content if isinstance(p, dict)):
                img_indices.append(idx)
        to_prune = img_indices[:-keep_recent_images] if len(img_indices) > keep_recent_images else []
        for idx in to_prune:
            parts = self.history[idx].get("content", [])
            text_only = [p.get("text", "") for p in parts if isinstance(p, dict) and p.get("type") == "text"]
            self.history[idx]["content"] = "\n".join(text_only) + "\n[Earlier screenshot omitted to preserve fast 1M context.]"

    def _build_messages(self) -> List[Dict[str, Any]]:
        mem_summary = self.memory.get_prompt_summary(limit=10)
        sys_txt = SYSTEM_PROMPT + (f"\n\n### USER MEMORY\n{mem_summary}" if mem_summary else "")
        return [{"role": "system", "content": sys_txt}] + self.history

    def _stream_completion(
        self,
        messages: List[Dict[str, Any]],
        use_vision_temp: bool,
        on_thinking_delta: Callable[[str], None],
    ) -> Tuple[str, str, List[Dict[str, Any]]]:
        """Call Nemotron 3.5 Super VL with auto-max token adaptation and reasoning separation."""
        max_tok = self.max_output_tokens
        extra = {"chat_template_kwargs": {"enable_thinking": self.enable_thinking}}
        tool_schemas = self.tools.get_tool_schemas()

        for attempt in range(3):
            if self.abort_event.is_set():
                raise RuntimeError("Aborted by user.")
            kwargs: Dict[str, Any] = {
                "model": self.model,
                "messages": messages,
                "tools": tool_schemas,
                "tool_choice": "auto",
                "temperature": 0.6 if use_vision_temp else 0.85,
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

                for chunk in stream:
                    if self.abort_event.is_set():
                        raise RuntimeError("Aborted by user.")
                    if not chunk.choices:
                        continue
                    delta = chunk.choices[0].delta

                    # Isolated reasoning stream (NEVER sent to TTS)
                    rc = getattr(delta, "reasoning_content", None)
                    if rc:
                        reasoning_parts.append(rc)
                        on_thinking_delta(rc)

                    if delta.content:
                        content_parts.append(delta.content)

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

                ordered_tcs = [tc_map[i] for i in sorted(tc_map.keys())]
                return "".join(reasoning_parts), "".join(content_parts), ordered_tcs

            except Exception as e:
                err_s = str(e)
                # Auto-adapt if API endpoint caps max_tokens or rejects extra_body
                if "max_tokens" in err_s.lower() and attempt < 2:
                    m = re.search(r"(\d{4,6})", err_s)
                    max_tok = min(16384, int(m.group(1))) if m else (8192 if max_tok > 8192 else 4096)
                    continue
                if ("extra_body" in err_s.lower() or "chat_template_kwargs" in err_s.lower()) and extra:
                    extra = None
                    continue
                raise

        return "", "", []

    def run_turn(
        self,
        user_text: str,
        on_thinking_delta: Callable[[str], None],
        on_tool_log: Callable[[str, str], None],
        on_flame_mode: Callable[[bool, str, str], None],
    ) -> Dict[str, str]:
        if not self.client:
            msg = "My NVIDIA API key isn't configured yet! Please open the .env file in my folder, paste your nvapi key, and restart me."
            return {"speak": msg, "display": f"**API Key Missing**\n\nOpen `.env` and set `NVIDIA_API_KEY=nvapi-...`, then restart `start.bat`.", "thinking": ""}

        self.history.append({"role": "user", "content": user_text})
        self._prune_old_images(keep_recent_images=2)

        all_thinking: List[str] = []
        used_vision_or_tools = False
        final_raw = ""

        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped right away!", "display": "_Action stopped by user (F12)._", "thinking": "\n".join(all_thinking)}

                messages = self._build_messages()
                reasoning, content, tool_calls = self._stream_completion(
                    messages, use_vision_temp=used_vision_or_tools, on_thinking_delta=on_thinking_delta
                )

                inline_think, clean_content = split_thinking_and_response(content)
                if reasoning:
                    all_thinking.append(reasoning)
                if inline_think:
                    all_thinking.append(inline_think)
                    on_thinking_delta(inline_think)

                if tool_calls:
                    used_vision_or_tools = True
                    self.history.append(
                        {
                            "role": "assistant",
                            "content": clean_content or None,
                            "tool_calls": tool_calls,
                        }
                    )

                    pending_images: List[Tuple[str, str]] = []
                    for tc in tool_calls:
                        if self.abort_event.is_set():
                            raise RuntimeError("Aborted by user.")
                        fn_name = tc["function"]["name"]
                        raw_args = tc["function"]["arguments"] or "{}"
                        try:
                            parsed_args = json.loads(raw_args)
                        except Exception:
                            parsed_args = {}

                        mode = "vision" if fn_name in ("see_screen", "zoom_region") else (
                            "terminal" if fn_name.startswith("workspace_") or fn_name == "run_terminal" else "control"
                        )
                        on_flame_mode(True, mode, f"Running {fn_name}...")
                        on_tool_log(fn_name, raw_args[:140])

                        try:
                            tool_res = self.tools.execute_tool(fn_name, parsed_args)
                        except Exception as te:
                            tool_res = {"text": f"Tool error ({fn_name}): {te}"}

                        self.history.append(
                            {
                                "role": "tool",
                                "tool_call_id": tc["id"],
                                "name": fn_name,
                                "content": tool_res.get("text", "Done."),
                            }
                        )
                        if tool_res.get("image_b64"):
                            pending_images.append((fn_name, tool_res["image_b64"]))

                    # Feed vision capture directly into Nemotron 3.5 Super VL as multimodal user observation
                    if pending_images:
                        parts: List[Dict[str, Any]] = [
                            {"type": "text", "text": "Here is the live screenshot from your tool call. Analyze it carefully and take the next accurate step or finish."}
                        ]
                        for fn_name, b64 in pending_images:
                            parts.append({"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}})
                        self.history.append({"role": "user", "content": parts})
                        self._prune_old_images(keep_recent_images=2)
                    continue

                # Final natural response
                final_raw = clean_content
                self.history.append({"role": "assistant", "content": final_raw})
                break
            else:
                final_raw = "<speak>I've finished running through those steps—let me know if you want me to keep going!</speak>"
                self.history.append({"role": "assistant", "content": final_raw})

        finally:
            on_flame_mode(False, "idle", "")

        speak_txt, display_md = extract_speak_and_display(final_raw)
        return {
            "speak": speak_txt,
            "display": display_md or speak_txt,
            "thinking": "\n\n".join(t for t in all_thinking if t).strip(),
        }

###NEXA_FILE:src/ui_slime.py###
"""
60 FPS Living Cute Squishy Slime Overlay (PySide6 Native Transparent Overlay)
- 16-node soft-body spring-mass jelly physics with surface tension
- Drag velocity squash-and-stretch + bouncy edge collision physics
- Poke / click jelly ripple + cute blush + happy ^ ^ eyes + sparkle particles
- Live mouse-cursor eye tracking + natural blinking
- Real-time Edge TTS lip-synced animated mouth
- Self-invisible to screenshots via WDA_EXCLUDEFROMCAPTURE
- Smart FPS scaling (45-60 FPS active, 20 FPS calm idle, 0 FPS paused when hidden)
"""
import math
import random
import time
from typing import List, Tuple

from PySide6.QtCore import QPoint, QPointF, QRectF, Qt, QTimer, Signal
from PySide6.QtGui import (
    QAction,
    QBrush,
    QColor,
    QCursor,
    QPainter,
    QPainterPath,
    QPen,
    QRadialGradient,
)
from PySide6.QtWidgets import QApplication, QMenu, QWidget

from win_utils import exclude_from_capture


STATE_PALETTES = {
    "idle": (QColor(150, 250, 255, 240), QColor(36, 210, 238, 225), QColor(14, 128, 198, 215)),
    "listening": (QColor(175, 255, 220, 245), QColor(42, 232, 160, 230), QColor(12, 154, 108, 220)),
    "thinking": (QColor(228, 204, 255, 245), QColor(158, 108, 255, 230), QColor(92, 54, 196, 220)),
    "working": (QColor(255, 218, 175, 245), QColor(255, 134, 108, 230), QColor(210, 68, 118, 220)),
    "speaking": (QColor(195, 246, 255, 245), QColor(72, 224, 255, 235), QColor(52, 132, 242, 220)),
}


class SlimeOverlay(QWidget):
    clicked_toggle_panel = Signal()
    clicked_listen = Signal()
    clicked_hide = Signal()
    clicked_open_workspace = Signal()
    clicked_open_bridge = Signal()
    clicked_quit = Signal()

    def __init__(self):
        super().__init__()
        self.setWindowFlags(
            Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool
        )
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_NoSystemBackground, True)
        self.setMouseTracking(True)
        self.resize(190, 195)

        # Position gracefully near bottom-right corner
        screen = QApplication.primaryScreen().availableGeometry()
        self.move(screen.right() - 220, screen.bottom() - 220)

        self.capture_excluded = False
        self.state = "idle"
        self.mouth_level = 0.0
        self.target_mouth = 0.0
        self.scale_anim = 0.01
        self.target_scale = 1.0
        self.hiding_out = False

        # 16-node radial soft-body spring-mass jelly perimeter
        self.n_nodes = 16
        self.base_radius = 46.0
        self.offsets = [0.0] * self.n_nodes
        self.vels = [0.0] * self.n_nodes

        # Drag / throw velocity physics
        self.dragging = False
        self.drag_offset = QPoint()
        self.drag_start_pos = QPoint()
        self.last_win_pos = self.pos()
        self.vx = 0.0
        self.vy = 0.0
        self.stretch_x = 0.0
        self.stretch_y = 0.0

        # Alive micro-behaviors
        self.t = 0.0
        self.blink_timer = 2.6
        self.blink_progress = 0.0
        self.happy_until = 0.0
        self.hovering = False
        self.hover_alpha = 0.0
        self.particles: List[List[float]] = []  # [x, y, vx, vy, life, size]
        self.eye_look_x = 0.0
        self.eye_look_y = 0.0

        # Mini hover pill hitboxes
        self._btn_panel = QRectF(32, 152, 40, 24)
        self._btn_mic = QRectF(75, 152, 40, 24)
        self._btn_hide = QRectF(118, 152, 40, 24)

        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)
        self.timer.start(22)  # ~45 FPS smooth physics

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def set_state(self, state: str) -> None:
        if state in STATE_PALETTES:
            self.state = state
            if state in ("listening", "working"):
                self.impulse_jiggle(5.5)
            self._adjust_fps()

    def set_mouth_level(self, level: float) -> None:
        self.target_mouth = max(0.0, min(1.0, float(level)))
        if self.target_mouth > 0.02 and self.state == "idle":
            self.state = "speaking"

    def trigger_happy(self, duration: float = 1.6) -> None:
        self.happy_until = time.time() + duration
        self.impulse_jiggle(8.5)
        self._spawn_sparkles(7)

    def impulse_jiggle(self, strength: float = 7.0) -> None:
        for i in range(self.n_nodes):
            sign = 1.0 if i % 2 == 0 else -0.8
            self.vels[i] += sign * strength * random.uniform(0.7, 1.3)

    def summon_show(self) -> None:
        self.hiding_out = False
        self.target_scale = 1.0
        if not self.isVisible():
            self.scale_anim = 0.05
            self.show()
        self.raise_()
        self.trigger_happy(1.4)
        if not self.timer.isActive():
            self.timer.start(22)

    def hide_animated(self) -> None:
        self.hiding_out = True
        self.target_scale = 0.0
        self.impulse_jiggle(6.0)

    def _adjust_fps(self) -> None:
        active = (
            self.dragging
            or self.hovering
            or self.state != "idle"
            or self.mouth_level > 0.02
            or abs(self.vx) > 0.3
            or abs(self.vy) > 0.3
            or time.time() < self.happy_until
            or len(self.particles) > 0
            or abs(self.scale_anim - self.target_scale) > 0.02
        )
        interval = 20 if active else 45  # 50 FPS lively, 22 FPS whisper-quiet idle
        if self.timer.interval() != interval:
            self.timer.setInterval(interval)

    def _spawn_sparkles(self, count: int = 5) -> None:
        cx, cy = 95.0, 86.0
        for _ in range(count):
            ang = random.uniform(0, math.tau)
            spd = random.uniform(1.2, 3.0)
            self.particles.append(
                [cx + math.cos(ang) * 32, cy + math.sin(ang) * 32, math.cos(ang) * spd, math.sin(ang) * spd - 1.2, 1.0, random.uniform(3.0, 6.0)]
            )

    def _tick(self) -> None:
        dt = 0.032
        self.t += dt

        # Spring entrance / hide animation
        ds = (self.target_scale - self.scale_anim) * 0.24
        self.scale_anim += ds
        if self.hiding_out and self.scale_anim < 0.06:
            self.hide()
            self.timer.stop()
            return

        # Smooth mouth lip-sync interpolation
        self.mouth_level += (self.target_mouth - self.mouth_level) * 0.42
        if self.mouth_level < 0.008:
            self.mouth_level = 0.0

        # Smooth hover pill fade
        target_h = 1.0 if self.hovering else 0.0
        self.hover_alpha += (target_h - self.hover_alpha) * 0.22

        # Free glide / screen-edge bounce after tossing
        if not self.dragging and (abs(self.vx) > 0.25 or abs(self.vy) > 0.25):
            screen = QApplication.primaryScreen().availableGeometry()
            nx = self.x() + int(self.vx)
            ny = self.y() + int(self.vy)
            bounced = False
            if nx < screen.left() - 25:
                nx = screen.left() - 25
                self.vx = -self.vx * 0.55
                bounced = True
            elif nx + self.width() > screen.right() + 25:
                nx = screen.right() + 25 - self.width()
                self.vx = -self.vx * 0.55
                bounced = True
            if ny < screen.top() - 20:
                ny = screen.top() - 20
                self.vy = -self.vy * 0.55
                bounced = True
            elif ny + self.height() > screen.bottom() + 20:
                ny = screen.bottom() + 20 - self.height()
                self.vy = -self.vy * 0.55
                bounced = True
            if bounced:
                self.impulse_jiggle(9.5)
            self.move(nx, ny)
            self.vx *= 0.86
            self.vy *= 0.86
        else:
            self.vx *= 0.7
            self.vy *= 0.7

        self.stretch_x += (max(-14.0, min(14.0, self.vx * 0.75)) - self.stretch_x) * 0.25
        self.stretch_y += (max(-14.0, min(14.0, self.vy * 0.75)) - self.stretch_y) * 0.25

        # Soft-body spring-mass jelly step (coupled perimeter nodes)
        k_restore = 0.24
        k_neighbor = 0.16
        damping = 0.82
        new_vels = list(self.vels)
        for i in range(self.n_nodes):
            prev_i = (i - 1) % self.n_nodes
            next_i = (i + 1) % self.n_nodes
            force = -k_restore * self.offsets[i]
            force += k_neighbor * (self.offsets[prev_i] - self.offsets[i])
            force += k_neighbor * (self.offsets[next_i] - self.offsets[i])
            if self.state == "listening":
                force += math.sin(self.t * 9.0 + i * 0.8) * 0.55
            elif self.state == "working":
                force += math.sin(self.t * 11.0 + i * 1.1) * 0.7
            new_vels[i] = (self.vels[i] + force) * damping
        self.vels = new_vels
        for i in range(self.n_nodes):
            self.offsets[i] = max(-14.0, min(14.0, self.offsets[i] + self.vels[i]))

        # Alive mouse-cursor eye tracking
        cur = QCursor.pos()
        center_global = self.mapToGlobal(QPoint(95, 86))
        dx = cur.x() - center_global.x()
        dy = cur.y() - center_global.y()
        dist = math.hypot(dx, dy) + 1e-5
        max_shift = 5.2
        tx = (dx / dist) * min(max_shift, dist / 45.0)
        ty = (dy / dist) * min(max_shift, dist / 45.0)
        self.eye_look_x += (tx - self.eye_look_x) * 0.18
        self.eye_look_y += (ty - self.eye_look_y) * 0.18

        # Natural blinking
        self.blink_timer -= dt
        if self.blink_timer <= 0:
            self.blink_progress = 1.0
            self.blink_timer = random.uniform(2.8, 5.4)
        if self.blink_progress > 0:
            self.blink_progress = max(0.0, self.blink_progress - 0.18)

        # Sparkle particle physics
        alive_p = []
        for p in self.particles:
            p[0] += p[2]
            p[1] += p[3]
            p[4] -= 0.045
            if p[4] > 0:
                alive_p.append(p)
        self.particles = alive_p

        self._adjust_fps()
        self.update()

    def _build_slime_path(self, cx: float, cy: float, scale: float) -> QPainterPath:
        pts: List[QPointF] = []
        breathe = 1.0 + 0.038 * math.sin(self.t * 2.8) + 0.045 * self.mouth_level
        for i in range(self.n_nodes):
            ang = (i / self.n_nodes) * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            # Subtle squishy pear/droplet bottom flatten
            bottom_squash = 1.07 if sa > 0.25 else 0.96
            rx = (self.base_radius * breathe + self.offsets[i]) * scale
            ry = (self.base_radius * (2.0 - breathe) * bottom_squash + self.offsets[i]) * scale
            # Velocity drag stretch
            dx = ca * rx - self.stretch_x * (0.45 if ca * self.stretch_x < 0 else -0.15)
            dy = sa * ry - self.stretch_y * (0.45 if sa * self.stretch_y < 0 else -0.15)
            pts.append(QPointF(cx + dx, cy + dy))

        path = QPainterPath()
        n = len(pts)
        # Smooth closed quadratic midpoint spline
        first_mid = QPointF((pts[-1].x() + pts[0].x()) / 2, (pts[-1].y() + pts[0].y()) / 2)
        path.moveTo(first_mid)
        for i in range(n):
            p_cur = pts[i]
            p_nxt = pts[(i + 1) % n]
            mid = QPointF((p_cur.x() + p_nxt.x()) / 2, (p_cur.y() + p_nxt.y()) / 2)
            path.quadTo(p_cur, mid)
        path.closeSubpath()
        return path

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)

        scale = max(0.01, self.scale_anim)
        cx, cy = 95.0, 86.0 + math.sin(self.t * 2.4) * 3.0
        c_hi, c_mid, c_deep = STATE_PALETTES.get(self.state, STATE_PALETTES["idle"])

        # 1. Soft outer luminous aura + listening ripple rings
        aura_r = (66.0 + 12.0 * self.mouth_level + 4.0 * math.sin(self.t * 3.5)) * scale
        aura = QRadialGradient(cx, cy, aura_r)
        aura.setColorAt(0.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 115))
        aura.setColorAt(0.65, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 42))
        aura.setColorAt(1.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 0))
        p.setPen(Qt.NoPen)
        p.setBrush(QBrush(aura))
        p.drawEllipse(QPointF(cx, cy), aura_r, aura_r)

        if self.state == "listening":
            for k in range(2):
                prog = (self.t * 0.9 + k * 0.5) % 1.0
                rr = (48.0 + prog * 36.0) * scale
                alpha = int((1.0 - prog) * 140)
                p.setPen(QPen(QColor(80, 255, 190, alpha), 2.2))
                p.setBrush(Qt.NoBrush)
                p.drawEllipse(QPointF(cx, cy), rr, rr)

        # 2. Main Soft-Body Squishy Jelly Shape
        slime_path = self._build_slime_path(cx, cy, scale)
        grad = QRadialGradient(cx - 14 * scale, cy - 16 * scale, 64 * scale)
        grad.setColorAt(0.0, c_hi)
        grad.setColorAt(0.55, c_mid)
        grad.setColorAt(1.0, c_deep)
        p.setBrush(QBrush(grad))
        p.setPen(QPen(QColor(255, 255, 255, 135), 1.6))
        p.drawPath(slime_path)

        # 3. Glossy Jelly Specular Highlight (3D squishy shine!)
        p.setPen(Qt.NoPen)
        p.setBrush(QColor(255, 255, 255, 130))
        p.save()
        p.translate(cx - 17 * scale, cy - 22 * scale)
        p.rotate(-28)
        p.drawEllipse(QPointF(0, 0), 13 * scale, 6.5 * scale)
        p.restore()
        p.setBrush(QColor(255, 255, 255, 165))
        p.drawEllipse(QPointF(cx - 5 * scale, cy - 28 * scale), 3.2 * scale, 2.2 * scale)

        # 4. Cute Rosy Blush Cheeks
        is_happy = time.time() < self.happy_until
        blush_alpha = 145 if (is_happy or self.mouth_level > 0.15) else 85
        p.setBrush(QColor(255, 128, 178, blush_alpha))
        p.drawEllipse(QPointF(cx - 21 * scale + self.eye_look_x * 0.4, cy + 5 * scale + self.eye_look_y * 0.3), 7.5 * scale, 4.5 * scale)
        p.drawEllipse(QPointF(cx + 21 * scale + self.eye_look_x * 0.4, cy + 5 * scale + self.eye_look_y * 0.3), 7.5 * scale, 4.5 * scale)

        # 5. Expressive Cursor-Tracking Eyes (or happy ^ ^ / blink arcs)
        ex_l = cx - 14 * scale + self.eye_look_x * scale
        ex_r = cx + 14 * scale + self.eye_look_x * scale
        ey = cy - 4 * scale + self.eye_look_y * scale

        if is_happy:
            p.setPen(QPen(QColor(22, 32, 54, 235), 2.8 * scale, Qt.SolidLine, Qt.RoundCap))
            p.setBrush(Qt.NoBrush)
            for ex in (ex_l, ex_r):
                arc = QPainterPath()
                arc.moveTo(ex - 6 * scale, ey + 2 * scale)
                arc.quadTo(ex, ey - 7 * scale, ex + 6 * scale, ey + 2 * scale)
                p.drawPath(arc)
        elif self.blink_progress > 0.35:
            p.setPen(QPen(QColor(22, 32, 54, 230), 2.5 * scale, Qt.SolidLine, Qt.RoundCap))
            for ex in (ex_l, ex_r):
                p.drawLine(QPointF(ex - 5 * scale, ey), QPointF(ex + 5 * scale, ey))
        else:
            p.setPen(Qt.NoPen)
            for ex in (ex_l, ex_r):
                p.setBrush(QColor(20, 30, 52, 240))
                p.drawEllipse(QPointF(ex, ey), 5.6 * scale, 6.8 * scale)
                p.setBrush(QColor(255, 255, 255, 245))
                p.drawEllipse(QPointF(ex - 1.8 * scale, ey - 2.3 * scale), 2.1 * scale, 2.3 * scale)
                p.drawEllipse(QPointF(ex + 2.0 * scale, ey + 1.8 * scale), 1.0 * scale, 1.0 * scale)

        # 6. Live Lip-Synced Squishy Mouth!
        mx = cx + self.eye_look_x * 0.35 * scale
        my = cy + 10.5 * scale + self.eye_look_y * 0.25 * scale
        if self.mouth_level > 0.05:
            mw = (6.5 + self.mouth_level * 5.5) * scale
            mh = (3.5 + self.mouth_level * 9.5) * scale
            p.setPen(QPen(QColor(24, 34, 58, 220), 1.6 * scale))
            p.setBrush(QColor(58, 28, 56, 235))
            p.drawEllipse(QPointF(mx, my + mh * 0.25), mw, mh)
            # Cute little pink tongue peek when speaking wide
            if self.mouth_level > 0.25:
                p.setPen(Qt.NoPen)
                p.setBrush(QColor(255, 138, 174, 220))
                p.drawEllipse(QPointF(mx, my + mh * 0.72), mw * 0.58, mh * 0.36)
        else:
            p.setPen(QPen(QColor(24, 34, 58, 230), 2.3 * scale, Qt.SolidLine, Qt.RoundCap))
            p.setBrush(Qt.NoBrush)
            smile = QPainterPath()
            smile.moveTo(mx - 6.5 * scale, my - 1 * scale)
            smile.quadTo(mx, my + (6.5 if is_happy else 4.2) * scale, mx + 6.5 * scale, my - 1 * scale)
            p.drawPath(smile)

        # 7. Thinking orbiting sparkles
        if self.state == "thinking":
            for k in range(3):
                ang = self.t * 3.0 + k * (math.tau / 3.0)
                sx = cx + math.cos(ang) * 58 * scale
                sy = cy + math.sin(ang) * 52 * scale
                p.setPen(Qt.NoPen)
                p.setBrush(QColor(240, 225, 255, 210))
                p.drawEllipse(QPointF(sx, sy), 3.6 * scale, 3.6 * scale)

        # 8. Poke / Happy Sparkle Particles
        for pt in self.particles:
            alpha = int(max(0, min(255, pt[4] * 255)))
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(255, 252, 210, alpha))
            p.drawEllipse(QPointF(pt[0], pt[1]), pt[5] * pt[4], pt[5] * pt[4])

        # 9. Minimal Frosted Hover Pills (Chat | Mic | Hide)
        if self.hover_alpha > 0.05 and scale > 0.8:
            a = int(self.hover_alpha * 220)
            pills = [
                (self._btn_panel, "Chat"),
                (self._btn_mic, "Mic"),
                (self._btn_hide, "Hide"),
            ]
            font = p.font()
            font.setPointSize(8)
            font.setBold(True)
            p.setFont(font)
            for rect, label in pills:
                p.setPen(QPen(QColor(130, 235, 255, int(a * 0.65)), 1.0))
                p.setBrush(QColor(12, 24, 42, a))
                p.drawRoundedRect(rect, 9, 9)
                p.setPen(QColor(232, 248, 255, a))
                p.drawText(rect, Qt.AlignCenter, label)

    def enterEvent(self, event):
        self.hovering = True
        self._adjust_fps()
        super().enterEvent(event)

    def leaveEvent(self, event):
        self.hovering = False
        super().leaveEvent(event)

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            pos = event.position()
            if self.hover_alpha > 0.3:
                if self._btn_panel.contains(pos):
                    self.impulse_jiggle(5.0)
                    self.clicked_toggle_panel.emit()
                    return
                if self._btn_mic.contains(pos):
                    self.impulse_jiggle(6.0)
                    self.clicked_listen.emit()
                    return
                if self._btn_hide.contains(pos):
                    self.clicked_hide.emit()
                    return
            self.dragging = True
            self.drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()
            self.drag_start_pos = event.globalPosition().toPoint()
            self.last_win_pos = self.pos()
            self.impulse_jiggle(6.5)
            self._adjust_fps()
        elif event.button() == Qt.RightButton:
            self._show_context_menu(event.globalPosition().toPoint())

    def mouseMoveEvent(self, event):
        if self.dragging:
            new_pos = event.globalPosition().toPoint() - self.drag_offset
            self.vx = (new_pos.x() - self.last_win_pos.x()) * 0.75
            self.vy = (new_pos.y() - self.last_win_pos.y()) * 0.75
            self.last_win_pos = new_pos
            self.move(new_pos)
            if abs(self.vx) + abs(self.vy) > 4:
                self.impulse_jiggle(1.5)

    def mouseReleaseEvent(self, event):
        if event.button() == Qt.LeftButton and self.dragging:
            self.dragging = False
            moved = (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength()
            if moved < 8:
                # Cute poke click -> bounce + happy + open panel!
                self.trigger_happy(1.3)
                self.clicked_toggle_panel.emit()
            else:
                self.impulse_jiggle(7.5)

    def _show_context_menu(self, global_pos: QPoint) -> None:
        menu = QMenu(self)
        menu.setStyleSheet(
            "QMenu { background:#0f1b2d; color:#e6f4ff; border:1px solid #22d3ee; border-radius:8px; padding:4px; }"
            "QMenu::item:selected { background:#164e63; border-radius:4px; }"
        )
        a_panel = QAction("Open Chat Panel", self)
        a_mic = QAction("Listen Now (Ctrl+Alt+Space)", self)
        a_ws = QAction("Open NexaWorkspace Folder", self)
        a_br = QAction("Open Web Speech Bridge", self)
        a_hide = QAction("Hide Slime (Alt+H)", self)
        a_quit = QAction("Quit Nexa", self)

        a_panel.triggered.connect(self.clicked_toggle_panel.emit)
        a_mic.triggered.connect(self.clicked_listen.emit)
        a_ws.triggered.connect(self.clicked_open_workspace.emit)
        a_br.triggered.connect(self.clicked_open_bridge.emit)
        a_hide.triggered.connect(self.clicked_hide.emit)
        a_quit.triggered.connect(self.clicked_quit.emit)

        menu.addAction(a_panel)
        menu.addAction(a_mic)
        menu.addSeparator()
        menu.addAction(a_ws)
        menu.addAction(a_br)
        menu.addAction(a_hide)
        menu.addSeparator()
        menu.addAction(a_quit)
        menu.exec(global_pos)

###NEXA_FILE:src/ui_flame.py###
"""
Full-Screen Click-Through Animated Screen Border Flame + Click-Ripple Overlay
- 100% OS-level click-through (Qt.WindowTransparentForInput)
- Invisible to Nexa's own screenshots (WDA_EXCLUDEFROMCAPTURE)
- 0% CPU when inactive (hidden & timer stopped!)
- Flowing animated plasma/flame aura around all 4 monitor edges whenever Nexa reads screen or controls PC
- Minimal top status pill ("Nexa is working... | F12 to Stop") + visual click-ripple rings
"""
import math
import random
from typing import List

from PySide6.QtCore import QPointF, QRectF, Qt, QTimer
from PySide6.QtGui import (
    QBrush,
    QColor,
    QLinearGradient,
    QPainter,
    QPainterPath,
    QPen,
)
from PySide6.QtWidgets import QApplication, QWidget

from win_utils import exclude_from_capture


FLAME_COLORS = {
    "vision": (QColor(0, 232, 255), QColor(118, 92, 255)),
    "control": (QColor(255, 118, 62), QColor(0, 224, 255)),
    "terminal": (QColor(34, 235, 165), QColor(14, 165, 233)),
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

        self.capture_excluded = False
        self.active = False
        self.mode = "vision"
        self.status_text = ""
        self.t = 0.0
        self.ripples: List[List[float]] = []  # [x, y, progress]
        self.embers: List[List[float]] = []   # [x, y, vx, vy, life, sz]

        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def set_active(self, active: bool, mode: str = "vision", status_text: str = "") -> None:
        self.mode = mode if mode in FLAME_COLORS else "vision"
        self.status_text = status_text
        if active:
            geo = QApplication.primaryScreen().geometry()
            self.setGeometry(geo)
            self.active = True
            if not self.isVisible():
                self.show()
            if not self.timer.isActive():
                self.timer.start(30)  # Smooth 33 FPS low-CPU glow
        else:
            self.active = False
            if not self.ripples:
                self.timer.stop()
                self.hide()

    def add_click_ripple(self, phys_x: int, phys_y: int) -> None:
        geo = QApplication.primaryScreen().geometry()
        # Convert physical screen coords into widget coords using device pixel ratio
        dpr = self.devicePixelRatioF() or 1.0
        lx = (phys_x / dpr) - geo.left()
        ly = (phys_y / dpr) - geo.top()
        self.ripples.append([lx, ly, 0.0])
        if not self.isVisible():
            self.setGeometry(geo)
            self.show()
        if not self.timer.isActive():
            self.timer.start(25)

    def _tick(self) -> None:
        self.t += 0.075
        w, h = self.width(), self.height()

        # Spawn subtle edge embers when active
        if self.active and len(self.embers) < 26 and random.random() < 0.65:
            edge = random.randint(0, 3)
            if edge == 0:
                self.embers.append([random.uniform(0, w), 2, random.uniform(-0.8, 0.8), random.uniform(0.8, 2.2), 1.0, random.uniform(2.0, 4.5)])
            elif edge == 1:
                self.embers.append([random.uniform(0, w), h - 2, random.uniform(-0.8, 0.8), -random.uniform(0.8, 2.4), 1.0, random.uniform(2.0, 4.5)])
            elif edge == 2:
                self.embers.append([2, random.uniform(0, h), random.uniform(0.8, 2.2), random.uniform(-1.0, 1.0), 1.0, random.uniform(2.0, 4.5)])
            else:
                self.embers.append([w - 2, random.uniform(0, h), -random.uniform(0.8, 2.2), random.uniform(-1.0, 1.0), 1.0, random.uniform(2.0, 4.5)])

        self.embers = [[e[0] + e[2], e[1] + e[3], e[2], e[3], e[4] - 0.04, e[5]] for e in self.embers if e[4] > 0.05]
        self.ripples = [[r[0], r[1], r[2] + 0.065] for r in self.ripples if r[2] < 1.0]

        if not self.active and not self.ripples:
            self.timer.stop()
            self.hide()
            return
        self.update()

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)
        w, h = self.width(), self.height()
        c1, c2 = FLAME_COLORS.get(self.mode, FLAME_COLORS["vision"])

        if self.active:
            pulse = 0.78 + 0.22 * math.sin(self.t * 2.2)
            band = 26

            # 4 soft gradient edge auras
            edges = [
                (QRectF(0, 0, w, band), QPointF(0, 0), QPointF(0, band), c1),
                (QRectF(0, h - band, w, band), QPointF(0, h), QPointF(0, h - band), c2),
                (QRectF(0, 0, band, h), QPointF(0, 0), QPointF(band, 0), c1),
                (QRectF(w - band, 0, band, h), QPointF(w, 0), QPointF(w - band, 0), c2),
            ]
            p.setPen(Qt.NoPen)
            for rect, p0, p1, col in edges:
                g = QLinearGradient(p0, p1)
                g.setColorAt(0.0, QColor(col.red(), col.green(), col.blue(), int(175 * pulse)))
                g.setColorAt(0.45, QColor(col.red(), col.green(), col.blue(), int(68 * pulse)))
                g.setColorAt(1.0, QColor(col.red(), col.green(), col.blue(), 0))
                p.setBrush(QBrush(g))
                p.drawRect(rect)

            # Organic flickering flame-wave perimeter ribbon (top & bottom)
            for is_bottom in (False, True):
                flame_path = QPainterPath()
                y_base = h if is_bottom else 0
                sign = -1 if is_bottom else 1
                flame_path.moveTo(0, y_base)
                step = 36
                for x in range(0, w + step, step):
                    wave = (
                        9.0
                        + 5.5 * math.sin(x * 0.015 + self.t * 3.0)
                        + 3.5 * math.cos(x * 0.032 - self.t * 4.2)
                    )
                    flame_path.lineTo(x, y_base + sign * wave)
                flame_path.lineTo(w, y_base)
                flame_path.closeSubpath()
                col = c2 if is_bottom else c1
                p.setBrush(QColor(col.red(), col.green(), col.blue(), 110))
                p.drawPath(flame_path)

            # Glowing crisp perimeter neon hairline
            neon = QLinearGradient(0, 0, w, h)
            neon.setColorAt(0.0, c1)
            neon.setColorAt(0.5, QColor(255, 255, 255, 210))
            neon.setColorAt(1.0, c2)
            p.setBrush(Qt.NoBrush)
            p.setPen(QPen(QBrush(neon), 3.0))
            p.drawRect(QRectF(1.5, 1.5, w - 3.0, h - 3.0))

            # Floating glowing embers along edges
            p.setPen(Qt.NoPen)
            for e in self.embers:
                a = int(e[4] * 210)
                p.setBrush(QColor(c1.red(), c1.green(), c1.blue(), a))
                p.drawEllipse(QPointF(e[0], e[1]), e[5] * e[4], e[5] * e[4])

            # Minimal top-center glass status pill
            if self.status_text:
                pill_text = f"  NEXA  •  {self.status_text}   [F12: Stop]  "
                font = p.font()
                font.setPointSize(9)
                font.setBold(True)
                p.setFont(font)
                fm = p.fontMetrics()
                pw = min(w - 80, fm.horizontalAdvance(pill_text) + 34)
                ph = 32
                pr = QRectF((w - pw) / 2, 16, pw, ph)
                p.setBrush(QColor(10, 18, 32, 215))
                p.setPen(QPen(QColor(c1.red(), c1.green(), c1.blue(), 210), 1.4))
                p.drawRoundedRect(pr, 16, 16)
                p.setPen(QColor(235, 248, 255, 245))
                p.drawText(pr, Qt.AlignCenter, pill_text)

        # Visual Click-Ripple Markers
        for rx, ry, prog in self.ripples:
            rad = 8.0 + prog * 36.0
            alpha = int((1.0 - prog) * 230)
            p.setBrush(QColor(0, 238, 255, int(alpha * 0.25)))
            p.setPen(QPen(QColor(0, 238, 255, alpha), 2.5))
            p.drawEllipse(QPointF(rx, ry), rad, rad)

###NEXA_FILE:src/ui_panel.py###
"""
Glassmorphic Expandable Chat & Workspace Panel
- Manual text input + voice mic trigger + stop/barge-in button
- Full styled Markdown + crisp HTML tables (displayed visually, never spoken aloud)
- Collapsible 'Nexa Thinking Process' accordion (thinking is never sent to Edge TTS)
- Inline destructive-command safety approval banner (Approve / Deny)
- Live Web Speech interim caption bar
- Excluded from screen captures via WDA_EXCLUDEFROMCAPTURE
"""
import html
import threading
from typing import Dict, List

import markdown as md_lib
from PySide6.QtCore import QPoint, Qt, QUrl, Signal
from PySide6.QtWidgets import (
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QPushButton,
    QTextBrowser,
    QVBoxLayout,
    QWidget,
)

from win_utils import exclude_from_capture


PANEL_CSS = """
body {
    font-family: 'Segoe UI', system-ui, sans-serif;
    font-size: 13px;
    color: #e6f3ff;
    margin: 4px;
}
.msg {
    margin: 8px 0;
    padding: 9px 12px;
    border-radius: 12px;
    line-height: 1.45;
}
.user {
    background: #173454;
    border: 1px solid #2b6cb0;
    margin-left: 34px;
}
.nexa {
    background: #101f33;
    border: 1px solid #1e4b6e;
    margin-right: 16px;
}
.tool {
    background: #0c1929;
    border-left: 3px solid #22d3ee;
    color: #7dd3fc;
    font-size: 11.5px;
    padding: 5px 10px;
    margin: 4px 10px;
}
.sender {
    font-size: 11px;
    font-weight: 700;
    color: #67e8f9;
    margin-bottom: 4px;
}
.user .sender { color: #93c5fd; }
.think-link {
    display: inline-block;
    font-size: 11px;
    color: #c4b5fd;
    text-decoration: none;
    margin-bottom: 6px;
}
.think-box {
    background: #18132d;
    border: 1px solid #4c1d95;
    border-radius: 8px;
    padding: 7px 9px;
    margin-bottom: 8px;
    font-size: 11.5px;
    color: #ddd6fe;
    white-space: pre-wrap;
}
table {
    border-collapse: collapse;
    width: 100%;
    margin: 8px 0;
    font-size: 12px;
}
th {
    background: #164e63;
    color: #ecfeff;
    padding: 6px 8px;
    border: 1px solid #22d3ee;
    text-align: left;
}
td {
    background: #0b1626;
    padding: 5px 8px;
    border: 1px solid #1e3a5f;
}
pre, code {
    font-family: 'Cascadia Code', Consolas, monospace;
    background: #070e1a;
    color: #a5f3fc;
    border-radius: 5px;
    padding: 2px 4px;
    font-size: 12px;
}
pre {
    padding: 8px;
    border: 1px solid #1e3a5f;
}
"""


class ChatPanel(QWidget):
    send_message = Signal(str)
    request_listen = Signal()
    request_stop = Signal()
    request_clear = Signal()
    request_open_workspace = Signal()
    request_open_bridge = Signal()
    request_hide_slime = Signal()

    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.resize(445, 590)
        self.capture_excluded = False

        self._dragging = False
        self._drag_offset = QPoint()
        self._entries: List[Dict] = []
        self._expanded_thinks = set()
        self._live_think_buf = ""

        self._approval_event = threading.Event()
        self._approval_result = False

        self._build_ui()

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def _build_ui(self) -> None:
        outer = QVBoxLayout(self)
        outer.setContentsMargins(8, 8, 8, 8)

        card = QWidget(self)
        card.setObjectName("glassCard")
        card.setStyleSheet(
            """
            #glassCard {
                background: rgba(10, 18, 32, 238);
                border: 1.5px solid rgba(56, 224, 255, 130);
                border-radius: 18px;
            }
            QPushButton {
                background: rgba(30, 58, 92, 190);
                color: #e0f2fe;
                border: 1px solid rgba(56, 224, 255, 80);
                border-radius: 9px;
                padding: 5px 10px;
                font-size: 11.5px;
                font-weight: 600;
            }
            QPushButton:hover { background: rgba(14, 116, 144, 230); }
            QLineEdit {
                background: rgba(15, 28, 48, 235);
                color: #f0f9ff;
                border: 1px solid rgba(56, 224, 255, 110);
                border-radius: 10px;
                padding: 8px 10px;
                font-size: 13px;
            }
            """
        )
        outer.addWidget(card)
        lay = QVBoxLayout(card)
        lay.setContentsMargins(12, 10, 12, 12)
        lay.setSpacing(8)

        # Header
        hdr = QHBoxLayout()
        self.lbl_title = QLabel("NEXA  •  Nemotron 120B VL")
        self.lbl_title.setStyleSheet("color:#67e8f9; font-weight:700; font-size:13px;")
        self.lbl_bridge = QLabel("STT: Connecting...")
        self.lbl_bridge.setStyleSheet("color:#fbbf24; font-size:11px; padding:2px 6px;")

        btn_ws = QPushButton("Workspace")
        btn_ws.clicked.connect(self.request_open_workspace.emit)
        btn_clr = QPushButton("Clear")
        btn_clr.clicked.connect(self._on_clear)
        btn_x = QPushButton("✕")
        btn_x.setFixedWidth(28)
        btn_x.clicked.connect(self.hide)

        hdr.addWidget(self.lbl_title)
        hdr.addStretch()
        hdr.addWidget(self.lbl_bridge)
        hdr.addWidget(btn_ws)
        hdr.addWidget(btn_clr)
        hdr.addWidget(btn_x)
        lay.addLayout(hdr)

        # Live Voice Interim Caption / Thinking status strip
        self.lbl_live = QLabel("Say 'Hey Nexa' or type a message below...")
        self.lbl_live.setStyleSheet(
            "background: rgba(14, 34, 58, 175); color:#bae6fd; border-radius:8px; padding:5px 9px; font-size:11.5px;"
        )
        self.lbl_live.setWordWrap(True)
        lay.addWidget(self.lbl_live)

        # Safety Approval Banner (hidden until destructive terminal command)
        self.approval_box = QWidget()
        self.approval_box.setStyleSheet(
            "background: rgba(127, 29, 29, 220); border: 1px solid #f87171; border-radius: 10px; padding: 6px;"
        )
        ab_lay = QVBoxLayout(self.approval_box)
        self.lbl_approval = QLabel("Approve command?")
        self.lbl_approval.setStyleSheet("color:#fef2f2; font-size:12px; font-weight:600;")
        self.lbl_approval.setWordWrap(True)
        ab_btns = QHBoxLayout()
        btn_ok = QPushButton("Approve")
        btn_ok.setStyleSheet("background:#15803d; border:none;")
        btn_ok.clicked.connect(lambda: self._resolve_approval(True))
        btn_no = QPushButton("Deny")
        btn_no.setStyleSheet("background:#b91c1c; border:none;")
        btn_no.clicked.connect(lambda: self._resolve_approval(False))
        ab_btns.addWidget(btn_ok)
        ab_btns.addWidget(btn_no)
        ab_lay.addWidget(self.lbl_approval)
        ab_lay.addLayout(ab_btns)
        self.approval_box.hide()
        lay.addWidget(self.approval_box)

        # Rich Markdown + Table Chat Browser
        self.browser = QTextBrowser()
        self.browser.setOpenExternalLinks(False)
        self.browser.setOpenLinks(False)
        self.browser.anchorClicked.connect(self._on_anchor_clicked)
        self.browser.setStyleSheet(
            "QTextBrowser { background: rgba(7, 13, 24, 210); border: 1px solid rgba(56, 189, 248, 55); border-radius: 12px; padding: 4px; }"
        )
        lay.addWidget(self.browser, stretch=1)

        # Bottom Input Row
        row = QHBoxLayout()
        self.input_box = QLineEdit()
        self.input_box.setPlaceholderText("Message Nexa... (tables & long answers appear here)")
        self.input_box.returnPressed.connect(self._submit)

        btn_mic = QPushButton("Mic")
        btn_mic.clicked.connect(self.request_listen.emit)
        btn_stop = QPushButton("Stop")
        btn_stop.setStyleSheet("background: rgba(185, 28, 28, 210); border: 1px solid #f87171;")
        btn_stop.clicked.connect(self.request_stop.emit)
        btn_send = QPushButton("Send")
        btn_send.setStyleSheet("background: qlineargradient(x1:0,y1:0,x2:1,y2:1, stop:0 #06b6d4, stop:1 #2563eb); border:none;")
        btn_send.clicked.connect(self._submit)

        row.addWidget(self.input_box, stretch=1)
        row.addWidget(btn_mic)
        row.addWidget(btn_stop)
        row.addWidget(btn_send)
        lay.addLayout(row)

        # Footer quick-links
        foot = QHBoxLayout()
        btn_br = QPushButton("Web Speech Bridge")
        btn_br.setStyleSheet("font-size:10.5px; padding:3px 8px;")
        btn_br.clicked.connect(self.request_open_bridge.emit)
        btn_hs = QPushButton("Hide Slime (Alt+H)")
        btn_hs.setStyleSheet("font-size:10.5px; padding:3px 8px;")
        btn_hs.clicked.connect(self.request_hide_slime.emit)
        foot.addWidget(btn_br)
        foot.addStretch()
        foot.addWidget(btn_hs)
        lay.addLayout(foot)

        self._render_all()

    def set_bridge_status(self, connected: bool) -> None:
        if connected:
            self.lbl_bridge.setText("STT: Ready")
            self.lbl_bridge.setStyleSheet("color:#34d399; font-size:11px; font-weight:700;")
        else:
            self.lbl_bridge.setText("STT: Open Bridge")
            self.lbl_bridge.setStyleSheet("color:#fbbf24; font-size:11px;")

    def set_live_caption(self, text: str) -> None:
        self.lbl_live.setText(text or "Say 'Hey Nexa' or type a message below...")

    def append_thinking_delta(self, delta: str) -> None:
        self._live_think_buf += delta
        snippet = self._live_think_buf[-110:].replace("\n", " ")
        self.lbl_live.setText(f"Thinking (silent): ...{snippet}")

    def reset_live_thinking(self) -> None:
        self._live_think_buf = ""

    def add_user_message(self, text: str) -> None:
        self._entries.append({"role": "user", "text": text})
        self._render_all()

    def add_tool_log(self, tool_name: str, args_preview: str) -> None:
        self._entries.append({"role": "tool", "text": f"[{tool_name}] {args_preview}"})
        self._render_all()

    def add_nexa_message(self, display_md: str, thinking: str = "") -> None:
        self._entries.append({"role": "nexa", "md": display_md, "thinking": thinking})
        self._render_all()

    def prompt_approval_ui(self, command: str) -> None:
        self._approval_event.clear()
        self._approval_result = False
        self.lbl_approval.setText(f"⚠ Safety Gate — Allow terminal command?\n{command}")
        self.approval_box.show()
        self.show()
        self.raise_()

    def wait_for_approval(self, timeout: float = 60.0) -> bool:
        self._approval_event.wait(timeout)
        return self._approval_result

    def _resolve_approval(self, allow: bool) -> None:
        self._approval_result = allow
        self.approval_box.hide()
        self._approval_event.set()

    def _on_clear(self) -> None:
        self._entries.clear()
        self._expanded_thinks.clear()
        self.request_clear.emit()
        self._render_all()

    def _submit(self) -> None:
        txt = self.input_box.text().strip()
        if not txt:
            return
        self.input_box.clear()
        self.send_message.emit(txt)

    def _on_anchor_clicked(self, url: QUrl) -> None:
        s = url.toString()
        if s.startswith("think://"):
            idx = int(s.split("think://")[1])
            if idx in self._expanded_thinks:
                self._expanded_thinks.remove(idx)
            else:
                self._expanded_thinks.add(idx)
            self._render_all()

    def _render_all(self) -> None:
        blocks = []
        for idx, e in enumerate(self._entries[-80:]):
            role = e["role"]
            if role == "user":
                esc = html.escape(e["text"]).replace("\n", "<br>")
                blocks.append(f'<div class="msg user"><div class="sender">You</div>{esc}</div>')
            elif role == "tool":
                esc = html.escape(e["text"])
                blocks.append(f'<div class="tool">⚙ {esc}</div>')
            elif role == "nexa":
                think_html = ""
                th = e.get("thinking", "").strip()
                if th:
                    if idx in self._expanded_thinks:
                        think_html = (
                            f'<a class="think-link" href="think://{idx}">▾ Hide Nexa\'s Thinking ({len(th)} chars)</a>'
                            f'<div class="think-box">{html.escape(th)}</div>'
                        )
                    else:
                        think_html = f'<a class="think-link" href="think://{idx}">▸ View Nexa\'s Thinking ({len(th)} chars — never spoken)</a><br>'
                body_html = md_lib.markdown(
                    e.get("md", ""),
                    extensions=["tables", "fenced_code", "nl2br"],
                )
                blocks.append(f'<div class="msg nexa"><div class="sender">Nexa</div>{think_html}{body_html}</div>')

        full_html = f"<html><head><style>{PANEL_CSS}</style></head><body>{''.join(blocks)}</body></html>"
        self.browser.setHtml(full_html)
        sb = self.browser.verticalScrollBar()
        sb.setValue(sb.maximum())

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton and event.position().y() < 46:
            self._dragging = True
            self._drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()

    def mouseMoveEvent(self, event):
        if self._dragging:
            self.move(event.globalPosition().toPoint() - self._drag_offset)

    def mouseReleaseEvent(self, event):
        self._dragging = False

###NEXA_FILE:src/nexa_app.py###
"""
NEXA Main Orchestrator (AP Process)
- Manages isolated EcoQoS AOP Wake Daemon subprocess ("Hey Nexa")
- Coordinates Slime Overlay, Screen Border Flame, Glassmorphic Chat Panel, Web Speech Bridge & Edge TTS
- <30ms Local Fast-Path for trivial commands (hide, stop, volume, media, open workspace)
- Global Hotkeys: Ctrl+Alt+Space (Listen), Alt+H (Hide/Show), F12 (Emergency Stop)
- Windows System Tray icon for effortless control even when hidden
"""
import json
import os
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

ROOT_DIR = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))

from dotenv import load_dotenv
load_dotenv(ROOT_DIR / ".env")

from win_utils import enable_dpi_awareness, media_action
enable_dpi_awareness()

from PySide6.QtCore import QObject, Qt, QTimer, Signal
from PySide6.QtGui import QAction, QColor, QIcon, QPainter, QPixmap, QRadialGradient
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

from brain_nemotron import NemotronBrain
from memory_store import MemoryStore
from tools_pc import PCTools
from ui_flame import BorderFlameOverlay
from ui_panel import ChatPanel
from ui_slime import SlimeOverlay
from voice_engine import VoiceEngine


class Signals(QObject):
    wake_triggered = Signal(str)
    stt_interim = Signal(str)
    stt_final = Signal(str)
    stt_state = Signal(bool, str)
    bridge_status = Signal(bool)
    mouth_level = Signal(float)
    tts_state = Signal(bool)
    flame_mode = Signal(bool, str, str)
    click_ripple = Signal(int, int)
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
        self.cfg = json.loads((ROOT_DIR / "config.json").read_text(encoding="utf-8"))
        self.qt_app = QApplication(sys.argv)
        self.qt_app.setQuitOnLastWindowClosed(False)

        self.sig = Signals()
        self.abort_event = threading.Event()
        self.busy_lock = threading.Lock()
        self._running = True
        self._aop_proc = None
        self._hidden_for_capture = []

        # Memory & Core Modules
        self.memory = MemoryStore(ROOT_DIR / "nexa_memory.db")
        self.slime = SlimeOverlay()
        self.flame = BorderFlameOverlay()
        self.panel = ChatPanel()

        self.tools = PCTools(
            root_dir=ROOT_DIR,
            memory_store=self.memory,
            on_status=lambda mode, txt: self.sig.flame_mode.emit(True, mode, txt),
            on_click_ripple=lambda x, y: self.sig.click_ripple.emit(x, y),
            on_prepare_capture=lambda hiding: self._sync_prepare_capture(hiding),
            on_request_approval=self._sync_request_approval,
            abort_event=self.abort_event,
        )

        self.brain = NemotronBrain(
            cfg=self.cfg,
            tools=self.tools,
            memory_store=self.memory,
            abort_event=self.abort_event,
        )

        self.voice = VoiceEngine(
            cfg=self.cfg,
            on_stt_interim=lambda t: self.sig.stt_interim.emit(t),
            on_stt_final=lambda t: self.sig.stt_final.emit(t),
            on_stt_state=lambda active, reason: self.sig.stt_state.emit(active, reason),
            on_bridge_status=lambda ok: self.sig.bridge_status.emit(ok),
            on_mouth_level=lambda lvl: self.sig.mouth_level.emit(lvl),
            on_tts_state=lambda speaking: self.sig.tts_state.emit(speaking),
            on_browser_wake=lambda inline: self.sig.wake_triggered.emit(inline),
        )

        self._wire_signals()
        self._setup_tray()
        self._start_aop_udp_listener()
        self._start_global_hotkeys()

    def _wire_signals(self) -> None:
        self.sig.wake_triggered.connect(self._on_wake)
        self.sig.stt_interim.connect(lambda t: self.panel.set_live_caption(f"Listening: {t}"))
        self.sig.stt_final.connect(self.handle_user_input)
        self.sig.stt_state.connect(self._on_stt_state)
        self.sig.bridge_status.connect(self.panel.set_bridge_status)
        self.sig.mouth_level.connect(self.slime.set_mouth_level)
        self.sig.tts_state.connect(self._on_tts_state)
        self.sig.flame_mode.connect(self._on_flame_mode)
        self.sig.click_ripple.connect(self.flame.add_click_ripple)
        self.sig.thinking_delta.connect(self.panel.append_thinking_delta)
        self.sig.tool_log.connect(self.panel.add_tool_log)
        self.sig.turn_complete.connect(self._on_turn_complete)
        self.sig.prepare_capture.connect(self._on_prepare_capture_ui)
        self.sig.request_approval.connect(self.panel.prompt_approval_ui)

        self.sig.hotkey_listen.connect(lambda: self._on_wake(""))
        self.sig.hotkey_hide.connect(self.toggle_hide_slime)
        self.sig.hotkey_abort.connect(self.emergency_stop)

        # Slime UI events
        self.slime.clicked_toggle_panel.connect(self.toggle_panel)
        self.slime.clicked_listen.connect(self.start_listening)
        self.slime.clicked_hide.connect(self.hide_slime)
        self.slime.clicked_open_workspace.connect(self.open_workspace)
        self.slime.clicked_open_bridge.connect(self.voice.open_browser_bridge)
        self.slime.clicked_quit.connect(self.quit_app)

        # Panel UI events
        self.panel.send_message.connect(self.handle_user_input)
        self.panel.request_listen.connect(self.start_listening)
        self.panel.request_stop.connect(self.emergency_stop)
        self.panel.request_clear.connect(self.brain.clear_history)
        self.panel.request_open_workspace.connect(self.open_workspace)
        self.panel.request_open_bridge.connect(self.voice.open_browser_bridge)
        self.panel.request_hide_slime.connect(self.hide_slime)

    def _make_tray_icon(self) -> QIcon:
        pm = QPixmap(64, 64)
        pm.fill(Qt.transparent)
        p = QPainter(pm)
        p.setRenderHint(QPainter.Antialiasing, True)
        g = QRadialGradient(24, 22, 32)
        g.setColorAt(0.0, QColor(180, 255, 255))
        g.setColorAt(0.6, QColor(34, 211, 238))
        g.setColorAt(1.0, QColor(14, 116, 144))
        p.setPen(Qt.NoPen)
        p.setBrush(g)
        p.drawEllipse(6, 8, 52, 48)
        p.setBrush(QColor(18, 28, 48))
        p.drawEllipse(20, 25, 7, 9)
        p.drawEllipse(37, 25, 7, 9)
        p.end()
        return QIcon(pm)

    def _setup_tray(self) -> None:
        self.tray = QSystemTrayIcon(self._make_tray_icon(), self.qt_app)
        self.tray.setToolTip("NEXA AI Companion — Say 'Hey Nexa'")
        menu = QMenu()
        a_show = QAction("Show / Summon Nexa", menu)
        a_panel = QAction("Open Chat Panel", menu)
        a_listen = QAction("Listen Now (Ctrl+Alt+Space)", menu)
        a_bridge = QAction("Open Web Speech Bridge", menu)
        a_ws = QAction("Open NexaWorkspace", menu)
        a_quit = QAction("Quit Nexa", menu)

        a_show.triggered.connect(self.slime.summon_show)
        a_panel.triggered.connect(self.show_panel_near_slime)
        a_listen.triggered.connect(self.start_listening)
        a_bridge.triggered.connect(self.voice.open_browser_bridge)
        a_ws.triggered.connect(self.open_workspace)
        a_quit.triggered.connect(self.quit_app)

        menu.addAction(a_show)
        menu.addAction(a_panel)
        menu.addAction(a_listen)
        menu.addSeparator()
        menu.addAction(a_bridge)
        menu.addAction(a_ws)
        menu.addSeparator()
        menu.addAction(a_quit)
        self.tray.setContextMenu(menu)
        self.tray.activated.connect(
            lambda reason: self.slime.summon_show() if reason == QSystemTrayIcon.Trigger else None
        )
        self.tray.show()

    def _spawn_aop_daemon(self) -> None:
        if not self.cfg.get("enable_aop_daemon", True):
            return
        script = ROOT_DIR / "src" / "nexa_aop_daemon.py"
        flags = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0
        try:
            self._aop_proc = subprocess.Popen(
                [sys.executable, str(script)],
                cwd=str(ROOT_DIR),
                creationflags=flags,
            )
            print(f"[NEXA] EcoQoS AOP Wake Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA] Could not launch AOP daemon: {e}", flush=True)

    def _start_aop_udp_listener(self) -> None:
        port = int(self.cfg.get("aop_udp_wake_port", 8767))

        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try:
                sock.bind(("127.0.0.1", port))
                sock.settimeout(1.0)
            except Exception as e:
                print(f"[NEXA] AOP wake listener warning: {e}", flush=True)
                return
            while self._running:
                try:
                    data, _ = sock.recvfrom(2048)
                    msg = json.loads(data.decode("utf-8", errors="ignore"))
                    if msg.get("event") == "wake":
                        self.sig.wake_triggered.emit("")
                except socket.timeout:
                    continue
                except Exception:
                    continue
            sock.close()

        threading.Thread(target=loop, daemon=True).start()

    def _start_global_hotkeys(self) -> None:
        try:
            from pynput import keyboard

            hk = keyboard.GlobalHotKeys(
                {
                    "<ctrl>+<alt>+<space>": lambda: self.sig.hotkey_listen.emit(),
                    "<alt>+h": lambda: self.sig.hotkey_hide.emit(),
                    "<f12>": lambda: self.sig.hotkey_abort.emit(),
                }
            )
            hk.daemon = True
            hk.start()
            print("[NEXA] Global hotkeys active: Ctrl+Alt+Space (Talk) | Alt+H (Hide) | F12 (Stop)", flush=True)
        except Exception as e:
            print(f"[NEXA] Hotkey warning: {e}", flush=True)

    def _sync_prepare_capture(self, hiding: bool) -> None:
        """Fallback if GPU driver didn't honor WDA_EXCLUDEFROMCAPTURE: briefly hide overlays for 20ms."""
        if self.slime.capture_excluded and self.flame.capture_excluded:
            return
        self.sig.prepare_capture.emit(hiding)
        time.sleep(0.03)

    def _on_prepare_capture_ui(self, hiding: bool) -> None:
        if hiding:
            self._hidden_for_capture = []
            for w in (self.slime, self.flame, self.panel):
                if w.isVisible():
                    w.setWindowOpacity(0.0)
                    self._hidden_for_capture.append(w)
        else:
            for w in self._hidden_for_capture:
                w.setWindowOpacity(1.0)
            self._hidden_for_capture = []

    def _sync_request_approval(self, command: str) -> bool:
        self.sig.request_approval.emit(command)
        return self.panel.wait_for_approval(timeout=60.0)

    # =========================================================================
    # INTERACTIONS & <30ms LOCAL FAST-PATH
    # =========================================================================
    def _on_wake(self, inline_command: str = "") -> None:
        self.voice.stop_speaking()
        self.voice.play_chime("wake")
        self.slime.summon_show()
        if inline_command and inline_command.strip():
            self.handle_user_input(inline_command.strip())
            return
        self.start_listening()

    def start_listening(self) -> None:
        self.voice.stop_speaking()
        self.slime.summon_show()
        ok = self.voice.trigger_listen()
        if ok:
            self.slime.set_state("listening")
            self.panel.set_live_caption("Listening via Web Speech API...")
        else:
            self.panel.set_live_caption("Opening Web Speech Bridge window — click 'Test / Grant Mic' once to allow mic!")
            self.show_panel_near_slime()

    def _on_stt_state(self, active: bool, reason: str) -> None:
        if active:
            self.slime.set_state("listening")
        else:
            if self.slime.state == "listening":
                self.slime.set_state("idle")
            if reason == "mic_permission_denied":
                self.panel.set_live_caption("Please allow microphone access in the Web Speech Bridge window.")
            elif not reason or reason == "silence":
                self.panel.set_live_caption("Say 'Hey Nexa' or type a message below...")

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
        else:
            if self.slime.state == "working":
                self.slime.set_state("idle")

    def toggle_panel(self) -> None:
        if self.panel.isVisible():
            self.panel.hide()
        else:
            self.show_panel_near_slime()

    def show_panel_near_slime(self) -> None:
        screen = self.qt_app.primaryScreen().availableGeometry()
        sx, sy = self.slime.x(), self.slime.y()
        px = sx - self.panel.width() - 10
        if px < screen.left() + 10:
            px = sx + self.slime.width() + 10
        py = max(screen.top() + 14, min(screen.bottom() - self.panel.height() - 14, sy - 220))
        self.panel.move(px, py)
        self.panel.show()
        self.panel.raise_()

    def hide_slime(self) -> None:
        self.voice.play_chime("hide")
        self.panel.hide()
        self.slime.hide_animated()

    def toggle_hide_slime(self) -> None:
        if self.slime.isVisible():
            self.hide_slime()
        else:
            self.slime.summon_show()

    def open_workspace(self) -> None:
        self.tools.open_folder("workspace")

    def emergency_stop(self) -> None:
        self.abort_event.set()
        self.voice.stop_speaking()
        self.voice.stop_listen()
        self.flame.set_active(False)
        self.slime.set_state("idle")
        self.panel.set_live_caption("Emergency stop triggered (F12). Ready whenever you are!")

    def _try_local_fast_path(self, text: str) -> bool:
        """<30ms zero-latency local commands without waiting for cloud LLM."""
        low = text.lower().strip().rstrip(".!?")
        if low in ("hide", "hide yourself", "go away", "sleep", "nexa hide"):
            self.voice.speak("Okay, hiding away! Just say Hey Nexa when you need me.")
            QTimer.singleShot(1400, self.hide_slime)
            return True
        if low in ("stop", "cancel", "be quiet", "shut up", "stop talking"):
            self.emergency_stop()
            return True
        if low in ("mute", "mute volume", "unmute"):
            media_action("mute")
            self.voice.speak("Toggled mute.")
            return True
        if low in ("volume up", "louder", "turn up volume"):
            media_action("volume_up")
            self.voice.speak("Turned the volume up.")
            return True
        if low in ("volume down", "quieter", "turn down volume"):
            media_action("volume_down")
            self.voice.speak("Turned the volume down.")
            return True
        if low in ("pause music", "play music", "pause", "resume music"):
            media_action("play_pause")
            self.voice.speak("Done!")
            return True
        if low in ("next song", "next track", "skip song"):
            media_action("next")
            self.voice.speak("Skipped to the next track.")
            return True
        if low in ("previous song", "previous track"):
            media_action("previous")
            self.voice.speak("Back to the previous track.")
            return True
        if low in ("open workspace", "open my workspace", "show workspace"):
            self.open_workspace()
            self.voice.speak("Opened your Nexa workspace folder!")
            return True
        return False

    def handle_user_input(self, text: str) -> None:
        clean = (text or "").strip()
        if not clean:
            return
        self.voice.stop_speaking()
        self.panel.add_user_message(clean)

        if self._try_local_fast_path(clean):
            return

        if not self.busy_lock.acquire(blocking=False):
            self.voice.speak("Hold on a second, I'm just wrapping up the last task!")
            return

        self.abort_event.clear()
        self.panel.reset_live_thinking()
        self.slime.set_state("thinking")
        self.panel.set_live_caption("Thinking with Nemotron 120B VL...")

        def worker():
            try:
                res = self.brain.run_turn(
                    user_text=clean,
                    on_thinking_delta=lambda d: self.sig.thinking_delta.emit(d),
                    on_tool_log=lambda n, a: self.sig.tool_log.emit(n, a),
                    on_flame_mode=lambda act, m, s: self.sig.flame_mode.emit(act, m, s),
                )
                self.sig.turn_complete.emit(res)
            except Exception as e:
                self.sig.turn_complete.emit(
                    {
                        "speak": "Oops, I ran into a little snag. Check the panel for the details.",
                        "display": f"**Error:** `{e}`",
                        "thinking": "",
                    }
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
        self.slime.set_state("idle")

        # Auto-open panel cleanly if response includes a Markdown table, code block, or lengthy content
        if ("|" in display_md and "---" in display_md) or "```" in display_md or len(display_md) > 260:
            self.show_panel_near_slime()

        if speak_txt:
            self.voice.speak(speak_txt)

    def quit_app(self) -> None:
        self._running = False
        self.abort_event.set()
        self.voice.stop()
        # Cleanly terminate AOP wake daemon so no background process is left behind
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(b'{"cmd":"shutdown"}', ("127.0.0.1", int(self.cfg.get("aop_udp_ctrl_port", 8766))))
            sock.close()
        except Exception:
            pass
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
        self.slime.summon_show()

        if self.cfg.get("auto_open_stt_bridge", True):
            QTimer.singleShot(900, self.voice.open_browser_bridge)

        QTimer.singleShot(
            1300,
            lambda: self.voice.speak("Hey! I'm Nexa, all ready on your desktop. Just say Hey Nexa whenever you need me!"),
        )
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

:: ===NEXA_PAYLOAD_END===
```

---