@echo off
setlocal
title OhanaNet - Rust Tools Downloader
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0Download-Rust-Tools.ps1"
set "RESULT=%ERRORLEVEL%"
echo.
if not "%RESULT%"=="0" echo Some downloads may not have completed. See the report.
pause
exit /b %RESULT%
