"""
Native Windows 10/11 OS OCR (Windows.Media.Ocr) — Zero heavy ONNX/PyTorch models!
Uses a lightweight on-demand PowerShell WinRT worker that auto-exits after 20s idle,
keeping 0% CPU and 0 MB RAM while gaming.
"""
import json, os, subprocess, tempfile, threading, time
from pathlib import Path
from typing import Any, Dict, List
from PIL import Image

_PS_WORKER = r"""
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType=WindowsRuntime]
$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Foundation, ContentType=WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Foundation, ContentType=WindowsRuntime]

$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
    $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and
    $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
})[0]

function Await-WinRT($op, $type) {
    $m = $asTaskGeneric.MakeGenericMethod($type)
    $t = $m.Invoke($null, @($op))
    $t.Wait()
    return $t.Result
}

$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if ($null -eq $engine) {
    [Console]::Out.WriteLine('{"error":"OcrEngine unavailable"}')
    exit 0
}

[Console]::Out.WriteLine('{"ready":true}')
[Console]::Out.Flush()

while ($null -ne ($line = [Console]::In.ReadLine())) {
    $path = $line.Trim()
    if ($path -eq '__EXIT__') { break }
    if (-not (Test-Path -LiteralPath $path)) {
        [Console]::Out.WriteLine('{"words":[]}')
        [Console]::Out.Flush()
        continue
    }
    try {
        $file = Await-WinRT ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
        $stream = Await-WinRT ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
        $decoder = Await-WinRT ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
        $bmp = Await-WinRT ($decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
        $res = Await-WinRT ($engine.RecognizeAsync($bmp)) ([Windows.Media.Ocr.OcrResult])
        $words = @()
        foreach ($ln in $res.Lines) {
            foreach ($w in $ln.Words) {
                $r = $w.BoundingRect
                $words += @{
                    text = $w.Text
                    x = [int][Math]::Round($r.X)
                    y = [int][Math]::Round($r.Y)
                    w = [int][Math]::Round($r.Width)
                    h = [int][Math]::Round($r.Height)
                }
            }
        }
        $stream.Dispose()
        $bmp.Dispose()
        [Console]::Out.WriteLine((@{words=$words} | ConvertTo-Json -Compress))
    } catch {
        [Console]::Out.WriteLine((@{words=@(); error=$_.Exception.Message} | ConvertTo-Json -Compress))
    }
    [Console]::Out.Flush()
}
"""


class _WinOcrWorker:
    def __init__(self, idle_sec: float = 20.0):
        self._lock = threading.Lock()
        self._proc: subprocess.Popen | None = None
        self._last_used = 0.0
        self._idle_sec = idle_sec
        self._reaper_started = False

    def _ensure_reaper(self) -> None:
        if self._reaper_started:
            return
        self._reaper_started = True
        def _reap():
            while True:
                time.sleep(5.0)
                with self._lock:
                    if self._proc and (time.time() - self._last_used > self._idle_sec):
                        self._kill_locked()
        threading.Thread(target=_reap, daemon=True).start()

    def _kill_locked(self) -> None:
        if self._proc:
            try:
                if self._proc.stdin:
                    self._proc.stdin.write("__EXIT__\n"); self._proc.stdin.flush()
                self._proc.terminate()
            except Exception:
                pass
            self._proc = None

    def _start_locked(self) -> bool:
        self._ensure_reaper()
        if self._proc and self._proc.poll() is None:
            return True
        cf = getattr(subprocess, "CREATE_NO_WINDOW", 0)
        self._proc = subprocess.Popen(
            ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", _PS_WORKER],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
            text=True, encoding="utf-8", creationflags=cf,
        )
        try:
            ready_line = self._proc.stdout.readline().strip() if self._proc.stdout else ""
            data = json.loads(ready_line) if ready_line else {}
            if data.get("ready"):
                self._last_used = time.time()
                return True
        except Exception:
            pass
        self._kill_locked()
        return False

    def recognize_file(self, img_path: str) -> List[Dict[str, Any]]:
        with self._lock:
            if not self._start_locked() or not self._proc or not self._proc.stdin or not self._proc.stdout:
                return []
            try:
                self._proc.stdin.write(img_path + "\n")
                self._proc.stdin.flush()
                line = self._proc.stdout.readline().strip()
                self._last_used = time.time()
                if not line:
                    self._kill_locked()
                    return []
                obj = json.loads(line)
                return obj.get("words") or []
            except Exception:
                self._kill_locked()
                return []


_WORKER = _WinOcrWorker()


def ocr_image_words(img: Image.Image, max_words: int = 55) -> List[Dict[str, Any]]:
    """Run Native Windows.Media.Ocr on a PIL image and return word bounding boxes."""
    tmp_path = None
    try:
        fd, tmp_path = tempfile.mkstemp(prefix="nexa_ocr_", suffix=".png")
        os.close(fd)
        img.convert("RGB").save(tmp_path, format="PNG", compress_level=1)
        words = _WORKER.recognize_file(tmp_path)
        out: List[Dict[str, Any]] = []
        for w in words:
            txt = (w.get("text") or "").strip()
            if len(txt) < 2:
                continue
            x, y, bw, bh = int(w.get("x", 0)), int(w.get("y", 0)), int(w.get("w", 0)), int(w.get("h", 0))
            if bw < 6 or bh < 6:
                continue
            out.append({"text": txt, "bbox": (x, y, x + bw, y + bh), "cx": x + bw // 2, "cy": y + bh // 2})
            if len(out) >= max_words:
                break
        return out
    except Exception:
        return []
    finally:
        if tmp_path:
            try:
                os.remove(tmp_path)
            except Exception:
                pass
