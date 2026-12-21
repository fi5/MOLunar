<p align="center">
  <img src="assets/logo.png" width="120" height="120" alt="MOLunar Logo" />
</p>

<h1 align="center">MOLunar</h1>

<p align="center">
  轻量、原生、高颜值的 macOS 菜单栏农历日历工具<br />
  <strong>Swift 6 + SwiftUI + AppKit</strong> · 兼容 <strong>macOS 15.0+（Universal：Intel &amp; Apple Silicon）</strong> · 零第三方重依赖
</p>

<p align="center">
  <a href="https://github.com/fi5/MOLunar/releases/latest">
    <img src="https://img.shields.io/github/v/release/fi5/MOLunar?style=flat-square&color=248F80" alt="Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/macOS-15.0%2B-111111?style=flat-square&logo=apple" alt="macOS 15.0+" />
  <img src="https://img.shields.io/badge/Arch-Universal-555555?style=flat-square" alt="Universal Binary" />
  <img src="https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white" alt="Swift 6" />
  <a href="LICENSE">
    <img src="https://img.shields.io/github/license/fi5/MOLunar?style=flat-square&color=blue" alt="MIT License" />
  </a>
</p>

## 预览

<p align="center">
  <img src="assets/screenshot-popover.png" width="280" alt="MOLunar 主界面" />
  &nbsp;
  <img src="assets/screenshot-month-picker.png" width="280" alt="月份直选" />
  &nbsp;
  <img src="assets/screenshot-year-picker.png" width="280" alt="年份直选" />
</p>

## 为什么做 MOLunar？

- **老系统 / Intel Mac 也能装**：完整支持 macOS 15.0+ 并提供 Universal 通用包，解决部分同类工具新版放弃兼容的问题。
- **清爽好看**：原生 `NSVisualEffectView` 毛玻璃材质、等宽数字对齐、浅色/深色自适应，内置 5 款柔和强调色。
- **节假日靠谱省心**：内置 **2025–2027 年**国内法定节假日与调休角标（`休 / 班`），支持在线更新，每年 11–12 月自动静默拉取下一年数据。
- **极速流畅**：农历、节气与网格全部本地缓存，快速切换月份与跨年点选不卡顿，再次打开自动回到今天。

## 下载与安装

### 方式一：Homebrew（推荐）

```bash
brew tap fi5/molunar https://github.com/fi5/MOLunar
brew install --cask molunar
```

升级：

```bash
brew upgrade --cask molunar
```

### 方式二：直接下载 DMG

前往 [Releases](https://github.com/fi5/MOLunar/releases/latest) 下载最新的 `MOLunar-v*.dmg`，打开后将 **MOLunar** 拖入 **Applications（应用程序）** 文件夹即可。

> **首次打开提示**：由于目前使用 ad-hoc 本地签名（未购买付费 Apple Developer 证书），首次打开若 macOS 提示“无法验证开发者”，请在「系统设置 → 隐私与安全性」点击 **仍要打开**，或在终端执行：
> ```bash
> xattr -cr /Applications/MOLunar.app
> ```

## 核心特性

- **菜单栏常驻**：支持「仅图标」「图标 + 日期」「图标 + 日期 + 农历」三种显示模式，左键弹面板，右键快捷菜单。
- **离线农历与二十四节气**：基于系统 `Calendar(identifier: .chinese)` 与儒略日（JDN）计算农历、闰月、干支年月日、生肖与除夕；离线天文近似算法计算任意年份 24 节气。
- **法定节假日与调休**：右上角 `休 / 班` 微胶囊角标；数据源 [`NateScarlet/holiday-cn`](https://github.com/NateScarlet/holiday-cn)（主备多节点 + 严格校验 + 本地缓存），仅每年 **11–12 月**自动更新下一年，其它年份可手动按需更新。
- **直达年月与自动复位**：点击标题栏即可展开 3×4 月份 / 年份选择器（支持 `1900–2100`）；失焦关闭后再打开自动回到今天，避免误看。
- **按需系统日历集成**：默认零权限极简体验；在设置中开启后通过 `EventKit` 只读展示日程圆点与当天日程列表。
- **自动检查新版本**：后台静默检查 GitHub Releases（24 小时一次），发现新版本在菜单按钮提示。
- **快捷交互**：方向键移动选中日期、`T` / 空格键快速回到今天、`Esc` 返回日历、双击任意日期跳转系统「日历」。

## 构建与打包

要求：macOS 15.0+、Xcode / Swift 6。

```bash
# 运行单元测试
swift test

# 构建 Release 并打包 build/MOLunar.app（含自动生成图标与 ad-hoc 签名）
./scripts/build_app.sh

# 打包可分发的 DMG 安装包
./scripts/build_dmg.sh

# 安装到应用程序目录并启动
cp -R build/MOLunar.app /Applications/MOLunar.app
open /Applications/MOLunar.app
```

## 目录结构

- `assets/`：应用 Logo 与界面截图
- `Casks/molunar.rb`：Homebrew Cask 安装描述文件
- `Sources/MOLunarCore/`：核心日历、农历、干支、24 节气与节假日引擎（纯 Swift，无 UI 依赖）
- `Sources/MOLunarApp/`：菜单栏应用、毛玻璃面板、详情卡片、设置窗口与 EventKit 集成
- `Tests/MOLunarCoreTests/`：核心引擎单元测试
- `scripts/build_app.sh` / `scripts/build_dmg.sh`：一键编译、图标转换、`.app` 与 `.dmg` 打包脚本
- `.github/workflows/release.yml`：推送 `v*` 标签自动构建 Universal `.dmg` 并发布 GitHub Release
- `Docs/TASK_LOG.md`：开发与验收记录

## License

基于 [MIT License](LICENSE) 开源。
