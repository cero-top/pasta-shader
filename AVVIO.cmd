@echo off
rem ============================================================
rem  AVVIO 8GB - doppio clic per il menu.
rem
rem  Da riga di comando:
rem    AVVIO.cmd -Profilo 1        un profilo, senza menu
rem    AVVIO.cmd -Profilo 4 -NoStart   mostra il comando e basta
rem ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0AVVIO.ps1" %*
if errorlevel 1 pause
