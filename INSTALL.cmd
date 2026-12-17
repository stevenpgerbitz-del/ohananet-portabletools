@echo off
setlocal
title OhanaNet Portable Toolkit - Installer
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Install.ps1"
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" echo Installation did not complete. See the message above.
pause
exit /b %RESULT%
