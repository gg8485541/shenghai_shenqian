@echo off
setlocal
pushd "%~dp0..\.."
if not defined GODOT set "GODOT=E:\tools\Godot\Godot_v4.4-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=godot"
"%GODOT%" --audio-driver Dummy --resolution 1280x720 --script res://tools/vfx_lab/preview.gd
if errorlevel 1 pause
popd
