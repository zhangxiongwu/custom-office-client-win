@echo off
setlocal enabledelayedexpansion
title custom-office-client-win - Uninstall

:: ============================================================
:: Get project root directory
:: ============================================================
set "PROJECT_ROOT=%~dp0"
set "PROJECT_ROOT=%PROJECT_ROOT:~0,-1%"
set "MAIN_DIR=DesktopEditors-v8.2.2"
set "CACHE_DIR=%PROJECT_ROOT%\..\custom-office-client-win-big"

:: ============================================================
:: Check for -y flag (non-interactive mode)
:: ============================================================
set "AUTO_YES=0"
if /i "%~1"=="-y" set "AUTO_YES=1"

:: ============================================================
:: Step 1: Display summary
:: ============================================================
echo.
echo ================================================================
echo   custom-office-client-win - Uninstall Script
echo ================================================================
echo.
echo   Project Root: %PROJECT_ROOT%
echo   Main   Dir:   %MAIN_DIR%
echo   Cache  Dir:   %CACHE_DIR%
echo.
echo This script will clean up everything installed by install.bat:
echo.
echo   1. Build config file (build_tools\config)
echo   2. Build artifacts (*.dll, *.exe, *.lib, *.pdb, *.pch, *.obj)
echo   3. 3rd-party large files (V8, CEF, Boost, ICU, OpenSSL, curl)
echo   4. node_modules directories
echo   5. Windows Junctions (symbolic links)
echo   6. Git submodules (deinit + clean)
echo   7. Sibling cache directory (optional prompt)
echo.
echo ================================================================
echo   WARNING: This will permanently delete build outputs and
echo   cached files. Source code will NOT be affected.
echo ================================================================
echo.

if "!AUTO_YES!"=="1" (
    echo Continue? [y/N]: y  ^(auto^)
) else (
    set /p CONFIRM="Continue? [y/N]: "
    if /i not "!CONFIRM!"=="y" (
        echo Aborted.
        exit /b 0
    )
)

echo.
echo ================================================================
echo   Cleaning...
echo ================================================================
echo.

:: ============================================================
:: Step 2: Delete build config file
:: ============================================================
echo [2] Build config file
echo ------------------------------------------------------------
if exist "%PROJECT_ROOT%\build_tools\config" (
    del /q "%PROJECT_ROOT%\build_tools\config" 2>nul
    echo [OK] build_tools\config deleted
) else (
    echo [SKIP] build_tools\config (not found)
)
echo.

:: ============================================================
:: Step 3: Clean build artifacts and cached 3rd-party files
:: ============================================================
echo [3] Build artifacts and 3rd-party files
echo ------------------------------------------------------------

set "BASE=%PROJECT_ROOT%\%MAIN_DIR%"

:: ---- Build output directories ----
call :RMDIR_SAFE "%BASE%\desktop-apps\win-linux\build" "desktop-apps build output"
call :RMDIR_SAFE "%BASE%\core\build" "core build output"
call :RMDIR_SAFE "%PROJECT_ROOT%\core_build" "core_build"
call :RMDIR_SAFE "%PROJECT_ROOT%\out.gn" "out.gn"

:: ---- 3rd-party large libraries (V8, CEF, Boost, ICU, OpenSSL, curl) ----
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\v8" "V8 JS engine"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\v8_89" "V8 v8_89"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\cef" "CEF"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\boost" "Boost"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\icu" "ICU"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\openssl" "OpenSSL"
call :RMDIR_SAFE "%BASE%\core\Common\3dParty\curl" "libcurl"

:: ---- Rust toolchain directories ----
for /d /r "%BASE%" %%d in (rust-toolchain) do (
    if exist "%%d" (
        rmdir /s /q "%%d" 2>nul
        echo [OK] rust-toolchain: %%~d
    )
)

:: ---- Compiled artifacts (patterns) ----
pushd "%BASE%" 2>nul
if not errorlevel 1 (
    for %%p in (pch lib pdb obj a 7z) do (
        del /s /q "*.%%p" 2>nul
    )
    del /s /q "*.tar.gz" 2>nul
    del /s /q "*.tar.xz" 2>nul
    del /s /q "*.tar.bz2" 2>nul
    del /s /q "*.dll" 2>nul
    del /s /q "*.exe" 2>nul
    del /s /q "*.o" 2>nul
    popd
    echo [OK] Compiled artifacts (*.pch, *.lib, *.pdb, *.obj, *.dll, *.exe, etc.)
) else (
    echo [SKIP] %MAIN_DIR% not found
)

:: ---- Python cache ----
for /d /r "%PROJECT_ROOT%" %%d in (__pycache__) do (
    if exist "%%d" rmdir /s /q "%%d" 2>nul
)
del /s /q "%PROJECT_ROOT%\*.pyc" 2>nul
del /s /q "%PROJECT_ROOT%\*.pyo" 2>nul
echo [OK] Python cache (__pycache__, *.pyc, *.pyo)
echo.

:: ============================================================
:: Step 4: Clean node_modules directories
:: ============================================================
echo [4] node_modules directories
echo ------------------------------------------------------------
set "NM_COUNT=0"
for /d /r "%PROJECT_ROOT%" %%d in (node_modules) do (
    if exist "%%d" (
        rmdir /s /q "%%d" 2>nul
        set /a NM_COUNT+=1
    )
)
if !NM_COUNT! gtr 0 (
    echo [OK] !NM_COUNT! node_modules directories removed
) else (
    echo [SKIP] No node_modules found
)
echo.

:: ============================================================
:: Step 5: Delete Windows Junctions (symbolic links)
:: ============================================================
echo [5] Windows Junctions
echo ------------------------------------------------------------

for %%j in (
    "core"
    "desktop-apps"
    "desktop-sdk"
    "dictionaries"
    "sdkjs"
    "web-apps"
) do (
    set "JPATH=%PROJECT_ROOT%\%%~j"
    if exist "!JPATH!" (
        rmdir "!JPATH!" 2>nul
        if exist "!JPATH!" (
            :: rmdir failed (not a junction or non-empty), try with /s /q
            rmdir /s /q "!JPATH!" 2>nul
        )
        echo [OK] %%~j junction removed
    ) else (
        echo [SKIP] %%~j junction (not found)
    )
)
echo.

:: ============================================================
:: Step 6: Deinitialize Git submodules
:: ============================================================
echo [6] Git submodules
echo ------------------------------------------------------------

pushd "%PROJECT_ROOT%\%MAIN_DIR%" 2>nul
if errorlevel 1 (
    echo [SKIP] %MAIN_DIR% not found, skipping submodule deinit
    goto END_STEP6
)

if not exist ".gitmodules" (
    echo [SKIP] .gitmodules not found
    goto END_STEP6
)

:: Check if git is available
where git >nul 2>nul
if errorlevel 1 (
    echo [SKIP] Git not found, cannot deinit submodules
    goto END_STEP6
)

echo Deinitializing submodules...
git submodule deinit --force --all 2>nul
if errorlevel 1 (
    echo [!] git submodule deinit had warnings (this is normal)
)

echo Cleaning untracked and ignored files...
if "!AUTO_YES!"=="1" (
    git clean -fdx 2>nul
) else (
    git clean -fdx 2>nul
)
echo [OK] Submodules deinitialized and working tree cleaned

:END_STEP6
popd 2>nul
echo.

:: ============================================================
:: Step 7: Optional cache directory deletion
:: ============================================================
echo [7] Sibling cache directory
echo ------------------------------------------------------------

if not exist "%CACHE_DIR%" (
    echo [SKIP] Cache directory not found: %CACHE_DIR%
    goto DONE
)

echo Cache directory: %CACHE_DIR%
echo This contains large pre-built files (V8 ~3GB, CEF ~186MB, Boost ~170MB, etc.)
echo.
if "!AUTO_YES!"=="1" (
    echo Delete cache directory? [y/N]: n  ^(auto, keeping cache^)
    echo [SKIP] Cache directory kept
) else (
    set /p DELCACHE="Delete cache directory? [y/N]: "
    if /i "!DELCACHE!"=="y" (
        echo Deleting cache directory (this may take a while)...
        rmdir /s /q "%CACHE_DIR%" 2>nul
        if exist "%CACHE_DIR%" (
            echo [FAIL] Could not fully delete cache directory
        ) else (
            echo [OK] Cache directory deleted
        )
    ) else (
        echo [SKIP] Cache directory kept
    )
)
echo.

:: ============================================================
:: Done
:: ============================================================
:DONE
echo ================================================================
echo   Uninstall complete.
echo ================================================================
echo.
echo To rebuild later, re-run install.bat.
echo.
if "!AUTO_YES!"=="0" pause
exit /b 0

:: ============================================================
:: Helper: safely remove a directory, report status
:: ============================================================
:RMDIR_SAFE
if exist "%~1" (
    rmdir /s /q "%~1" 2>nul
    echo [OK] %~2
) else (
    echo [SKIP] %~2 (not found)
)
exit /b
