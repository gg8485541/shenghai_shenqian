@echo off
setlocal
set "engine=F:\Tools\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=%~dp0build\engine48\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" (
  echo Godot 4.8 was not found. Check the path in Godot48.cmd.
  pause
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
if not exist "%~dp0build\.gdignore" type nul > "%~dp0build\.gdignore"
if /i "%~1"=="editor" (
  "%engine%" --path "%~dp0." --editor
) else if /i "%~1"=="game" (
  "%engine%" --path "%~dp0."
) else (
  "%engine%" --path "%~dp0." res://body_lab.tscn
)
