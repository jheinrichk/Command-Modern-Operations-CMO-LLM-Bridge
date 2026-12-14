@echo off
rem Creates CONN shortcuts on the Desktop and in the Start menu.
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0make_conn_shortcut.ps1"
pause
