# RANavigationBar

**English** | [简体中文](README.zh-CN.md)

Customizable UIKit navigation chrome — configurable height & style, with **optional Liquid Glass** mode for iOS 26+.

> Navigation Chrome for UIKit · Objective-C core · Swift-friendly API

## Why

Most navigation libraries either follow the system Liquid Glass geometry or only tweak colors/alpha.  
**RANavigationBar** treats height strategy, visual style, and Liquid Glass as first-class, switchable modes.

| Capability | Description |
|------------|-------------|
| Height | Lock classic `status + 44`, follow system (~54 on iOS 26+), or supply a custom content-row height |
| Style | Opaque / clear / immersive (`ra_ownsNavigationChrome`) |
| Liquid Glass | **Off**: flat opaque chrome + flat buttons. **On/System** (iOS 26+): clear bar glass + `UIButtonConfiguration` glass capsules. Independent of `UIDesignRequiresCompatibility` |

## Project layout

```
Sources/RANavigationBar/          Objective-C core (Swift Package)
Sources/RANavigationBarSwift/     Swift convenience API
Examples/RANavigationBarDemo/     Sample app (local SPM)
Docs/                             Roadmap (EN / 中文)
Package.swift
```

## Requirements

- iOS 13.0+
- Xcode 15+ (Xcode 26+ recommended to exercise Liquid Glass)
- UIKit (Objective-C or Swift)

## Installation

Swift Package Manager is the supported install for **both Objective-C and Swift** apps. CocoaPods trunk became read-only on 2 December 2026 and does not accept this pod.

In Xcode: File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`.

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", branch: "main")
```

The global appearance API below is on `main`. The `0.1.1` tag does not include it; switch the requirement to `from:` after the next tag.

- Objective-C targets: link product `RANavigationBar`, then `#import <RANavigationBar/RANavigationBar.h>`
- Swift targets: also link product `RANavigationBarSwift`

## Global appearance

Set this once at launch. Every `RANavigationController` you create afterwards uses it, so individual pages do not repeat the height, Liquid Glass, color, or title style.

### Objective-C

```objc
#import <RANavigationBar/RANavigationBar.h>

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    appearance.liquidGlassMode = RANavigationLiquidGlassModeEnabled; // Disabled / System
    appearance.heightStrategy = RANavigationHeightStrategyStatusPlus44; // System / Custom
    appearance.customContentHeight = 44.0; // content row only; used when strategy is Custom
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

One stack can leave the shared height and Liquid Glass later. That stack keeps its own geometry; colors and title style still follow the shared appearance.

```objc
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
nav.ra_heightStrategy = RANavigationHeightStrategyCustom;
nav.ra_customChromeContentHeight = 60.0;
```

A single page can still replace the bar color, or draw its own top chrome:

```objc
- (UIColor *)ra_navigationProxyBarBackgroundColor { return UIColor.clearColor; }
- (BOOL)ra_ownsNavigationChrome { return YES; }
```

Per-page chrome height:

```objc
CGFloat top = [self ra_navigationChromeHeight];
```

After changing `navigationItem`, sync when needed:

```objc
[(RANavigationController *)self.navigationController
    ra_syncNavigationProxyForViewController:self];
```

## Demo

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Toggle **Liquid Glass** (Off / On / System) and **Height** (Status+44 / System / Custom).  
On iOS 26+, **On** uses bar `UIGlassEffect` + glass capsule bar buttons.

## Documentation

| Document | English | 简体中文 |
|----------|---------|----------|
| README | [README.md](README.md) | [README.zh-CN.md](README.zh-CN.md) |
| Roadmap | [Docs/ROADMAP.md](Docs/ROADMAP.md) | [Docs/ROADMAP.zh-CN.md](Docs/ROADMAP.zh-CN.md) |
| Demo | [Examples/RANavigationBarDemo/README.md](Examples/RANavigationBarDemo/README.md) | [Examples/RANavigationBarDemo/README.zh-CN.md](Examples/RANavigationBarDemo/README.zh-CN.md) |

## Version

**0.1.1** is the latest tag — see [CHANGELOG.md](CHANGELOG.md). Shared appearance is on `main` and is not in that tag. Install with Swift Package Manager.

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## License

MIT © RebornAce
