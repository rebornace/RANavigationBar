# RANavigationBar

**English** | [简体中文](README.zh-CN.md)

Customizable UIKit navigation chrome — configurable height & style, with **optional Liquid Glass** mode for iOS 26+.

> Navigation Chrome for UIKit · Objective-C core · Swift-friendly API

## Why

Most navigation libraries either follow the system Liquid Glass geometry or only tweak colors/alpha.  
**RANavigationBar** treats height strategy, visual style, and Liquid Glass as first-class, switchable modes.

| Capability | Description |
|------------|-------------|
| Height | Lock classic `status + 44`, follow system, or supply a custom value |
| Style | Opaque / clear / immersive / own-chrome pages |
| Liquid Glass | Opt-in material + geometry; opt-out stays on stable custom chrome (not tied to `UIDesignRequiresCompatibility`) |

## Requirements

- iOS 13.0+
- Xcode 15+
- UIKit (Objective-C or Swift projects)

## Installation

### Swift Package Manager

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.0")
```

- ObjC / shared core: product `RANavigationBar`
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

## Quick start (Swift)

```swift
import RANavigationBarSwift

let nav = RANavigationController(rootViewController: root)
nav.liquidGlassMode = .disabled
nav.heightStrategy = .statusPlus44
present(nav, animated: true)
```

## Documentation

| Document | English | 简体中文 |
|----------|---------|----------|
| README | [README.md](README.md) | [README.zh-CN.md](README.zh-CN.md) |
| Roadmap | [Docs/ROADMAP.md](Docs/ROADMAP.md) | [Docs/ROADMAP.zh-CN.md](Docs/ROADMAP.zh-CN.md) |

## Status

Scaffold / API surface is landing first. Core implementation is being extracted and hardened for public use.

## Topics

`navigationbar` · `uinavigationbar` · `ios` · `uikit` · `liquid-glass` · `objective-c` · `swift` · `custom-navigation`

## License

MIT © RebornAce
