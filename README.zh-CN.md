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
Sources/RANavigationBar/          Objective-C 核心（Swift Package）
Sources/RANavigationBarSwift/     Swift 便捷 API
Examples/RANavigationBarDemo/     示例 App（本地 SPM）
Docs/                             路线图（中/英）
Package.swift
```

## 要求

- iOS 13.0+
- Xcode 15+（体验 Liquid Glass 建议 Xcode 26+）
- UIKit（Objective-C 或 Swift）

## 安装

**Objective-C 和 Swift 工程都用 Swift Package Manager。** CocoaPods Trunk 从 2026-12-02 起只读，不再接收这个库。

Xcode：File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`。

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", branch: "main")
```

下面的全局外观在 `main` 上。`0.1.1` tag 还没有这套 API；打出下一个 tag 后再改成 `from:`。

- Objective-C target：链接 product `RANavigationBar`，然后 `#import <RANavigationBar/RANavigationBar.h>`
- Swift target：再链接 product `RANavigationBarSwift`

## 全局外观

在启动时设一次。之后创建的每个 `RANavigationController` 都会用这套配置，页面不用再逐个改高度、Liquid Glass、颜色和标题样式。

### Objective-C

```objc
#import <RANavigationBar/RANavigationBar.h>

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    appearance.liquidGlassMode = RANavigationLiquidGlassModeEnabled; // Disabled / System
    appearance.heightStrategy = RANavigationHeightStrategyStatusPlus44; // System / Custom
    appearance.customContentHeight = 44.0; // 仅内容行；策略为 Custom 时生效
    appearance.backgroundColor = UIColor.whiteColor;
    appearance.titleColor = [UIColor colorWithWhite:0.2 alpha:1.0];
    appearance.tintColor = appearance.titleColor;
    appearance.titleFont = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];

    RANavigationController *nav =
        [[RANavigationController alloc] initWithRootViewController:root];
    self.window.rootViewController = nav;
    return YES;
}
```

### Swift

```swift
import RANavigationBarSwift

let appearance = RANavigationBarAppearance.shared()
appearance.liquidGlass = .enabled
appearance.navigationHeight = .statusPlus44
appearance.customContentHeight = 44
appearance.backgroundColor = .white
appearance.titleColor = UIColor(white: 0.2, alpha: 1)
appearance.tintColor = appearance.titleColor
appearance.titleFont = .systemFont(ofSize: 17, weight: .semibold)

let nav = RANavigationController(rootViewController: root)
window.rootViewController = nav
```

某一条导航栈可以之后改自己的高度和 Liquid Glass。这条栈不再跟随以后的全局高度变化；颜色和标题样式仍然跟随全局外观。

```objc
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
nav.ra_heightStrategy = RANavigationHeightStrategyCustom;
nav.ra_customChromeContentHeight = 60.0;
```

单个页面仍可以换背景色，或自己画顶部：

```objc
- (UIColor *)ra_navigationProxyBarBackgroundColor { return UIColor.clearColor; }
- (BOOL)ra_ownsNavigationChrome { return YES; }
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

**0.1.1** 是当前 tag，详见 [CHANGELOG.md](CHANGELOG.md)。全局外观在 `main` 上，不在这个 tag 里。安装方式是 Swift Package Manager。

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## 许可证

MIT © RebornAce
