# RANavigationBar

[English](README.md) | **简体中文**

高度可定制的 UIKit 导航栏壳：可配置高度与样式，并支持 iOS 26+ **可选 Liquid Glass** 模式。

> UIKit Navigation Chrome · Objective-C 核心 · Swift 友好封装

## 为什么做这个

多数导航库要么跟系统 Liquid Glass 几何走，要么只改颜色/透明度。  
**RANavigationBar** 把高度策略、视觉样式、Liquid Glass 都做成一等公民的可切换模式。

| 能力 | 说明 |
|------|------|
| 高度 | 锁定经典 `状态栏 + 44`、跟随系统（iOS 26+ 约 54），或自定义内容行高度 |
| 样式 | 不透明 / 透明 / 沉浸（`ra_ownsNavigationChrome`） |
| Liquid Glass | **Off**：不透明扁平壳 + 扁平按钮。**On/System**（iOS 26+）：清透栏玻璃 + `UIButtonConfiguration` 胶囊玻璃按钮。不依赖 `UIDesignRequiresCompatibility` |

## 目录结构

```
Sources/RANavigationBar/          ObjC 核心（SPM + CocoaPods）
Sources/RANavigationBarSwift/     Swift 便捷 API
Examples/RANavigationBarDemo/     示例 App（本地 SPM）
Docs/                             路线图（中/英）
Package.swift
RANavigationBar.podspec
```

## 要求

- iOS 13.0+
- Xcode 15+（体验 Liquid Glass 建议 Xcode 26+）
- UIKit（Objective-C 或 Swift）

## 安装

### Swift Package Manager

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.0")
```

- 核心：product `RANavigationBar`
- Swift 辅助：product `RANavigationBarSwift`

### CocoaPods

```ruby
pod 'RANavigationBar'
```

## 快速开始（Objective-C）

```objc
#import <RANavigationBar/RANavigationBar.h>

RANavigationController *nav =
    [[RANavigationController alloc] initWithRootViewController:root];
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled; // 或 Enabled / System
nav.ra_heightStrategy = RANavigationHeightStrategyStatusPlus44;

[self presentViewController:nav animated:YES completion:nil];
```

页面顶距：

```objc
CGFloat top = [self ra_navigationChromeHeight];
```

改完 `navigationItem` 后如需立刻刷新：

```objc
[(RANavigationController *)self.navigationController
    ra_syncNavigationProxyForViewController:self];
```

## 快速开始（Swift）

```swift
import RANavigationBarSwift

let nav = RANavigationController(rootViewController: root)
nav.liquidGlassMode = .disabled
nav.heightStrategy = .statusPlus44
present(nav, animated: true)
```

## 示例

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

可切换 **Liquid Glass**（Off / On / System）与 **Height**（Status+44 / System / Custom）。  
iOS 26+ 下 **On** 使用栏 `UIGlassEffect` + 胶囊玻璃按钮。

## 文档

| 文档 | English | 简体中文 |
|------|---------|----------|
| 说明 | [README.md](README.md) | [README.zh-CN.md](README.zh-CN.md) |
| 路线图 | [Docs/ROADMAP.md](Docs/ROADMAP.md) | [Docs/ROADMAP.zh-CN.md](Docs/ROADMAP.zh-CN.md) |
| 示例 | [Examples/RANavigationBarDemo/README.md](Examples/RANavigationBarDemo/README.md) | [Examples/RANavigationBarDemo/README.zh-CN.md](Examples/RANavigationBarDemo/README.zh-CN.md) |

## 版本

**0.1.0** — 详见 [CHANGELOG.md](CHANGELOG.md)。GitHub tag 推送后即可按上文用 SPM/`pod` 安装；CocoaPods trunk 推送需另做发布。

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## 许可证

MIT © RebornAce
