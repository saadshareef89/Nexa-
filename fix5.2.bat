@echo off
setlocal
cd /d "%~dp0"

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Place repair_and_test.bat next to start.bat!
    pause
    exit /b 1
)

echo [1/2] Repairing paste-seam indentation in src\tools_pc.py...
".venv\Scripts\python.exe" -c "import pathlib, re; p=pathlib.Path('src/tools_pc.py'); s=p.read_text('utf-8'); clean='''    def focus_window(self, title_substring: str) -> str:\n        self._check_abort(); tgt, u32, found = title_substring.strip().lower(), ctypes.windll.user32, [None, \"\"]\n        @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)\n        def cb(hwnd, lp):\n            if u32.IsWindowVisible(hwnd):\n                n = u32.GetWindowTextLengthW(hwnd)\n                if n > 0:\n                    b = ctypes.create_unicode_buffer(n + 1); u32.GetWindowTextW(hwnd, b, n + 1)\n                    if tgt in b.value.lower(): found[0], found[1] = hwnd, b.value; return False\n            return True\n        u32.EnumWindows(cb, 0)\n        if not found[0]: return f\"No visible window matching '{title_substring}'.\"\n        self.on_status(\"control\", f\"Focusing {found[1][:24]}\"); u32.ShowWindow(found[0], 9); u32.SetForegroundWindow(found[0]); time.sleep(0.12)\n        return f\"Focused: {found[1]}\"\n\n'''; ns, n = re.subn(r'    def focus_window\(.*?(?=    def _safe_ws_path\()', clean, s, count=1, flags=re.DOTALL); assert n == 1, 'Could not locate focus_window block!'; p.write_text(ns, 'utf-8'); print('      [OK] Fixed src/tools_pc.py cleanly!')"
if errorlevel 1 (
    pause
    exit /b 1
)

echo [2/2] Running Full 8-Point Lightweight Verification Suite...
echo.
".venv\Scripts\python.exe" src\test_fix5_suite.py
if errorlevel 1 (
    echo.
    echo [WARN] Some checks reported issues above. Share the output!
    pause
    exit /b 1
)

echo.
set /p "RUN_NOW=ALL 8 TESTS PASSED! Launch lightweight Nexa v5.1 now? (Y/N): "
if /i "%RUN_NOW%"=="Y" (
    start "" "%CD%\start.bat"
)