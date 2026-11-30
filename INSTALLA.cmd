@echo off
rem ============================================================
rem  pasta-shader  -  INSTALLA
rem
rem  Doppio clic per installare tutto: layer, file NVIDIA,
rem  precompilazione e icona sul desktop.
rem
rem  Opzioni:
rem    INSTALLA.cmd -Prova         solo scarica e verifica
rem    INSTALLA.cmd -Cartella D:\MioDump
rem    INSTALLA.cmd -SenzaPreload  salta la precompilazione
rem    INSTALLA.cmd -Avvia         avvia il gioco alla fine
rem ============================================================
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0INSTALLA.ps1" %*
if errorlevel 1 pause
