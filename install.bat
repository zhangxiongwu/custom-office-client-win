@echo off
setlocal enabledelayedexpansion
title custom-office-client-win - Project Setup

:: ============================================================
:: Get script root directory (project root)
:: ============================================================
set "PROJECT_ROOT=%~dp0"
set "PROJECT_ROOT=%PROJECT_ROOT:~0,-1%"
set "CACHE_DIR=%PROJECT_ROOT%\..\custom-office-client-win-big"

:: ============================================================
:: Check for -y flag (non-interactive mode)
:: ============================================================
set "AUTO_YES=0"
if /i "%~1"=="-y" set "AUTO_YES=1"

echo.
echo ================================================================
echo   custom-office-client-win - Setup Script
echo   ONLYOFFICE Desktop Editors v8.2.2 (core v9.2.1)
echo ================================================================
echo.
echo   Project Root: %PROJECT_ROOT%
echo   Cache  Dir:   %CACHE_DIR%
echo.
echo This script will:
echo   1. Check development environment (Git, Python, Node.js, MSVC, Qt)
echo   2. Initialize Git submodules
echo   3. Restore large files from local cache (optional)
echo   4. Install dependencies and configure build
echo   5. Build all source code
echo.

:: ============================================================
:: Proxy (uncomment to enable)
:: ============================================================
:: set HTTP_PROXY=http://localhost:11809
:: set HTTPS_PROXY=http://localhost:11809

if not "%HTTP_PROXY%"=="" (
    echo [Proxy] HTTP_PROXY=%HTTP_PROXY%
    echo [Proxy] HTTPS_PROXY=%HTTPS_PROXY%
    echo.
)

:: ============================================================
:: Step 1: Check environment
:: ============================================================
echo [1/6] Checking environment
echo ------------------------------------------------------------

set "HAS_ERROR=0"

:: ---- Git ----
where git >nul 2>nul
if !errorlevel! neq 0 goto GIT_MISSING
echo [OK] Git
goto CHECK_PYTHON

:GIT_MISSING
echo [X] Git not found
echo     Download: https://git-scm.com/download/win
set "HAS_ERROR=1"

:: ---- Python 3 ----
:CHECK_PYTHON
where python >nul 2>nul
if !errorlevel! neq 0 goto PY_MISSING
echo [OK] Python found
goto CHECK_NODE

:PY_MISSING
echo [X] Python not found (3.8+ required)
echo     Download: https://www.python.org/downloads/
set "HAS_ERROR=1"

:: ---- Node.js ----
:CHECK_NODE
where node >nul 2>nul
if !errorlevel! neq 0 goto NODE_MISSING
echo [OK] Node.js found
goto CHECK_CURL

:NODE_MISSING
echo [!] Node.js not found (required for JS build)
echo     Download: https://nodejs.org/

:: ---- curl ----
:CHECK_CURL
where curl >nul 2>nul
if !errorlevel! neq 0 goto CURL_MISSING
echo [OK] curl
goto CHECK_MSVC

:CURL_MISSING
echo [!] curl not found

:: ---- MSVC compiler ----
:CHECK_MSVC
set "VCVARS_FOUND=0"
set "VCVARS_VER="
for %%v in (
    "C:\Program Files\Microsoft Visual Studio\2022\BuildTools"
    "C:\Program Files\Microsoft Visual Studio\2022\Community"
    "C:\Program Files\Microsoft Visual Studio\2022\Professional"
    "C:\Program Files\Microsoft Visual Studio\2022\Enterprise"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\BuildTools"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\Community"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\Professional"
    "C:\Program Files (x86)\Microsoft Visual Studio\2019\Enterprise"
) do (
    if exist "%%~v\VC\Auxiliary\Build\vcvars64.bat" (
        set "VCVARS_PATH=%%~v\VC\Auxiliary\Build\vcvars64.bat"
        set "VCVARS_FOUND=1"
        set "VCVARS_VER=%%~v"
    )
)
if "!VCVARS_FOUND!"=="1" goto MSVC_FOUND
echo [!] MSVC compiler not found (VS 2019+)
echo     Install Visual Studio 2019+ with "Desktop development with C++" workload
echo     See: https://visualstudio.microsoft.com/downloads/
goto CHECK_QT

:MSVC_FOUND
echo [OK] MSVC compiler - !VCVARS_VER!

:: ---- Qt 5.15.2 ----
:CHECK_QT
set "QT_DIR="
for %%d in (
    "C:\Qt\5.15.2\msvc2019_64"
    "C:\Qt\5.15.2\msvc2019"
) do (
    if exist "%%~d\bin\qmake.exe" set "QT_DIR=%%~d"
)
if not "!QT_DIR!"=="" goto QT_FOUND
echo [!] Qt 5.15.2 not found
echo     pip install aqtinstall
echo     aqt install-qt windows desktop 5.15.2 win64_msvc2019_64 -O C:\Qt
echo     Official: https://www.qt.io/download-open-source
set "HAS_ERROR=1"
goto CHECK_RESULT_STEP1

:QT_FOUND
echo [OK] Qt 5.15.2 - !QT_DIR!

:CHECK_RESULT_STEP1
echo.
if "!HAS_ERROR!"=="1" (
    echo [ERROR] Missing required tools, please install all dependencies.
    if "!AUTO_YES!"=="0" pause
    exit /b 1
)

echo [OK] All environment checks passed!
echo.

:: ============================================================
:: Step 2: Initialize Git submodules
:: ============================================================
echo [2/6] Initializing Git submodules
echo ------------------------------------------------------------

set "MAIN_DIR=DesktopEditors-v8.2.2"

if exist "%PROJECT_ROOT%\%MAIN_DIR%\.gitmodules" goto DO_SUBMODULES
echo [!] .gitmodules not found at %MAIN_DIR%\, skipping submodule init
echo     If this is a fresh clone, verify the repo includes all submodules.
goto END_STEP2

:DO_SUBMODULES
pushd "%PROJECT_ROOT%\%MAIN_DIR%"
echo Fetching submodules (core, sdkjs, web-apps, desktop-apps, desktop-sdk, dictionaries)...

git submodule update --init --recursive

if !errorlevel! neq 0 (
    echo [ERROR] Submodule update failed, please retry manually...
) else (
    echo [OK] Submodules are up to date
)
popd

:END_STEP2
echo.

:: ============================================================
:: Step 3: Restore large files from local cache
:: ============================================================
echo [3/6] Restoring large files from local cache
echo ------------------------------------------------------------

if exist "%CACHE_DIR%" goto DO_CACHE_RESTORE
echo [WARN] Cache directory not found: %CACHE_DIR%
echo.
echo This directory holds pre-built large files (more than 100MB):
echo   - V8 JavaScript engine prebuilt (~3GB)
echo   - CEF libcef.dll (~186MB)
echo   - Boost libraries (~170MB)
echo   - Precompiled headers (.pch)
echo   - Static libraries (.lib)
echo   - Debug symbols (.pdb)
echo.
echo If you have a pre-synced cache copy, place it at:
echo   %CACHE_DIR%
echo.
echo Otherwise, files will be downloaded and compiled from source (1-2 hrs)...
echo.
goto END_STEP3

:DO_CACHE_RESTORE
echo Cache directory found: %CACHE_DIR%
echo Restoring large files ignored by .gitignore...
echo.
echo Syncing cache to project directory with robocopy...
robocopy "%CACHE_DIR%" "%PROJECT_ROOT%" /E /NP /NDL /NFL /NJH /NJS /R:1 /W:1
echo [OK] Large files restored from cache!

:END_STEP3
echo.

:: ============================================================
:: Step 4: Install Python/Node dependencies
:: ============================================================
echo [4/6] Installing script dependencies
echo ------------------------------------------------------------

:: Python dependencies
if exist "%PROJECT_ROOT%\build_tools\scripts\requirements.txt" (
    echo Installing Python packages...
    python -m pip install -r "%PROJECT_ROOT%\build_tools\scripts\requirements.txt" -q
    echo [OK] Python packages installed
) else (
    echo [!] build_tools\scripts\requirements.txt not found
)

:: Node.js dependencies
if exist "%PROJECT_ROOT%\%MAIN_DIR%\sdkjs\build\package.json" goto DO_SDKJS
goto CHECK_WEBAPPS

:DO_SDKJS
pushd "%PROJECT_ROOT%\%MAIN_DIR%\sdkjs\build"
echo Installing sdkjs Node.js packages...
call npm install --silent
popd
echo [OK] sdkjs Node.js packages installed

:CHECK_WEBAPPS
if exist "%PROJECT_ROOT%\%MAIN_DIR%\web-apps\vendor\framework7-react\package.json" goto DO_WEBAPPS
goto END_STEP4

:DO_WEBAPPS
pushd "%PROJECT_ROOT%\%MAIN_DIR%\web-apps\vendor\framework7-react"
echo Installing web-apps Node.js packages...
call npm install --silent
popd
echo [OK] web-apps Node.js packages installed

:END_STEP4
echo.

:: ============================================================
:: Step 5: Configure build parameters
:: ============================================================
echo [5/6] Configuring build parameters
echo ------------------------------------------------------------

if not exist "%PROJECT_ROOT%\build_tools\config" goto CREATE_CONFIG
echo [OK] Config file already exists
goto END_STEP5

:CREATE_CONFIG
echo Creating default build config (build_tools\config)...

set "VS_VER=2019"
if not "!VCVARS_VER!"=="" (
    echo !VCVARS_VER! | findstr /i "2022" >nul && set "VS_VER=2022"
)

(
    echo update="0"
    echo branch="v8.2.2"
    echo clean="0"
    echo module="desktop"
    echo develop="0"
    echo beta="0"
    echo platform="win_64"
    echo qt-dir="C:\Qt\5.15.2"
    echo sql-type="postgres"
    echo db-port="5432"
    echo db-name="onlyoffice"
    echo db-user="onlyoffice"
    echo db-pass="onlyoffice"
    echo no-apps="0"
    echo git-protocol="auto"
    echo sdkjs-plugin="default"
    echo vs-version="!VS_VER!"
    echo siteUrl="127.0.0.1"
    echo multiprocess="1"
    echo sysroot="0"
) > "%PROJECT_ROOT%\build_tools\config"

echo [OK] Config file created (VS !VS_VER!)

:END_STEP5
echo.

:: ============================================================
:: Step 6: Build (download + compile)
:: ============================================================
echo [6/6] Building
echo ------------------------------------------------------------
echo.

:: Check if cache has restored key files
set "CACHE_VALID=0"
if exist "%PROJECT_ROOT%\%MAIN_DIR%\desktop-apps\win-linux\build\win_64\libcef.dll" set "CACHE_VALID=1"

if "!CACHE_VALID!"=="1" goto USE_CACHE

echo Starting first-time build:
echo   - Download CEF prebuilt from GitHub ONLYOFFICE-data (~186MB)
echo   - Download V8 JS engine from Chromium source (~800MB)
echo   - Download Boost 1.72.0 source from boost.org (~170MB)
echo   - Download ICU, OpenSSL, libcurl and other 3rd-party libs
echo   - Compile C++ code (core + format engine)
echo   - Build JavaScript SDK (sdkjs + web-apps)
echo.
echo *** First build may take 1-2 hours, please be patient ***
echo.

cd /d "%PROJECT_ROOT%\build_tools"

:: Try configure.py first (fully automatic)
if exist "scripts\configure.py" (
    echo -- Running configure.py (full auto-build) --
    python scripts/configure.py
    goto CHECK_RESULT
)

:: Fallback: step-by-step build
if exist "scripts\build_sln.py" goto STEP_BUILD
echo [ERROR] Build scripts not found (build_tools\scripts\configure.py or build_sln.py)
goto BUILD_ERROR

:STEP_BUILD
echo -- Step a: Compile C++ code --
python scripts/build_sln.py
if !errorlevel! neq 0 goto BUILD_ERROR

echo -- Step b: Build JavaScript SDK --
python scripts/build_js.py
if !errorlevel! neq 0 goto BUILD_ERROR

echo -- Step c: Package --
python scripts/deploy.py
goto CHECK_RESULT

:CHECK_RESULT
if !errorlevel! neq 0 goto BUILD_ERROR

:USE_CACHE
cd /d "%PROJECT_ROOT%"

echo.
echo ================================================================
echo   [OK] Build complete!
echo ================================================================
echo.
echo Output directory:
echo   %PROJECT_ROOT%\%MAIN_DIR%\desktop-apps\win-linux\build\win_64\
echo.
echo Run:
echo   "%MAIN_DIR%\desktop-apps\win-linux\build\win_64\DesktopEditors.exe"
echo.
echo If the app crashes or you need to rebuild:
echo   1. Delete build_tools\config
echo   2. Remove or update the cache directory "%CACHE_DIR%"
echo   3. Re-run install.bat
echo.
echo ================================================================
goto END

:BUILD_ERROR
cd /d "%PROJECT_ROOT%"
echo.
echo ================================================================
echo   [X] Build failed
echo ================================================================
echo.
echo Debug tips:
echo.
echo 1. Download failure (network)
echo    - Obtain a full build cache: %CACHE_DIR%
echo    - Copy or sync the cache, then retry
echo    - Or set a proxy and retry:
echo      set HTTP_PROXY=http://localhost:11809
echo      set HTTPS_PROXY=http://localhost:11809
echo.
echo 2. Qt path issues
echo    - Verify Qt 5.15.2 is installed, or edit qt-dir in build_tools\config
echo.
echo 3. MSVC compiler mismatch
echo    - Ensure Visual Studio 2019/2022 includes "Desktop development with C++"
echo    - Or adjust vs-version in build_tools\config
echo.
echo 4. Missing Python modules
echo    - pip install -r build_tools\scripts\requirements.txt
echo.
echo ================================================================
if "!AUTO_YES!"=="0" pause
exit /b 1

:END
if "!AUTO_YES!"=="0" pause
