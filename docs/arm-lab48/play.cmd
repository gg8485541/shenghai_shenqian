@echo off
setlocal
set "lab=%~dp0..\..\build\arm48"
set "engine=%~dp0..\..\build\engine48\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" goto missing
if not exist "%lab%\arm_lab.tscn" goto missing
if /I "%~1"=="--smoke" (
  "%~dp0..\..\build\engine48\Godot_v4.8-stable_win64_console.exe" --path "%lab%" --audio-driver Dummy --quit-after 8 res://arm_lab.tscn
) else (
  "%engine%" --path "%lab%" --audio-driver Dummy res://arm_lab.tscn
)
exit /b %errorlevel%
:missing
echo The local Godot 4.8 build is missing. See README.md for setup.
pause
exit /b 1
