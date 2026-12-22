@echo off
setlocal
set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
if not exist "%~dp0.godot\mythoria_vfx_v1.txt" (
    echo Preparando os novos efeitos e sons do Mythoria...
    "%GODOT%" --headless --editor --path "%~dp0." --import --quit
    if errorlevel 1 (
        echo Falha ao importar. Abra o projeto no editor Godot e tente novamente.
        pause
        exit /b 1
    )
    echo 1>"%~dp0.godot\mythoria_vfx_v1.txt"
)
start "" "%GODOT%" --path "%~dp0."
