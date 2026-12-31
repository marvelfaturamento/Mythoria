@echo off
setlocal
set "GODOT=D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
rem Confere os arquivos importados de verdade, e nao apenas um marcador:
rem se o cache for limpo ou um Pull trouxer efeitos novos, importa outra vez.
call :conferir
if defined FALTA (
    echo Preparando os equipamentos, efeitos e sons do Mythoria. Pode levar alguns minutos...
    "%GODOT%" --headless --editor --path "%~dp0." --import --quit
    if errorlevel 1 (
        echo Falha ao importar. Abra o projeto no editor Godot e tente novamente.
        pause
        exit /b 1
    )
    call :conferir
)
if defined FALTA (
    echo Aviso: alguns recursos ainda nao foram importados. O jogo vai abrir com visual simples.
    pause
)
start "" "%GODOT%" --path "%~dp0."
exit /b 0

:conferir
set "FALTA="
for %%F in (fireball_loop.wav fireball_start_01.wav ice_impact_01.wav lightning_strike_01.wav VFX_Mask_07_Star_4_1K.png VFX_Mask_19_Magic_Circle_1K.png) do if not exist "%~dp0.godot\imported\%%F-*" set "FALTA=1"
for %%F in ("%~dp0assets\gear\*.glb" "%~dp0assets\audio\*.wav") do if not exist "%~dp0.godot\imported\%%~nxF-*" set "FALTA=1"
findstr /c:"EdgefluxEffect3D" "%~dp0.godot\global_script_class_cache.cfg" >nul 2>&1 || set "FALTA=1"
exit /b 0
