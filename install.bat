@echo off
setlocal enabledelayedexpansion
chcp 65001 >nul
title custom-office-client-win - 环境安装

echo.
echo ================================================================
echo   custom-office-client-win 初始环境安装脚本
echo   ONLYOFFICE Desktop Editors v8.2.2 (内核 v9.2.1)
echo ================================================================
echo.
echo 此脚本将完成以下操作:
echo   1. 检查开发环境 (Git / Python / Node.js / MSVC / Qt)
echo   2. 初始化 Git 子模块
echo   3. 下载被 .gitignore 忽略的第三方大文件
echo      - CEF (Chromium Embedded Framework)  ~186MB
echo      - V8 JavaScript 引擎                 ~800MB
echo      - Boost C++ 库                       ~170MB
echo      - ICU, OpenSSL, libcurl 等
echo   4. 编译 C++ 核心 + JavaScript SDK
echo   5. 部署可运行的文件
echo.
echo 首次完整构建约需 1-2 小时，请耐心等待.
echo.

:: ============================================================
:: 代理 (如需代理，取消下面两行注释)
:: ============================================================
:: set HTTP_PROXY=http://localhost:11809
:: set HTTPS_PROXY=http://localhost:11809

if not "%HTTP_PROXY%"=="" (
    echo [代理] HTTP_PROXY=%HTTP_PROXY%
    echo [代理] HTTPS_PROXY=%HTTPS_PROXY%
    echo.
)

:: ============================================================
:: 步骤1: 环境检查
:: ============================================================
echo [1/5] 环境检查
echo ------------------------------------------------------------

set "HAS_ERROR=0"

:: Git
where git >nul 2>&1
if !errorlevel! neq 0 (
    echo [X] Git 未安装  -  https://git-scm.com/download/win
    set "HAS_ERROR=1"
) else (
    echo [√] Git
)

:: Python 3
where python >nul 2>&1
if !errorlevel! neq 0 (
    echo [X] Python 未安装 (需要 3.8+)  -  https://www.python.org/downloads/
    set "HAS_ERROR=1"
) else (
    for /f "tokens=*" %%i in ('python --version 2^>^&1') do echo [√] %%i
)

:: Node.js
where node >nul 2>&1
if !errorlevel! neq 0 (
    echo [!] Node.js 未安装 (JS 构建需要)  -  https://nodejs.org/
) else (
    for /f "tokens=*" %%i in ('node --version 2^>^&1') do echo [√] Node.js %%i
)

:: curl (Windows 10+ 自带)
where curl >nul 2>&1
if !errorlevel! neq 0 (
    echo [!] curl 未安装
) else (
    echo [√] curl
)

:: MSVC 编译器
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
if "!VCVARS_FOUND!"=="1" (
    echo [√] MSVC 编译器 - !VCVARS_VER!
) else (
    echo [!] MSVC 编译器未找到 (VS 2019+)
    echo     安装 Visual Studio 2019+ 的 "使用C++的桌面开发" 工作负载
    echo     下载: https://visualstudio.microsoft.com/downloads/
)

:: Qt 5.15.2
set "QT_DIR="
for %%d in (
    "C:\Qt\5.15.2\msvc2019_64"
    "C:\Qt\5.15.2\msvc2019"
) do (
    if exist "%%~d\bin\qmake.exe" set "QT_DIR=%%~d"
)
if not "!QT_DIR!"=="" (
    echo [√] Qt 5.15.2 - !QT_DIR!
) else (
    echo [!] Qt 5.15.2 未安装
    echo     pip install aqtinstall
    echo     aqt install-qt windows desktop 5.15.2 win64_msvc2019_64 -O C:\Qt
    echo     或访问: https://www.qt.io/download-open-source
    set "HAS_ERROR=1"
)

echo.
if "!HAS_ERROR!"=="1" (
    echo [错误] 缺少必需依赖, 请安装后重新运行.
    pause
    exit /b 1
)

echo [√] 环境检查通过!
echo.

:: ============================================================
:: 步骤2: Git 子模块初始化
:: ============================================================
echo [2/5] Git 子模块初始化
echo ------------------------------------------------------------

set "MAIN_DIR=DesktopEditors-v8.2.2"

if exist "%MAIN_DIR%\.gitmodules" (
    pushd "%MAIN_DIR%"
    echo 拉取子模块 (core, sdkjs, web-apps, desktop-apps, desktop-sdk, dictionaries)...

    :: 先初始化 build_tools 子模块 (如果有)
    git submodule update --init --recursive

    if !errorlevel! neq 0 (
        echo [警告] 子模块更新有错误, 将尝试继续...
    ) else (
        echo [√] 子模块已就绪
    )
    popd
) else (
    echo [!] 未找到 %MAIN_DIR%\.gitmodules, 跳过子模块初始化
    echo     如果这是首次克隆, 请确认仓库包含所有子模块.
)

echo.

:: ============================================================
:: 步骤3: 安装 Python/Node 依赖
:: ============================================================
echo [3/5] 安装脚本依赖
echo ------------------------------------------------------------

:: Python 依赖
if exist "build_tools\scripts\requirements.txt" (
    echo 安装 Python 构建依赖...
    python -m pip install -r build_tools\scripts\requirements.txt -q
    echo [√] Python 依赖已安装
) else (
    echo [!] 未找到 build_tools\scripts\requirements.txt
)

:: Node.js 依赖
if exist "%MAIN_DIR%\sdkjs\build\package.json" (
    pushd "%MAIN_DIR%\sdkjs\build"
    echo 安装 sdkjs Node.js 依赖...
    call npm install --silent
    popd
    echo [√] sdkjs Node.js 依赖已安装
)

if exist "%MAIN_DIR%\web-apps\vendor\framework7-react\package.json" (
    pushd "%MAIN_DIR%\web-apps\vendor\framework7-react"
    echo 安装 web-apps Node.js 依赖...
    call npm install --silent
    popd
    echo [√] web-apps Node.js 依赖已安装
)

echo.

:: ============================================================
:: 步骤4: 配置构建参数
:: ============================================================
echo [4/5] 配置构建参数
echo ------------------------------------------------------------

if not exist "build_tools\config" (
    echo 创建默认构建配置 (build_tools\config)...

    :: 检测 VS 版本
    set "VS_VER=2019"
    if not "!VCVARS_VER!"=="" (
        echo !VCVARS_VER! | findstr /i "2022" >nul && set "VS_VER=2022"
    )

    :: 检测 Qt 编译器标识
    set "QT_COMPILER=msvc2019_64"
    if "!VS_VER!"=="2022" set "QT_COMPILER=msvc2019_64"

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
    ) > build_tools\config

    echo [√] 构建配置已创建 (VS !VS_VER!)
) else (
    echo [√] 构建配置已存在
)

echo.

:: ============================================================
:: 步骤5: 构建 (下载依赖 + 编译)
:: ============================================================
echo [5/5] 构建
echo ------------------------------------------------------------
echo.
echo 构建系统将自动:
echo   - 从 GitHub ONLYOFFICE-data 仓库下载 CEF 预编译包 (~186MB)
echo   - 从 Chromium 源码仓库检出 V8 JS 引擎 (~800MB)
echo   - 从 boost.org 下载 Boost 1.72.0 源码 (~170MB)
echo   - 从 GitHub 下载 ICU, OpenSSL, libcurl 等依赖
echo   - 编译所有 C++ 代码 (core + 格式库)
echo   - 编译 JavaScript SDK (sdkjs + web-apps)
echo.
echo *** 首次构建预计 1-2 小时, 请耐心等待 ***
echo.

cd /d "%~dp0build_tools"

:: 优先使用 configure.py (全自动)
if exist "scripts\configure.py" (
    echo -- 执行 configure.py (全自动构建) --
    python scripts/configure.py
    goto CHECK_RESULT
)

:: 回退: 分步构建
if exist "scripts\build_sln.py" (
    echo -- 步骤 a: 编译 C++ 核心 --
    python scripts/build_sln.py
    if !errorlevel! neq 0 goto BUILD_ERROR

    echo -- 步骤 b: 编译 JavaScript SDK --
    python scripts/build_js.py
    if !errorlevel! neq 0 goto BUILD_ERROR

    echo -- 步骤 c: 部署 --
    python scripts/deploy.py
    goto CHECK_RESULT
)

echo [错误] 未找到构建脚本 (build_tools\scripts\configure.py 或 build_sln.py)
goto BUILD_ERROR

:CHECK_RESULT
if !errorlevel! neq 0 goto BUILD_ERROR

cd /d "%~dp0"

echo.
echo ================================================================
echo   [√] 安装成功!
echo ================================================================
echo.
echo 运行时目录:
echo   %CD%\%MAIN_DIR%\desktop-apps\win-linux\build\win_64\
echo.
echo 直接启动:
echo   "%MAIN_DIR%\desktop-apps\win-linux\build\win_64\DesktopEditors.exe"
echo.
echo 或直接双击运行 DesktopEditors.exe
echo.
echo ================================================================
goto END

:BUILD_ERROR
cd /d "%~dp0"
echo.
echo ================================================================
echo   [X] 构建失败
echo ================================================================
echo.
echo 常见问题:
echo.
echo 1. 网络下载失败 (最可能)
echo    - 设置代理:
echo      set HTTP_PROXY=http://localhost:11809
echo      set HTTPS_PROXY=http://localhost:11809
echo    - 然后重新运行 install.bat
echo.
echo 2. Qt 路径不存在
echo    - 确保 Qt 5.15.2 已安装, 或修改 build_tools\config 中的 qt-dir
echo.
echo 3. MSVC 编译器不匹配
echo    - 确保 Visual Studio 2019/2022 包含 "使用C++的桌面开发"
echo    - 或修改 build_tools\config 中的 vs-version
echo.
echo 4. Python 模块缺失
echo    - pip install -r build_tools\scripts\requirements.txt
echo.
echo ================================================================
pause
exit /b 1

:END
pause
