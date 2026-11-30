@echo off
rem ============================================================
rem  pasta-shader - doppio clic per il menu.
rem
rem  Da riga di comando:
rem    PASTA.cmd -Profilo 1        un profilo, senza menu
rem    PASTA.cmd -Profilo 4 -NoStart   mostra il comando e basta
rem ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0pasta-shader.ps1" %*
if errorlevel 1 pause
