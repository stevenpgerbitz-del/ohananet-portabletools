@echo off
setlocal
title OhanaNet Portable Toolkit - Update
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Check-Toolkit-Update.ps1"
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" echo The update check did not complete. See the message above.
pause
exit /b %RESULT%
