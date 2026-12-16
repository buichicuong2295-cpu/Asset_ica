@echo off
rem Tat server cuc bo cua Asset Library (khong bat buoc, server rat nhe).
powershell -NoProfile -Command "Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match 'app\\+server\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }"
echo Da tat server.
