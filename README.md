# MOLunar

轻量、原生、高颜值的 macOS 菜单栏农历日历工具（Swift 6 + SwiftUI + AppKit），兼容 **macOS 15.0+**（支持 Intel `x86_64` 与 Apple Silicon），零第三方重依赖。

## 特性

- **菜单栏常驻**：支持「仅图标」「图标 + 日期」「图标 + 日期 + 农历」三种显示模式，左键弹面板，右键快捷菜单。
- **精致毛玻璃 UI**：原生 `NSVisualEffectView` 材质、圆角网格、等宽数字对齐，自动适配浅色 / 深色模式，内置 5 款柔和主题强调色（青玉、靛蓝、绯红、琥珀、系统默认）。
- **离线农历与二十四节气**：
  - 基于系统 `Calendar(identifier: .chinese)` 与儒略日（JDN）计算农历、闰月、干支年月日、生肖与除夕。
  - 内置离线天文近似算法计算任意年份 24 节气。
- **法定节假日与调休**：内置 **2025–2027 年**法定节假日与调休兜底数据，右上角 `休 / 班` 微胶囊角标；支持在线更新（数据源：`NateScarlet/holiday-cn`，主备多节点 + 严格校验 + 本地缓存），仅在每年 **11–12 月**自动静默更新下一年，其它年份可按需手动更新。
- **按需系统日历集成**：默认零权限极简体验；在设置中开启后通过 `EventKit` 只读展示日程圆点与当天日程列表。
- **快捷交互**：方向键移动选中日期、`T` / 空格键快速回到今天、双击任意日期跳转系统「日历」。

## 构建与安装

要求：macOS 15.0+、Xcode / Swift 6。

```bash
# 运行单元测试
swift test

# 构建 Release 并打包 build/MOLunar.app（含自动生成图标与 ad-hoc 签名）
./scripts/build_app.sh

# 安装到应用程序目录并启动
cp -R build/MOLunar.app /Applications/MOLunar.app
open /Applications/MOLunar.app
```

## 目录结构

- `Sources/MOLunarCore/`：核心日历、农历、干支、24 节气与节假日引擎（纯 Swift，无 UI 依赖）
- `Sources/MOLunarApp/`：菜单栏应用、毛玻璃面板、详情卡片、设置窗口与 EventKit 集成
- `Tests/MOLunarCoreTests/`：核心引擎单元测试
- `scripts/build_app.sh`：一键 Release 编译、生成 `.icns` 图标与打包脚本
- `Docs/TASK_LOG.md`：开发与验收记录
