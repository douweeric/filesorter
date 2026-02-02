@echo off
cd /d "%~dp0"
if not exist "MediaSorter-Final-ASCII.ps1" (
    echo Fout: het script MediaSorter-Final-ASCII.ps1 bestaat niet in deze map.
    pause
    exit /b
)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0MediaSorter-Final-ASCII.ps1"
pause
