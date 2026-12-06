@echo off
rem Sube a Steam Workshop las actualizaciones de nuestros mods (ver subir_mods.ps1)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0subir_mods.ps1" %*
pause
