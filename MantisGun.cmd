@echo off
setlocal
set "engine=E:\tools\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=%~dp0build\engine48\Godot_v4.8-stable_win64.exe"
"%engine%" --path "%~dp0." res://tools/vine_lance/mantis.tscn

