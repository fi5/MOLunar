# MOLunar 开发与验收记录

## 1. 背景与目标
- **环境**：macOS 15.7.9（Build `24G830`，`x86_64`），Xcode 26.3，Swift 6.2.4
- **目标**：构建一款兼容 macOS 15.0+（`x86_64`）、零第三方重依赖、界面精致现代的菜单栏农历日历应用 **MOLunar**（替代新版不支持旧系统的 LunarBar）。

## 2. 架构与文件清单
- [Package.swift](../Package.swift)：Swift 6 Package（`MOLunarCore` 核心库 + `MOLunarApp` 可执行程序 + `MOLunarCoreTests` 测试）
- **核心引擎 `Sources/MOLunarCore/`**：
  - [LunarDate.swift](../Sources/MOLunarCore/LunarDate.swift)：基于系统 `.chinese` 日历与儒略日 (JDN) 的农历、闰月、干支年月日、生肖与除夕判断
  - [SolarTermEngine.swift](../Sources/MOLunarCore/SolarTermEngine.swift)：离线 24 节气天文近似计算引擎
  - [HolidayData.swift](../Sources/MOLunarCore/HolidayData.swift)：2025–2026 年中国法定节假日与调休安排 + 常见公历/传统节日
  - [CalendarModels.swift](../Sources/MOLunarCore/CalendarModels.swift)：数据模型与主题/样式/周起始日枚举
  - [CalendarEngine.swift](../Sources/MOLunarCore/CalendarEngine.swift)：42 格月视图网格构建、相对天数描述、翻月工具
- **原生 UI `Sources/MOLunarApp/`**：
  - [AppDelegate.swift](../Sources/MOLunarApp/AppDelegate.swift)：`NSStatusItem` + `NSPopover` + 右键菜单 + 独立偏好设置窗口 + 自动跨日刷新
  - [CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift)：毛玻璃主面板（年月干支头部、翻月/回今日、星期行、6×7 网格、详情卡片、键盘导航）
  - [DayCellView.swift](../Sources/MOLunarApp/DayCellView.swift)：圆角日期格（等宽数字、悬停高亮、选中态描边、今日强调色徽章、`休/班` 微胶囊角标、日程小圆点）
  - [DayDetailCard.swift](../Sources/MOLunarApp/DayDetailCard.swift)：选中日详情卡片（公历/农历/干支/节气/节日标签/系统日程列表）
  - [SettingsView.swift](../Sources/MOLunarApp/SettingsView.swift)：原生分组设置窗口（菜单栏样式、每周起始日、5 款主题强调色、显示开关、开机自启）
  - [EventKitManager.swift](../Sources/MOLunarApp/EventKitManager.swift)：按需授权的 EventKit 只读日程加载器
  - [Theme.swift](../Sources/MOLunarApp/Theme.swift)、[VisualEffectView.swift](../Sources/MOLunarApp/VisualEffectView.swift)、[AppSettings.swift](../Sources/MOLunarApp/AppSettings.swift)、[main.swift](../Sources/MOLunarApp/main.swift)
- **测试与打包**：
  - [CalendarEngineTests.swift](../Tests/MOLunarCoreTests/CalendarEngineTests.swift)
  - [build_app.sh](../scripts/build_app.sh)：编译 Release、生成 `.icns` 图标、写入 `Info.plist`、ad-hoc 签名并打包至 `build/MOLunar.app`

## 3. 验证证据
- `swift test`：8 项测试全部通过（耗时 0.011s），覆盖：2026 春节与除夕、2025 闰六月、2000-01-01 戊午日基准、2026 节气（立春/清明/冬至）、法定休/班角标、42 格月视图网格、相对日期文案。
- `swift build -c release` + `./scripts/build_app.sh`：零错误、零警告，成功生成 `build/MOLunar.app`。
- 运行验证：已启动 `build/MOLunar.app`，进程正常运行在菜单栏。

## 4. 异常与修正
- 初次编译出现 `main.swift` 顶层 `@MainActor` 语法错误及 `EventKitManager.swift` 中 `.authorized` 弃用警告，均已按 Swift 6 与 macOS 15 API 修正，复验零警告零错误。
- 初次单测中“2天前”断言与实际文案“前天”不一致，已修正测试并补充“3天前”用例，复验全部通过。

## 5. 迭代更新（2026-12-21）
- **补全 2027 年法定节假日与调休数据**：在 [HolidayData.swift](../Sources/MOLunarCore/HolidayData.swift) 中加入国务院办公厅《关于2027年部分节假日安排的通知》全部放假与调休日期，并在 [CalendarEngineTests.swift](../Tests/MOLunarCoreTests/CalendarEngineTests.swift) 补充校验。
- **微调文字对比度与醒目度**：在 [DayCellView.swift](../Sources/MOLunarApp/DayCellView.swift)、[CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift)、[DayDetailCard.swift](../Sources/MOLunarApp/DayDetailCard.swift) 与 [Theme.swift](../Sources/MOLunarApp/Theme.swift) 中小幅提升字号、字重与前景不透明度，优化毛玻璃背景下的可读性。
- **正式安装与旧应用清理**：
  - 将 `build/MOLunar.app` 安装至 `/Applications/MOLunar.app` 并重新启动（PID `14875`）。
  - 完整卸载并清理 `LunarBar`（`/Applications/LunarBar.app`、`~/Library/Containers/app.cyan.lunarbar`、`~/Library/Application Scripts/app.cyan.lunarbar`），复查已无残留。
- **代码托管**：初始化 Git 仓库并补充 `.gitignore`、`README.md`，推送至 `https://github.com/fi5/MOLunar.git`。
- **在线节假日更新**：
  - [HolidayData.swift](../Sources/MOLunarCore/HolidayData.swift)：支持 `NateScarlet/holiday-cn` JSON 解析、严格校验（年份匹配、条目数 `10...60`、ISO 日期合法性）与线程安全动态覆盖（内置 2025–2027 数据作为兜底）。
  - [HolidayUpdater.swift](../Sources/MOLunarApp/HolidayUpdater.swift)：主备三源（jsDelivr / Fastly jsDelivr / GitHub Raw）、本地缓存（`~/Library/Application Support/MOLunar/holidays/<year>.json`）；仅在**年底（11–12 月）**自动静默更新下一年，且已缓存年度不重复联网；其它年份仅提供手动更新。
  - [SettingsView.swift](../Sources/MOLunarApp/SettingsView.swift)：新增「节假日在线更新」区块（自动更新开关、已加载年份与上次更新时间、按指定年份更新及一键更新今年与明年）。
  - 复验结果：`swift test` 10/10 通过（含合法 JSON 覆盖及脏数据拒绝用例）；Release 打包零警告零错误。
- **版本检查、设置 UI 修复、性能与交互优化**：
  - [AppVersionComparator.swift](../Sources/MOLunarCore/AppVersionComparator.swift) & [AppUpdater.swift](../Sources/MOLunarApp/AppUpdater.swift)：新增 GitHub Releases 自动检查更新（24 小时静默检测一次，支持手动检查与一键打开下载页），[CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift) 菜单按钮在有新版本时显示提示圆点。
  - [AppSettings.swift](../Sources/MOLunarApp/AppSettings.swift) & [SettingsView.swift](../Sources/MOLunarApp/SettingsView.swift)：新增 `autoCheckAppUpdates` 开关与「软件更新」分组；将节假日手动更新的年份 `TextField` 替换为 `.labelsHidden()` 的下拉 `Picker`（`2020...(currentYear + 2)`），修复原表单标签错位问题并调整窗口尺寸。
  - 性能优化：[SolarTermEngine.swift](../Sources/MOLunarCore/SolarTermEngine.swift) 增加 `NSLock` 保护的节气缓存（消除单月渲染上百次重复计算）；[LunarDate.swift](../Sources/MOLunarCore/LunarDate.swift) 与 [CalendarEngine.swift](../Sources/MOLunarCore/CalendarEngine.swift) 复用静态 `Calendar` 实例（移除多余 `nonisolated(unsafe)` 保持零警告）；[CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift) 将 `monthGrid` 缓存在 `@State` 并移除翻月/选日时的 `withAnimation` 队列阻塞；[AppDelegate.swift](../Sources/MOLunarApp/AppDelegate.swift) 启动时预热 Popover 布局。
  - 交互升级：[CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift) 顶部年月标题改为可点击切换 3×4 年月快选面板（支持左右切换年份、点选月份、`Esc` 关闭）。
  - 复验结果：`swift test` 11/11 通过（新增版本号语义比较用例）；Release 打包零警告零错误，已重新安装至 `/Applications/MOLunar.app` 并启动。
- **年份点选与失焦重置回今日**：
  - [CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift)：在年月快选面板内新增二级 3×4 年份点选网格（点击「XXXX 年」展开 `1900...2100`，按 12 年翻页，`Esc`/方向键分级导航），跳转 198x 等历史年份只需数次点击；选中年份后自动回到该年 12 个月选择面板。
  - [AppDelegate.swift](../Sources/MOLunarApp/AppDelegate.swift) & [CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift)：在 `popoverDidClose`、`NSCalendarDayChanged` 与 `onAppear` 中自动重置至当前日期并收起选择器，避免失焦重开后保留旧日期导致误看。
- **翻月动画优化（恢复重合周原生位移）**：
  - [CalendarPopoverView.swift](../Sources/MOLunarApp/CalendarPopoverView.swift)：对比测试整体滑入淡出、整页水平推挤弹簧与垂直弹性缩放后，保留 `SolarTermEngine`、`Calendar` 及 `cachedGrid` 全部缓存优化，恢复初版 `ForEach(cachedGrid.days)` 按真实日期 ID 匹配的原生位移（`.easeOut(duration: 0.20)`），切换相邻月份时重合周平滑升/降，且兼顾连点流畅度。
- **新 Logo 与 DMG / GitHub Actions 自动发版**：
  - 使用 Vertex AI（`gemini-nano-banana-2.1`）生成朱红日历 + `MO` 弯月 Logo，保存至 [assets/logo.png](../assets/logo.png)。
  - [build_app.sh](../scripts/build_app.sh)：改为从 `assets/logo.png` 自动抠除外部白底并生成高清 `.icns`；支持 `APP_VERSION` 与 `BUILD_UNIVERSAL=1`（Universal `arm64 + x86_64`）。
  - 新增 [build_dmg.sh](../scripts/build_dmg.sh)（`hdiutil` 打包带 `/Applications` 快捷方式的 `.dmg`）与 [.github/workflows/release.yml](../.github/workflows/release.yml)（推送 `v*` tag 自动跑单测、构建 Universal `.dmg` 并发布 GitHub Release）。
  - 更新 [README.md](../README.md) 展示 Logo 与下载安装说明。

## 6. 遗留与后续可选事项
- 如需开机自启，可在菜单栏图标右键 →「偏好设置」中打开「开机自动启动」。
