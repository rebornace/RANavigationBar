# RANavigationBar

[English](README.md) | **简体中文**

高度可定制的 UIKit 导航栏壳：可配置高度与样式，并支持 iOS 26+ **可选 Liquid Glass** 模式。

> UIKit Navigation Chrome · Objective-C 核心 · Swift 友好封装

## 为什么做这个

多数导航库要么跟系统 Liquid Glass 几何走，要么只改颜色/透明度。  
**RANavigationBar** 把高度策略、视觉样式、Liquid Glass 都做成一等公民的可切换模式。

| 能力 | 说明 |
|------|------|
| 高度 | 锁定经典 `状态栏 + 44`、跟随系统，或自定义内容行高度 |
| 样式 | 不透明 / 透明 / 沉浸 / 页面自绘顶栏 |
| Liquid Glass | 可开启材料与新几何；关闭时保持稳定自定义壳（不依赖 `UIDesignRequiresCompatibility`） |

## 要求

- iOS 13.0+
- Xcode 15+
- UIKit（Objective-C 或 Swift 工程）

## 安装

### Swift Package Manager

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.0")
```

- ObjC / 共享核心：product `RANavigationBar`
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

## 快速开始（Swift）

```swift
import RANavigationBarSwift

let nav = RANavigationController(rootViewController: root)
nav.liquidGlassMode = .disabled
nav.heightStrategy = .statusPlus44
present(nav, animated: true)
```

## 文档

| 文档 | English | 简体中文 |
|------|---------|----------|
| 说明 | [README.md](README.md) | [README.zh-CN.md](README.zh-CN.md) |
| 路线图 | [Docs/ROADMAP.md](Docs/ROADMAP.md) | [Docs/ROADMAP.zh-CN.md](Docs/ROADMAP.zh-CN.md) |

## 当前状态

先落地脚手架与公开 API；核心实现正从产品工程抽取并做开源级硬化。

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## 许可证

MIT © RebornAce
