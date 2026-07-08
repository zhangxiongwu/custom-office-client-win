# custom-office-client-win 工程文档

## 一、工程概述

本工程是 **ONLYOFFICE Desktop Editors** 的 Windows 桌面办公套件源码运行环境，基于 **AGPL v3.0** 开源许可证。

| 属性 | 值 |
|------|-----|
| 产品名 | DesktopEditors |
| 应用版本 | v8.2.2 (build:22) |
| 内核版本 | v9.2.1.0 |
| 许可证 | GNU AGPL v3.0 |
| 目标平台 | Windows 64-bit |
| 编译器 | MSVC 2019 (cl.exe) |
| C++ 标准 | C++17 |
| Qt 版本 | 5.15.2 |
| CEF 版本 | 3.2526.1359.0 |
| 构建系统 | qmake + nmake (Python 编排) |
| 源码仓库 | https://github.com/zhangxiongwu/custom-office-client-win.git |

---

## 二、工程目录结构

```
custom-office-client-win/
├── build_tools/                    # 构建工具集 (Python脚本, 独立git仓库)
│   ├── config                      # 主构建配置 (平台/模块/Qt路径)
│   ├── defaults                    # 默认插件/模块配置
│   ├── version                     # 版本号文件 (内容: 9.2.1)
│   ├── sln.json                    # 解决方案项目定义
│   ├── linux-start.sh              # Linux一键环境搭建
│   ├── scripts/                    # 核心构建脚本 (~96个Python文件)
│   │   ├── base.py                 # 基础库 (2110行, 文件/进程/git/Qt配置)
│   │   ├── config.py               # 配置解析器
│   │   ├── build_sln.py            # 主构建入口
│   │   ├── qmake.py                # qmake+nmake封装
│   │   ├── sln.py                  # sln.json解析器
│   │   ├── build_js.py             # JavaScript SDK构建
│   │   ├── build_server.py         # 服务端构建
│   │   ├── deploy.py / deploy_*.py # 部署调度器
│   │   ├── package_*.py            # 打包脚本
│   │   ├── develop/                # 开发环境工具
│   │   ├── core_common/modules/    # 第三方依赖模块 (boost, cef, v8, icu等)
│   │   ├── sdkjs_common/jsdoc/     # SDK文档生成
│   │   └── license_checker/        # License检查
│   └── tools/                      # 平台工具
│       ├── common/                 # 通用工具
│       ├── win/arm64/              # Windows ARM64交叉编译
│       ├── win/qemu/               # QEMU虚拟机
│       ├── linux/                  # Linux工具链
│       ├── mac/                    # macOS工具链
│       └── android/                # Android工具链
│
├── DesktopEditors-v8.2.2/          # ★ 主源码树 (所有子模块已检出)
│   ├── core/                       # [子模块] C++核心文档引擎
│   ├── desktop-apps/               # [子模块] Qt/C++桌面应用前端
│   ├── desktop-sdk/                # [子模块] CEF集成层
│   ├── sdkjs/                      # [子模块] JavaScript编辑器SDK
│   ├── web-apps/                   # [子模块] Web前端UI
│   ├── dictionaries/               # [子模块] 49种语言拼写词典
│   ├── README.md                   # 仓库说明
│   ├── LICENSE                     # AGPL-3.0
│   ├── CHANGELOG.md                # 变更日志
│   └── .github/workflows/          # CI/CD配置
│
├── core-htmlrender/                # HTML渲染模块 (sparse checkout, 独立worktree)
│   └── HtmlRenderer/               # HtmlRenderer源码 (27个文件)
│       ├── include/                # HTMLRenderer3.h, ASCSVGWriter.h
│       ├── src/                    # 主实现 (Writer.h ~2170行, SVGWriter, VMLWriter,
│       │                           #   CanvasWriter, Text.h, FontManager等)
│       ├── htmlrenderer.pro        # Qt .pro构建文件
│       ├── stub.cpp                # 桩实现
│       └── test/                   # 测试程序
│
├── core-temp/                      # core的临时备份目录
├── DesktopEditors/                 # 父仓库 (仅含README/LICENSE/CHANGELOG/.gitmodules)
├── perl/                           # Perl运行时 (OpenSSL构建依赖)
├── perl_extracted/                 # Perl解压产物
├── _wa_tmp/                        # 临时目录
└── project.md                      # ★ 本文档
```

### 关键符号链接

根目录下的以下目录是指向 `DesktopEditors-v8.2.2/` 的符号链接 (Windows Junction):
- `core` → `DesktopEditors-v8.2.2/core`
- `desktop-apps` → `DesktopEditors-v8.2.2/desktop-apps`
- `desktop-sdk` → `DesktopEditors-v8.2.2/desktop-sdk`
- `dictionaries` → `DesktopEditors-v8.2.2/dictionaries`
- `sdkjs` → `DesktopEditors-v8.2.2/sdkjs`
- `web-apps` → `DesktopEditors-v8.2.2/web-apps`

---

## 三、整体架构 (四层模型)

```
┌──────────────────────────────────────────────────────────────┐
│                    第1层: 桌面壳 (Qt/C++)                      │
│             desktop-apps/win-linux/                          │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  main.cpp → CMainWindow → CEditorWindow/CPresenterWindow│ │
│  │  Qt5 Widgets: 主窗口, 标签页, 菜单, 对话框, 打印        │ │
│  │  extras/: 文件图标(projicons), 自动更新(update-daemon)  │ │
│  └─────────────────────────────────────────────────────────┘ │
│                            ↕                                  │
│                    第2层: CEF集成层 (C++)                      │
│             desktop-sdk/ChromiumBasedEditors/               │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  CApplicationManager (应用管理, 1200+行)                  │ │
│  │  CefView (CEF视图, 262K)                                 │ │
│  │  FileConverter (文件格式转换), SpellChecker (拼写检查)   │ │
│  │  FilePrinter (打印), FileLocker (文件锁定)               │ │
│  │  Plugins (音视频/加密/发送), CryptoMode (加密模式)      │ │
│  │  ★ window.native 注入 → CreateEmbedObject() 桥接        │ │
│  └─────────────────────────────────────────────────────────┘ │
│                            ↕                                  │
│                    第3层: JavaScript编辑器                    │
│             sdkjs/ + web-apps/ (CEF内嵌)                    │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  word/ (文档)  │ cell/ (表格)  │ slide/ (演示) │ pdf/  │ │
│  │  api.js (535K) │ api.js(361K) │ api.js(345K) │       │ │
│  │  common/: Charts, Drawings, SmartArts, Scrolls          │ │
│  │  Native/native.js: 模拟DOM + window.native桥接         │ │
│  │  CreateEmbedObject() → CGraphicsEmbed, CTextMeasurer    │ │
│  │  web-apps/: React18+Framework7移动端UI层                │ │
│  └─────────────────────────────────────────────────────────┘ │
│                            ↕                                  │
│                    第4层: C++文档引擎                         │
│             core/ (格式解析/渲染/转换)                       │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │  X2tConverter (x2t.exe) — 跨格式转换中枢                │ │
│  │  OOXML/ — DOCX/XLSX/PPTX/XLSB格式                       │ │
│  │  MsBinaryFile/ — DOC/XLS/PPT旧格式                      │ │
│  │  PdfFile/DjVuFile/XpsFile/EpubFile/Fb2File/HwpFile/     │ │
│  │  OFDFile/OdfFile/RtfFile/HtmlFile/IWorkFile — 各格式   │ │
│  │  DesktopEditor/graphics/ — 图形渲染引擎                 │ │
│  │  DesktopEditor/fontengine/ — 字体引擎 (FreeType2.10.4)  │ │
│  │  DesktopEditor/doctrenderer/ — 文档渲染器               │ │
│  │  DesktopEditor/xmlsec/ — XML数字签名                    │ │
│  │  Common/3dParty/ — 第三方库 (Boost/V8/CEF/Curl等)       │ │
│  │  OfficeCryptReader/ — Office加密读取                    │ │
│  │  UnicodeConverter/ — 编码转换                           │ │
│  └─────────────────────────────────────────────────────────┘ │
└──────────────────────────────────────────────────────────────┘
```

---

## 四、各层核心逻辑详解

### 第1层: 桌面壳 (desktop-apps)

**入口:** `desktop-apps/win-linux/src/main.cpp` → `DesktopEditors.exe`

**主要类:**
| 类 | 文件 | 职责 |
|----|------|------|
| `CMainWindow` | `cmainwindow.cpp` | 主窗口, 管理标签页和整体布局 |
| `CWindowBase` | `cwindowbase.cpp` | 窗口基类, 提供通用窗口功能 |
| `CEditorWindow` | `ceditorwindow.cpp` | 文档/表格通用编辑器窗口 |
| `CPresenterWindow` | `cpresenterwindow.cpp` | 演示文稿专用窗口 (全屏/演示模式) |
| `CAscTabWidget` | `asctabwidget.cpp` | 标签页组件, 管理多个打开的文档 |
| `CAscApplicationManagerWrapper` | `cascapplicationmanagerwrapper.cpp` | 应用管理器包装器 |
| `CCefEventsTransformer` | `ccefeventstransformer.cpp` | CEF事件转换, JS↔C++通信 |

**辅助进程:**
- `updatesvc.exe` — 自动更新服务
- `projicons/` — 文件图标处理DLL

---

### 第2层: CEF集成层 (desktop-sdk)

**核心类:**
| 类 | 职责 |
|----|------|
| `CApplicationManager` | 应用管理核心 (1200+行), 编辑器类型管理, 命令路由, 视图切换 |
| `CefView` | CEF浏览器视图实现 (262K), 管理Web内容的显示和交互 |
| `CApplicationCEF` | CEF初始化, 子进程管理 (helper_main.cpp) |
| `FileConverter` | 文件格式转换, 调起x2t.exe进程 |
| `SpellChecker` | 拼写检查 (Hunspell) |
| `FilePrinter` | 文件打印 |
| `FileLocker` | 文件锁定, 防止多实例冲突 |
| `Plugins` | 插件系统 (audio, video, encrypt, sendto) |
| `CryptoMode` | 加密模式支持 |
| `Keychain` | 密钥链管理 |
| `AES256` | AES256加密 |

**JS↔C++ 桥接机制 (核心):**

CEF在加载页面时向JavaScript注入 `window.native` 对象:

```javascript
// native.js 中的桥接逻辑
window.NATIVE_EDITOR_ENJINE = true;      // 标识为Native环境
window.native = native;                   // C++注入的原生对象

// 获取设备像素比
window.devicePixelRatio = window.native.GetDevicePixelRatio();

// 获取编辑器类型
window.NATIVE_DOCUMENT_TYPE = window.native.GetEditorType();

// 打开文件
function NativeOpenFileData(data, version, xlsx_file_path, options) {
    Api.asc_nativeOpenFile(data, version);
}

// console.log 路由到 C++ 日志系统
console.log = function(param) { window.native.ConsoleLog(param); };
```

**CreateEmbedObject() — 直接实例化C++对象:**

| JS调用 | C++对象 | 用途 |
|---------|---------|------|
| `CreateEmbedObject("CGraphicsEmbed")` | C++图形引擎 | Canvas 2D渲染替代 (GPU加速) |
| `CreateEmbedObject("CTextMeasurerEmbed")` | C++文本测量 | 字体度量与排版 |
| `CreateEmbedObject("CHashEmbed")` | C++哈希引擎 | 加密哈希计算 |
| `CreateEmbedObject("CZipEmbed")` | C++压缩引擎 | ZIP/压缩处理 |

**关键:** JS端不使用HTML DOM渲染文档内容。所有Canvas 2D API调用 (`fill`, `stroke`, `drawImage`, `transform`) 被 `native_graphics.js` 拦截并路由到C++端的 `CGraphicsEmbed`, 实现GPU硬件加速渲染。

---

### 第3层: JavaScript编辑器 (sdkjs + web-apps)

#### sdkjs — 编辑器核心逻辑 (纯原生JS)

每个编辑器采用相同架构, 以 `word/` 为例:

```
word/
├── api.js           # 主API实现 (535KB, Asc命名空间)
├── apiBuilder.js    # API构建器 (735KB, 构建编辑器实例)
├── apiCommon.js     # 通用API (91KB)
├── apiDefines.js    # API定义常量
├── api_plugins.js   # 插件API接口
├── fromToJSON.js    # 序列化/反序列化 (682KB)
├── document/        # 文档对象模型
├── Drawing/         # 绘图功能 (形状, 图片)
├── Editor/          # 编辑器核心 (光标, 选区, 输入处理)
├── Math/            # 数学公式 (MathType/OMML)
└── Local/           # 本地化字符串映射
```

**cell/** (电子表格) — 额外包含:
- `model/` — 数据模型 (单元格, 公式, 引用)
- `view/` — 视图层 (滚动, 缩放, 选择)
- `css/` — 样式引擎
- `utils/` — 工具函数

**slide/** (演示文稿) — 额外包含:
- `Texture/` — 纹理/渐变渲染
- `themes/` — 主题引擎

**common/** — 跨编辑器共享代码:
- `Native/native.js` — 原生桥接层
- `Drawings/`, `Shapes/`, `SmartArts/`, `Charts/` — 图形绘制
- `libfont/` — 字体渲染引擎
- `spell/` — 拼写检查WASM引擎
- `hash/`, `zlib/` — 哈希和压缩引擎
- `CollaborativeEditingBase.js` — 协作编辑基础设施
- `HistoryCommon.js` — 撤销/重做历史
- `text_input.js` — 文本输入处理
- `openxml.js` — OOXML序列化

**构建系统:** Grunt + Google Closure Compiler
- 编译目标: ES5 (`--language_out=ECMASCRIPT5`)
- 输出: `sdk-all.js` (开发版) + `sdk-all-min.js` (压缩版)
- 每个编辑器configs定义文件列表: `configs/word.json`, `configs/cell.json`, `configs/slide.json`

#### web-apps — React移动端UI层

**技术栈:** React 18 + Framework7 + MobX + i18next + Webpack

```json
{
  "react": "^18.2.0",
  "framework7": "^8.3.2",
  "framework7-react": "^8.3.2",
  "mobx": "^6.12.0",
  "mobx-react": "^9.1.0",
  "i18next": "^23.10.0"
}
```

**编辑器入口 (按TARGET_EDITOR构建):**
- `deploy-word` → `documenteditor/main/`
- `deploy-cell` → `spreadsheeteditor/main/`
- `deploy-slide` → `presentationeditor/main/`

每个编辑器输出:
- `app.js` (~2MB) — 主应用bundle
- `code.js` (~964KB) — SDK代码
- `index.html` — 入口HTML
- `locale/` — 43种语言本地化

---

### 第4层: C++文档引擎 (core)

#### 格式解析库 (输入/输出)

| 模块 | 路径 | 支持格式 | 说明 |
|------|------|----------|------|
| OOXML | `core/OOXML/` | DOCX, XLSX, PPTX, XLSB, VSDX | Office Open XML, 主要格式 |
| MsBinaryFile | `core/MsBinaryFile/` | DOC, XLS, PPT | 旧版Office二进制格式 |
| OdfFile | `core/OdfFile/` | ODT, ODS, ODP | OpenDocument格式 |
| RtfFile | `core/RtfFile/` | RTF | 富文本格式 |
| HtmlFile/HtmlFile2 | `core/HtmlFile/`, `core/HtmlFile2/` | HTML | 网页格式 (legacy/new) |
| PdfFile | `core/PdfFile/` | PDF | PDF读取与渲染 |
| DjVuFile | `core/DjVuFile/` | DjVu | 扫描文档格式 |
| XpsFile | `core/XpsFile/` | XPS | Microsoft XPS格式 |
| EpubFile | `core/EpubFile/` | EPUB | 电子书格式 |
| Fb2File | `core/Fb2File/` | FB2 | FictionBook 2电子书 |
| HwpFile | `core/HwpFile/` | HWP | 韩文办公文档 |
| OFDFile | `core/OFDFile/` | OFD | 中国国家标准版式文档 |
| IWorkFile | `core/IWorkFile/` | Pages/Numbers/Keynote | Apple iWork格式 |

#### 渲染引擎

| 模块 | 核心DLL | 职责 |
|------|---------|------|
| `DesktopEditor/graphics/` | `graphics.dll` (8.5MB) | GPU加速图形渲染, Skia/AGG后端 |
| `DesktopEditor/doctrenderer/` | `doctrenderer.dll` (14.5MB) | 文档页面渲染编排 |
| `DesktopEditor/fontengine/` | (集成在graphics中) | 字体光栅化, FreeType 2.10.4 |
| `core/HtmlRenderer/` | `HtmlRenderer` | 文档→HTML输出后端 |

#### 格式转换器 (X2tConverter)

`x2t.exe` 是独立的格式转换中枢进程, 调起所有格式库DLL:
- 输入格式DLL → 解析为内部文档模型
- 内部模型 → 输出格式DLL → 目标格式文件
- 通过CEF IPC与编辑器通信

#### 第三方依赖 (Common/3dParty/)

| 库 | 版本 | 用途 |
|----|------|------|
| Boost | - | C++工具库 |
| V8 | v8/v8_89 | JavaScript引擎 |
| CEF | 3.2526 | Chromium Embedded Framework |
| ICU | - | Unicode国际化 |
| OpenSSL | - | 加密/TLS |
| libcurl | - | HTTP网络请求 |
| Hunspell | - | 拼写检查 |
| HarfBuzz | - | 文本整形 |
| FreeType | 2.10.4 | 字体光栅化 |
| Crypto++ | - | 加密库 |
| Brotli | - | 压缩 |
| GLEW | - | OpenGL扩展 |
| HEIF | - | HEIF图像格式 |
| libVLC | - | 视频播放 |

---

## 五、构建流程

### 完整构建链路

```
configure.py (读取config文件)
    │
    ├─→ build_js.py ─────→ Grunt + Closure Compiler → sdk-all.js
    │       │
    │       └─→ TARGET_EDITOR=word/cell/slide ─→ app.js/code.js (Webpack)
    │
    ├─→ build_sln.py ────→ qmake (.pro→Makefile) → nmake (MSVC编译)
    │       │
    │       └─→ sln.json → 过滤项目列表 → 各.dll/.exe
    │
    └─→ deploy.py ───────→ 复制产物到 out/<platform>/<branding>/
            │
            ├─→ deploy_core.py: 复制core DLL到输出目录
            ├─→ deploy_desktop.py: 复制Qt/CEF/字体/插件
            └─→ 修正rpath (Linux/macOS)
```

### 关键配置参数 (build_tools/config)

| 参数 | 值 | 说明 |
|------|-----|------|
| `module` | `desktop` | 构建目标: desktop/server/builder/mobile/core |
| `platform` | `win_64` | 目标平台 |
| `branch` | `v8.2.2` | Git分支/tag |
| `qt-dir` | `C:\Qt\5.15.2` | Qt 5.15.2安装路径 |
| `vs-version` | `2019` | Visual Studio版本 |
| `multiprocess` | `1` | 多核并行编译 |

### 支持的构建模块

| 模块 | 输出 |
|------|------|
| `desktop` | DesktopEditors.exe + 完整运行时 |
| `server` | ONLYOFFICE Document Server |
| `builder` | Document Builder (命令行批量转换) |
| `mobile` | 移动端SDK (iOS/Android) |
| `core` | 仅核心库 |
| `osign` | 数字签名模块 |

### 支持的平台

`win_64`, `win_32`, `win_arm64`, `linux_64`, `linux_32`, `linux_arm64`, `mac_64`, `mac_arm64`, `ios`, `android_*`

---

## 六、运行时部署结构

预编译输出位于: `desktop-apps/win-linux/build/win_64/`

```
build/win_64/
├── DesktopEditors.exe         # 主程序 (2.1MB)
├── editors.exe                # CEF宿主进程 (2.1MB)
├── editors_helper.exe         # 辅助进程 (25KB)
├── updatesvc.exe              # 更新服务 (682KB)
│
├── doctrenderer.dll           # 文档渲染引擎 (14.5MB)
├── graphics.dll               # 图形渲染引擎 (8.5MB)
├── ascdocumentscore.dll       # 文档核心库 (2.7MB)
├── kernel.dll/kernel_network.dll  # 核心逻辑库
├── PdfFile.dll                # PDF解析 (4.8MB)
├── DocxRenderer.dll           # DOCX渲染器 (398KB)
├── DjVuFile.dll, EpubFile.dll, Fb2File.dll...
│   HWPFile.dll, OFDFile.dll, XpsFile.dll, IWorkFile.dll...
├── hunspell.dll               # 拼写检查 (484KB)
├── videoplayer.dll            # 视频播放 (142KB)
├── HtmlFile2.dll              # HTML导入 (1.5MB)
├── UnicodeConverter.dll       # 编码转换 (32KB)
│
├── libcef.dll                 # CEF (185.9MB)
├── chrome_elf.dll             # Chromium ELF
├── libEGL.dll/libGLESv2.dll   # OpenGL ES
│
├── Qt5Core/Gui/Widgets/Network/Svg/...dll  # Qt5框架
├── platforms/qwindows.dll     # Qt Windows平台插件
├── imageformats/qjpeg/qsvg/...dll          # 图像格式插件
├── styles/qwindowsvistastyle.dll           # Qt样式
│
├── locales/                   # 56个CEF语言包
├── dictionaries/              # 48个Hunspell词典
├── fonts/                     # OpenSans字体系列
│
├── converter/
│   ├── DoctRenderer.config    # 转换器JS文件路径配置
│   └── package.config         # package=exe
│
├── editors/
│   ├── sdkjs/                 # JS SDK (word/cell/slide/pdf/common)
│   │   ├── common/Native/native.js    # ★ 原生桥接层
│   │   ├── word/sdk-all.js            # 文档编辑器SDK
│   │   ├── cell/sdk-all.js            # 表格编辑器SDK
│   │   └── slide/sdk-all.js           # 演示编辑器SDK
│   ├── sdkjs-plugins/         # 内置插件 (语音/照片/模板/排版)
│   ├── web-apps/              # Web前端
│   │   └── apps/
│   │       ├── documenteditor/main/    # 文档编辑器 (app.js 2MB)
│   │       ├── spreadsheeteditor/main/ # 表格编辑器
│   │       ├── presentationeditor/main/# 演示编辑器
│   │       └── pdfeditor/main/        # PDF编辑器
│   └── webext/                # Web扩展
│
├── providers/                 # 云存储连接器 (7个)
│   ├── onlyoffice/
│   ├── nextcloud/, owncloud/
│   ├── kdrive/, liferay/, moodle/, seafile/
│
├── plugins/                   # VLC多媒体插件树 (23个子目录)
├── fonts/                     # 字体文件
├── index.html                 # 桌面编辑器SPA入口 (928KB)
└── app.ico                    # 应用图标
```

---

## 七、core-htmlrender 模块详解

`core-htmlrender` 是 ONLYOFFICE Core 仓库的 **sparse checkout**, 仅检出 `HtmlRenderer/` 子目录。

**核心功能:** 将办公文档页面输出为HTML格式 (非HTML→可视化, 而是一个 **输出后端**)。

**工作流程:**
1. **输入:** PDF/XPS/DjVu文档页面 (通过 `IOfficeDrawingFile` 接口)
2. **处理:** 所有绘图命令通过 `IRenderer` 接口发送到 `CASCHTMLRenderer3`
3. **输出:** 自包含HTML包:
   - `Editor.bin` — 二进制元数据 (页面尺寸, 文本行, SVG/图像引用)
   - `pageN.svg` — 矢量图形 (每页一个)
   - `media/imageN.jpg/png` — 提取的光栅图像
   - `fonts/embeddedN.js` — 嵌入字体子集 (base64 OTF)

**核心类:**
| 类/文件 | 职责 |
|---------|------|
| `Writer.h` (~2170行) | 核心写入编排器, 最复杂的文件 |
| `SVGWriter.h/SVGWriter2.h` | SVG path/document生成 |
| `VMLWriter.h` | VML (IE兼容) 输出 |
| `CanvasWriter.h` | HTML Canvas输出 |
| `Text.h` | 文本排版与行分析引擎 |
| `Document.h` | 文档/页面/缩略图结构 |
| `Common.h/Common2.h` | 颜色转换, CMetafile二进制协议 |
| `FontManagerBase.h` (~1634行) | 字体管理, Unicode映射, PANOSE匹配, 字体子集化 |
| `CMetafile` (Common2.h) | 自定义紧凑二进制渲染命令序列化 |

**依赖:** `graphics`, `kernel`, `UnicodeConverter`

---

## 八、关键设计特点

### 1. 无DOM的Canvas渲染
编辑器不完全依赖HTML DOM渲染文档。所有Canvas 2D API调用被 `native_graphics.js` 拦截, 路由到C++端 `CGraphicsEmbed` 实现GPU硬件加速。这使得文档渲染性能接近原生应用。

### 2. 多仓库架构
每个组件 (core, sdkjs, web-apps, desktop-apps, desktop-sdk, dictionaries) 是独立的Git仓库, 由 `build_tools` 统一管理依赖和协调构建。`DesktopEditors-v8.2.2` 是包含所有6个子模块的父仓库。

### 3. Python驱动的构建
所有构建逻辑由Python脚本驱动 (`build_tools/scripts/`)。`base.py` (2110行) 是核心工具库, 提供文件操作、进程管理、Git操作、Qt配置等所有基础功能。

### 4. 格式转换独立进程
`x2t.exe` 作为独立进程运行, 通过CEF IPC与编辑器通信。所有格式解析和生成都在这个进程中完成, 保证主编辑器进程的稳定性。

### 5. Google Closure Compiler
sdkjs的JS代码使用Google Closure Compiler编译为ES5, 包含完整的类型注释 (`@type`, `@param`, `@return`)。编译后输出单一bundle文件, 运行在CEF的V8引擎中。

### 6. 跨平台支持
构建系统支持 Windows (x86/x64/ARM64), Linux (x64/ARM64), macOS (x64/ARM64), iOS, Android 六大平台, 通过统一的Python构建脚本管理。

### 7. 品牌化/白标支持
通过 `branding` 参数支持定制构建, 可替换应用名称、图标、输出路径和特定模块。

---

## 九、文件统计

| 类别 | 数量 |
|------|------|
| C++ 源文件 (.cpp) | 5,245+ |
| C/C++ 头文件 (.h) | 9,544+ |
| JavaScript (.js) | 1,298+ |
| C# (.cs) | 132 |
| Python (.py) | 100+ |
| Qt .pro 文件 | 127 |
| JSON 配置 | 457 |
| Makefile.win_64 | 230+ |
| Visual Studio .sln | 65 |
| CMakeLists.txt | 31 |
| 批处理 (.bat) | 19 |

---

## 十、Git分支说明

| 分支 | 说明 |
|------|------|
| `dev` | ★ 当前工作分支, 跟踪 `origin/dev` |
| `master` | 原始本地文件备份 |
| `temp-local-backup` | 初始本地文件的额外备份 |

---

## 十一、快速参考

### 构建命令 (Windows)

```powershell
# 设置Qt环境
set QTDIR=C:\Qt\5.15.2\msvc2019_64

# 构建C++核心
cd build_tools
python scripts/build_sln.py

# 构建JavaScript SDK
python scripts/build_js.py

# 部署到输出目录
python scripts/deploy.py

# 完整构建 (配置参数在 build_tools/config 中)
python scripts/configure.py
```

### 关键文件速查

| 文件 | 用途 |
|------|------|
| `build_tools/config` | 主构建配置 |
| `build_tools/sln.json` | 项目结构定义 |
| `build_tools/scripts/base.py` | 构建基础库 |
| `desktop-apps/win-linux/src/main.cpp` | 桌面应用入口 |
| `desktop-sdk/ChromiumBasedEditors/lib/src/applicationmanager.cpp` | 应用管理器 |
| `sdkjs/common/Native/native.js` | JS↔C++桥接层 |
| `core/X2tConverter/` | 格式转换器源码 |
| `core/DesktopEditor/graphics/` | 图形渲染引擎 |
| `core/DesktopEditor/doctrenderer/` | 文档渲染器 |

---

*文档生成日期: 2026-07-08*
*基于 dev 分支, commit d0f056bb*
