@echo off
setlocal
cd /d "%~dp0..\.."
set "ENGINE=D:\Godot_v4.7.2-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=godot.exe"
if not exist ".godot\global_script_class_cache.cfg" ("%ENGINE%" --headless --import || exit /b 1)
"%ENGINE%" --path . --windowed --resolution 1280x720 --script res://tests/routing/practice.gd -- %*
