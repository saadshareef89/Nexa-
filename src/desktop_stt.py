"""Capture a desktop voice command and transcribe it using NVIDIA Riva."""
import os
import time
import numpy as np


def transcribe_pcm(pcm, language="multi"):
    import riva.client
    key = os.getenv("NVIDIA_API_KEY", "").strip()
    if not key or "PASTE_YOUR_KEY" in key:
        raise RuntimeError("NVIDIA speech needs your API key.")
    auth = riva.client.Auth(uri="grpc.nvcf.nvidia.com:443", use_ssl=True, metadata_args=[
        ["function-id", "b702f636-f60c-4a3d-a6f4-f3568c13bd7d"],
        ["authorization", "Bearer " + key],
    ])
    config = riva.client.RecognitionConfig(encoding=riva.client.AudioEncoding.LINEAR_PCM,
        sample_rate_hertz=16000, language_code=(language.split("-", 1)[0].lower() if language else "multi"), max_alternatives=1)
    call = riva.client.ASRService(auth).offline_recognize(pcm, config, future=True)
    try:
        response = call.result(timeout=25)
    except Exception:
        call.cancel()
        raise
    return " ".join(part.alternatives[0].transcript for part in response.results if part.alternatives).strip()


def capture_command(cancel, silence_seconds, on_ready):
    import sounddevice as sd
    rate = int(sd.query_devices(kind="input")["default_samplerate"])
    block = max(1, rate // 20)
    from collections import deque
    preroll = deque(maxlen=5)
    blocks = []
    floor = 0.0006
    speech = False
    with sd.InputStream(samplerate=rate, channels=1, dtype="float32", blocksize=block) as mic:
        on_ready()
        start = last_speech = time.monotonic()
        while not cancel.is_set() and time.monotonic() - start < 28:
            frame, _ = mic.read(block)
            samples = frame[:, 0].copy()
            rms = float(np.sqrt(np.mean(frame**2)))
            now = time.monotonic()
            if rms > max(0.0012, floor * 2.7):
                if not speech:
                    blocks.extend(preroll)
                    preroll.clear()
                speech = True
                last_speech = now
            elif not speech:
                floor = 0.95 * floor + 0.05 * rms
            if speech:
                blocks.append(samples)
            else:
                preroll.append(samples)
            if (speech and now - last_speech >= silence_seconds) or (not speech and now - start >= 8):
                break
    if not speech or cancel.is_set():
        return b""
    samples = np.concatenate(blocks)
    if rate != 16000:
        samples = np.interp(np.arange(0,len(samples),rate / 16000), np.arange(len(samples)), samples)
    return (np.clip(samples,-1,1) * 32767).astype("<i2").tobytes()
