@echo off
setlocal
cd /d "%~dp0"

if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Run fix.bat inside F:\a\NEX\ next to start.bat!
    pause
    exit /b 1
)

echo [1/2] Installing httpx for warm keep-alive speed...
".venv\Scripts\pip.exe" install --prefer-binary httpx --quiet

echo [2/2] Adding safe fallback in src\brain_nemotron.py...
".venv\Scripts\python.exe" -c "import pathlib; p=pathlib.Path('src/brain_nemotron.py'); s=p.read_text('utf-8'); s=s.replace('import httpx\n', 'try:\n    import httpx\nexcept ImportError:\n    httpx = None\n'); s=s.replace('            # Persistent warm HTTP keep-alive connection pool saves ~150-300ms per turn/step!\n            http_client = httpx.Client(\n                timeout=httpx.Timeout(120.0, connect=10.0),\n                limits=httpx.Limits(max_keepalive_connections=4, max_connections=8, keepalive_expiry=90.0),\n            )\n            self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=http_client)', '            if httpx is not None:\n                http_client = httpx.Client(\n                    timeout=httpx.Timeout(120.0, connect=10.0),\n                    limits=httpx.Limits(max_keepalive_connections=4, max_connections=8, keepalive_expiry=90.0),\n                )\n                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key, http_client=http_client)\n            else:\n                self.client = OpenAI(base_url=self.base_url, api_key=self.api_key)'); p.write_text(s,'utf-8'); print('      Patched cleanly!')"

echo Launching Nexa...
start "" "%CD%\start.bat"