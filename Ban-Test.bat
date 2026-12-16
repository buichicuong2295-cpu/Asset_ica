@echo off
rem Ban TEST giong ban deploy (dung cung may chu + cung tool), du lieu mau rieng. Them --reset de tao lai du lieu mau.
title Asset Library - BAN TEST
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\dev\test-server.ps1" %*
pause
