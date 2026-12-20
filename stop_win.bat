@echo off
chcp 65001 >nul
powershell -NoProfile -Command "Get-CimInstance Win32_Process | ? { $_.CommandLine -match 'courseweb' } | % { Stop-Process -Id $_.ProcessId -Force }"
echo Курс остановлен.
pause
