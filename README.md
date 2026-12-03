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
Sources/RANavigationBar/          ObjC core (SPM + CocoaPods)
Sources/RANavigationBarSwift/     Swift convenience API
Examples/RANavigationBarDemo/     Sample app (local SPM)
Docs/                             Roadmap (EN / 中文)
Package.swift
RANavigationBar.podspec
```

## Requirements

- iOS 13.0+
- Xcode 15+ (Xcode 26+ recommended to exercise Liquid Glass)
- UIKit (Objective-C or Swift)

## Installation

### Swift Package Manager

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.0")
```

- Core: product `RANavigationBar`
- Swift helpers: product `RANavigationBarSwift`

### CocoaPods

```ruby
pod 'RANavigationBar'
```

## Quick start (Objective-C)

```objc
#import <RANavigationBar/RANavigationBar.h>

RANavigationController *nav =
    [[RANavigationController alloc] initWithRootViewController:root];
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled; // or Enabled / System
nav.ra_heightStrategy = RANavigationHeightStrategyStatusPlus44;

[self presentViewController:nav animated:YES completion:nil];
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

## Quick start (Swift)

```swift
import RANavigationBarSwift

let nav = RANavigationController(rootViewController: root)
nav.liquidGlassMode = .disabled
nav.heightStrategy = .statusPlus44
present(nav, animated: true)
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

**0.1.1** — see [CHANGELOG.md](CHANGELOG.md). After the GitHub tag is pushed, install via SPM/`pod` as above. CocoaPods trunk push is a separate publish step.

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## License

MIT © RebornAce
