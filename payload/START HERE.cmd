@echo off
setlocal
title OhanaNet Portable Toolkit
echo OhanaNet Portable Toolkit - scanning files...
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy RemoteSigned -File "%~dp0OhanaNet-Toolkit\Scan.ps1"
if errorlevel 1 (
    echo.
    echo Catalog could not be refreshed. Read OhanaNet-Toolkit-README.txt.
    pause
)
endlocal
