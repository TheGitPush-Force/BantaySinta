@echo off
cd /d %~dp0\..
py -V:3.11 -m venv .venv
if errorlevel 1 (
    echo Python 3.11 not found. Run: py install 3.11
    pause
    exit /b 1
)
.venv\Scripts\python.exe -m pip install --upgrade pip
.venv\Scripts\python.exe -m pip install dlib-bin
.venv\Scripts\python.exe -m pip install face_recognition --no-deps
.venv\Scripts\python.exe -m pip install -r python\requirements.txt
echo.
echo Setup done. Copy .env.example to .env and fill it in, then run .venv\Scripts\python.exe python\backend\server.py
pause