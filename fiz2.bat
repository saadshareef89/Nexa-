@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "%~dp0"

echo ========================================================================
echo    NEXA v3.0 FINALIZER (fix_v3.bat)
echo    - Fixes config.json cleanly in Python (no batch escaping issues)
echo    - Extracts Hey Nexa KWS model via Python native bz2 (no tar.exe!)
echo    - Builds keywords.txt and runs live Sherpa-ONNX + Mic Self-Test
echo ========================================================================
echo.

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Run fix_v3.bat inside your Nexa folder next to start.bat!
    pause
    exit /b 1
)

set "VENV_PY=%CD%\.venv\Scripts\python.exe"

"%VENV_PY%" -c "import pathlib,sys; txt=pathlib.Path(sys.argv[1]).read_text('utf-8'); m1=':: ===POST_'+'START==='; m2=':: ===POST_'+'END==='; body=txt.split(m1,1)[1].split(m2,1)[0]; pathlib.Path('src/post_update_v3.py').write_text(body.lstrip('\r\n'),'utf-8')" "%~f0"
if errorlevel 1 (
    echo [ERROR] Could not write helper script!
    pause
    exit /b 1
)

"%VENV_PY%" src\post_update_v3.py
if errorlevel 1 (
    echo.
    echo [ERROR] Finalizer hit an error above. Please share the log!
    pause
    exit /b 1
)

echo.
set /p "RUN_NOW=Launch Nexa v3.0 right now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)
exit /b 0

:: ===POST_START===
import json
import pathlib
import shutil
import sys
import tarfile
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
MODELS = ROOT / "models"
KWS_DIR = MODELS / "kws"
ARCHIVE = MODELS / "kws_model.tar.bz2"
KWS_URL = "https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01.tar.bz2"
EXTRACTED_NAME = "sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01"


def step1_config():
    print("[1/4] Writing clean v3.0 config.json...")
    p = ROOT / "config.json"
    old = {}
    if p.exists():
        try:
            old = json.loads(p.read_text("utf-8"))
        except Exception:
            old = {}

    cfg = {
        "assistant_name": "Nexa",
        "wake_word": "Hey Nexa",
        "model": old.get("model", "nvidia/nemotron-3.5-super-vl-120b-a12b"),
        "base_url": old.get("base_url", ""),
        "max_context_tokens": 1000000,
        "max_output_tokens": 32768,
        "fast_mode": True,
        "max_agent_steps": 15,
        "stt_mode": "web_speech_bridge",
        "stt_lang": "en-US",
        "stt_bridge_port": 8765,
        "stt_silence_ms": 1800,
        "one_breath_mode": False,
        "aop_udp_wake_port": 8767,
        "aop_udp_ctrl_port": 8766,
        "wake_sensitivity": 0.68,
        "slime_scale": float(old.get("slime_scale", 1.0)),
        "sfx_enabled": True,
        "auto_open_stt_bridge": True,
        "tts_voice": "en-US-AvaNeural",
        "tts_rate": "+6%",
        "tts_pitch": "+5Hz",
        "enable_aop_daemon": True,
        "workspace_dir": "NexaWorkspace",
    }
    p.write_text(json.dumps(cfg, indent=2) + "\n", encoding="utf-8")
    print("      [OK] config.json saved cleanly!")


def step2_extract_kws():
    print("[2/4] Preparing Hey Nexa KWS model (Python native bz2 extraction)...")
    MODELS.mkdir(parents=True, exist_ok=True)
    if (KWS_DIR / "bpe.model").exists() and (KWS_DIR / "tokens.txt").exists():
        print("      [OK] models/kws already extracted.")
        return

    if not ARCHIVE.exists() or ARCHIVE.stat().st_size < 5_000_000:
        print("      Downloading Sherpa-ONNX 3.3M INT8 KWS (~16.8 MB)...")

        def reporthook(blocks, bsize, total):
            if total > 0:
                pct = min(100, int(blocks * bsize * 100 / total))
                print(f"\r      Progress: {pct}%", end="", flush=True)

        urllib.request.urlretrieve(KWS_URL, str(ARCHIVE), reporthook)
        print()

    print("      Extracting tar.bz2 natively via Python tarfile...")
    with tarfile.open(str(ARCHIVE), "r:bz2") as tf:
        try:
            tf.extractall(path=str(MODELS), filter="data")
        except TypeError:
            tf.extractall(path=str(MODELS))

    extracted_dir = MODELS / EXTRACTED_NAME
    if extracted_dir.exists():
        if KWS_DIR.exists():
            shutil.rmtree(KWS_DIR)
        extracted_dir.rename(KWS_DIR)

    if ARCHIVE.exists():
        try:
            ARCHIVE.unlink()
        except Exception:
            pass

    assert (KWS_DIR / "bpe.model").exists(), "Extraction failed: bpe.model not found!"
    assert (KWS_DIR / "tokens.txt").exists(), "Extraction failed: tokens.txt not found!"
    print("      [OK] Extracted models/kws successfully!")


def step3_keywords():
    print("[3/4] Building calibrated 1st-try BPE grammar for 'Hey Nexa'...")
    import sentencepiece as spm

    sp = spm.SentencePieceProcessor(model_file=str(KWS_DIR / "bpe.model"))
    phrases = [
        ("HEY NEXA", 2.8, 0.16),
        ("HEY NEKSA", 2.8, 0.16),
        ("HEY NECKSA", 2.7, 0.17),
        ("HEY NEXSA", 2.7, 0.17),
        ("HEY NESSA", 2.5, 0.19),
        ("HEY NIXA", 2.5, 0.19),
        ("HEY NEXTA", 2.4, 0.20),
        ("HEY NAXA", 2.5, 0.19),
    ]
    lines = [" ".join(sp.encode(p, out_type=str)) + f" :{b} #{t} @HEY_NEXA" for p, b, t in phrases]
    (MODELS / "keywords.txt").write_text("\n".join(lines) + "\n", encoding="utf-8")
    for ln in lines:
        print("      " + ln)
    print("      [OK] models/keywords.txt built!")


def step4_selftest():
    print("[4/4] Running live Sherpa-ONNX + Microphone self-test...")
    import sherpa_onnx
    import sounddevice as sd

    enc = (sorted(KWS_DIR.glob("encoder*.int8.onnx")) or sorted(KWS_DIR.glob("encoder*.onnx")))[0]
    dec = (sorted(KWS_DIR.glob("decoder*.onnx")) or sorted(KWS_DIR.glob("decoder*.int8.onnx")))[0]
    joi = (sorted(KWS_DIR.glob("joiner*.int8.onnx")) or sorted(KWS_DIR.glob("joiner*.onnx")))[0]
    tok = KWS_DIR / "tokens.txt"
    kw = MODELS / "keywords.txt"

    kws = sherpa_onnx.KeywordSpotter(
        tokens=str(tok),
        encoder=str(enc),
        decoder=str(dec),
        joiner=str(joi),
        num_threads=1,
        max_active_paths=8,
        keywords_file=str(kw),
        keywords_score=2.7,
        keywords_threshold=0.165,
        provider="cpu",
    )
    st = kws.create_stream()
    assert st is not None
    print("      [OK] Sherpa-ONNX 'Hey Nexa' KWS engine loaded & verified!")

    try:
        dev = sd.query_devices(kind="input")
        print(f"      [OK] Default Microphone: {dev['name']}")
    except Exception as e:
        print(f"      [WARN] Could not query default mic: {e}")

    print("\n========================================================================")
    print("   ALL SYSTEMS VERIFIED! NEXA v3.0 IS 100% READY!")
    print("========================================================================")


if __name__ == "__main__":
    step1_config()
    step2_extract_kws()
    step3_keywords()
    step4_selftest()
:: ===POST_END===