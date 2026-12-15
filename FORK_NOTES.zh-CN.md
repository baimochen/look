# Look 简体中文定制版说明（`baimochen/look`）

本仓库 Fork 自上游项目 [kunkka19xx/look](https://github.com/kunkka19xx/look)，在保持上游核心架构（Rust 引擎 + macOS 原生 SwiftUI 客户端）的基础上，针对 **macOS Apple Silicon（arm64）中文使用场景** 做了全面汉化、输入法兼容修复、UI 尺寸调整与 CI 构建适配。

---

## 1. 分支与版本基线

- **当前主开发分支**：`main`（同步至 `origin/main`，地址：`https://github.com/baimochen/look`）
- **上游基线版本 / Commit**：`0.7.6`（基于上游提交 `e6929c6`：`feat: Look cli foundation (#795)`）
- **当前已构建安装版本**：`0.7.6-zh3`
  - 构建 Run ID：`49635845354`
  - 产物名称：`look-macos-0.7.6-zh3-arm64` / `Look-0.7.6-zh3-macOS.zip`
  - 架构：`arm64`（`CFBundleDevelopmentRegion = zh-Hans`）
  - SHA256：`f4ee568b4986eb861f92e2d6f599a0a12a866e7056fee3cd274f0679109c7917`

---

## 2. 主要改动内容

### 2.1 全量简体中文界面汉化（`4e686ba`）
- 将 macOS 端 **61 个 Swift 源码与工程文件** 全部汉化为简体中文，覆盖：
  - 主搜索框、结果列表、预览面板、操作面板与快捷键提示
  - 设置面板全部标签页（外观、扩展、快捷键、AI、关于与权限检查等）
  - 内置命令（Todo、番茄钟、系统信息、测速、文件删除、进程管理、快捷操作等）
- 在 `apps/macos/look-app.xcodeproj/project.pbxproj` 中设置：
  - `developmentRegion = "zh-Hans"`
  - `knownRegions = ("zh-Hans", en, Base)`

### 2.2 默认关闭占位提示字符 & 默认开启中文应用名搜索（`80b0567`）
- **去掉搜索框默认提示字符**：
  - 将 `core/engine/src/config.rs` 与 `apps/macos/look-app/Support/ThemeStore.swift` 中的 `search_placeholder` 默认值改为空字符串 `""`（不再默认显示 `"Type whatever you want"`）。
- **默认开启中文应用名称搜索**：
  - 将 `core/engine/src/config.rs` 中的 `localized_app_names` 默认值由 `false` 改为 `true`，并同步更新单元测试 `localized_app_names_defaults_to_true_and_loads_from_config`。
  - 开启后可直接输入中文应用名和系统设置中文名称进行检索（例如“系统设置”“备忘录”等）。

### 2.3 修复中文输入法选字重影与首字母被吞问题（`80b0567`、`9ae243a`）
- **组合期隐藏占位提示**（`80b0567`）：
  - 在 `apps/macos/look-app/Views/Launcher/SmoothCaretTextField.swift` 与 `apps/macos/look-app/Views/Launcher/LauncherSubviews.swift` 中增加 `onMarkedTextChange` / `!hasMarkedText` 判断，输入法处于拼音/候选组合期（`markedText`）时立即隐藏占位提示，避免与拼音字母重叠。
- **修复首字母被吞（例如打 `wo` 变成只剩 `o`）**（`9ae243a`）：
  - `SmoothCaretTextField.swift`：在 `Coordinator` 中记录 `lastSyncedText` 与 `lastReportedMarkedText`；`updateNSView` 期间若编辑器正处于 `hasMarkedText()` 且 SwiftUI 侧 `text` 未发生变化，不再重置 `field.stringValue`；同时在 `control(_:textView:doCommandBy:)` 中检测到 `textView.hasMarkedText()` 时直接返回 `false` 交由系统输入法处理候选与上屏按键。
  - `LauncherView+WindowControl.swift`：`scheduleFocusRecovery` 仅在非组合期（`!isComposing`）且输入框非空时触发全选，避免聚焦恢复把正在拼写的首个拼音字母选中覆盖。
  - `KeyboardSelectionMonitor.swift`：当当前第一响应者 `NSTextView` 处于 `hasMarkedText() == true` 时直接放行按键事件，不与输入法候选交互抢键。

### 2.4 搜索框等比例放大（`9ae243a`）
- 调整 `apps/macos/look-app/Support/AppConstants.swift` 与 `apps/macos/look-app/Views/Launcher/LauncherSubviews.swift`：
  - `topRowMinHeight`：`54` → `66`
  - `RunningAppsStrip.iconSize`：`30` → `34`
  - `SearchInputBar` 输入文字缩放 `inputFontScale = 1.2`、图标字体 `inputFontSize * themeStore.uiScale * 1.05`、`snowmanFontSize = 20`、水平间距 `10`、内边距 `.horizontal(16).vertical(10)`。

### 2.5 GitHub Actions 云端构建适配（`90b8743`、`c204ac4`）
- 修改 `.github/workflows/reusable-release-macos.yml`：
  - 移除 `x86_64` 构建矩阵，仅保留 `arm64` 产物，避免免费并发配额下互相等待/取消。
  - 将 `runs-on` 从 `macos-latest`（ARM64 节点排队常超时）调整为 `macos-15-intel`，通过 `xcodebuild -destination "generic/platform=macOS" ARCHS=arm64` 与 Rust `aarch64-apple-darwin` 目标交叉编译生成原生 `arm64` 安装包。

---

## 3. 提交记录索引（相对上游 `e6929c6`）

| Commit | 说明 |
| --- | --- |
| `4e686ba` | `feat(macos): localize UI into Simplified Chinese`（61 个 macOS 文件全量简体中文化） |
| `80b0567` | `fix(macos): hide placeholder during IME composition and enable localized app names by default` |
| `19a5825` | `chore: untrack local backup artifacts`（清理误跟踪的本地备份产物） |
| `9ae243a` | `fix(macos): fix Chinese IME composition swallowed characters and scale up search bar` |
| `90b8743` | `ci: build arm64 macOS release only to avoid runner queue timeout` |
| `c204ac4` | `ci: build arm64 artifact on macos-15-intel runner to avoid arm64 queue timeout` |

---

## 4. 如何重新触发云端构建与安装

本仓库修改后（在没有本地完整 `Xcode.app` 的环境下），可直接通过 GitHub Actions 云端编译 `arm64` 安装包：

```bash
gh workflow run release-macos.yml -R baimochen/look --ref main -f version=0.7.6-zh4
```

构建完成后，下载产物 `look-macos-<version>-arm64`，解压得到 `Look.app` 并替换 `/Applications/Look.app` 即可。

> **注**：个人配置文件位于 `~/.look/config`，已与新默认值同步（`search_placeholder=` 留空、`localized_app_names=true`）。升级替换应用后如 macOS 提示重新授权辅助功能或自动化权限，按提示重新勾选即可。
