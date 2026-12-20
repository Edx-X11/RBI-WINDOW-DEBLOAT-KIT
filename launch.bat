@echo off
rem RBI Window Debloat Kit - double-click to start. It asks for administrator rights itself.
title RBI Window Debloat Kit
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0run.ps1" %*
if errorlevel 1 pause
