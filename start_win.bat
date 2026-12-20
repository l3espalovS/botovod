@echo off
chcp 65001 >nul
cd /d "%~dp0"
start "courseweb" /min cmd /c "python courseweb.py > course.log 2>&1"
timeout /t 2 /nobreak >nul
start "" http://127.0.0.1:8910
echo Курс запущен: http://127.0.0.1:8910
