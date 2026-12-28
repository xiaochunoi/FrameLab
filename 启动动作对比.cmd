@echo off
setlocal
cd /d "%~dp0"
set "ENGINE=%USERPROFILE%\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if defined GODOT_EXE set "ENGINE=%GODOT_EXE%"
if exist "%ENGINE%" (
 start "" /wait "%ENGINE%" --path "%~dp0." -- --practice
 exit /b 0
)
where godot >nul 2>nul && (start "" /wait godot --path "%~dp0." -- --practice & exit /b 0)
echo Set GODOT_EXE or open project.godot in Godot 4.8 and press F5.
pause
