@echo off
rem Sube sin preguntar todos los mods que han cambiado (nota "Update")
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0subir_mods.ps1" -Todos -Nota "Update"
pause
