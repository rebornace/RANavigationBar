# RANavigationBar

**English** | [简体中文](README.zh-CN.md)

UIKit navigation bar with configurable height, style, and optional Liquid Glass (iOS 26+).

## Install

iOS 13+. In Xcode: File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`.

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.5")
```

- Objective-C: link `RANavigationBar`, then `@import RANavigationBar;`
- Swift: link `RANavigationBarSwift`, then `import RANavigationBarSwift`

## Use

Set once at launch. New navigation stacks pick this up.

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

One stack:

```objc
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
nav.ra_heightStrategy = RANavigationHeightStrategyCustom;
nav.ra_customChromeContentHeight = 60.0;
```

One page:

```objc
- (UIColor *)ra_navigationProxyBarBackgroundColor { return UIColor.clearColor; }
- (BOOL)ra_ownsNavigationChrome { return YES; } // hide the bar; this page draws the top
CGFloat top = [self ra_navigationChromeHeight];
```

Collapse on scroll (like the iOS 27 system bar). Off by default; the page's main scroll view drives it:

```objc
appearance.minimizationBehavior = RANavigationBarMinimizationBehaviorOnScrollDown; // OnScrollUp / Never
appearance.minimizationRestoration = RANavigationBarMinimizationRestorationAtScrollEdge; // Automatic
self.ra_minimizationBehavior = RANavigationBarMinimizationBehaviorNever; // override per page
```

```swift
appearance.minimization = .onScrollDown // .onScrollUp / .never
appearance.restoration = .atScrollEdge // .automatic
minimization = .never // per page, inside a view controller
```

## Demo

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Includes collapse controls, a system `UINavigationBar` compare scene, and live chrome metrics (useful on iPhone Duo side-status layouts).

[Changelog](CHANGELOG.md) · [Roadmap](Docs/ROADMAP.md)

## License

MIT © RebornAce
