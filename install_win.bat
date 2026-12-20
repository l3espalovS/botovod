@echo off
chcp 65001 >nul
echo === Установка курса: Windows ===
python --version >nul 2>&1
if errorlevel 1 (
  echo Python не найден. Открываю python.org -- при установке поставь галочку "Add Python to PATH".
  start https://www.python.org/downloads/
  pause & exit /b 1)
echo Python найден, зависимостей больше нет. Запуск: start_win.bat
pause
