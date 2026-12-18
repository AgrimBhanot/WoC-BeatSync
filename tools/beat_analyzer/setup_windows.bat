@echo off
rem Sets up the beat analyzer for the game (Windows). Run once by double-clicking.
cd /d "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
  echo Python was not found. Install Python 3.12 from https://www.python.org/downloads/ ^(tick "Add python.exe to PATH"^) and run this again.
  pause
  exit /b 1
)
if not exist .venv (
  echo Creating virtual environment...
  py -3 -m venv .venv
)
echo Installing librosa and friends ^(a few minutes the first time^)...
.venv\Scripts\python.exe -m pip install --upgrade pip
.venv\Scripts\python.exe -m pip install -r requirements.txt
if errorlevel 1 (
  echo Installation failed, see the messages above.
  pause
  exit /b 1
)
echo.
echo Done. The game will now find the analyzer automatically.
echo Optional, better beat tracking: .venv\Scripts\python.exe -m pip install -r requirements-neural.txt
pause
