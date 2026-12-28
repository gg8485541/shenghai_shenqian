@echo off
setlocal
godot.exe --path "%~dp0..\.." --audio-driver Dummy --script res://tools/diver_v3/preview_v35.gd
if errorlevel 1 pause
