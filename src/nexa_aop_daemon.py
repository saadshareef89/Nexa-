"""Local wake-word detection with direct and far-field audio streams."""
import collections, json, queue, re, socket, sys, tempfile, threading, time
from pathlib import Path

ROOT_DIR = Path(sys.executable).resolve().parent if getattr(sys, "frozen", False) else Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT_DIR / "src"))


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
        self.barge_in_enabled = bool(self.cfg.get("barge_in_enabled", False))
        self.reload_requested = False

        self.noise_floor = 0.0012
        self.last_wake_ts = 0.0

    def _sens_to_params(self):
        s = max(0.0, min(1.0, self.sensitivity))
        score = round(1.90 + s * 1.45, 2)      # default 0.72 -> 2.94
        thresh = round(0.25 - s * 0.15, 3)     # default 0.72 -> 0.142
        return score, thresh

    @staticmethod
    def _keyword_list(path, score, threshold):
        # Per-keyword weights override Sherpa's constructor defaults.
        result = []
        for line in path.read_text(encoding="utf-8").splitlines():
            if not line.strip():
                continue
            line = re.sub(r"\s+[#:]-?\d+(?:\.\d+)?", "", line)
            tokens, separator, label = line.partition(" @")
            result.append(f"{tokens} :{score:.2f} #{threshold:.3f}{separator}{label}")
        return "\n".join(result)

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
                    elif cmd == "barge_in": self.barge_in_enabled = bool(msg.get("enabled", True))
                    elif cmd == "shutdown": self.running = False; break
                except socket.timeout: continue
                except Exception: continue
            sock.close()
        threading.Thread(target=loop, daemon=True).start()

    def _emit_wake(self, keyword: str, pass_name: str = "primary") -> None:
        now = time.monotonic()
        if now - self.last_wake_ts < 1.55: return
        self.last_wake_ts = now
        try:
            sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            sock.sendto(json.dumps({"event": "wake", "keyword": keyword, "pass": pass_name, "ts": time.time()}).encode("utf-8"), ("127.0.0.1", self.wake_port))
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
        score, threshold = self._sens_to_params()
        with tempfile.TemporaryDirectory(prefix="nexa-keywords-") as tmp:
            def make(name, boost, confidence):
                path = Path(tmp) / name
                path.write_text(self._keyword_list(kw_file, boost, confidence) + "\n", encoding="utf-8")
                return sherpa_onnx.KeywordSpotter(
                    tokens=tok, encoder=enc, decoder=dec, joiner=joi, num_threads=1,
                    max_active_paths=10, keywords_file=str(path), provider="cpu",
                )
            return make("primary", score, threshold), make("far-field", score + 0.25, max(0.08, threshold - 0.04))

    def run(self) -> None:
        print("[AOP] Started local wake-word listener", flush=True)
        self._start_ctrl_listener()
        try:
            import numpy as np, sounddevice as sd, sherpa_onnx
        except Exception as e:
            print(f"[AOP v5] Dependency error: {e}", flush=True); return

        kws_dir, kw_file = ROOT_DIR / "models" / "kws", ROOT_DIR / "models" / "keywords.txt"
        if not (kws_dir.exists() and kw_file.exists()): return

        k1, k2 = self._build_spotters(sherpa_onnx, kws_dir, kw_file)
        st1, st2 = k1.create_stream(), k2.create_stream()
        audio_q: queue.Queue = queue.Queue(maxsize=100)
        pre_roll = collections.deque(maxlen=48)
        active_speech, quiet_frames, dirty = False, 0, False
        hp_prev_x, hp_prev_y = 0.0, 0.0  # 85Hz high-pass state
        far_field_gain = 1.0

        def cb(indata, frames, ti, st):
            if not self.running: return
            try: audio_q.put_nowait(indata[:, 0].copy())
            except queue.Full:
                try: audio_q.get_nowait(); audio_q.put_nowait(indata[:, 0].copy())
                except Exception: pass

        try:
            try:
                sd.check_input_settings(channels=1, dtype="float32", samplerate=self.sample_rate)
                device_rate = self.sample_rate
            except (ValueError, sd.PortAudioError):
                device_rate = round(sd.query_devices(kind="input")["default_samplerate"])
            input_block = max(1, round(device_rate / 100))
            source_indexes = np.arange(input_block)
            output_indexes = np.arange(self.frame_size) * device_rate / self.sample_rate
            filter_coefficient = 0.967
            filter_powers = filter_coefficient ** np.arange(1, self.frame_size + 1, dtype=np.float64)
            filter_weights = filter_coefficient / filter_powers
            with sd.InputStream(samplerate=device_rate, channels=1, dtype="float32", blocksize=input_block, latency="low", callback=cb):
                while self.running:
                    if self.reload_requested:
                        self.reload_requested = False
                        try:
                            k1, k2 = self._build_spotters(sherpa_onnx, kws_dir, kw_file)
                            st1, st2 = k1.create_stream(), k2.create_stream()
                            dirty = active_speech = False
                            pre_roll.clear()
                        except Exception: pass
                    try: chunk = audio_q.get(timeout=0.35)
                    except queue.Empty: continue
                    if device_rate != self.sample_rate:
                        chunk = np.interp(output_indexes, source_indexes, chunk).astype(np.float32)

                    if self.paused_for_stt or self.paused_for_one_breath or (self.muted_for_tts and not self.barge_in_enabled):
                        pre_roll.clear()
                        if dirty: k1.reset_stream(st1); k2.reset_stream(st2); dirty = False
                        active_speech = False; continue

                    # Remove low-frequency noise before amplifying speech.
                    delta = np.diff(chunk.astype(np.float64), prepend=hp_prev_x)
                    hp64 = filter_powers * (hp_prev_y + np.cumsum(delta * filter_weights))
                    hp_prev_x, hp_prev_y = float(chunk[-1]), float(hp64[-1])
                    hp = hp64.astype(np.float32)

                    rms = float(np.sqrt(np.mean(hp * hp)) + 1e-9)
                    gate = max(0.035, self.noise_floor * 5.0) if self.muted_for_tts else max(0.00025, self.noise_floor * 1.35)

                    if rms >= gate:
                        quiet_frames = 0
                        if not active_speech:
                            active_speech = True
                            # Keep one gain for the utterance so quiet phonemes are not distorted.
                            far_field_gain = min(16.0, max(1.0, 0.045 / max(rms, self.noise_floor * 4, 0.002)))
                            if pre_roll:
                                prefix = np.concatenate(pre_roll)
                                st1.accept_waveform(self.sample_rate, prefix)
                                if not self.muted_for_tts:
                                    st2.accept_waveform(self.sample_rate, np.clip(prefix * far_field_gain, -1.0, 1.0))
                                pre_roll.clear()
                    else:
                        if not active_speech:
                            if not self.muted_for_tts:
                                self.noise_floor = 0.985 * self.noise_floor + 0.015 * rms
                            pre_roll.append(chunk)
                            continue
                        quiet_frames += 1
                        if quiet_frames > 85:
                            active_speech = False
                            if dirty: k1.reset_stream(st1); k2.reset_stream(st2); dirty = False
                            pre_roll.append(chunk)
                            continue

                    st1.accept_waveform(self.sample_rate, chunk); dirty = True
                    while k1.is_ready(st1): k1.decode_stream(st1)
                    r1 = k1.get_result(st1)
                    if r1:
                        k1.reset_stream(st1); k2.reset_stream(st2); dirty = False; active_speech = False
                        self._emit_wake(r1, "primary"); continue

                    # Both decoders need the entire utterance, including louder syllables.
                    if not self.muted_for_tts:
                        st2.accept_waveform(self.sample_rate, np.clip(chunk * far_field_gain, -1.0, 1.0))
                        while k2.is_ready(st2): k2.decode_stream(st2)
                        r2 = k2.get_result(st2)
                        if r2:
                            k1.reset_stream(st1); k2.reset_stream(st2); dirty = False; active_speech = False
                            self._emit_wake(r2, "far_field"); continue
        except Exception as e:
            print(f"[AOP v5] Mic stream error: {e}", flush=True)


if __name__ == "__main__":
    NexaAOPDaemon().run()

