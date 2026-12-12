<p align="center">
  <img src="Sources/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Facet" width="112" height="112">
</p>

<h1 align="center">Facet</h1>

<p align="center">
  <a href="https://github.com/huami1314/Facet/releases/latest"><img src="https://img.shields.io/badge/version-0.1.5-blue" alt="Version"></a>
  <a href="#下载"><img src="https://img.shields.io/badge/iOS-16.0%E2%80%9327.3%20RC-black?logo=apple" alt="Platform"></a>
  <a href="https://github.com/huami1314/Facet"><img src="https://img.shields.io/badge/Swift-SwiftUI-orange?logo=swift" alt="SwiftUI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPLv3-blue" alt="License"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README_ZH-CN.md">简体中文</a>
</p>

适用于 iPhone 的系统自定义工具：钱包卡面、状态栏覆盖、全局偏好开关与通话录音提示音静音。由 [huamidev](https://github.com/huami1314) 开发。

## 功能

| 分类 | 工具与选项 |
| --- | --- |
| 钱包卡面 | 扫描钱包卡片、二级详情页、交互式拖动与双指缩放裁剪（`1536×969`）、自动备份、历史备份与一键还原 |
| 锁定屏幕 | 壁纸编辑、本地主题库、受监督设备的锁屏信息描述文件，以及系统按键图案的导入、备份与还原 |
| 自定义应用图标 | 扫描桌面应用、正方形拖动缩放裁剪、自动隐藏原应用并原地替换、单条或一键还原原始布局 |
| 状态栏 | 主/副卡运营商名称、蜂窝信号格数、时钟文字、电量百分比、Wi-Fi 格数、一键还原 |
| 系统偏好 | 状态栏显示构建号、冻结时钟图标秒针、Metal 性能 HUD、配件开发者模式 |
| 通话录音提示音 | 静音通话录音开始/结束提示音、自动备份与还原 |
| 刷新 SpringBoard | 内置 NeoSpring 刷新 |
| 诊断与多语言 | 内置运行日志；支持英文、简体中文、繁体中文；锁屏编辑器另支持越南语 |

### 锁定屏幕

打开「工具 → 锁定屏幕」后，默认显示「按键图案」，主题预览与导入、检查、应用操作集中展示。「壁纸」保留为单独模式。

#### 壁纸文字与系统锁屏脚注

**当前访问方式无法直接修改系统 Lock Screen Footnote。** 已知的目标文件 `SharedDeviceConfiguration.plist` 位于 `/var/containers/Shared/SystemGroup`，不在 [hotd0g 文档列出的可访问 mobile 路径](https://github.com/lostfnm/hotd0g)内。其他文件管理器能找到文件，也不代表 Facet 获得了访问权限。[Nugget 使用的路径](https://github.com/leminlimez/Nugget/blob/main/src/tweaks/basic_plist_locations.py)可供调查参考，但尚未证实在 iOS 27.3 RC 上可写。

在「壁纸」中选择配色或照片，输入可选的公开文字并调整位置，然后导出 PNG。文字会绘制到图片上；保存后，在「设置 → 墙纸」中选用。预览时钟和按键不会包含在导出的 PNG 中。如需去掉图片上的文字，请更换壁纸或清空文字后重新导出。

「导出脚注描述文件」会生成未签名、仅包含文字的 [Apple 锁屏信息描述文件](https://developer.apple.com/documentation/devicemanagement/lockscreenmessage)，**仅适用于受监督设备**。安装前请与设备管理员确认，iOS 仅允许一个此类配置。导出不等于安装，重置编辑器也不会移除已安装的描述文件。

#### 系统按键图案

「导入键盘主题」接受包含完整 0–9 图片集的 ZIP 或 ZIP 格式 `.passthm` 文件，包括 `en-2-A B C--white.png` 等 TelephonyUI 文件名。选中文件后，导入器会检查压缩包内容。可以预览图案并保存为本地主题。预览不接收密码。

文件选择回调直接交给持续存在的导入会话处理。「文件」关闭后，读取、校验、十个按键的导入结果及错误仍会显示。编辑器显示当前主题与应用版本/构建号，导入主题和应用到系统是不同操作。缓存检查使用文件系统元数据；Foundation 将 `/private/var` 缩写为 `/var`，不会单独导致正常目录被判定为符号链接。访问及文件类型错误保留具体诊断信息。

如需尝试将图案写入系统键盘：

1. 导入完整主题后，选择「检查系统键盘」。Facet 会检查 `/private/var/mobile/Library/Caches` 下现有的 `TelephonyUI-8`、`TelephonyUI-9` 和 `TelephonyUI-10` PNG 缓存。检查成功且找到受支持的完整 0–9 按键集后，才能使用应用按钮。
2. 选择「应用导入的按键图案」。Facet 会按现有系统图片的原始尺寸生成图案，持久保存原图备份，再写入新图并重新读取文件以验证结果。写入失败时会尝试回滚；若回滚失败，也会显示错误。
3. 在实际锁定屏幕上检查效果。**文件回读只能验证写入的数据；显示效果和缓存刷新行为仍需实机验证，包括 iOS 27.3 RC。** Facet 不会自动刷新 SpringBoard 或重新启动设备。
4. 通过「还原已备份按键图案」恢复并验证备份图片。首次备份保存的是 Facet 修改前手机上已有的图片，也可能是其他应用安装的主题，不一定是 Apple 出厂图案。

缓存发现失败、无法访问文件或不支持的图片布局，都可能使应用按钮不可用。该实现只针对检测到的现有文件，不假定所有 iOS 版本都使用相同缓存目录或文件名。配色、照片、文字位置和「小按键」设置用于预览或壁纸；系统按键图案使用导入的数字图片和系统原始图片尺寸。

在 macOS 13 或更高版本上，可使用 Swift 5.9 以上工具链运行 `scripts/test-lock-screen.sh`，检查编辑器与渲染器。首次运行会下载固定版本的 ZIPFoundation 依赖。这些测试不能证明系统缓存写入或显示效果已在 iPhone 上通过验证。

`scripts/test-keypad-artwork.sh` 使用隔离的真实 macOS 目录测试实际路径判断逻辑，包括 `/var` 别名、符号链接和权限错误，并运行模拟备份、写入及回滚测试。`scripts/test-lock-screen.sh` 除压缩包校验外，还测试可观察导入会话、结果交付、取消、错误与过期回调。

安装 Xcode、iOS Simulator 运行时和 XcodeGen 后，可运行 `scripts/test-keypad-ui.sh`。该隔离测试应用使用未修改的正式编辑器与导入器，通过 Apple「文件」选择模拟的 `.passthm` 和 ZIP 文件，检查取消后重新导入、无效文件保留当前主题，并保存英/越南语浅色及深色截图。测试应用无法访问系统文件，不覆盖完整应用启动、实机缓存写入、iCloud 或第三方文件提供器。日志、源码哈希和测试结果保存在 `KEYPAD_UI_RESULT_DIR`（CI 默认 `$RUNNER_TEMP/facet-keypad-ui-results`）；缺少运行条件时明确报错，不会跳过测试并声称成功。

## 截图

<p align="center">
  <img src="docs/facet-tools.png" alt="工具" width="22%">
  <img src="docs/app-card-list.png" alt="钱包卡面" width="22%">
  <img src="docs/statusbar-page.png" alt="状态栏" width="22%">
  <img src="docs/facet-about.png" alt="关于" width="22%">
</p>

## 下载

请在 [Releases](https://github.com/huami1314/Facet/releases/latest) 下载 IPA，无需 App Group 或配对文件。

自签名时请确保 App 的 Bundle ID 与描述文件的 App ID 一致（或使用通配描述文件），也可以直接使用 SideStore、AltStore 或 LiveContainer 安装。

## 鸣谢

- [lostfnm / Simon Münch — hotd0g](https://github.com/lostfnm/hotd0g)
- [rooootdev — NeoSpring](https://github.com/rooootdev/neospring)
- [LinkPass888 — AirBeep](https://github.com/LinkPass888/AirBeep)
- [leminlimez — Nugget](https://github.com/leminlimez/Nugget)
