# RANavigationBar

[English](README.md) | **简体中文**

可配置高度和样式的 UIKit 导航栏，可选 iOS 26+ Liquid Glass。

## 安装

iOS 13+。Xcode：File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`。

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.5")
```

- Objective-C：链接 `RANavigationBar`，然后 `@import RANavigationBar;`
- Swift：链接 `RANavigationBarSwift`，然后 `import RANavigationBarSwift`

## 使用

启动时设一次。之后新建的导航栈会使用这套配置。

```objc
@import RANavigationBar;

RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
appearance.liquidGlassMode = RANavigationLiquidGlassModeEnabled; // Disabled / System
appearance.heightStrategy = RANavigationHeightStrategyStatusPlus44; // System / Custom
appearance.customContentHeight = 44.0;
appearance.backgroundColor = UIColor.whiteColor;
appearance.titleColor = [UIColor colorWithWhite:0.2 alpha:1.0];
appearance.tintColor = appearance.titleColor;
appearance.titleFont = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];

RANavigationController *nav =
    [[RANavigationController alloc] initWithRootViewController:root];
```

```swift
import RANavigationBarSwift

let appearance = RANavigationBarAppearance.shared()
appearance.liquidGlass = .enabled // .disabled / .system
appearance.navigationHeight = .statusPlus44 // .system / .custom
appearance.customContentHeight = 44
appearance.backgroundColor = .white
appearance.titleColor = UIColor(white: 0.2, alpha: 1)
appearance.tintColor = appearance.titleColor
appearance.titleFont = .systemFont(ofSize: 17, weight: .semibold)

let nav = RANavigationController(rootViewController: root)
```

单独一条导航栈：

```objc
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
nav.ra_heightStrategy = RANavigationHeightStrategyCustom;
nav.ra_customChromeContentHeight = 60.0;
```

单独一个页面：

```objc
- (UIColor *)ra_navigationProxyBarBackgroundColor { return UIColor.clearColor; }
- (BOOL)ra_ownsNavigationChrome { return YES; } // 隐藏导航栏，页面自己画顶部
CGFloat top = [self ra_navigationChromeHeight];
```

滚动收起（对标 iOS 27 系统导航栏）。默认关闭，由页面的主滚动视图驱动：

```objc
appearance.minimizationBehavior = RANavigationBarMinimizationBehaviorOnScrollDown; // OnScrollUp / Never
appearance.minimizationRestoration = RANavigationBarMinimizationRestorationAtScrollEdge; // Automatic
self.ra_minimizationBehavior = RANavigationBarMinimizationBehaviorNever; // 单页覆盖
```

```swift
appearance.minimization = .onScrollDown // .onScrollUp / .never
appearance.restoration = .atScrollEdge // .automatic
minimization = .never // 页面内单独设置
```

## 示例

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

含滚动收起开关、系统 `UINavigationBar` 对照页，以及实时 chrome 指标（便于在 iPhone Duo 侧边状态岛布局下核对）。

[更新日志](CHANGELOG.md) · [路线图](Docs/ROADMAP.zh-CN.md)

## 许可证

MIT © RebornAce
