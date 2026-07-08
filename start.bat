@echo off

title ONLYOFFICE Desktop Editors

set "EXE=DesktopEditors-v8.2.2\desktop-apps\win-linux\build\win_64\DesktopEditors.exe"
set "XLSX=test.xlsx"

echo ================================================================
echo   custom-office-client-win
echo   ONLYOFFICE Desktop Editors v8.2.2
echo ================================================================
echo.

if not exist "%EXE%" (
    echo [X] Exe NOT found: %EXE%
    echo Run install.bat first.
    pause
    exit /b 1
)

if not exist "%XLSX%" (
    echo [!] test.xlsx not found, generating...
    python create_test_xlsx.py 2>nul
)

if not exist "%XLSX%" (
    echo [X] test.xlsx NOT found
    pause
    exit /b 1
)

echo [OK] DesktopEditors.exe
echo [OK] test.xlsx
echo.
echo Launching...

start "" "%EXE%" "%XLSX%"

echo Started.
echo.
