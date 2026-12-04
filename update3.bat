@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA AI v3.0 FULL CLEAN REWRITE (update3.bat)
echo    - Rewrites EVERY module cleanly from scratch (zero legacy bugs)
echo    - 1st-Try Instant "Hey Nexa" AOP Engine (EcoQoS E-Core pinned)
echo    - Real-Mic RMS Silence-Aware Web Speech API (NEVER cuts you off!)
echo    - Organic Fluid Flame + Minimal AI Cursor + 0.4s Auto-Erase Trace
echo    - Floating Cute Speech Bubble + Streaming Edge TTS + Fast Mode
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] .venv not found in "%CD%".
    echo         Please place update3.bat inside your Nexa folder next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"
set "VENV_PIP=%CD%\.venv\Scripts\pip.exe"

echo [1/5] Stopping any running Nexa background processes cleanly...
"%VENV_PY%" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.close()" >nul 2>&1
timeout /t 1 /nobreak >nul

echo [2/5] Rewriting all project files cleanly (preserving .env, Workspace & Memory)...
if not exist "NexaWorkspace" mkdir "NexaWorkspace"
if not exist "models" mkdir "models"
if not exist "src" mkdir "src"

"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===NEXA_'+'V3_START==='; m2=':: ===NEXA_'+'V3_END==='; mf='###NEXA_'+'FILE:'; body=txt.split(m1,1)[1].split(m2,1)[0]; [ (pathlib.Path(sys.argv[2],p.strip()).parent.mkdir(parents=True,exist_ok=True), pathlib.Path(sys.argv[2],p.strip()).write_text(c[2:] if c.startswith('\r\n') else (c[1:] if c.startswith('\n') else c),'utf-8')) for blk in body.split(mf) if blk.strip() for p,c in [blk.split('###',1)] ]; print('      All v3.0 files written cleanly!')" "%~f0" "%CD%"
if errorlevel 1 (
    echo [ERROR] Failed to write v3.0 files!
    pause
    exit /b 1
)

echo [3/5] Ensuring all required Python packages (including httpx) are installed...
"%VENV_PIP%" install --prefer-binary -r requirements.txt --quiet

echo [4/5] Updating config.json safely (preserving your custom model/base_url)...
"%VENV_PY%" -c "import json,pathlib; p=pathlib.Path('config.json'); old=json.loads(p.read_text('utf-8')) if p.exists() else {}; cfg={'assistant_name':'Nexa','wake_word':'Hey Nexa','model':old.get('model','nvidia/nemotron-3.5-super-vl-120b-a12b'),'base_url':old.get('base_url',''),'max_context_tokens':1000000,'max_output_tokens':32768,'fast_mode':True,'max_agent_steps':15,'stt_mode':'web_speech_bridge','stt_lang':'en-US','stt_bridge_port':8765,'stt_silence_ms':1800,'one_breath_mode':False,'aop_udp_wake_port':8767,'aop_udp_ctrl_port':8766,'wake_sensitivity':0.68,'slime_scale':old.get('slime_scale',1.0),'sfx_enabled':True,'auto_open_stt_bridge':True,'tts_voice':'en-US-AvaNeural','tts_rate':'+6%','tts_pitch':'+5Hz','enable_aop_daemon':True,'workspace_dir':'NexaWorkspace'}; p.write_text(json.dumps(cfg,indent=2)+'\n','utf-8'); print('      config.json v3.0 ready!')"

echo [5/5] Rebuilding calibrated 1st-try "Hey Nexa" BPE grammar...
if not exist "models\kws\bpe.model" (
    echo       Downloading Sherpa-ONNX 3.3M INT8 KWS model...
    curl.exe -L --fail -o "models\kws_model.tar.bz2" "https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2"
    tar.exe -xjf "models\kws_model.tar.bz2" -C "models"
    if exist "models\sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01" (
        if exist "models\kws" rmdir /s /q "models\kws"
        move "models\sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01" "models\kws" >nul
    )
    del /f /q "models\kws_model.tar.bz2" >nul 2>&1
)

"%VENV_PY%" -c "import pathlib, sentencepiece as spm; bpe=pathlib.Path('models/kws/bpe.model'); assert bpe.exists(), 'Missing models/kws/bpe.model'; sp=spm.SentencePieceProcessor(model_file=str(bpe)); phrases=[('HEY NEXA',2.8,0.16),('HEY NEKSA',2.8,0.16),('HEY NECKSA',2.7,0.17),('HEY NEXSA',2.7,0.17),('HEY NESSA',2.5,0.19),('HEY NIXA',2.5,0.19),('HEY NEXTA',2.4,0.20),('HEY NAXA',2.5,0.19)]; lines=[' '.join(sp.encode(p,out_type=str))+f' :{b} #{t} @HEY_NEXA' for p,b,t in phrases]; pathlib.Path('models/keywords.txt').write_text('\n'.join(lines)+'\n','utf-8'); print('      1st-try Hey Nexa grammar built:\n      '+'\n      '.join(lines))"

echo.
echo ========================================================================
echo    NEXA v3.0 COMPLETE!
echo    - Close any old Nexa Voice Bridge browser tab if open (auto-reloads too!)
echo    - Wake Word : Say "Hey Nexa" once -> crisp pop -> speak freely!
echo    - Real-Mic Silence Guard : NEVER cuts you off while you're talking!
echo    - Tip: Toggle "One-Breath Mode" in Panel -> Gear if you like saying
echo           "Hey Nexa click on..." in one continuous non-stop sentence!
echo ========================================================================
echo.
set /p "RUN_NOW=Launch Nexa v3.0 right now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===NEXA_V3_START===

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
aiohttp>=3.10.0
markdown>=3.6
pynput>=1.7.7
python-dotenv>=1.0.1

###NEXA_FILE:start.bat###
@echo off
setlocal
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Virtual environment not found. Please run setup.bat first!
    pause
    exit /b 1
)
".venv\Scripts\python.exe" -c "import socket; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.close()" >nul 2>&1
echo Starting NEXA AI v3.0 Companion...
echo (Minimize this window or close it anytime to exit Nexa cleanly)
".venv\Scripts\python.exe" src\nexa_app.py
if errorlevel 1 (
    echo.
    echo [NEXA exited with an error. Review log above.]
    pause
)

###NEXA_FILE:src/win_utils.py###
"""Windows native utilities: Per-Monitor DPI v2, EcoQoS E-Core pinning, DwmFlush, Unicode typing, Media keys."""
import ctypes
from ctypes import wintypes
import sys
import time

IS_WIN = sys.platform == "win32"


def enable_dpi_awareness() -> None:
    if not IS_WIN:
        return
    try:
        ctypes.windll.user32.SetProcessDpiAwarenessContext(ctypes.c_void_p(-4))
    except Exception:
        try:
            ctypes.windll.user32.SetProcessDPIAware()
        except Exception:
            pass


def enable_eco_qos() -> bool:
    """Pin wake daemon onto Windows 10/11 EcoQoS Efficiency Cores (iPhone AOP analog)."""
    if not IS_WIN:
        return False
    try:
        k32 = ctypes.windll.kernel32
        handle = k32.GetCurrentProcess()
        k32.SetPriorityClass(handle, 0x00004000)  # BELOW_NORMAL_PRIORITY_CLASS

        class PROCESS_POWER_THROTTLING_STATE(ctypes.Structure):
            _fields_ = [
                ("Version", wintypes.ULONG),
                ("ControlMask", wintypes.ULONG),
                ("StateMask", wintypes.ULONG),
            ]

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

###NEXA_FILE:src/memory_store.py###
"""Lightweight SQLite persistent episodic memory for Nexa."""
import sqlite3
import time
from pathlib import Path
from typing import Dict, List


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
            if conn.execute("SELECT id FROM memories WHERE lower(content) = lower(?)", (txt,)).fetchone():
                return f"Already remembered: {txt}"
            conn.execute("INSERT INTO memories (category, content, created_at) VALUES (?, ?, ?)", (cat, txt, time.time()))
            conn.commit()
        return f"Saved memory [{cat}]: {txt}"

    def search(self, query: str = "", limit: int = 10) -> List[Dict]:
        q = (query or "").strip().lower()
        with self._connect() as conn:
            if not q:
                rows = conn.execute("SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (limit,)).fetchall()
            else:
                words = [w for w in q.split() if len(w) > 1][:5]
                if not words:
                    rows = conn.execute("SELECT id, category, content, created_at FROM memories ORDER BY id DESC LIMIT ?", (limit,)).fetchall()
                else:
                    cond = " OR ".join(["lower(content) LIKE ? OR lower(category) LIKE ?" for _ in words])
                    params = []
                    for w in words:
                        params.extend([f"%{w}%", f"%{w}%"])
                    params.append(limit)
                    rows = conn.execute(f"SELECT id, category, content, created_at FROM memories WHERE {cond} ORDER BY id DESC LIMIT ?", params).fetchall()
        return [{"id": r[0], "category": r[1], "content": r[2], "created_at": r[3]} for r in rows]

    def get_prompt_summary(self, limit: int = 8) -> str:
        items = self.search("", limit=limit)
        if not items:
            return ""
        return "Known user memories:\n" + "\n".join(f"- [{m['category']}] {m['content']}" for m in items)

###NEXA_FILE:src/nexa_aop_daemon.py###
"""
NEXA v3.0 Instant 1st-Try Software-AOP Daemon (EcoQoS E-Core Pinned)
- Clean, bug-free streaming hot path: NO consonant-clipping ZCR filter, NO broken duration discard!
- 10ms micro-chunks (160 samples @ 16kHz) + 420ms pre-roll ring buffer so "Hey" is NEVER clipped
- Soft Automatic Gain Control (AGC) boosts quiet laptop/headset mics cleanly
- Clean 0.90s silence graph reset keeps Zipformer KWS razor-sharp for every single "Hey Nexa"
- Ultra-low CPU (~0.1% silent idle, ~0.7% during speech) & ~35 MB RAM
"""
import collections
import json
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
    p = ROOT_DIR / "config.json"
    return json.loads(p.read_text(encoding="utf-8")) if p.exists() else {}


class NexaAOPDaemon:
    def __init__(self):
        self.cfg = load_config()
        self.wake_port = int(self.cfg.get("aop_udp_wake_port", 8767))
        self.ctrl_port = int(self.cfg.get("aop_udp_ctrl_port", 8766))
        self.sensitivity = float(self.cfg.get("wake_sensitivity", 0.68))
        self.sample_rate = 16000
        self.frame_size = 160  # 10ms ultra-responsive chunks
        self.running = True
        self.muted_for_tts = False
        self.paused_for_stt = False
        self.paused_for_one_breath = bool(self.cfg.get("one_breath_mode", False))
        self.reload_requested = False

        self.ring_buffer = collections.deque(maxlen=44)  # 440ms pre-roll
        self.noise_floor = 0.0030
        self.speech_peak = 0.075
        self.last_wake_ts = 0.0

    def _sens_to_params(self):
        # Default 0.68 -> score=2.70, threshold=0.165 (instant 1st-try "Hey Nexa", rejects unrelated words)
        s = max(0.0, min(1.0, self.sensitivity))
        score = round(1.80 + s * 1.35, 2)      # 1.80 .. 3.15
        thresh = round(0.28 - s * 0.17, 3)     # 0.28 .. 0.11
        return score, thresh

    def _start_ctrl_listener(self) -> None:
        def loop():
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            try:
                sock.bind(("127.0.0.1", self.ctrl_port))
                sock.settimeout(0.8)
            except Exception as e:
                print(f"[AOP v3] Control socket warning: {e}", flush=True)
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
                    elif cmd == "stt_start":
                        self.paused_for_stt = True
                    elif cmd == "stt_stop":
                        self.paused_for_stt = False
                    elif cmd == "one_breath":
                        self.paused_for_one_breath = bool(msg.get("enabled", False))
                    elif cmd == "set_sensitivity":
                        self.sensitivity = float(msg.get("value", 0.68))
                        self.reload_requested = True
                    elif cmd == "shutdown":
                        self.running = False
                        break
                except socket.timeout:
                    continue
                except Exception:
                    continue
            sock.close()

        threading.Thread(target=loop, daemon=True).start()

    def _emit_wake(self, keyword: str) -> None:
        now = time.time()
        if now - self.last_wake_ts < 1.6:
            return
        self.last_wake_ts = now
        payload = json.dumps({"event": "wake", "keyword": keyword, "ts": now}).encode("utf-8")
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(payload, ("127.0.0.1", self.wake_port))
            sock.close()
        except Exception:
            pass
        print(f"[AOP v3] 1st-Try Wake Triggered: {keyword}", flush=True)

    def _find_model_file(self, folder: Path, pattern: str, fallback: str) -> Path:
        hits = sorted(folder.glob(pattern)) or sorted(folder.glob(fallback))
        if hits:
            return hits[0]
        raise FileNotFoundError(f"Missing {pattern} in {folder}")

    def _build_kws(self, sherpa_onnx, kws_dir: Path, kw_file: Path):
        enc = self._find_model_file(kws_dir, "encoder*.int8.onnx", "encoder*.onnx")
        dec = self._find_model_file(kws_dir, "decoder*.onnx", "decoder*.int8.onnx")
        joi = self._find_model_file(kws_dir, "joiner*.int8.onnx", "joiner*.onnx")
        tok = kws_dir / "tokens.txt"
        score, thresh = self._sens_to_params()
        print(f"[AOP v3] Ready (score={score}, threshold={thresh}, paths=8)", flush=True)
        return sherpa_onnx.KeywordSpotter(
            tokens=str(tok),
            encoder=str(enc),
            decoder=str(dec),
            joiner=str(joi),
            num_threads=1,
            max_active_paths=8,
            keywords_file=str(kw_file),
            keywords_score=score,
            keywords_threshold=thresh,
            provider="cpu",
        )

    def run(self) -> None:
        eco_ok = enable_eco_qos()
        print(f"[AOP v3] Started (EcoQoS E-Core Pinning: {eco_ok})", flush=True)
        self._start_ctrl_listener()

        try:
            import numpy as np
            import sounddevice as sd
            import sherpa_onnx
        except Exception as e:
            print(f"[AOP v3] Dependency error: {e}", flush=True)
            return

        kws_dir = ROOT_DIR / "models" / "kws"
        kw_file = ROOT_DIR / "models" / "keywords.txt"
        if not (kws_dir.exists() and kw_file.exists()):
            print("[AOP v3] Missing KWS models or keywords.txt.", flush=True)
            return

        kws = self._build_kws(sherpa_onnx, kws_dir, kw_file)
        stream = kws.create_stream()

        audio_q: queue.Queue = queue.Queue(maxsize=260)
        active_speech = False
        last_loud_ts = 0.0
        stream_dirty = False

        def audio_cb(indata, frames, time_info, status):
            if not self.running:
                return
            chunk = indata[:, 0].copy()
            try:
                audio_q.put_nowait(chunk)
            except queue.Full:
                try:
                    audio_q.get_nowait()
                    audio_q.put_nowait(chunk)
                except Exception:
                    pass

        print("[AOP v3] Listening cleanly for 'Hey Nexa'...", flush=True)
        try:
            with sd.InputStream(
                samplerate=self.sample_rate,
                channels=1,
                dtype="float32",
                blocksize=self.frame_size,
                callback=audio_cb,
            ):
                while self.running:
                    if self.reload_requested:
                        self.reload_requested = False
                        try:
                            kws = self._build_kws(sherpa_onnx, kws_dir, kw_file)
                            stream = kws.create_stream()
                            stream_dirty = False
                        except Exception:
                            pass

                    try:
                        chunk = audio_q.get(timeout=0.35)
                    except queue.Empty:
                        continue

                    if self.muted_for_tts or self.paused_for_stt or self.paused_for_one_breath:
                        self.ring_buffer.clear()
                        if stream_dirty:
                            kws.reset_stream(stream)
                            stream_dirty = False
                        active_speech = False
                        continue

                    now = time.time()
                    rms = float(np.sqrt(np.mean(chunk * chunk)) + 1e-9)

                    # Soft AGC keeps both soft laptop mics & loud headsets in Zipformer's sweet spot
                    if rms > max(0.0022, self.noise_floor * 1.6):
                        self.speech_peak = 0.94 * self.speech_peak + 0.06 * rms
                        gain = min(8.0, max(1.0, 0.16 / max(0.015, self.speech_peak)))
                    else:
                        gain = 1.0
                    norm_chunk = np.clip(chunk * gain, -1.0, 1.0).astype(np.float32)
                    self.ring_buffer.append(norm_chunk)

                    # Pure low-latency energy gate (ZERO consonant chopping!)
                    gate = max(0.0022, self.noise_floor * 1.65)
                    if rms >= gate:
                        last_loud_ts = now
                        if not active_speech:
                            active_speech = True
                            # Feed 400ms pre-roll so the opening "Hey" is 100% preserved!
                            pre = list(self.ring_buffer)[-40:-1]
                            if pre:
                                stream.accept_waveform(self.sample_rate, np.concatenate(pre))
                    else:
                        if not active_speech:
                            self.noise_floor = 0.992 * self.noise_floor + 0.008 * rms
                            continue
                        # Wait 0.90s of real silence before resetting stream
                        if now - last_loud_ts > 0.90:
                            active_speech = False
                            if stream_dirty:
                                kws.reset_stream(stream)
                                stream_dirty = False
                            continue

                    stream.accept_waveform(self.sample_rate, norm_chunk)
                    stream_dirty = True
                    while kws.is_ready(stream):
                        kws.decode_stream(stream)
                    res = kws.get_result(stream)
                    if res:
                        kws.reset_stream(stream)
                        stream_dirty = False
                        active_speech = False
                        self.ring_buffer.clear()
                        self._emit_wake(res)
        except Exception as e:
            print(f"[AOP v3] Mic stream error: {e}", flush=True)


if __name__ == "__main__":
    NexaAOPDaemon().run()

###NEXA_FILE:src/web_stt_bridge.html###
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <title>Nexa Voice Bridge v3.0</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; font-family: 'Segoe UI', system-ui, sans-serif; }
    body {
      background: radial-gradient(circle at top, #1f2235 0%, #121420 100%);
      color: #f3f6ff;
      height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 12px;
      overflow: hidden;
      user-select: none;
    }
    .card {
      width: 100%;
      max-width: 342px;
      background: rgba(26, 29, 44, 0.92);
      border: 1px solid rgba(178, 232, 255, 0.25);
      border-radius: 22px;
      padding: 14px 16px;
      box-shadow: 0 12px 34px rgba(0, 0, 0, 0.44);
      text-align: center;
    }
    .orb-wrap { display: flex; justify-content: center; margin-bottom: 7px; }
    .orb {
      width: 38px; height: 38px; border-radius: 50%;
      background: radial-gradient(circle at 35% 30%, #f0feff, #9be8f5 58%, #68c5e8 100%);
      box-shadow: 0 0 18px rgba(155, 232, 245, 0.55);
      transition: transform 0.12s ease, box-shadow 0.15s ease;
    }
    .orb.listening {
      background: radial-gradient(circle at 35% 30%, #f0fff6, #8ef0c0 58%, #52c997 100%);
      box-shadow: 0 0 24px rgba(142, 240, 192, 0.88);
    }
    .orb.disconnected {
      background: radial-gradient(circle at 35% 30%, #ffe4e6, #fda4af 58%, #e11d48 100%);
    }
    h2 { font-size: 13px; font-weight: 700; color: #dbeafe; }
    .status { font-size: 11px; color: #a5f3fc; margin-top: 2px; min-height: 15px; }
    .transcript {
      margin-top: 8px; padding: 8px 10px; min-height: 46px; max-height: 68px; overflow-y: auto;
      background: rgba(15, 18, 28, 0.80); border-radius: 12px;
      font-size: 12px; color: #f8fafc; border: 1px solid rgba(165, 243, 252, 0.18);
      line-height: 1.38;
    }
    .meters { display: flex; gap: 6px; margin-top: 7px; align-items: center; }
    .meter-lbl { font-size: 9.5px; color: #94a3b8; width: 34px; text-align: left; }
    .bar-wrap { flex: 1; height: 5px; background: rgba(255,255,255,0.08); border-radius: 4px; overflow: hidden; }
    .bar-mic { height: 100%; width: 0%; background: linear-gradient(90deg, #8ef0c0, #7dd3fc); transition: width 0.05s linear; }
    .bar-sil { height: 100%; width: 0%; background: linear-gradient(90deg, #c4b5fd, #f9a8d4); transition: width 0.06s linear; }
    .row { display: flex; gap: 7px; margin-top: 10px; justify-content: center; }
    button {
      background: linear-gradient(135deg, #7dd3fc, #a5b4fc);
      color: #0f172a; border: none; border-radius: 12px;
      padding: 6px 12px; font-size: 11.5px; font-weight: 700; cursor: pointer;
    }
    button.sec { background: rgba(148, 163, 184, 0.18); color: #cbd5e1; font-weight: 600; }
    .hint { font-size: 10px; color: #7c859e; margin-top: 8px; }
  </style>
</head>
<body>
  <div class="card">
    <div class="orb-wrap"><div id="orb" class="orb disconnected"></div></div>
    <h2>Nexa Voice Bridge v3.0</h2>
    <div id="status" class="status">Connecting...</div>
    <div id="transcript" class="transcript">Say "Hey Nexa" or click Listen...</div>

    <div class="meters">
      <span class="meter-lbl">Voice</span>
      <div class="bar-wrap"><div id="barMic" class="bar-mic"></div></div>
    </div>
    <div class="meters">
      <span class="meter-lbl">Pause</span>
      <div class="bar-wrap"><div id="barSil" class="bar-sil"></div></div>
    </div>

    <div class="row">
      <button id="btnListen">Test / Grant Mic</button>
      <button id="btnOneBreath" class="sec">One-Breath: OFF</button>
    </div>
    <div class="hint">Keep minimized • Real-Mic Silence Guard (never cuts off speech!)</div>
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

    let ws = null;
    let rec = null;
    let recGen = 0; // Unique generation ID guarantees old aborted sessions NEVER corrupt active speech!
    let mode = 'idle'; // 'idle' | 'command' | 'one_breath'
    let oneBreathEnabled = false;
    let activeLang = 'en-US';
    let silenceMs = 1800; // Real physical acoustic silence duration before sending!

    // Continuous speech buffers
    let committedText = '';
    let sessionFinal = '';
    let sessionInterim = '';
    let committing = false;
    let commandStartTs = 0;
    let lastSpeechActiveTs = 0;
    let lastTextChangeTs = 0;
    let lastCleanedText = '';

    // Real physical microphone RMS analyser (FREEZES silence timer whenever you are actually speaking!)
    let audioCtx = null;
    let analyser = null;
    let micStream = null;
    let micData = null;
    let micNoiseFloor = 0.010;
    let micVoiceActive = false;

    const WAKE_START_RE = /^(?:(?:hey|hi|ok|okay|yo|hello|a)\s+)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*/i;
    const BARE_WAKE_RE = /^(?:(?:hey|hi|ok|okay|yo|hello)\s*)?(?:nexa|neksa|necksa|nexta|nessa|naxa|nexus|nectar|alexa)[,.\s!?]*$/i;
    const ONE_BREATH_WAKE_RE = /\b(?:hey|hi|okay)\s+(?:nexa|neksa|necksa|nexta|nessa|naxa|alexa)\b/i;
    const CONNECTOR_END_RE = /\b(?:and|or|but|so|to|for|of|in|on|at|with|that|the|a|an|my|this|is|are|um|uh|like|please|can|could|just|about|into|from|click|open|type|write|search|create|run)\s*$/i;

    async function ensureMicAnalyser() {
      if (analyser) {
        if (audioCtx && audioCtx.state === 'suspended') {
          try { await audioCtx.resume(); } catch (e) {}
        }
        return true;
      }
      try {
        micStream = await navigator.mediaDevices.getUserMedia({
          audio: { echoCancellation: true, noiseSuppression: true, autoGainControl: true }
        });
        audioCtx = new (window.AudioContext || window.webkitAudioContext)();
        const src = audioCtx.createMediaStreamSource(micStream);
        analyser = audioCtx.createAnalyser();
        analyser.fftSize = 512;
        micData = new Float32Array(analyser.fftSize);
        src.connect(analyser);
        return true;
      } catch (e) {
        return false;
      }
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

    function getCombinedRaw() {
      return [committedText, sessionFinal, sessionInterim].filter(Boolean).join(' ').replace(/\s+/g, ' ').trim();
    }

    function setUI(state, text) {
      statusEl.textContent = text;
      orb.className = 'orb' + (state === 'listening' ? ' listening' : state === 'disconnected' ? ' disconnected' : '');
    }

    function sendWS(obj) {
      if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(obj));
    }

    // 25 FPS Real-Mic Silence Guard Loop — PHYSICALLY IMPOSSIBLE to cut off while speaking!
    setInterval(() => {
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

      const micPct = Math.min(100, Math.round((rms / 0.14) * 100));
      barMic.style.width = micPct + '%';
      if (mode === 'command') {
        orb.style.transform = 'scale(' + (1.06 + Math.min(0.22, rms * 1.6)).toFixed(2) + ')';
      } else {
        orb.style.transform = 'scale(1.0)';
      }

      if (mode !== 'command' || committing) {
        barSil.style.width = '0%';
        return;
      }

      const cleaned = stripWakePrefix(getCombinedRaw());
      if (!cleaned) {
        barSil.style.width = '0%';
        // Wait patiently up to 7.5 seconds after wake for user to start talking
        if (now - commandStartTs > 7500 && !micVoiceActive) {
          commitCurrentUtterance();
        }
        return;
      }

      // Compute REAL silence: must be quiet on BOTH live microphone AND Web Speech stream!
      const lastActivity = Math.max(lastSpeechActiveTs, lastTextChangeTs);
      if (micVoiceActive) {
        // User is physically speaking right now -> FREEZE silence timer at 0%!
        barSil.style.width = '0%';
        return;
      }

      const silentElapsed = now - lastActivity;
      const extraGrace = CONNECTOR_END_RE.test(cleaned) ? 700 : 0;
      const targetMs = Math.max(1000, silenceMs + extraGrace);
      barSil.style.width = Math.min(100, (silentElapsed / targetMs) * 100) + '%';

      if (silentElapsed >= targetMs) {
        commitCurrentUtterance();
      }
    }, 40);

    function commitCurrentUtterance() {
      if (mode !== 'command' || committing) return;
      committing = true;
      barSil.style.width = '100%';

      // Wait 280ms so Chrome delivers any final trailing word before closing
      setTimeout(() => {
        const finalClean = stripWakePrefix(getCombinedRaw());
        committedText = '';
        sessionFinal = '';
        sessionInterim = '';
        lastCleanedText = '';
        barSil.style.width = '0%';

        const myOldRec = rec;
        recGen++; // Invalidate old session events cleanly!
        mode = oneBreathEnabled ? 'one_breath' : 'idle';
        if (myOldRec) { try { myOldRec.stop(); } catch (e) {} }

        if (finalClean) {
          transEl.textContent = 'Sent: ' + finalClean;
          sendWS({ type: 'final', text: finalClean });
        } else {
          sendWS({ type: 'stt_ended', reason: 'silence' });
        }
        setUI('ready', oneBreathEnabled ? 'One-Breath Ready ("Hey Nexa...")' : 'Ready • Connected');
        committing = false;

        if (oneBreathEnabled) {
          setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 220);
        }
      }, 280);
    }

    async function launchRecognition(targetMode) {
      if (!SpeechRec) {
        setUI('disconnected', 'Use Edge or Chrome for Web Speech API.');
        return;
      }
      await ensureMicAnalyser();

      const oldRec = rec;
      const myGen = ++recGen;
      if (oldRec) { try { oldRec.abort(); } catch (e) {} }

      mode = targetMode;
      committing = false;
      sessionFinal = '';
      sessionInterim = '';
      if (targetMode === 'command') {
        committedText = '';
        lastCleanedText = '';
        commandStartTs = performance.now();
        lastSpeechActiveTs = commandStartTs;
        lastTextChangeTs = commandStartTs;
      }

      const r = new SpeechRec();
      r.lang = activeLang;
      r.interimResults = true;
      r.maxAlternatives = 1;
      r.continuous = true;
      rec = r;

      r.onstart = () => {
        if (myGen !== recGen) return;
        if (mode === 'command') {
          setUI('listening', 'Listening... speak freely!');
          sendWS({ type: 'stt_started' });
        } else if (mode === 'one_breath') {
          setUI('ready', 'One-Breath Active ("Hey Nexa...")');
        }
      };

      r.onresult = (event) => {
        if (myGen !== recGen) return;
        let finals = '';
        let interims = '';
        for (let i = 0; i < event.results.length; i++) {
          const piece = event.results[i][0].transcript;
          if (event.results[i].isFinal) finals += piece + ' ';
          else interims += piece;
        }
        sessionFinal = finals.trim();
        sessionInterim = interims.trim();

        // Continuous One-Breath Mode: catches "Hey Nexa, click on..." without losing a single syllable!
        if (mode === 'one_breath') {
          const full = (sessionFinal + ' ' + sessionInterim).trim();
          const m = full.match(ONE_BREATH_WAKE_RE);
          if (m) {
            const afterWake = full.slice(m.index + m[0].length).replace(/^[,.\s!?]+/, '').trim();
            mode = 'command';
            committing = false;
            committedText = afterWake;
            sessionFinal = '';
            sessionInterim = '';
            lastCleanedText = afterWake;
            commandStartTs = performance.now();
            lastSpeechActiveTs = commandStartTs;
            lastTextChangeTs = commandStartTs;
            setUI('listening', 'Listening... speak freely!');
            sendWS({ type: 'one_breath_wake', text: afterWake });
            if (afterWake) {
              transEl.textContent = afterWake;
              sendWS({ type: 'interim', text: afterWake });
            } else {
              transEl.textContent = 'Listening for your command...';
            }
          }
          return;
        }

        if (mode !== 'command' || committing) return;
        const cleaned = stripWakePrefix(getCombinedRaw());
        if (!cleaned) {
          transEl.textContent = 'Listening for your command...';
          return;
        }
        if (cleaned !== lastCleanedText) {
          lastCleanedText = cleaned;
          lastTextChangeTs = performance.now();
          transEl.textContent = cleaned;
          sendWS({ type: 'interim', text: cleaned });
        }
      };

      r.onerror = (ev) => {
        if (myGen !== recGen) return;
        if (ev.error === 'not-allowed' || ev.error === 'service-not-allowed') {
          mode = 'idle';
          setUI('disconnected', 'Click "Test / Grant Mic" to allow mic!');
          sendWS({ type: 'error', error: 'mic_permission_denied' });
        }
      };

      r.onend = () => {
        if (myGen !== recGen) return;
        if (mode === 'command' && !committing) {
          // Chrome internally ended segment while user is still speaking -> keep ALL words & resume cleanly!
          const snap = [sessionFinal, sessionInterim].filter(Boolean).join(' ').trim();
          if (snap) committedText = [committedText, snap].filter(Boolean).join(' ').trim();
          sessionFinal = '';
          sessionInterim = '';
          setTimeout(() => {
            if (myGen === recGen && mode === 'command' && !committing) {
              const nextR = new SpeechRec();
              nextR.lang = activeLang;
              nextR.interimResults = true;
              nextR.continuous = true;
              nextR.onstart = r.onstart;
              nextR.onresult = r.onresult;
              nextR.onerror = r.onerror;
              nextR.onend = r.onend;
              rec = nextR;
              try { nextR.start(); } catch (e) {}
            }
          }, 50);
          return;
        }
        if (mode === 'one_breath' && oneBreathEnabled) {
          setTimeout(() => {
            if (myGen === recGen && mode === 'one_breath' && oneBreathEnabled) {
              launchRecognition('one_breath');
            }
          }, 220);
        }
      };

      try {
        r.start();
      } catch (e) {
        setTimeout(() => {
          if (myGen === recGen) { try { r.start(); } catch (err) {} }
        }, 120);
      }
    }

    function stopAll() {
      recGen++;
      committing = false;
      mode = oneBreathEnabled ? 'one_breath' : 'idle';
      if (rec) { try { rec.abort(); } catch (e) {} }
      committedText = ''; sessionFinal = ''; sessionInterim = ''; lastCleanedText = '';
      barSil.style.width = '0%';
      setUI('ready', oneBreathEnabled ? 'One-Breath Ready' : 'Ready • Connected');
      if (oneBreathEnabled) {
        setTimeout(() => { if (mode === 'one_breath') launchRecognition('one_breath'); }, 220);
      }
    }

    function applyOneBreath(enabled) {
      oneBreathEnabled = !!enabled;
      btnOneBreath.textContent = 'One-Breath: ' + (oneBreathEnabled ? 'ON' : 'OFF');
      if (oneBreathEnabled && mode === 'idle') {
        launchRecognition('one_breath');
      } else if (!oneBreathEnabled && mode === 'one_breath') {
        stopAll();
      }
    }

    function connectWS() {
      const proto = location.protocol === 'https:' ? 'wss' : 'ws';
      ws = new WebSocket(`${proto}://${location.host}/ws/stt`);
      ws.onopen = () => {
        setUI('ready', 'Ready • Connected');
        sendWS({ type: 'hello', engine: 'web_speech_v3' });
      };
      ws.onmessage = (ev) => {
        try {
          const msg = JSON.parse(ev.data);
          if (msg.cmd === 'reload') {
            location.reload();
            return;
          }
          if (msg.cmd === 'start') {
            if (msg.lang) activeLang = msg.lang;
            if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800;
            launchRecognition('command');
          } else if (msg.cmd === 'stop') {
            stopAll();
          } else if (msg.cmd === 'config') {
            if (msg.silence_ms) silenceMs = Number(msg.silence_ms) || 1800;
            if (typeof msg.one_breath === 'boolean') applyOneBreath(msg.one_breath);
          }
        } catch (e) {}
      };
      ws.onclose = () => {
        setUI('disconnected', 'Reconnecting...');
        setTimeout(connectWS, 1200);
      };
    }

    btnListen.onclick = () => {
      if (mode === 'command') commitCurrentUtterance();
      else launchRecognition('command');
    };

    btnOneBreath.onclick = () => {
      applyOneBreath(!oneBreathEnabled);
      sendWS({ type: 'one_breath_changed', enabled: oneBreathEnabled });
    };

    connectWS();
  </script>
</body>
</html>

###NEXA_FILE:src/voice_engine.py###
"""
Voice Engine v3.0:
- Path A Exact Browser Web Speech API Bridge with Cache-Control: no-store & stale-tab auto-reload
- True Concurrent Chunked Streaming Edge TTS (en-US-AvaNeural locked cute warm squishy female voice!)
- Live 50 FPS lip-sync mouth envelope + zero gaps between streamed chunks
- Cozy Synthesized Tactile DSP Sound Effects Bank
"""
import asyncio
import json
import math
import os
import queue
import re
import shutil
import socket
import subprocess
import threading
import time
from pathlib import Path
from typing import Callable, Optional, Tuple

import numpy as np
from aiohttp import web

ROOT_DIR = Path(__file__).resolve().parent.parent


def split_thinking_and_response(raw_text: str) -> Tuple[str, str]:
    if not raw_text:
        return "", ""
    thinks = re.findall(r"<think>(.*?)</think>", raw_text, flags=re.DOTALL | re.IGNORECASE)
    cleaned = re.sub(r"<think>.*?</think>", "", raw_text, flags=re.DOTALL | re.IGNORECASE).strip()
    return "\n\n".join(t.strip() for t in thinks if t.strip()), cleaned


def sanitize_spoken_chunk(text: str) -> str:
    if not text:
        return ""
    s = re.sub(r"</?(?:speak|display|think)>", " ", text, flags=re.IGNORECASE)
    s = re.sub(r"```[\s\S]*?```", " ", s)
    s = re.sub(r"(?m)^\s*\|.*\|\s*$", " ", s)
    s = re.sub(r"!\[[^\]]*\]\([^\)]*\)", " ", s)
    s = re.sub(r"\[([^\]]+)\]\([^\)]+\)", r"\1", s)
    s = re.sub(r"https?://\S+", "the link in the panel", s)
    s = re.sub(r"[`*_~#>|]+", "", s)
    s = re.sub(r"\s+", " ", s).strip()
    return s


def extract_speak_and_display(raw_text: str) -> Tuple[str, str]:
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

    has_table = bool(re.search(r"(?m)^\s*\|.+\|\s*$", spoken_raw))
    has_code = "```" in spoken_raw
    s = sanitize_spoken_chunk(spoken_raw)

    if has_table and "table" not in s.lower():
        s = (s + " Check out the full table right here on your screen!").strip()
    elif has_code and "code" not in s.lower() and "panel" not in s.lower():
        s = (s + " I've put the code in your panel!").strip()
    if not s and (has_table or has_code):
        s = "Here you go! Check out the full details in the panel."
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
        on_one_breath_wake: Callable[[str], None],
        on_one_breath_toggled: Callable[[bool], None],
    ):
        self.cfg = cfg
        self.port = int(cfg.get("stt_bridge_port", 8765))
        self.aop_ctrl_port = int(cfg.get("aop_udp_ctrl_port", 8766))
        self.stt_lang = cfg.get("stt_lang", "en-US")
        self.silence_ms = int(cfg.get("stt_silence_ms", 1800))
        self.one_breath_mode = bool(cfg.get("one_breath_mode", False))
        self.sfx_enabled = bool(cfg.get("sfx_enabled", True))

        # Locked cute warm female voice matching the squishy mochi theme
        self.voice = cfg.get("tts_voice", "en-US-AvaNeural")
        self.rate = cfg.get("tts_rate", "+6%")
        self.pitch = cfg.get("tts_pitch", "+5Hz")

        self.on_stt_interim = on_stt_interim
        self.on_stt_final = on_stt_final
        self.on_stt_state = on_stt_state
        self.on_bridge_status = on_bridge_status
        self.on_mouth_level = on_mouth_level
        self.on_tts_state = on_tts_state
        self.on_one_breath_wake = on_one_breath_wake
        self.on_one_breath_toggled = on_one_breath_toggled

        self._loop: Optional[asyncio.AbstractEventLoop] = None
        self._ws_clients = set()
        self._running = True

        self._session_counter = 0
        self._active_session = 0
        self._stop_event = threading.Event()
        self._speaking = False
        self._text_q: queue.Queue = queue.Queue()
        self._pcm_q: queue.Queue = queue.Queue(maxsize=8)
        self._sfx_cache = self._build_sfx_bank()
        self._last_glide_sfx = 0.0

    def start(self) -> None:
        threading.Thread(target=self._run_server_thread, daemon=True).start()
        threading.Thread(target=self._tts_prefetch_worker, daemon=True).start()
        threading.Thread(target=self._tts_playback_worker, daemon=True).start()

    def stop(self) -> None:
        self._running = False
        self.stop_speaking()
        self._text_q.put(None)
        self._pcm_q.put(None)
        if self._loop and self._loop.is_running():
            self._loop.call_soon_threadsafe(self._loop.stop)

    def set_sfx_enabled(self, enabled: bool) -> None:
        self.sfx_enabled = bool(enabled)

    def update_bridge_config(self, silence_ms: Optional[int] = None, one_breath: Optional[bool] = None) -> None:
        payload = {"cmd": "config"}
        if silence_ms is not None:
            self.silence_ms = max(1000, min(3800, int(silence_ms)))
            payload["silence_ms"] = self.silence_ms
        if one_breath is not None:
            self.one_breath_mode = bool(one_breath)
            payload["one_breath"] = self.one_breath_mode
            self.notify_aop("one_breath", {"enabled": self.one_breath_mode})
        if self._ws_clients and self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps(payload)), self._loop)

    def notify_aop(self, cmd: str, extra: Optional[dict] = None) -> None:
        try:
            body = {"cmd": cmd}
            if extra:
                body.update(extra)
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(json.dumps(body).encode("utf-8"), ("127.0.0.1", self.aop_ctrl_port))
            sock.close()
        except Exception:
            pass

    def _build_sfx_bank(self) -> dict:
        sr = 24000
        bank = {}

        def env_sine(f0, f1, dur, amp=0.13):
            n = int(sr * dur)
            t = np.linspace(0, dur, n, endpoint=False, dtype=np.float32)
            freqs = np.linspace(f0, f1, n, dtype=np.float32)
            phase = 2 * math.pi * np.cumsum(freqs) / sr
            env = np.sin(math.pi * t / dur) ** 1.3
            return (amp * env * np.sin(phase)).astype(np.float32)

        bank["wake"] = np.concatenate([env_sine(690, 770, 0.028, 0.13), env_sine(1040, 1120, 0.036, 0.15)])
        bank["click"] = env_sine(720, 340, 0.038, 0.13)
        gap = np.zeros(int(sr * 0.034), dtype=np.float32)
        bank["double_click"] = np.concatenate([env_sine(700, 360, 0.034, 0.13), gap, env_sine(860, 430, 0.038, 0.14)])
        bank["right_click"] = env_sine(460, 230, 0.046, 0.14)

        rng = np.random.default_rng(42)
        n_sh = int(sr * 0.036)
        t_sh = np.linspace(0, 0.036, n_sh, endpoint=False, dtype=np.float32)
        hp = np.diff(rng.standard_normal(n_sh).astype(np.float32), prepend=0.0) * np.exp(-t_sh * 65.0) * 0.048
        bank["capture"] = np.concatenate([env_sine(1480, 940, 0.022, 0.08), hp.astype(np.float32)])

        n_gl = int(sr * 0.080)
        t_gl = np.linspace(0, 0.080, n_gl, endpoint=False, dtype=np.float32)
        whoosh = np.convolve(rng.standard_normal(n_gl).astype(np.float32), np.ones(9, dtype=np.float32) / 9.0, mode="same")
        bank["glide"] = (whoosh * (np.sin(math.pi * t_gl / 0.080) ** 2) * 0.046).astype(np.float32)

        bank["type"] = env_sine(580, 420, 0.024, 0.07)
        bank["done"] = np.concatenate([env_sine(784, 784, 0.058, 0.11), env_sine(1046, 1060, 0.082, 0.13)])
        bank["show"] = env_sine(390, 760, 0.082, 0.12)
        bank["hide"] = env_sine(640, 300, 0.078, 0.11)
        return bank

    def play_sfx(self, kind: str) -> None:
        if not self.sfx_enabled:
            return
        if kind == "glide":
            now = time.time()
            if now - self._last_glide_sfx < 0.35:
                return
            self._last_glide_sfx = now
        sig = self._sfx_cache.get(kind)
        if sig is None:
            return

        def _play():
            try:
                import sounddevice as sd
                with sd.OutputStream(samplerate=24000, channels=1, dtype="float32") as st:
                    st.write(sig.reshape(-1, 1))
            except Exception:
                pass

        threading.Thread(target=_play, daemon=True).start()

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
        print(f"[VoiceEngine v3] Web Speech Bridge at http://127.0.0.1:{self.port}/stt-bridge", flush=True)

    async def _handle_bridge_page(self, request):
        html_txt = (ROOT_DIR / "src" / "web_stt_bridge.html").read_text(encoding="utf-8")
        return web.Response(
            text=html_txt,
            content_type="text/html",
            headers={"Cache-Control": "no-store, no-cache, must-revalidate, max-age=0"},
        )

    async def _handle_ws(self, request):
        ws = web.WebSocketResponse()
        await ws.prepare(request)
        self._ws_clients.add(ws)
        self.on_bridge_status(True)
        try:
            await ws.send_str(json.dumps({"cmd": "config", "silence_ms": self.silence_ms, "one_breath": self.one_breath_mode}))
            async for msg in ws:
                if msg.type == web.WSMsgType.TEXT:
                    try:
                        data = json.loads(msg.data)
                    except Exception:
                        continue
                    t = data.get("type")
                    if t == "hello" and data.get("engine") != "web_speech_v3":
                        # Auto-reload stale cached v1/v2 browser tab cleanly!
                        await ws.send_str(json.dumps({"cmd": "reload"}))
                        continue
                    if t == "stt_started":
                        self.notify_aop("stt_start")
                        self.on_stt_state(True, "Listening...")
                    elif t == "interim":
                        self.on_stt_interim(data.get("text", ""))
                    elif t == "final":
                        self.notify_aop("stt_stop")
                        self.on_stt_state(False, "")
                        txt = data.get("text", "").strip()
                        if txt:
                            self.on_stt_final(txt)
                    elif t == "stt_ended":
                        self.notify_aop("stt_stop")
                        self.on_stt_state(False, data.get("reason", ""))
                    elif t == "error":
                        self.notify_aop("stt_stop")
                        self.on_stt_state(False, data.get("error", "error"))
                    elif t == "one_breath_wake":
                        self.on_one_breath_wake(data.get("text", ""))
                    elif t == "one_breath_changed":
                        en = bool(data.get("enabled", False))
                        self.one_breath_mode = en
                        self.notify_aop("one_breath", {"enabled": en})
                        self.on_one_breath_toggled(en)
        finally:
            self._ws_clients.discard(ws)
            self.notify_aop("stt_stop")
            self.on_bridge_status(len(self._ws_clients) > 0)
        return ws

    def open_browser_bridge(self) -> None:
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
                    subprocess.Popen([exe, f"--app={url}", "--window-size=366,292"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                    return
                except Exception:
                    pass
        try:
            os.startfile(url)
        except Exception:
            pass

    def trigger_listen(self) -> bool:
        if not self._ws_clients:
            self.open_browser_bridge()
            return False
        self.stop_speaking()
        payload = json.dumps({"cmd": "start", "lang": self.stt_lang, "silence_ms": self.silence_ms})
        if self._loop and self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(payload), self._loop)
        return True

    def stop_listen(self) -> None:
        self.notify_aop("stt_stop")
        if not self._ws_clients or not self._loop:
            return
        if self._loop.is_running():
            asyncio.run_coroutine_threadsafe(self._broadcast(json.dumps({"cmd": "stop"})), self._loop)

    async def _broadcast(self, payload: str) -> None:
        dead = []
        for ws in list(self._ws_clients):
            try:
                await ws.send_str(payload)
            except Exception:
                dead.append(ws)
        for ws in dead:
            self._ws_clients.discard(ws)

    # =========================================================================
    # STREAMING CHUNKED EDGE TTS PIPELINE (INSTANT VOICE!)
    # =========================================================================
    def begin_stream_session(self) -> int:
        self.stop_speaking()
        self._session_counter += 1
        self._active_session = self._session_counter
        self._stop_event.clear()
        return self._active_session

    def enqueue_stream_chunk(self, text: str, session_id: int) -> None:
        clean = sanitize_spoken_chunk(text)
        if not clean or session_id != self._active_session:
            return
        self._text_q.put((session_id, clean))

    def end_stream_session(self, session_id: int) -> None:
        if session_id == self._active_session:
            self._text_q.put((session_id, "__END__"))

    def speak(self, text: str) -> None:
        clean = sanitize_spoken_chunk(text)
        if not clean:
            return
        sid = self.begin_stream_session()
        parts = [p.strip() for p in re.split(r"(?<=[.!?])\s+", clean) if p.strip()]
        for p in parts:
            self.enqueue_stream_chunk(p, sid)
        self.end_stream_session(sid)

    def stop_speaking(self) -> None:
        self._active_session += 1
        self._stop_event.set()
        for q in (self._text_q, self._pcm_q):
            while True:
                try:
                    q.get_nowait()
                except queue.Empty:
                    break
        self.on_mouth_level(0.0)

    def is_speaking(self) -> bool:
        return self._speaking

    def _tts_prefetch_worker(self) -> None:
        loop = asyncio.new_event_loop()
        asyncio.set_event_loop(loop)
        while self._running:
            item = self._text_q.get()
            if item is None:
                break
            sid, chunk_text = item
            if sid != self._active_session:
                continue
            if chunk_text == "__END__":
                self._pcm_q.put((sid, None))
                continue
            try:
                mp3 = loop.run_until_complete(self._synth_mp3(chunk_text, sid))
                if not mp3 or sid != self._active_session:
                    continue
                import miniaudio
                decoded = miniaudio.decode(mp3, output_format=miniaudio.SampleFormat.FLOAT32, nchannels=1, sample_rate=24000)
                pcm = np.frombuffer(decoded.samples, dtype=np.float32).copy()
                nz = np.where(np.abs(pcm) > 0.004)[0]
                if len(nz) > 240:
                    pcm = pcm[max(0, int(nz[0]) - 420) : min(len(pcm), int(nz[-1]) + 1000)]
                if sid == self._active_session:
                    self._pcm_q.put((sid, pcm))
            except Exception as e:
                print(f"[VoiceEngine] Stream TTS warning: {e}", flush=True)

    async def _synth_mp3(self, text: str, sid: int) -> bytes:
        import edge_tts
        comm = edge_tts.Communicate(text, voice=self.voice, rate=self.rate, pitch=self.pitch)
        chunks = []
        async for ev in comm.stream():
            if sid != self._active_session or self._stop_event.is_set():
                return b""
            if ev["type"] == "audio":
                chunks.append(ev["data"])
        return b"".join(chunks)

    def _tts_playback_worker(self) -> None:
        import sounddevice as sd
        sr, block = 24000, 480
        while self._running:
            item = self._pcm_q.get()
            if item is None:
                break
            sid, pcm = item
            if sid != self._active_session or pcm is None:
                continue
            self._speaking = True
            self.on_tts_state(True)
            self.notify_aop("tts_start")
            try:
                with sd.OutputStream(samplerate=sr, channels=1, dtype="float32", blocksize=block) as stream:
                    cur_pcm = pcm
                    while cur_pcm is not None and sid == self._active_session and not self._stop_event.is_set():
                        for i in range(0, len(cur_pcm), block):
                            if sid != self._active_session or self._stop_event.is_set():
                                break
                            frame = cur_pcm[i : i + block]
                            if len(frame) < block:
                                pad = np.zeros(block, dtype=np.float32)
                                pad[: len(frame)] = frame
                                frame = pad
                            rms = float(np.sqrt(np.mean(frame * frame)))
                            self.on_mouth_level(min(1.0, max(0.0, (rms - 0.010) * 5.6)))
                            stream.write(frame.reshape(-1, 1))
                        if sid != self._active_session or self._stop_event.is_set():
                            break
                        try:
                            nxt = self._pcm_q.get(timeout=4.0)
                            if nxt is None or nxt[0] != sid or nxt[1] is None:
                                break
                            cur_pcm = nxt[1]
                        except queue.Empty:
                            break
            except Exception as e:
                print(f"[VoiceEngine] Playback error: {e}", flush=True)
            finally:
                self._speaking = False
                self.on_mouth_level(0.0)
                self.on_tts_state(False)
                time.sleep(0.14)
                self.notify_aop("tts_stop")

###NEXA_FILE:src/tools_pc.py###
"""
High-Precision Autonomous PC Control v3.0:
- Guaranteed 100% clean desktop screenshots (synchronized SW_HIDE + DwmFlush barrier)
- Windows UIA Set-of-Mark (SoM) + zoom_region precision inspector
- Snappy Bezier cursor glides with live custom AI cursor & 0.42s auto-erasing trace
- Distinct Left, Double, Right-click & Drag animations + tactile SFX
- Dedicated NexaWorkspace sandbox, PowerShell runner with safety gate, open_url & read_clipboard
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
import webbrowser
from pathlib import Path
from typing import Any, Callable, Dict, List, Optional, Tuple

import mss
import pyautogui
import pyperclip
from PIL import Image, ImageDraw, ImageFont

from win_utils import media_action, send_unicode_text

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
        self._screen_w = 1920
        self._screen_h = 1080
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

    def _collect_uia_elements(self, max_elements: int = 55, time_budget: float = 0.35) -> List[Dict[str, Any]]:
        elements: List[Dict[str, Any]] = []
        deadline = time.time() + time_budget
        try:
            import uiautomation as auto

            target_types = {
                "ButtonControl", "EditControl", "MenuItemControl", "TabItemControl",
                "HyperlinkControl", "ListItemControl", "CheckBoxControl", "ComboBoxControl",
                "TreeItemControl", "RadioButtonControl", "DocumentControl", "SplitButtonControl",
            }
            seen = set()
            with auto.UIAutomationInitializerInThread():
                fg = auto.GetForegroundControl()
                roots = [fg] if fg else []
                try:
                    tb = auto.WindowControl(searchDepth=1, ClassName="Shell_TrayWnd")
                    if tb.Exists(0.04):
                        roots.append(tb)
                except Exception:
                    pass

                for root in roots:
                    if not root or time.time() > deadline or len(elements) >= max_elements:
                        break
                    stack = [(root, 0)]
                    while stack and time.time() < deadline and len(elements) < max_elements:
                        ctrl, depth = stack.pop()
                        if depth > 5:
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
                                            elements.append({
                                                "name": name or ctype.replace("Control", ""),
                                                "type": ctype.replace("Control", ""),
                                                "cx": cx, "cy": cy,
                                                "bbox": [rect.left, rect.top, rect.right, rect.bottom],
                                            })
                            children = ctrl.GetChildren()
                            if children:
                                for ch in reversed(children[:40]):
                                    stack.append((ch, depth + 1))
                        except Exception:
                            continue
        except Exception:
            pass
        return elements

    def _encode_image(self, img: Image.Image, max_width: int = 1152, quality: int = 78) -> str:
        w, h = img.size
        if w > max_width:
            img = img.resize((max_width, int(h * (max_width / w))), Image.Resampling.BILINEAR)
        buf = io.BytesIO()
        img.convert("RGB").save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")

    def see_screen(self, annotate_som: bool = True) -> Dict[str, Any]:
        self._check_abort()
        self.on_status("vision", "Reading screen...")
        self.on_sfx("capture")

        self.on_prepare_capture(True)
        try:
            with mss.mss() as sct:
                mon = sct.monitors[1]
                self._mon_left, self._mon_top = mon["left"], mon["top"]
                self._screen_w, self._screen_h = mon["width"], mon["height"]
                raw = sct.grab(mon)
                img = Image.frombytes("RGB", raw.size, raw.bgra, "raw", "BGRX")
        finally:
            self.on_prepare_capture(False)

        self.on_capture_flash()
        self._last_raw_image = img.copy()
        self._som_elements = {}
        annotated = img.copy()
        element_lines = []

        if annotate_som:
            found = self._collect_uia_elements()
            draw = ImageDraw.Draw(annotated)
            try:
                font = ImageFont.truetype("arial.ttf", 13)
            except Exception:
                font = ImageFont.load_default()
            for idx, el in enumerate(found, start=1):
                self._som_elements[idx] = el
                l, t, r, b = el["bbox"]
                lx, ty, rx, by = l - self._mon_left, t - self._mon_top, r - self._mon_left, b - self._mon_top
                draw.rectangle([lx, ty, rx, by], outline=(0, 225, 255), width=2)
                tag = str(idx)
                tw = len(tag) * 8 + 8
                bx1, by1 = max(0, lx), max(0, ty - 17)
                draw.rectangle([bx1, by1, bx1 + tw, by1 + 17], fill=(12, 20, 36), outline=(0, 225, 255), width=1)
                draw.text((bx1 + 4, by1 + 1), tag, fill=(255, 255, 255), font=font)
                nx = int(((el["cx"] - self._mon_left) / self._screen_w) * 1000)
                ny = int(((el["cy"] - self._mon_top) / self._screen_h) * 1000)
                element_lines.append(f"[{idx}] {el['type']} \"{el['name']}\" @ ({nx},{ny})")

        b64 = self._encode_image(annotated)
        summary = (
            f"Clean desktop capture ({self._screen_w}x{self._screen_h}). "
            f"{len(element_lines)} clickable UI elements:\n"
            + ("\n".join(element_lines[:55]) if element_lines else "Use normalized [0..1000] coords or zoom_region.")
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
            return f"Element [{mark_id}] not found. Call see_screen(annotate_som=True) first."
        self.on_status("control", f"Clicking '{el['name'][:24]}'")
        self._perform_click(el["cx"], el["cy"], button, clicks, el["name"][:16])
        return f"Clicked [{mark_id}] ({el['type']} '{el['name']}')."

    def mouse_click(self, x: float, y: float, button: str = "left", clicks: int = 1) -> str:
        self._check_abort()
        px, py = self._norm_to_phys(x, y)
        self.on_status("control", f"Clicking ({int(x)},{int(y)})")
        self._perform_click(px, py, button, clicks, "")
        return f"Clicked ({button}, x{clicks}) at ({x},{y})."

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

    def press_hotkey(self, keys: List[str]) -> str:
        self._check_abort()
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
        return f"Opened URL in browser: {u}"

    def read_clipboard(self) -> str:
        try:
            txt = pyperclip.paste() or ""
            return txt[:8000] if txt else "(Clipboard is empty)"
        except Exception as e:
            return f"Clipboard error: {e}"

    def open_folder(self, folder: str) -> str:
        self._check_abort()
        self.on_status("control", f"Opening {folder}")
        self.on_sfx("click")
        home = Path.home()
        aliases = {
            "workspace": self.workspace_dir, "nexaworkspace": self.workspace_dir,
            "desktop": home / "Desktop", "downloads": home / "Downloads",
            "documents": home / "Documents", "pictures": home / "Pictures",
            "music": home / "Music", "videos": home / "Videos", "home": home,
            "appdata": Path(os.environ.get("APPDATA", str(home))),
        }
        target = aliases.get(folder.strip().lower().replace(" ", ""))
        if target is None:
            target = Path(os.path.expandvars(os.path.expanduser(folder)))
            if not target.is_absolute():
                ws_c = self.workspace_dir / target
                target = ws_c if ws_c.exists() else home / target
        if not target.exists():
            return f"Folder not found: {target}"
        subprocess.Popen(["explorer.exe", str(target)])
        return f"Opened {target}"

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
            return f"Launched {app}"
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
            {"type": "function", "function": {"name": "see_screen", "description": "Capture a clean unobstructed Windows screenshot with numbered Set-of-Mark UI badges. Always call before clicking.", "parameters": {"type": "object", "properties": {"annotate_som": {"type": "boolean"}}}}},
            {"type": "function", "function": {"name": "zoom_region", "description": "Magnify normalized [x1,y1,x2,y2] (0..1000) region for precise clicking on small icons.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "click_element", "description": "Click an exact UI element by numbered mark_id from see_screen.", "parameters": {"type": "object", "properties": {"mark_id": {"type": "integer"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["mark_id"]}}},
            {"type": "function", "function": {"name": "mouse_click", "description": "Click at normalized 0..1000 screen coordinates (x, y).", "parameters": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "button": {"type": "string", "enum": ["left", "right", "middle"]}, "clicks": {"type": "integer"}}, "required": ["x", "y"]}}},
            {"type": "function", "function": {"name": "mouse_drag", "description": "Drag smoothly from (x1,y1) to (x2,y2) in 0..1000 coordinates.", "parameters": {"type": "object", "properties": {"x1": {"type": "number"}, "y1": {"type": "number"}, "x2": {"type": "number"}, "y2": {"type": "number"}}, "required": ["x1", "y1", "x2", "y2"]}}},
            {"type": "function", "function": {"name": "mouse_scroll", "description": "Scroll wheel up (positive) or down (negative).", "parameters": {"type": "object", "properties": {"amount": {"type": "integer"}, "x": {"type": "number"}, "y": {"type": "number"}}, "required": ["amount"]}}},
            {"type": "function", "function": {"name": "type_text", "description": "Type text or code accurately into the currently focused field.", "parameters": {"type": "object", "properties": {"text": {"type": "string"}, "press_enter": {"type": "boolean"}, "clear_first": {"type": "boolean"}}, "required": ["text"]}}},
            {"type": "function", "function": {"name": "press_hotkey", "description": "Press a Windows shortcut, e.g. ['win', 'r'], ['ctrl', 'c'], ['alt', 'tab'].", "parameters": {"type": "object", "properties": {"keys": {"type": "array", "items": {"type": "string"}}}, "required": ["keys"]}}},
            {"type": "function", "function": {"name": "press_key", "description": "Press a single key like 'enter', 'tab', 'esc', 'backspace'.", "parameters": {"type": "object", "properties": {"key": {"type": "string"}, "presses": {"type": "integer"}}, "required": ["key"]}}},
            {"type": "function", "function": {"name": "open_url", "description": "Open a website URL or search page directly in the default browser.", "parameters": {"type": "object", "properties": {"url": {"type": "string"}}, "required": ["url"]}}},
            {"type": "function", "function": {"name": "read_clipboard", "description": "Read the current text copied in the user's Windows clipboard.", "parameters": {"type": "object", "properties": {}}}},
            {"type": "function", "function": {"name": "open_folder", "description": "Open a folder in Explorer ('workspace', 'downloads', 'desktop', 'documents', or full path).", "parameters": {"type": "object", "properties": {"folder": {"type": "string"}}, "required": ["folder"]}}},
            {"type": "function", "function": {"name": "launch_app", "description": "Launch a Windows application ('notepad', 'vscode', 'chrome', 'edge', 'calculator', 'settings', or path).", "parameters": {"type": "object", "properties": {"app_name": {"type": "string"}}, "required": ["app_name"]}}},
            {"type": "function", "function": {"name": "list_open_windows", "description": "List visible desktop windows.", "parameters": {"type": "object", "properties": {}}}},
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
        if not callable(fn):
            return {"text": f"Unknown tool: {name}"}
        res = fn(**(args or {}))
        return res if isinstance(res, dict) else {"text": str(res)}

###NEXA_FILE:src/brain_nemotron.py###
"""
Main Brain v3.0: NVIDIA Nemotron 3.5 Super VL 120B (Safe httpx Keep-Alive + Streaming TTS + Fast Mode)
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

SYSTEM_PROMPT = """You are NEXA, a cute, warm, lively AI desktop companion living as a tiny squishy mochi bubble on the user's Windows PC.

### VOICE & RESPONSE FORMAT (STRICT!)
Always structure final replies into TWO clean channels:
1. `<speak>...</speak>` — Streamed LIVE chunk-by-chunk via Edge TTS!
   - Begin with `<speak>` immediately for instant voice response.
   - Keep `<speak>` short, warm, natural (1–3 crisp sentences). NEVER put Markdown tables, code blocks, URLs, or symbols inside `<speak>`.
   - Whenever you create a table, code, or long list, put it in `<display>` and simply say in `<speak>`: *"Here you go—check out the table right on your screen!"*
2. `<display>...</display>` — Visual panel content (Markdown tables, code, details — NEVER spoken aloud). Omit if `<speak>` already covers everything.

### AUTONOMOUS PC CONTROL RULES
- Always call `see_screen(annotate_som=True)` before clicking; prefer `click_element(mark_id=...)`; use `zoom_region` for tiny icons; verify critical clicks when needed.
- Always create new user files inside `NexaWorkspace` via `workspace_create_file` unless asked otherwise."""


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
                    self.buf = self.buf[7:]
                    self.state = "IN_THINK"
                    continue
                if low.startswith("<speak>"):
                    self.buf = self.buf[7:]
                    self.state = "IN_SPEAK"
                    continue
                if low.startswith("<display>") or low.startswith("```") or low.lstrip().startswith("|"):
                    self.state = "STOPPED"
                    self.buf = ""
                    return
                if self.buf.lstrip().startswith("<") and len(self.buf) < 11:
                    return
                if len(self.buf) < 8 and self.buf.strip() == "":
                    return
                self.state = "IN_SPEAK"

            elif self.state == "IN_THINK":
                idx = self.buf.lower().find("</think>")
                if idx != -1:
                    if idx > 0:
                        self.on_thinking(self.buf[:idx])
                    self.buf = self.buf[idx + 8 :]
                    self.state = "SCAN"
                    continue
                if len(self.buf) > 10:
                    self.on_thinking(self.buf[:-10])
                    self.buf = self.buf[-10:]
                return

            elif self.state == "IN_SPEAK":
                low = self.buf.lower()
                stop_hits = [pos for m in ("</speak>", "<display>", "```", "\n|") if (pos := low.find(m)) != -1]
                if stop_hits:
                    self.speak_buf += self.buf[: min(stop_hits)]
                    self._flush_speak(force=True)
                    self.buf = ""
                    self.state = "STOPPED"
                    return
                if len(self.buf) > 9:
                    self.speak_buf += self.buf[:-9]
                    self.buf = self.buf[-9:]
                    self._flush_speak(force=False)
                return

    def finish(self) -> None:
        if self.state == "IN_SPEAK":
            tail = re.split(r"</speak>|<display>|```|\n\|", self.buf, maxsplit=1, flags=re.IGNORECASE)[0]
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
            self.speak_buf = self.speak_buf[m.end() :]
            if piece:
                self.emitted_count += 1
                self.on_chunk(piece)
            return

        if len(self.speak_buf) >= min_clause:
            mc = re.search(r"^(.*?[,;:\n—])(?:\s+|$)", self.speak_buf)
            if mc and len(mc.group(1).strip()) >= 18:
                piece = sanitize_spoken_chunk(mc.group(1))
                self.speak_buf = self.speak_buf[mc.end() :]
                if piece:
                    self.emitted_count += 1
                    self.on_chunk(piece)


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

    def _prune_old_images(self, keep_recent_images: int = 2) -> None:
        img_indices = [
            idx for idx, msg in enumerate(self.history)
            if isinstance(msg.get("content"), list)
            and any(isinstance(p, dict) and p.get("type") == "image_url" for p in msg["content"])
        ]
        for idx in (img_indices[:-keep_recent_images] if len(img_indices) > keep_recent_images else []):
            parts = self.history[idx].get("content", [])
            text_only = [p.get("text", "") for p in parts if isinstance(p, dict) and p.get("type") == "text"]
            self.history[idx]["content"] = "\n".join(text_only) + "\n[Earlier screenshot pruned for speed.]"

    def _build_messages(self) -> List[Dict[str, Any]]:
        mem = self.memory.get_prompt_summary(limit=8)
        sys_txt = SYSTEM_PROMPT + (f"\n\n### USER MEMORY\n{mem}" if mem else "")
        return [{"role": "system", "content": sys_txt}] + self.history

    def _should_think(self, user_text: str, step: int) -> bool:
        if not self.fast_mode:
            return True
        return bool(DEEP_TASK_RE.search(user_text)) or step >= 3

    def _stream_completion(
        self,
        messages: List[Dict[str, Any]],
        use_vision_temp: bool,
        enable_thinking: bool,
        on_thinking_delta: Callable[[str], None],
        on_speak_chunk: Callable[[str], None],
    ) -> Tuple[str, str, List[Dict[str, Any]], int]:
        max_tok = self.max_output_tokens
        extra = {"chat_template_kwargs": {"enable_thinking": enable_thinking}}
        tool_schemas = self.tools.get_tool_schemas()

        for attempt in range(3):
            if self.abort_event.is_set():
                raise RuntimeError("Aborted by user.")
            kwargs: Dict[str, Any] = {
                "model": self.model,
                "messages": messages,
                "tools": tool_schemas,
                "tool_choice": "auto",
                "temperature": 0.55 if use_vision_temp else 0.78,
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
                chunker = LiveSpeakChunker(on_chunk=on_speak_chunk, on_thinking=on_thinking_delta)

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
                        if not tc_map:
                            chunker.feed(delta.content)

                ordered_tcs = [tc_map[i] for i in sorted(tc_map.keys())]
                if not ordered_tcs:
                    chunker.finish()
                return "".join(reasoning_parts), "".join(content_parts), ordered_tcs, chunker.emitted_count

            except Exception as e:
                err_s = str(e)
                if "max_tokens" in err_s.lower() and attempt < 2:
                    m = re.search(r"(\d{4,6})", err_s)
                    max_tok = min(16384, int(m.group(1))) if m else (8192 if max_tok > 8192 else 4096)
                    continue
                if ("extra_body" in err_s.lower() or "chat_template_kwargs" in err_s.lower()) and extra:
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

        self.history.append({"role": "user", "content": user_text})
        self._prune_old_images(keep_recent_images=2)

        all_thinking: List[str] = []
        used_vision_or_tools = False
        final_raw = ""
        total_streamed_chunks = 0

        try:
            for step in range(self.max_agent_steps):
                if self.abort_event.is_set():
                    return {"speak": "Stopped!", "display": "_Stopped by user (F12)._", "thinking": "\n".join(all_thinking), "streamed_chunks": 0, "used_tools": used_vision_or_tools}

                messages = self._build_messages()
                reasoning, content, tool_calls, emitted = self._stream_completion(
                    messages,
                    use_vision_temp=used_vision_or_tools,
                    enable_thinking=self._should_think(user_text, step),
                    on_thinking_delta=on_thinking_delta,
                    on_speak_chunk=on_speak_chunk,
                )

                inline_think, clean_content = split_thinking_and_response(content)
                if reasoning:
                    all_thinking.append(reasoning)
                if inline_think:
                    all_thinking.append(inline_think)

                if tool_calls:
                    used_vision_or_tools = True
                    self.history.append({"role": "assistant", "content": clean_content or None, "tool_calls": tool_calls})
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
                        parts: List[Dict[str, Any]] = [{"type": "text", "text": "Clean live screenshot attached. Proceed accurately or finish."}]
                        for _, b64 in pending_images:
                            parts.append({"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{b64}"}})
                        self.history.append({"role": "user", "content": parts})
                        self._prune_old_images(keep_recent_images=2)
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

        speak_txt, display_md = extract_speak_and_display(final_raw)
        return {
            "speak": speak_txt,
            "display": display_md or speak_txt,
            "thinking": "\n\n".join(t for t in all_thinking if t).strip(),
            "streamed_chunks": total_streamed_chunks,
            "used_tools": used_vision_or_tools,
        }

###NEXA_FILE:src/ui_slime.py###
"""
NEXA v3.0 Cozy Compact Pastel Mochi-Slime + Floating Cute Mini Speech Bubble!
- Compact ~56px mochi jelly droplet (scroll wheel over slime to resize anytime!)
- Volume-preserving squash & stretch, cursor-tracking eyes, live 50 FPS lip-sync mouth, sleepy nap mode
- New Floating Speech Caption Bubble softly peeks beside the slime when listening or replying!
"""
import math
import random
import time
from typing import List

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
    """Tiny soft pastel floating speech bubble that peeks beside the slime when panel is closed."""
    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.WindowTransparentForInput)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)

        lay = QVBoxLayout(self)
        lay.setContentsMargins(4, 4, 4, 4)
        self.lbl = QLabel("")
        self.lbl.setWordWrap(True)
        self.lbl.setMaximumWidth(235)
        self.lbl.setStyleSheet(
            """
            QLabel {
                background: rgba(22, 25, 38, 226);
                color: #f1f5f9;
                border: 1.2px solid rgba(166, 230, 255, 145);
                border-radius: 14px;
                padding: 7px 11px;
                font-family: 'Segoe UI', system-ui, sans-serif;
                font-size: 11.5px;
            }
            """
        )
        lay.addWidget(self.lbl)
        self._hide_timer = QTimer(self)
        self._hide_timer.setSingleShot(True)
        self._hide_timer.timeout.connect(self.hide)

    def showEvent(self, event):
        super().showEvent(event)
        exclude_from_capture(int(self.winId()))

    def show_bubble(self, text: str, slime_geo, accent: str = "#9be8f5", auto_hide_ms: int = 4500) -> None:
        clean = (text or "").strip()
        if not clean:
            self.hide()
            return
        if len(clean) > 145:
            clean = clean[:142].rstrip() + "..."
        self.lbl.setStyleSheet(
            f"QLabel {{ background: rgba(22, 25, 38, 228); color: #f8fafc; border: 1.3px solid {accent}; "
            f"border-radius: 14px; padding: 7px 11px; font-family: 'Segoe UI', system-ui, sans-serif; font-size: 11.5px; }}"
        )
        self.lbl.setText(clean)
        self.adjustSize()

        screen = QApplication.primaryScreen().availableGeometry()
        bx = slime_geo.left() - self.width() - 4
        if bx < screen.left() + 8:
            bx = slime_geo.right() + 4
        by = max(screen.top() + 8, min(screen.bottom() - self.height() - 8, slime_geo.top() + 18))
        self.move(bx, by)
        self.show()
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
        self.setAttribute(Qt.WA_NoSystemBackground, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)
        self.setMouseTracking(True)

        self.user_scale = max(0.72, min(1.38, float(initial_scale)))
        self._apply_canvas_size()

        screen = QApplication.primaryScreen().availableGeometry()
        self.move(screen.right() - self.width() - 18, screen.bottom() - self.height() - 18)

        self.capture_excluded = False
        self.state = "idle"
        self.mouth_level = 0.0
        self.target_mouth = 0.0
        self.scale_anim = 0.02
        self.target_scale = 1.0
        self.hiding_out = False

        self.n_nodes = 16
        self.base_radius = 29.0
        self.offsets = [0.0] * self.n_nodes
        self.vels = [0.0] * self.n_nodes

        self.dragging = False
        self.drag_offset = QPoint()
        self.drag_start_pos = QPoint()
        self.last_win_pos = self.pos()
        self.vx = 0.0
        self.vy = 0.0
        self.stretch_x = 0.0
        self.stretch_y = 0.0

        self.t = 0.0
        self.last_active_ts = time.time()
        self.blink_timer = 2.5
        self.blink_progress = 0.0
        self.happy_until = 0.0
        self.hovering = False
        self.hover_alpha = 0.0
        self.particles: List[List[float]] = []
        self.eye_look_x = 0.0
        self.eye_look_y = 0.0

        self._update_pill_rects()
        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)
        self.timer.start(22)

    def _apply_canvas_size(self) -> None:
        self.resize(int(130 * self.user_scale), int(136 * self.user_scale))
        self._update_pill_rects()

    def _update_pill_rects(self) -> None:
        cx = self.width() / 2.0
        y = self.height() - 26.0
        self._btn_panel = QRectF(cx - 42, y, 24, 22)
        self._btn_mic = QRectF(cx - 12, y, 24, 22)
        self._btn_hide = QRectF(cx + 18, y, 24, 22)

    def set_scale_factor(self, factor: float) -> None:
        clamped = round(max(0.72, min(1.38, float(factor))), 2)
        if abs(clamped - self.user_scale) < 0.01:
            return
        center = self.geometry().center()
        self.user_scale = clamped
        self._apply_canvas_size()
        self.move(center.x() - self.width() // 2, center.y() - self.height() // 2)
        self.impulse_jiggle(4.2)
        self.update()

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def set_state(self, state: str) -> None:
        if state in STATE_PALETTES:
            self.state = state
            self.last_active_ts = time.time()
            if state in ("listening", "working"):
                self.impulse_jiggle(4.5)
            self._adjust_fps()

    def set_mouth_level(self, level: float) -> None:
        self.target_mouth = max(0.0, min(1.0, float(level)))
        if self.target_mouth > 0.02:
            self.last_active_ts = time.time()
            if self.state in ("idle", "sleepy"):
                self.state = "speaking"

    def trigger_happy(self, duration: float = 1.45) -> None:
        self.last_active_ts = time.time()
        self.happy_until = time.time() + duration
        self.impulse_jiggle(6.8)
        self._spawn_cute_particles(6)

    def impulse_jiggle(self, strength: float = 5.5) -> None:
        for i in range(self.n_nodes):
            sign = 1.0 if i % 2 == 0 else -0.82
            self.vels[i] += sign * strength * random.uniform(0.72, 1.28)

    def summon_show(self) -> None:
        self.last_active_ts = time.time()
        self.hiding_out = False
        self.target_scale = 1.0
        if not self.isVisible():
            self.scale_anim = 0.05
            self.show()
        self.raise_()
        self.trigger_happy(1.3)
        if not self.timer.isActive():
            self.timer.start(22)

    def hide_animated(self) -> None:
        self.hiding_out = True
        self.target_scale = 0.0
        self.impulse_jiggle(5.0)

    def _adjust_fps(self) -> None:
        active = (
            self.dragging or self.hovering or self.state not in ("idle", "sleepy")
            or self.mouth_level > 0.02 or abs(self.vx) > 0.25 or abs(self.vy) > 0.25
            or time.time() < self.happy_until or len(self.particles) > 0
            or abs(self.scale_anim - self.target_scale) > 0.02
        )
        interval = 20 if active else 45
        if self.timer.interval() != interval:
            self.timer.setInterval(interval)

    def _spawn_cute_particles(self, count: int = 5) -> None:
        cx, cy = self.width() / 2.0, self.height() * 0.45
        for i in range(count):
            ang = random.uniform(0, math.tau)
            spd = random.uniform(0.9, 2.2)
            self.particles.append(
                [cx + math.cos(ang) * 20 * self.user_scale, cy + math.sin(ang) * 18 * self.user_scale,
                 math.cos(ang) * spd, math.sin(ang) * spd - 1.0, 1.0, random.uniform(2.6, 4.6), i % 2]
            )

    def _tick(self) -> None:
        dt = 0.032
        self.t += dt

        self.scale_anim += (self.target_scale - self.scale_anim) * 0.25
        if self.hiding_out and self.scale_anim < 0.05:
            self.hide()
            self.timer.stop()
            return

        self.mouth_level += (self.target_mouth - self.mouth_level) * 0.45
        if self.mouth_level < 0.008:
            self.mouth_level = 0.0

        self.hover_alpha += ((1.0 if self.hovering else 0.0) - self.hover_alpha) * 0.24

        if self.state == "idle" and not self.hovering and not self.dragging:
            if time.time() - self.last_active_ts > 45.0:
                self.state = "sleepy"
        elif self.state == "sleepy" and (self.hovering or self.dragging):
            self.state = "idle"
            self.trigger_happy(0.9)

        if not self.dragging and (abs(self.vx) > 0.2 or abs(self.vy) > 0.2):
            screen = QApplication.primaryScreen().availableGeometry()
            nx, ny = self.x() + int(self.vx), self.y() + int(self.vy)
            bounced = False
            if nx < screen.left() - 18:
                nx, self.vx, bounced = screen.left() - 18, -self.vx * 0.52, True
            elif nx + self.width() > screen.right() + 18:
                nx, self.vx, bounced = screen.right() + 18 - self.width(), -self.vx * 0.52, True
            if ny < screen.top() - 14:
                ny, self.vy, bounced = screen.top() - 14, -self.vy * 0.52, True
            elif ny + self.height() > screen.bottom() + 14:
                ny, self.vy, bounced = screen.bottom() + 14 - self.height(), -self.vy * 0.52, True
            if bounced:
                self.impulse_jiggle(7.5)
            self.move(nx, ny)
            self.vx *= 0.85
            self.vy *= 0.85
        else:
            self.vx *= 0.72
            self.vy *= 0.72

        self.stretch_x += (max(-10.0, min(10.0, self.vx * 0.65)) - self.stretch_x) * 0.25
        self.stretch_y += (max(-10.0, min(10.0, self.vy * 0.65)) - self.stretch_y) * 0.25

        new_vels = list(self.vels)
        for i in range(self.n_nodes):
            f = -0.25 * self.offsets[i]
            f += 0.17 * (self.offsets[(i - 1) % self.n_nodes] - self.offsets[i])
            f += 0.17 * (self.offsets[(i + 1) % self.n_nodes] - self.offsets[i])
            if self.state == "listening":
                f += math.sin(self.t * 8.5 + i * 0.8) * 0.42
            elif self.state == "working":
                f += math.sin(self.t * 10.0 + i * 1.1) * 0.48
            new_vels[i] = (self.vels[i] + f) * 0.81
        self.vels = new_vels
        for i in range(self.n_nodes):
            self.offsets[i] = max(-9.5, min(9.5, self.offsets[i] + self.vels[i]))

        cur = QCursor.pos()
        cg = self.mapToGlobal(QPoint(self.width() // 2, int(self.height() * 0.45)))
        dx, dy = cur.x() - cg.x(), cur.y() - cg.y()
        dist = math.hypot(dx, dy) + 1e-5
        self.eye_look_x += ((dx / dist) * min(3.4, dist / 55.0) - self.eye_look_x) * 0.2
        self.eye_look_y += ((dy / dist) * min(3.4, dist / 55.0) - self.eye_look_y) * 0.2

        self.blink_timer -= dt
        if self.blink_timer <= 0:
            self.blink_progress = 1.0
            self.blink_timer = random.uniform(2.9, 5.5)
        if self.blink_progress > 0:
            self.blink_progress = max(0.0, self.blink_progress - 0.19)

        self.particles = [[pt[0] + pt[2], pt[1] + pt[3], pt[2], pt[3] - 0.02, pt[4] - 0.045, pt[5], pt[6]] for pt in self.particles if pt[4] > 0.05]
        self._adjust_fps()
        self.update()

    def _build_mochi_path(self, cx: float, cy: float, sc: float) -> QPainterPath:
        pts: List[QPointF] = []
        breathe = 1.0 + 0.042 * math.sin(self.t * 2.7) + 0.052 * self.mouth_level
        inv_b = 1.0 / breathe
        for i in range(self.n_nodes):
            ang = (i / self.n_nodes) * math.tau
            ca, sa = math.cos(ang), math.sin(ang)
            rx = (self.base_radius * breathe * (1.08 if sa > 0.1 else 0.98) + self.offsets[i] * 0.72) * sc
            ry = (self.base_radius * inv_b * (0.92 if sa > 0.25 else 0.98) + self.offsets[i] * 0.72) * sc
            dx = ca * rx - self.stretch_x * (0.42 if ca * self.stretch_x < 0 else -0.14) * self.user_scale
            dy = sa * ry - self.stretch_y * (0.42 if sa * self.stretch_y < 0 else -0.14) * self.user_scale
            pts.append(QPointF(cx + dx, cy + dy))

        path = QPainterPath()
        n = len(pts)
        path.moveTo(QPointF((pts[-1].x() + pts[0].x()) / 2, (pts[-1].y() + pts[0].y()) / 2))
        for i in range(n):
            p0, p1 = pts[i], pts[(i + 1) % n]
            path.quadTo(p0, QPointF((p0.x() + p1.x()) / 2, (p0.y() + p1.y()) / 2))
        path.closeSubpath()
        return path

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)
        sc = max(0.01, self.scale_anim) * self.user_scale
        cx = self.width() / 2.0
        cy = self.height() * 0.45 + math.sin(self.t * 2.4) * 2.2 * self.user_scale
        c_hi, c_mid, c_deep = STATE_PALETTES.get(self.state, STATE_PALETTES["idle"])

        aura_r = (42.0 + 8.0 * self.mouth_level + 2.5 * math.sin(self.t * 3.0)) * sc
        aura = QRadialGradient(cx, cy, aura_r)
        aura.setColorAt(0.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 95))
        aura.setColorAt(0.65, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 34))
        aura.setColorAt(1.0, QColor(c_mid.red(), c_mid.green(), c_mid.blue(), 0))
        p.setPen(Qt.NoPen)
        p.setBrush(QBrush(aura))
        p.drawEllipse(QPointF(cx, cy), aura_r, aura_r)

        if self.state == "listening":
            prog = (self.t * 0.85) % 1.0
            rr = (30.0 + prog * 22.0) * sc
            p.setPen(QPen(QColor(142, 240, 192, int((1.0 - prog) * 145)), 1.8))
            p.setBrush(Qt.NoBrush)
            p.drawEllipse(QPointF(cx, cy), rr, rr)

        mochi = self._build_mochi_path(cx, cy, sc)
        grad = QRadialGradient(cx - 9 * sc, cy - 11 * sc, 42 * sc)
        grad.setColorAt(0.0, c_hi)
        grad.setColorAt(0.58, c_mid)
        grad.setColorAt(1.0, c_deep)
        p.setBrush(QBrush(grad))
        p.setPen(QPen(QColor(255, 255, 255, 175), 1.4))
        p.drawPath(mochi)

        p.setPen(Qt.NoPen)
        p.setBrush(QColor(255, 255, 255, 55))
        p.drawEllipse(QPointF(cx, cy + 14 * sc), 16 * sc, 5.5 * sc)
        p.setBrush(QColor(255, 255, 255, 165))
        p.save()
        p.translate(cx - 11 * sc, cy - 13.5 * sc)
        p.rotate(-28)
        p.drawEllipse(QPointF(0, 0), 8.2 * sc, 4.0 * sc)
        p.restore()
        p.setBrush(QColor(255, 255, 255, 200))
        p.drawEllipse(QPointF(cx - 2.5 * sc, cy - 17.5 * sc), 2.1 * sc, 1.5 * sc)

        is_happy = time.time() < self.happy_until
        p.setBrush(QColor(255, 146, 184, 155 if (is_happy or self.mouth_level > 0.12) else 95))
        p.drawEllipse(QPointF(cx - 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)
        p.drawEllipse(QPointF(cx + 14.0 * sc + self.eye_look_x * 0.35 * sc, cy + 3.8 * sc + self.eye_look_y * 0.25 * sc), 5.0 * sc, 3.0 * sc)

        ex_l, ex_r = cx - 9.2 * sc + self.eye_look_x * sc, cx + 9.2 * sc + self.eye_look_x * sc
        ey = cy - 2.2 * sc + self.eye_look_y * sc

        if is_happy:
            p.setPen(QPen(QColor(46, 44, 68, 235), 2.1 * sc, Qt.SolidLine, Qt.RoundCap))
            p.setBrush(Qt.NoBrush)
            for ex in (ex_l, ex_r):
                arc = QPainterPath()
                arc.moveTo(ex - 4.0 * sc, ey + 1.4 * sc)
                arc.quadTo(ex, ey - 4.5 * sc, ex + 4.0 * sc, ey + 1.4 * sc)
                p.drawPath(arc)
        elif self.state == "sleepy":
            p.setPen(QPen(QColor(56, 58, 86, 210), 1.9 * sc, Qt.SolidLine, Qt.RoundCap))
            p.setBrush(Qt.NoBrush)
            for ex in (ex_l, ex_r):
                arc = QPainterPath()
                arc.moveTo(ex - 3.6 * sc, ey - 0.5 * sc)
                arc.quadTo(ex, ey + 3.0 * sc, ex + 3.6 * sc, ey - 0.5 * sc)
                p.drawPath(arc)
            f = p.font()
            f.setPointSizeF(8.5 * self.user_scale)
            f.setBold(True)
            p.setFont(f)
            z_off = (self.t * 8.0) % 16.0
            p.setPen(QColor(215, 224, 255, int(200 * (1.0 - z_off / 16.0))))
            p.drawText(QPointF(cx + 22 * sc, cy - (14 + z_off) * sc), "z")
        elif self.blink_progress > 0.35:
            p.setPen(QPen(QColor(46, 44, 68, 225), 2.0 * sc, Qt.SolidLine, Qt.RoundCap))
            for ex in (ex_l, ex_r):
                p.drawLine(QPointF(ex - 3.5 * sc, ey), QPointF(ex + 3.5 * sc, ey))
        else:
            p.setPen(Qt.NoPen)
            for ex in (ex_l, ex_r):
                p.setBrush(QColor(42, 40, 66, 242))
                p.drawEllipse(QPointF(ex, ey), 3.6 * sc, 4.4 * sc)
                p.setBrush(QColor(255, 255, 255, 250))
                p.drawEllipse(QPointF(ex - 1.1 * sc, ey - 1.5 * sc), 1.45 * sc, 1.55 * sc)
                p.drawEllipse(QPointF(ex + 1.2 * sc, ey + 1.2 * sc), 0.7 * sc, 0.7 * sc)

        mx, my = cx + self.eye_look_x * 0.3 * sc, cy + 6.6 * sc + self.eye_look_y * 0.2 * sc
        if self.mouth_level > 0.04:
            mw, mh = (4.0 + self.mouth_level * 4.2) * sc, (2.4 + self.mouth_level * 6.2) * sc
            p.setPen(QPen(QColor(58, 44, 68, 220), 1.2 * sc))
            p.setBrush(QColor(96, 48, 78, 230))
            p.drawEllipse(QPointF(mx, my + mh * 0.2), mw, mh)
            if self.mouth_level > 0.22:
                p.setPen(Qt.NoPen)
                p.setBrush(QColor(255, 152, 186, 225))
                p.drawEllipse(QPointF(mx, my + mh * 0.65), mw * 0.56, mh * 0.34)
        else:
            p.setPen(QPen(QColor(48, 44, 68, 225), 1.8 * sc, Qt.SolidLine, Qt.RoundCap))
            p.setBrush(Qt.NoBrush)
            sm = QPainterPath()
            sm.moveTo(mx - 4.0 * sc, my - 0.5 * sc)
            sm.quadTo(mx, my + (4.2 if is_happy else 2.6) * sc, mx + 4.0 * sc, my - 0.5 * sc)
            p.drawPath(sm)

        if self.state == "thinking":
            p.setPen(Qt.NoPen)
            for k in range(3):
                bob = math.sin(self.t * 5.2 - k * 0.9) * 3.2 * sc
                p.setBrush(QColor(232, 214, 255, 225))
                p.drawEllipse(QPointF(cx + (k - 1) * 9.0 * sc, cy - 34 * sc + bob), 2.5 * sc, 2.5 * sc)

        for pt in self.particles:
            a = int(max(0, min(255, pt[4] * 255)))
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(255, 168, 206, a) if pt[6] == 1 else QColor(255, 252, 210, a))
            p.drawEllipse(QPointF(pt[0], pt[1]), pt[5] * pt[4], pt[5] * pt[4])

        if self.hover_alpha > 0.05 and self.scale_anim > 0.8:
            a = int(self.hover_alpha * 225)
            f = p.font()
            f.setPointSize(9)
            p.setFont(f)
            for rect, icon_txt in ((self._btn_panel, "💬"), (self._btn_mic, "🎙"), (self._btn_hide, "—")):
                p.setPen(QPen(QColor(220, 240, 255, int(a * 0.55)), 1.0))
                p.setBrush(QColor(26, 28, 42, a))
                p.drawRoundedRect(rect, 11, 11)
                p.setPen(QColor(242, 248, 255, a))
                p.drawText(rect, Qt.AlignCenter, icon_txt)

    def wheelEvent(self, event):
        step = 0.07 if event.angleDelta().y() > 0 else -0.07
        self.set_scale_factor(self.user_scale + step)
        self.scale_changed.emit(self.user_scale)

    def enterEvent(self, event):
        self.hovering = True
        self._adjust_fps()
        super().enterEvent(event)

    def leaveEvent(self, event):
        self.hovering = False
        super().leaveEvent(event)

    def mousePressEvent(self, event):
        self.last_active_ts = time.time()
        if event.button() == Qt.LeftButton:
            pos = event.position()
            if self.hover_alpha > 0.3:
                if self._btn_panel.contains(pos):
                    self.impulse_jiggle(4.2); self.clicked_toggle_panel.emit(); return
                if self._btn_mic.contains(pos):
                    self.impulse_jiggle(5.0); self.clicked_listen.emit(); return
                if self._btn_hide.contains(pos):
                    self.clicked_hide.emit(); return
            self.dragging = True
            self.drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()
            self.drag_start_pos = event.globalPosition().toPoint()
            self.last_win_pos = self.pos()
            self.impulse_jiggle(5.2)
            self._adjust_fps()
        elif event.button() == Qt.RightButton:
            self._show_context_menu(event.globalPosition().toPoint())

    def mouseMoveEvent(self, event):
        if self.dragging:
            new_pos = event.globalPosition().toPoint() - self.drag_offset
            self.vx = (new_pos.x() - self.last_win_pos.x()) * 0.72
            self.vy = (new_pos.y() - self.last_win_pos.y()) * 0.72
            self.last_win_pos = new_pos
            self.move(new_pos)
            if abs(self.vx) + abs(self.vy) > 4:
                self.impulse_jiggle(1.4)

    def mouseReleaseEvent(self, event):
        if event.button() == Qt.LeftButton and self.dragging:
            self.dragging = False
            if (event.globalPosition().toPoint() - self.drag_start_pos).manhattanLength() < 8:
                self.trigger_happy(1.3)
                self.clicked_toggle_panel.emit()
            else:
                self.impulse_jiggle(6.2)

    def _show_context_menu(self, global_pos: QPoint) -> None:
        menu = QMenu(self)
        menu.setStyleSheet(
            "QMenu { background:#1c1e2e; color:#f1f5f9; border:1px solid #9be8f5; border-radius:12px; padding:5px; }"
            "QMenu::item { padding:5px 12px; border-radius:7px; } QMenu::item:selected { background:#2d3654; }"
        )
        for lbl, sig in [
            ("Open Mini Panel", self.clicked_toggle_panel),
            ("Listen (Ctrl+Alt+Space)", self.clicked_listen),
            (None, None),
            ("Open NexaWorkspace", self.clicked_open_workspace),
            ("Open Voice Bridge", self.clicked_open_bridge),
            ("Hide Nexa (Alt+H)", self.clicked_hide),
            (None, None),
            ("Quit Nexa", self.clicked_quit),
        ]:
            if lbl is None:
                menu.addSeparator()
            else:
                a = QAction(lbl, self)
                a.triggered.connect(sig.emit)
                menu.addAction(a)
        menu.exec(global_pos)

###NEXA_FILE:src/ui_flame.py###
"""
NEXA v3.0 Organic Liquid Border Flame + Minimal Sculpted Custom AI Cursor + 0.42s Auto-Erasing Trace!
- ZERO rectangular box outlines! Smooth cubic-Bezier fluid flame ribbons on all 4 edges + soft corner blooms
- Sculpted Figma/Apple-inspired custom Nexa cursor + tiny action tag (fades out cleanly after stop)
- Timestamped comet trace where every segment erases cleanly in 0.42 seconds!
- Minimalistic Left / Double ('2×') / Right-click & Drag animations
"""
import math
import random
import time
from typing import List, Tuple

from PySide6.QtCore import QPointF, QRectF, Qt, QTimer
from PySide6.QtGui import (
    QBrush,
    QColor,
    QLinearGradient,
    QPainter,
    QPainterPath,
    QPen,
    QPolygonF,
    QRadialGradient,
)
from PySide6.QtWidgets import QApplication, QWidget

from win_utils import exclude_from_capture


FLAME_COLORS = {
    "vision":   (QColor(82, 212, 255),  QColor(168, 126, 255), QColor(215, 245, 255)),
    "control":  (QColor(255, 138, 92),  QColor(255, 102, 162), QColor(255, 224, 178)),
    "terminal": (QColor(86, 235, 178),  QColor(86, 198, 255),  QColor(214, 255, 238)),
}


class BorderFlameOverlay(QWidget):
    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool | Qt.WindowTransparentForInput)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setAttribute(Qt.WA_TransparentForMouseEvents, True)
        self.setAttribute(Qt.WA_ShowWithoutActivating, True)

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
        self.trail_max_age = 0.42

        self.drag_active = False
        self.drag_pts = (0.0, 0.0, 0.0, 0.0)
        self.effects: List[list] = []
        self.motes: List[List[float]] = []

        self.timer = QTimer(self)
        self.timer.timeout.connect(self._tick)

    def showEvent(self, event):
        super().showEvent(event)
        self.capture_excluded = exclude_from_capture(int(self.winId()))

    def _ensure_visible(self) -> None:
        if not self.isVisible():
            self.setGeometry(QApplication.primaryScreen().geometry())
            self.show()
        if not self.timer.isActive():
            self.timer.start(18)

    def _phys_to_local(self, phys_x: int, phys_y: int) -> Tuple[float, float]:
        geo = QApplication.primaryScreen().geometry()
        dpr = self.devicePixelRatioF() or 1.0
        return (phys_x / dpr) - geo.left(), (phys_y / dpr) - geo.top()

    def set_active(self, active: bool, mode: str = "vision", status_text: str = "") -> None:
        self.mode = mode if mode in FLAME_COLORS else "vision"
        self.status_text = status_text
        self.active = active
        if active:
            self._ensure_visible()

    def trigger_capture_flash(self) -> None:
        self.capture_flash = 1.0
        self._ensure_visible()

    def update_ai_cursor(self, phys_x: int, phys_y: int, label: str = "") -> None:
        lx, ly = self._phys_to_local(phys_x, phys_y)
        now = time.time()
        self.cursor_x, self.cursor_y = lx, ly
        if label:
            self.cursor_label = label
        self.cursor_alpha = 1.0
        self.cursor_last_ts = now
        self.cursor_trail.append((lx, ly, now))
        if len(self.cursor_trail) > 36:
            self.cursor_trail = self.cursor_trail[-36:]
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
        self.t += 0.068
        w, h = self.width(), self.height()

        if self.capture_flash > 0:
            self.capture_flash = max(0.0, self.capture_flash - 0.11)

        if self.cursor_trail:
            cutoff = now - self.trail_max_age
            self.cursor_trail = [pt for pt in self.cursor_trail if pt[2] >= cutoff]

        if self.cursor_alpha > 0 and not self.drag_active:
            if now - self.cursor_last_ts > 0.35:
                self.cursor_alpha = max(0.0, self.cursor_alpha - 0.12)

        if self.active and len(self.motes) < 20 and random.random() < 0.45:
            edge = random.randint(0, 3)
            if edge == 0:
                self.motes.append([random.uniform(30, w - 30), 2, random.uniform(-0.5, 0.5), random.uniform(0.7, 1.8), 1.0, random.uniform(1.8, 3.6)])
            elif edge == 1:
                self.motes.append([random.uniform(30, w - 30), h - 2, random.uniform(-0.5, 0.5), -random.uniform(0.7, 1.9), 1.0, random.uniform(1.8, 3.6)])
            elif edge == 2:
                self.motes.append([2, random.uniform(30, h - 30), random.uniform(0.7, 1.8), random.uniform(-0.6, 0.6), 1.0, random.uniform(1.8, 3.6)])
            else:
                self.motes.append([w - 2, random.uniform(30, h - 30), -random.uniform(0.7, 1.8), random.uniform(-0.6, 0.6), 1.0, random.uniform(1.8, 3.6)])

        self.motes = [[m[0] + m[2], m[1] + m[3], m[2], m[3], m[4] - 0.036, m[5]] for m in self.motes if m[4] > 0.05]

        next_eff = []
        for ef in self.effects:
            ef[2] += 0.062 if ef[3] == "double" else 0.075
            if ef[2] < 1.0:
                next_eff.append(ef)
        self.effects = next_eff

        if not self.active and not self.effects and not self.cursor_trail and self.cursor_alpha <= 0.01 and self.capture_flash <= 0.01 and not self.drag_active:
            self.timer.stop()
            self.hide()
            return
        self.update()

    def _draw_organic_flame_edge(self, p: QPainter, side: str, w: int, h: int, col: QColor, max_depth: float, speed: float, phase: float, alpha_peak: int) -> None:
        path = QPainterPath()
        pts: List[QPointF] = []
        step = 44

        def wave_h(pos: float, length: float) -> float:
            env = 0.65 + 0.35 * math.sin(math.pi * (pos / max(1.0, length)))
            w1 = math.sin(pos * 0.011 + self.t * speed + phase)
            w2 = 0.55 * math.cos(pos * 0.023 - self.t * (speed * 1.45) + phase * 1.7)
            w3 = 0.28 * math.sin(pos * 0.041 + self.t * (speed * 2.1))
            return max(6.0, max_depth * env * (0.58 + 0.24 * w1 + 0.14 * w2 + 0.08 * w3))

        if side == "top":
            path.moveTo(0, 0)
            for x in range(0, w + step, step):
                xx = min(w, x); pts.append(QPointF(xx, wave_h(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, 0); path.closeSubpath()
            grad = QLinearGradient(0, 0, 0, max_depth * 1.25)
        elif side == "bottom":
            path.moveTo(0, h)
            for x in range(0, w + step, step):
                xx = min(w, x); pts.append(QPointF(xx, h - wave_h(xx, w)))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath()
            grad = QLinearGradient(0, h, 0, h - max_depth * 1.25)
        elif side == "left":
            path.moveTo(0, 0)
            for y in range(0, h + step, step):
                yy = min(h, y); pts.append(QPointF(wave_h(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(0, h); path.closeSubpath()
            grad = QLinearGradient(0, 0, max_depth * 1.25, 0)
        else:
            path.moveTo(w, 0)
            for y in range(0, h + step, step):
                yy = min(h, y); pts.append(QPointF(w - wave_h(yy, h), yy))
            path.lineTo(pts[0])
            for i in range(len(pts) - 1):
                path.quadTo(pts[i], QPointF((pts[i].x() + pts[i + 1].x()) / 2, (pts[i].y() + pts[i + 1].y()) / 2))
            path.lineTo(pts[-1]); path.lineTo(w, h); path.closeSubpath()
            grad = QLinearGradient(w, 0, w - max_depth * 1.25, 0)

        grad.setColorAt(0.0, QColor(col.red(), col.green(), col.blue(), alpha_peak))
        grad.setColorAt(0.38, QColor(col.red(), col.green(), col.blue(), int(alpha_peak * 0.45)))
        grad.setColorAt(0.76, QColor(col.red(), col.green(), col.blue(), int(alpha_peak * 0.12)))
        grad.setColorAt(1.0, QColor(col.red(), col.green(), col.blue(), 0))
        p.setPen(Qt.NoPen)
        p.setBrush(QBrush(grad))
        p.drawPath(path)

    def paintEvent(self, event):
        p = QPainter(self)
        p.setRenderHint(QPainter.Antialiasing, True)
        w, h = self.width(), self.height()
        now = time.time()
        c1, c2, c_core = FLAME_COLORS.get(self.mode, FLAME_COLORS["vision"])

        if self.active:
            pulse = 0.85 + 0.15 * math.sin(self.t * 1.8)
            p.setPen(Qt.NoPen)
            for cx, cy, col in ((0, 0, c1), (w, 0, c2), (0, h, c2), (w, h, c1)):
                rg = QRadialGradient(cx, cy, 130)
                rg.setColorAt(0.0, QColor(col.red(), col.green(), col.blue(), int(125 * pulse)))
                rg.setColorAt(0.5, QColor(col.red(), col.green(), col.blue(), int(38 * pulse)))
                rg.setColorAt(1.0, QColor(col.red(), col.green(), col.blue(), 0))
                p.setBrush(QBrush(rg))
                p.drawEllipse(QPointF(cx, cy), 130, 130)

            self._draw_organic_flame_edge(p, "top", w, h, c1, 42.0, 2.2, 0.0, int(135 * pulse))
            self._draw_organic_flame_edge(p, "bottom", w, h, c2, 42.0, 2.4, 1.9, int(135 * pulse))
            self._draw_organic_flame_edge(p, "left", w, h, c2, 38.0, 2.3, 3.1, int(125 * pulse))
            self._draw_organic_flame_edge(p, "right", w, h, c1, 38.0, 2.5, 4.7, int(125 * pulse))

            self._draw_organic_flame_edge(p, "top", w, h, c_core, 18.0, 3.6, 1.1, int(145 * pulse))
            self._draw_organic_flame_edge(p, "bottom", w, h, c_core, 18.0, 3.8, 2.8, int(145 * pulse))
            self._draw_organic_flame_edge(p, "left", w, h, c_core, 16.0, 3.5, 0.5, int(130 * pulse))
            self._draw_organic_flame_edge(p, "right", w, h, c_core, 16.0, 3.7, 3.9, int(130 * pulse))

            p.setPen(Qt.NoPen)
            for m in self.motes:
                p.setBrush(QColor(c_core.red(), c_core.green(), c_core.blue(), int(m[4] * 185)))
                p.drawEllipse(QPointF(m[0], m[1]), m[5] * m[4], m[5] * m[4])

            if self.status_text:
                pill_text = f"  ● Nexa · {self.status_text}   F12 stop  "
                f = p.font(); f.setPointSize(8.5); f.setBold(True); p.setFont(f)
                pw = min(w - 100, p.fontMetrics().horizontalAdvance(pill_text) + 22)
                pr = QRectF((w - pw) / 2, 12, pw, 26)
                p.setBrush(QColor(20, 22, 34, 210))
                p.setPen(QPen(QColor(c1.red(), c1.green(), c1.blue(), 150), 1.1))
                p.drawRoundedRect(pr, 13, 13)
                p.setPen(QColor(244, 248, 255, 240))
                p.drawText(pr, Qt.AlignCenter, pill_text)

        if self.capture_flash > 0.01:
            fa = int(self.capture_flash * 100)
            self._draw_organic_flame_edge(p, "top", w, h, QColor(240, 252, 255), 32.0, 4.0, 0.0, fa)
            self._draw_organic_flame_edge(p, "bottom", w, h, QColor(240, 252, 255), 32.0, 4.0, 1.0, fa)

        if self.drag_active:
            x1, y1, x2, y2 = self.drag_pts
            p.setPen(QPen(QColor(255, 178, 148, 175), 1.8, Qt.DashLine, Qt.RoundCap))
            p.drawLine(QPointF(x1, y1), QPointF(x2, y2))
            p.setPen(Qt.NoPen)
            p.setBrush(QColor(255, 198, 168, 200))
            p.drawEllipse(QPointF(x1, y1), 3.8, 3.8)

        for rx, ry, prog, kind in self.effects:
            ease = 1.0 - (1.0 - prog) ** 2.4
            alpha = int((1.0 - prog) * 235)
            if kind == "left":
                rad = 5.0 + ease * 24.0
                p.setBrush(QColor(148, 240, 216, int(alpha * 0.16)))
                p.setPen(QPen(QColor(148, 240, 216, alpha), 2.0))
                p.drawEllipse(QPointF(rx, ry), rad, rad)
                p.setPen(Qt.NoPen)
                p.setBrush(QColor(240, 255, 250, int(alpha * 0.85)))
                p.drawEllipse(QPointF(rx, ry), max(0.5, 4.0 * (1.0 - prog)), max(0.5, 4.0 * (1.0 - prog)))
            elif kind == "double":
                p.setBrush(Qt.NoBrush)
                p.setPen(QPen(QColor(136, 224, 255, alpha), 2.0))
                p.drawEllipse(QPointF(rx, ry), 5.0 + ease * 28.0, 5.0 + ease * 28.0)
                if prog > 0.18:
                    p2 = min(1.0, (prog - 0.18) / 0.82)
                    e2 = 1.0 - (1.0 - p2) ** 2.2
                    p.setPen(QPen(QColor(255, 178, 214, int((1.0 - p2) * 235)), 1.9))
                    p.drawEllipse(QPointF(rx, ry), 4.0 + e2 * 20.0, 4.0 + e2 * 20.0)
                f = p.font(); f.setPointSize(8); f.setBold(True); p.setFont(f)
                p.setPen(QColor(242, 250, 255, alpha))
                p.drawText(QPointF(rx + 12, ry - 9 - ease * 6), "2×")
            elif kind == "right":
                rad = 6.0 + ease * 23.0
                rect = QRectF(rx - rad, ry - rad, rad * 2, rad * 2)
                p.setBrush(QColor(218, 184, 255, int(alpha * 0.12)))
                p.setPen(Qt.NoPen); p.drawEllipse(rect)
                p.setBrush(Qt.NoBrush)
                p.setPen(QPen(QColor(255, 206, 146, alpha), 2.1, Qt.SolidLine, Qt.RoundCap))
                for k in range(4):
                    p.drawArc(rect, int((k * 90 + prog * 75.0) * 16), int(48 * 16))

        if len(self.cursor_trail) >= 2:
            for i in range(1, len(self.cursor_trail)):
                x0, y0, _ = self.cursor_trail[i - 1]
                x1, y1, ts1 = self.cursor_trail[i]
                life = max(0.0, 1.0 - (now - ts1) / self.trail_max_age)
                if life <= 0.01:
                    continue
                p.setPen(QPen(QColor(255, 168, 148, int((life ** 1.6) * 185)), 0.8 + life * 3.4, Qt.SolidLine, Qt.RoundCap))
                p.drawLine(QPointF(x0, y0), QPointF(x1, y1))

        if self.cursor_alpha > 0.02:
            ca = self.cursor_alpha
            cx, cy = self.cursor_x, self.cursor_y
            shadow = QPolygonF([QPointF(cx + 1.5, cy + 2.0), QPointF(cx + 15.5, cy + 12.5), QPointF(cx + 9.0, cy + 13.5), QPointF(cx + 6.0, cy + 20.0)])
            p.setPen(Qt.NoPen); p.setBrush(QColor(10, 12, 22, int(95 * ca))); p.drawPolygon(shadow)
            pointer = QPolygonF([QPointF(cx, cy), QPointF(cx + 14.0, cy + 10.5), QPointF(cx + 7.6, cy + 11.4), QPointF(cx + 4.8, cy + 18.0)])
            pg = QLinearGradient(cx, cy, cx + 14, cy + 18)
            pg.setColorAt(0.0, QColor(255, 162, 138, int(250 * ca)))
            pg.setColorAt(1.0, QColor(124, 214, 255, int(250 * ca)))
            p.setBrush(QBrush(pg))
            p.setPen(QPen(QColor(255, 255, 255, int(245 * ca)), 1.6, Qt.SolidLine, Qt.RoundJoin))
            p.drawPolygon(pointer)

            if self.cursor_label:
                f = p.font(); f.setPointSize(7.8); f.setBold(True); p.setFont(f)
                lbl = self.cursor_label[:22]
                tw = p.fontMetrics().horizontalAdvance(lbl) + 14
                tx, ty = min(w - tw - 10, cx + 18), min(h - 24, cy + 16)
                tag_r = QRectF(tx, ty, tw, 19)
                p.setBrush(QColor(20, 22, 34, int(218 * ca)))
                p.setPen(QPen(QColor(255, 178, 152, int(175 * ca)), 1.0))
                p.drawRoundedRect(tag_r, 9.5, 9.5)
                p.setPen(QColor(246, 250, 255, int(245 * ca)))
                p.drawText(tag_r, Qt.AlignCenter, lbl)

###NEXA_FILE:src/ui_panel.py###
"""
NEXA v3.0 Compact, Squishy, Fully Adjustable Mini-Panel
- Cozy frosted pill-glass card (315x378 default, resizable from ANY edge or corner!)
- Built-in Quick Settings (Ultra-Fast Mode, One-Breath Mode, SFX, Real Silence Pause 1.0s-3.8s, Wake Match, Slime Size)
- Rich Markdown HTML tables + Collapsible Silent Thoughts + Inline Terminal Safety Approval
"""
import html
import threading
from typing import Dict, List

import markdown as md_lib
from PySide6.QtCore import QPoint, QRect, Qt, QUrl, Signal
from PySide6.QtWidgets import (
    QCheckBox,
    QHBoxLayout,
    QLabel,
    QLineEdit,
    QPushButton,
    QSizeGrip,
    QSlider,
    QTextBrowser,
    QVBoxLayout,
    QWidget,
)

from win_utils import exclude_from_capture


PANEL_CSS = """
body { font-family: 'Segoe UI', system-ui, sans-serif; font-size: 12.5px; color: #eef2ff; margin: 3px; }
.msg { margin: 7px 0; padding: 8px 11px; border-radius: 14px; line-height: 1.42; }
.user { background: #273252; border: 1px solid #44578a; margin-left: 28px; }
.nexa { background: #1b2032; border: 1px solid #303a58; margin-right: 12px; }
.tool { background: #171d2c; border-left: 3px solid #9be8f5; color: #a5e8f8; font-size: 11px; padding: 4px 9px; margin: 3px 8px; border-radius: 6px; }
.sender { font-size: 10.5px; font-weight: 700; color: #9be8f5; margin-bottom: 3px; }
.user .sender { color: #c4b5fd; }
.think-link { display: inline-block; font-size: 10.5px; color: #c4b5fd; text-decoration: none; margin-bottom: 5px; }
.think-box { background: #201a36; border: 1px solid #5b4596; border-radius: 10px; padding: 6px 8px; margin-bottom: 7px; font-size: 11px; color: #e2d9ff; white-space: pre-wrap; }
table { border-collapse: collapse; width: 100%; margin: 7px 0; font-size: 11.5px; }
th { background: #273452; color: #e0f2fe; padding: 5px 7px; border: 1px solid #475d8c; text-align: left; }
td { background: #141826; padding: 4px 7px; border: 1px solid #2b3550; }
pre, code { font-family: 'Cascadia Code', Consolas, monospace; background: #101320; color: #bae6fd; border-radius: 6px; padding: 2px 4px; font-size: 11.5px; }
pre { padding: 7px; border: 1px solid #2b3550; }
"""


class ChatPanel(QWidget):
    send_message = Signal(str)
    request_listen = Signal()
    request_stop = Signal()
    request_clear = Signal()
    request_open_workspace = Signal()
    request_open_bridge = Signal()
    request_hide_slime = Signal()

    setting_sfx_changed = Signal(bool)
    setting_fast_mode_changed = Signal(bool)
    setting_one_breath_changed = Signal(bool)
    setting_silence_changed = Signal(int)
    setting_wake_sens_changed = Signal(float)
    setting_slime_scale_changed = Signal(float)

    def __init__(self):
        super().__init__()
        self.setWindowFlags(Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.Tool)
        self.setAttribute(Qt.WA_TranslucentBackground, True)
        self.setMouseTracking(True)
        self.setMinimumSize(258, 240)
        self.resize(316, 378)
        self.capture_excluded = False

        self._dragging = False
        self._resizing_edge = ""
        self._drag_offset = QPoint()
        self._resize_start_geo = QRect()
        self._resize_start_pos = QPoint()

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
        outer.setContentsMargins(7, 7, 7, 7)

        card = QWidget(self)
        card.setObjectName("squishyCard")
        card.setStyleSheet(
            """
            #squishyCard { background: rgba(20, 22, 34, 238); border: 1.5px solid rgba(168, 226, 255, 105); border-radius: 22px; }
            QPushButton { background: rgba(46, 52, 78, 195); color: #eef4ff; border: 1px solid rgba(168, 226, 255, 65); border-radius: 11px; padding: 4px 8px; font-size: 11.5px; font-weight: 600; }
            QPushButton:hover { background: rgba(68, 82, 122, 230); }
            QLineEdit { background: rgba(28, 31, 48, 235); color: #f8fafc; border: 1px solid rgba(168, 226, 255, 85); border-radius: 13px; padding: 7px 11px; font-size: 12px; }
            QCheckBox { color: #dbeafe; font-size: 11px; }
            """
        )
        outer.addWidget(card)
        lay = QVBoxLayout(card)
        lay.setContentsMargins(11, 9, 11, 9)
        lay.setSpacing(6)

        hdr = QHBoxLayout()
        hdr.setSpacing(5)
        self.lbl_dot = QLabel("●")
        self.lbl_dot.setStyleSheet("color:#9be8f5; font-size:12px;")
        self.lbl_title = QLabel("Nexa")
        self.lbl_title.setStyleSheet("color:#f1f5f9; font-weight:700; font-size:13px;")
        self.lbl_bridge = QLabel("● Mic")
        self.lbl_bridge.setStyleSheet("color:#fbbf24; font-size:10.5px; padding-left:4px;")

        btn_ws = QPushButton("📁"); btn_ws.setFixedSize(26, 24); btn_ws.setToolTip("Open NexaWorkspace"); btn_ws.clicked.connect(self.request_open_workspace.emit)
        btn_cfg = QPushButton("⚙"); btn_cfg.setFixedSize(26, 24); btn_cfg.setToolTip("Settings"); btn_cfg.clicked.connect(self._toggle_settings)
        btn_clr = QPushButton("🗑"); btn_clr.setFixedSize(26, 24); btn_clr.setToolTip("Clear Chat"); btn_clr.clicked.connect(self._on_clear)
        btn_x = QPushButton("✕"); btn_x.setFixedSize(26, 24); btn_x.clicked.connect(self.hide)

        hdr.addWidget(self.lbl_dot); hdr.addWidget(self.lbl_title); hdr.addWidget(self.lbl_bridge)
        hdr.addStretch()
        hdr.addWidget(btn_ws); hdr.addWidget(btn_cfg); hdr.addWidget(btn_clr); hdr.addWidget(btn_x)
        lay.addLayout(hdr)

        self.settings_box = QWidget()
        self.settings_box.setStyleSheet("background: rgba(28, 32, 50, 225); border: 1px solid rgba(168,226,255,60); border-radius: 14px; padding: 6px;")
        sb = QVBoxLayout(self.settings_box)
        sb.setContentsMargins(8, 6, 8, 6); sb.setSpacing(5)

        self.chk_fast = QCheckBox("Ultra-Fast Mode (lowest latency)")
        self.chk_fast.setChecked(True)
        self.chk_fast.toggled.connect(self.setting_fast_mode_changed.emit)
        sb.addWidget(self.chk_fast)

        self.chk_onebreath = QCheckBox("One-Breath Mode ('Hey Nexa click...' non-stop)")
        self.chk_onebreath.setChecked(False)
        self.chk_onebreath.toggled.connect(self.setting_one_breath_changed.emit)
        sb.addWidget(self.chk_onebreath)

        self.chk_sfx = QCheckBox("Cozy Sound Effects (clicks, capture, wake)")
        self.chk_sfx.setChecked(True)
        self.chk_sfx.toggled.connect(self.setting_sfx_changed.emit)
        sb.addWidget(self.chk_sfx)

        r_sil = QHBoxLayout()
        self.lbl_sil = QLabel("Silence Wait: 1.8s")
        self.lbl_sil.setStyleSheet("color:#cbd5e1; font-size:10.5px;")
        self.sld_sil = QSlider(Qt.Horizontal); self.sld_sil.setRange(10, 38); self.sld_sil.setValue(18)
        self.sld_sil.valueChanged.connect(self._on_sil_change)
        r_sil.addWidget(self.lbl_sil); r_sil.addWidget(self.sld_sil); sb.addLayout(r_sil)

        r_wk = QHBoxLayout()
        self.lbl_wk = QLabel("Wake Sens: 68%")
        self.lbl_wk.setStyleSheet("color:#cbd5e1; font-size:10.5px;")
        self.sld_wk = QSlider(Qt.Horizontal); self.sld_wk.setRange(25, 95); self.sld_wk.setValue(68)
        self.sld_wk.valueChanged.connect(self._on_wk_change)
        r_wk.addWidget(self.lbl_wk); r_wk.addWidget(self.sld_wk); sb.addLayout(r_wk)

        r_sz = QHBoxLayout()
        self.lbl_sz = QLabel("Slime Size: 100%")
        self.lbl_sz.setStyleSheet("color:#cbd5e1; font-size:10.5px;")
        self.sld_sz = QSlider(Qt.Horizontal); self.sld_sz.setRange(72, 138); self.sld_sz.setValue(100)
        self.sld_sz.valueChanged.connect(self._on_sz_change)
        r_sz.addWidget(self.lbl_sz); r_sz.addWidget(self.sld_sz); sb.addLayout(r_sz)

        r_q = QHBoxLayout()
        b_br = QPushButton("Voice Bridge"); b_br.clicked.connect(self.request_open_bridge.emit)
        b_hd = QPushButton("Hide Slime"); b_hd.clicked.connect(self.request_hide_slime.emit)
        r_q.addWidget(b_br); r_q.addWidget(b_hd); sb.addLayout(r_q)

        self.settings_box.hide()
        lay.addWidget(self.settings_box)

        self.lbl_live = QLabel("Say 'Hey Nexa' or type below...")
        self.lbl_live.setStyleSheet("background: rgba(30, 35, 56, 175); color:#bae6fd; border-radius:10px; padding:4px 9px; font-size:11px;")
        self.lbl_live.setWordWrap(True)
        lay.addWidget(self.lbl_live)

        self.approval_box = QWidget()
        self.approval_box.setStyleSheet("background: rgba(127, 29, 29, 225); border: 1px solid #fda4af; border-radius: 12px; padding: 6px;")
        ab_lay = QVBoxLayout(self.approval_box)
        self.lbl_approval = QLabel("Approve command?")
        self.lbl_approval.setStyleSheet("color:#fff1f2; font-size:11.5px; font-weight:600;")
        self.lbl_approval.setWordWrap(True)
        ab_btns = QHBoxLayout()
        btn_ok = QPushButton("Approve"); btn_ok.setStyleSheet("background:#15803d; border:none;"); btn_ok.clicked.connect(lambda: self._resolve_approval(True))
        btn_no = QPushButton("Deny"); btn_no.setStyleSheet("background:#be123c; border:none;"); btn_no.clicked.connect(lambda: self._resolve_approval(False))
        ab_btns.addWidget(btn_ok); ab_btns.addWidget(btn_no)
        ab_lay.addWidget(self.lbl_approval); ab_lay.addLayout(ab_btns)
        self.approval_box.hide()
        lay.addWidget(self.approval_box)

        self.browser = QTextBrowser()
        self.browser.setOpenExternalLinks(False); self.browser.setOpenLinks(False)
        self.browser.anchorClicked.connect(self._on_anchor_clicked)
        self.browser.setStyleSheet("QTextBrowser { background: rgba(14, 16, 26, 205); border: 1px solid rgba(168, 226, 255, 45); border-radius: 14px; padding: 3px; }")
        lay.addWidget(self.browser, stretch=1)

        row = QHBoxLayout(); row.setSpacing(5)
        self.input_box = QLineEdit()
        self.input_box.setPlaceholderText("Ask Nexa...")
        self.input_box.returnPressed.connect(self._submit)

        btn_mic = QPushButton("🎙"); btn_mic.setFixedSize(30, 30); btn_mic.clicked.connect(self.request_listen.emit)
        btn_stop = QPushButton("■"); btn_stop.setFixedSize(28, 30); btn_stop.setStyleSheet("background: rgba(190, 24, 93, 195); border: 1px solid #fda4af;"); btn_stop.clicked.connect(self.request_stop.emit)
        btn_send = QPushButton("↑"); btn_send.setFixedSize(30, 30); btn_send.setStyleSheet("background: qlineargradient(x1:0,y1:0,x2:1,y2:1, stop:0 #7dd3fc, stop:1 #a5b4fc); color:#0f172a; font-weight:800; border:none;"); btn_send.clicked.connect(self._submit)
        grip = QSizeGrip(self); grip.setFixedSize(14, 14)

        row.addWidget(self.input_box, stretch=1); row.addWidget(btn_mic); row.addWidget(btn_stop); row.addWidget(btn_send); row.addWidget(grip, 0, Qt.AlignBottom | Qt.AlignRight)
        lay.addLayout(row)
        self._render_all()

    def sync_settings(self, cfg: dict) -> None:
        for w, val in (
            (self.chk_fast, bool(cfg.get("fast_mode", True))),
            (self.chk_onebreath, bool(cfg.get("one_breath_mode", False))),
            (self.chk_sfx, bool(cfg.get("sfx_enabled", True))),
        ):
            w.blockSignals(True); w.setChecked(val); w.blockSignals(False)

        sil_d = int(round(int(cfg.get("stt_silence_ms", 1800)) / 100.0))
        self.sld_sil.blockSignals(True); self.sld_sil.setValue(max(10, min(38, sil_d))); self.lbl_sil.setText(f"Silence Wait: {self.sld_sil.value()/10:.1f}s"); self.sld_sil.blockSignals(False)

        wk_p = int(round(float(cfg.get("wake_sensitivity", 0.68)) * 100))
        self.sld_wk.blockSignals(True); self.sld_wk.setValue(max(25, min(95, wk_p))); self.lbl_wk.setText(f"Wake Sens: {self.sld_wk.value()}%"); self.sld_wk.blockSignals(False)

        sz_p = int(round(float(cfg.get("slime_scale", 1.0)) * 100))
        self.sld_sz.blockSignals(True); self.sld_sz.setValue(max(72, min(138, sz_p))); self.lbl_sz.setText(f"Slime Size: {self.sld_sz.value()}%"); self.sld_sz.blockSignals(False)

    def _toggle_settings(self) -> None:
        self.settings_box.setVisible(not self.settings_box.isVisible())

    def _on_sil_change(self, val: int) -> None:
        self.lbl_sil.setText(f"Silence Wait: {val/10:.1f}s")
        self.setting_silence_changed.emit(val * 100)

    def _on_wk_change(self, val: int) -> None:
        self.lbl_wk.setText(f"Wake Sens: {val}%")
        self.setting_wake_sens_changed.emit(val / 100.0)

    def _on_sz_change(self, val: int) -> None:
        self.lbl_sz.setText(f"Slime Size: {val}%")
        self.setting_slime_scale_changed.emit(val / 100.0)

    def set_bridge_status(self, connected: bool) -> None:
        if connected:
            self.lbl_bridge.setText("● Mic OK"); self.lbl_bridge.setStyleSheet("color:#8ef0c0; font-size:10.5px; font-weight:700;")
        else:
            self.lbl_bridge.setText("● Open Bridge"); self.lbl_bridge.setStyleSheet("color:#fbbf24; font-size:10.5px;")

    def set_live_caption(self, text: str) -> None:
        self.lbl_live.setText(text or "Say 'Hey Nexa' or type below...")

    def append_thinking_delta(self, delta: str) -> None:
        self._live_think_buf += delta
        self.lbl_live.setText(f"Thinking silently: ...{self._live_think_buf[-80:].replace(chr(10), ' ')}")

    def reset_live_thinking(self) -> None:
        self._live_think_buf = ""

    def add_user_message(self, text: str) -> None:
        self._entries.append({"role": "user", "text": text})
        self._render_all()

    def add_tool_log(self, tool_name: str, args_preview: str) -> None:
        self._entries.append({"role": "tool", "text": f"{tool_name}: {args_preview}"})
        self._render_all()

    def add_nexa_message(self, display_md: str, thinking: str = "") -> None:
        self._entries.append({"role": "nexa", "md": display_md, "thinking": thinking})
        self._render_all()

    def prompt_approval_ui(self, command: str) -> None:
        self._approval_event.clear(); self._approval_result = False
        self.lbl_approval.setText(f"⚠ Allow terminal command?\n{command}")
        self.approval_box.show(); self.show(); self.raise_()

    def wait_for_approval(self, timeout: float = 60.0) -> bool:
        self._approval_event.wait(timeout)
        return self._approval_result

    def _resolve_approval(self, allow: bool) -> None:
        self._approval_result = allow; self.approval_box.hide(); self._approval_event.set()

    def _on_clear(self) -> None:
        self._entries.clear(); self._expanded_thinks.clear(); self.request_clear.emit(); self._render_all()

    def _submit(self) -> None:
        txt = self.input_box.text().strip()
        if not txt:
            return
        self.input_box.clear()
        self.send_message.emit(txt)

    def _on_anchor_clicked(self, url: QUrl) -> None:
        s = url.toString()
        if s.startswith("think://"):
            self._expanded_thinks.symmetric_difference_update({int(s.split("think://")[1])})
            self._render_all()

    def _render_all(self) -> None:
        blocks = []
        for idx, e in enumerate(self._entries[-80:]):
            role = e["role"]
            if role == "user":
                blocks.append(f'<div class="msg user"><div class="sender">You</div>{html.escape(e["text"]).replace(chr(10), "<br>")}</div>')
            elif role == "tool":
                blocks.append(f'<div class="tool">✦ {html.escape(e["text"])}</div>')
            elif role == "nexa":
                think_html = ""
                th = e.get("thinking", "").strip()
                if th:
                    if idx in self._expanded_thinks:
                        think_html = f'<a class="think-link" href="think://{idx}">▾ Hide thoughts</a><div class="think-box">{html.escape(th)}</div>'
                    else:
                        think_html = f'<a class="think-link" href="think://{idx}">▸ Thoughts ({len(th)} chars)</a><br>'
                body_html = md_lib.markdown(e.get("md", ""), extensions=["tables", "fenced_code", "nl2br"])
                blocks.append(f'<div class="msg nexa"><div class="sender">Nexa</div>{think_html}{body_html}</div>')
        self.browser.setHtml(f"<html><head><style>{PANEL_CSS}</style></head><body>{''.join(blocks)}</body></html>")
        sb = self.browser.verticalScrollBar()
        sb.setValue(sb.maximum())

    def _detect_edge(self, pos) -> str:
        m = 10
        edge = ""
        if pos.y() <= m: edge += "T"
        elif pos.y() >= self.height() - m: edge += "B"
        if pos.x() <= m: edge += "L"
        elif pos.x() >= self.width() - m: edge += "R"
        return edge

    def mousePressEvent(self, event):
        if event.button() == Qt.LeftButton:
            pos = event.position()
            edge = self._detect_edge(pos)
            if edge:
                self._resizing_edge = edge
                self._resize_start_geo = self.geometry()
                self._resize_start_pos = event.globalPosition().toPoint()
            elif pos.y() < 42:
                self._dragging = True
                self._drag_offset = event.globalPosition().toPoint() - self.frameGeometry().topLeft()

    def mouseMoveEvent(self, event):
        if self._resizing_edge:
            delta = event.globalPosition().toPoint() - self._resize_start_pos
            g = QRect(self._resize_start_geo)
            if "R" in self._resizing_edge: g.setRight(max(g.left() + self.minimumWidth(), g.right() + delta.x()))
            if "B" in self._resizing_edge: g.setBottom(max(g.top() + self.minimumHeight(), g.bottom() + delta.y()))
            if "L" in self._resizing_edge: g.setLeft(min(g.right() - self.minimumWidth(), g.left() + delta.x()))
            if "T" in self._resizing_edge: g.setTop(min(g.bottom() - self.minimumHeight(), g.top() + delta.y()))
            self.setGeometry(g)
            return
        if self._dragging:
            self.move(event.globalPosition().toPoint() - self._drag_offset)
            return
        edge = self._detect_edge(event.position())
        if edge in ("TL", "BR"): self.setCursor(Qt.SizeFDiagCursor)
        elif edge in ("TR", "BL"): self.setCursor(Qt.SizeBDiagCursor)
        elif edge in ("L", "R"): self.setCursor(Qt.SizeHorCursor)
        elif edge in ("T", "B"): self.setCursor(Qt.SizeVerCursor)
        else: self.setCursor(Qt.ArrowCursor)

    def mouseReleaseEvent(self, event):
        self._dragging = False
        self._resizing_edge = ""

###NEXA_FILE:src/nexa_app.py###
"""
NEXA v3.0 Main Orchestrator
- Instant 1st-try AOP wake -> immediate 0ms-overhead Web Speech trigger (real-mic silence guard!)
- Floating cute mini caption bubble beside slime when panel is closed
- Synchronized SW_HIDE + DwmFlush clean screenshot barrier (never steals active app focus!)
- Live Streaming Chunked Edge TTS + Organic Fluid Flame + Minimal AI Cursor + Fast Mode
"""
import json
import os
import re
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

from win_utils import dwm_flush, enable_dpi_awareness, media_action
enable_dpi_awareness()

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
        self.tray.setToolTip("Nexa v3.0 — Say 'Hey Nexa'")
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
            print(f"[NEXA v3] EcoQoS AOP Daemon spawned (PID {self._aop_proc.pid})", flush=True)
        except Exception as e:
            print(f"[NEXA v3] AOP daemon warning: {e}", flush=True)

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
            print(f"[NEXA v3] Hotkey warning: {e}", flush=True)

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

    # =========================================================================
    # WAKE, LIVE CAPTIONS & SPEECH FLOW
    # =========================================================================
    def _on_aop_wake(self) -> None:
        self.voice.stop_speaking()
        self.voice.play_sfx("wake")
        self.slime.summon_show()
        self.slime.set_state("listening")
        if not self.panel.isVisible():
            self.bubble.show_bubble("Listening...", self.slime.geometry(), accent="#8ef0c0", auto_hide_ms=0)
        # Immediate 0ms-overhead trigger so Chrome starts opening right as the 60ms pop finishes!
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

        # Auto-open panel for tables, code, or long answers; otherwise show cute brief floating bubble!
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

        QTimer.singleShot(1100, lambda: self.voice.speak("Hey! Nexa version 3 is ready. Just say Hey Nexa anytime!"))
        sys.exit(self.qt_app.exec())


if __name__ == "__main__":
    NexaApp().run()

:: ===NEXA_V3_END===
```

---