@echo off
setlocal
cd /d "%~dp0"
if not exist ".venv\Scripts\python.exe" (
    echo [ERROR] Virtual environment not found. Please run setup.bat first!
    pause
    exit /b 1
)
".venv\Scripts\python.exe" -c "import socket, time; s=socket.socket(socket.AF_INET,socket.SOCK_DGRAM); s.sendto(b'{\"cmd\":\"shutdown\"}',('127.0.0.1',8766)); s.sendto(b'{\"event\":\"shutdown\"}',('127.0.0.1',8767)); s.close(); time.sleep(1.2)" >nul 2>&1
echo Starting NEXA V1 Companion (Developed by Saad Shareef)...
echo (Minimize this window or close it anytime to exit Nexa cleanly)
".venv\Scripts\python.exe" src\nexa_app.py
if errorlevel 1 (
    echo.
    echo [NEXA exited with an error. Review log above.]
    pause
)

