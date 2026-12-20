@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\maps\instalar_floresta.ps1" %*
if errorlevel 1 echo Instalacao falhou. O mapa original continua disponivel.
pause
