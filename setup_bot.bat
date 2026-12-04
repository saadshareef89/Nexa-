@echo off
setlocal
cd /d "%~dp0"
".venv\Scripts\python.exe" -m pip install nvidia-riva-client imageio-ffmpeg
if errorlevel 1 exit /b 1
".venv\Scripts\python.exe" src\telegram_gateway.py
pause
