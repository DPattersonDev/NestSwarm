@echo off
cd /d "%~dp0"
echo NestSwarm private local test - no public hosting.
echo.
ipconfig | findstr /i "IPv4"
echo.
set /p LANIP=Type your Windows Wi-Fi IPv4 address shown above: 
if "%LANIP%"=="" exit /b 1
echo In Safari on your iPhone (same trusted Wi-Fi), open:
echo http://%LANIP%:8765/index.html
echo Keep this window open. Ctrl+C stops the local test.
where py >nul 2>nul && (py -3 -m http.server 8765 --bind %LANIP% --directory game & goto end)
where python >nul 2>nul && (python -m http.server 8765 --bind %LANIP% --directory game & goto end)
echo Python not installed. Trying built-in Windows PowerShell server.
powershell -NoProfile -File "%~dp0Serve-Local.ps1" -Address "%LANIP%"
:end
pause
