@echo off
chcp 65001 >nul
setlocal

set OUT=bot_dump.txt
if exist "%OUT%" del "%OUT%"

echo ===== BOT PROJECT DUMP ===== > "%OUT%"
echo Date: %date% %time% >> "%OUT%"
echo Folder: %CD% >> "%OUT%"
echo. >> "%OUT%"

for /r %%F in (*.py *.json *.md) do (
    setlocal enabledelayedexpansion
    set "FP=%%F"
    echo !FP!| findstr /i "bot_dump __pycache__" >nul
    if errorlevel 1 (
        echo.>>"%OUT%"
        echo ==================== FILE: !FP! ====================>>"%OUT%"
        echo.>>"%OUT%"
        type "!FP!" >> "%OUT%"
        echo.>>"%OUT%"
        echo ==================== END: !FP! ==================== >> "%OUT%"
    )
    endlocal
)

echo.
echo Done: %OUT%
pause

