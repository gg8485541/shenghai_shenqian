@echo off
setlocal
set "engine=E:\tools\Godot\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" set "engine=%~dp0build\engine48\Godot_v4.8-stable_win64.exe"
if not exist "%engine%" (
  echo Godot 4.8 was not found. Check the path in Godot48.cmd.
  pause
  exit /b 1
)
if not exist "%~dp0build" mkdir "%~dp0build"
if not exist "%~dp0build\.gdignore" type nul > "%~dp0build\.gdignore"
if /i "%~1"=="v3" (
  "%engine%" --path "%~dp0." --audio-driver Dummy --script res://tools/vfx_lab/gun.gd -- v3
) else if /i "%~1"=="mix" (
  "%engine%" --path "%~dp0." --audio-driver Dummy --script res://tools/vfx_lab/v3_mix.gd
) else if /i "%~1"=="trio" (
  "%engine%" --path "%~dp0." --audio-driver Dummy --script res://tools/vfx_lab/gun.gd -- trio
) else if /i "%~1"=="pair" (
  "%engine%" --path "%~dp0." --audio-driver Dummy --script res://tools/vfx_lab/gun.gd -- pair
) else if /i "%~1"=="pack" (
  "%engine%" --main-pack "%~dp0build\4.8\game.pck"
) else if /i "%~1"=="gun" (
  "%engine%" --path "%~dp0." --audio-driver Dummy --script res://tools/vfx_lab/gun.gd
) else if /i "%~1"=="editor" (
  "%engine%" --path "%~dp0." --editor
) else if /i "%~1"=="game" (
  "%engine%" --path "%~dp0."
) else (
  "%engine%" --path "%~dp0." res://body_lab.tscn
)
