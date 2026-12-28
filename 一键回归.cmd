@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\tools\regression.ps1"
set "RESULT=%ERRORLEVEL%"
pause
exit /b %RESULT%
