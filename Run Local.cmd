@echo off
setlocal
set "engine=%~dp0..\..\2026-12-15\godot-building-sprites\work\engine\Godot_v4.8-stable_win64.exe"
if exist "%engine%" (
    start "" "%engine%" --path "%~dp0." --windowed --resolution 1000x620 --position 100,100
) else (
    godot --path "%~dp0."
    if errorlevel 1 pause
)
