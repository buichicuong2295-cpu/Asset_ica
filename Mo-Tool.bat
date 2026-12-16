@echo off
rem Mo Asset Library: bat server cuc bo (an) neu chua chay, roi mo bang Edge (hoac Chrome).
set "ROOT=%~dp0app"
powershell -NoProfile -Command "try{(New-Object Net.Sockets.TcpClient).Connect('127.0.0.1',8765);exit 0}catch{exit 1}"
if errorlevel 1 (
  start "" /min powershell -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "%ROOT%\server.ps1"
  timeout /t 2 /nobreak >nul
)
where msedge >nul 2>nul && (start "" msedge "http://localhost:8765/" & exit /b)
start "" chrome "http://localhost:8765/"
