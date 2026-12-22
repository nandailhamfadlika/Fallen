@echo off
setlocal
set "ENGINE=%~dp0Godot_v4.7-stable_win64.exe"
if not exist "%ENGINE%" set "ENGINE=%GODOT%"
if not exist "%ENGINE%" (
    echo Godot 4.7 x64 diperlukan. Taruh Godot_v4.7-stable_win64.exe di folder FALLEN atau atur GODOT.
    pause
    exit /b 1
)
if not exist "%~dp0.godot\extension_list.cfg" (
    echo Buka project.godot di editor Godot 4.7 untuk impor awal Effekseer.
    pause
    exit /b 1
)
start "" "%ENGINE%" --path "%~dp0." %*
