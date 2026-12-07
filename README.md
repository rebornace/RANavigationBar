# RANavigationBar

**English** | [简体中文](README.zh-CN.md)

UIKit navigation bar with configurable height, style, and optional Liquid Glass (iOS 26+).

## Install

iOS 13+. In Xcode: File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`.

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.6")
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
- (BOOL)ra_prefersImmersiveNavigationBar { return YES; } // keep proxy; content from y=0
- (BOOL)ra_ownsNavigationChrome { return YES; }         // hide proxy; page draws the top
CGFloat top = [self ra_navigationChromeHeight];
```

Back history (proxy bar, iOS 14+): long-press the back control to jump to any prior screen in the stack; tap still pops one level. Vertical-rail handoff keeps the system back menu.

Style slots (layout stays library-owned; fill background / title only):

```objc
// Conform to RANavigationBarSlotProviding, or set appearance.slotProvider.
- (UIView *)ra_navigationBarBackgroundSlotViewForBar:(RANavigationProxyBar *)bar
                                      viewController:(UIViewController *)viewController {
    return self.gradientView; // framed by the library to bar bounds
}
// Prefer navigationItem.titleView / left/right items for most chrome.
// Full takeover: return YES from -ra_ownsNavigationChrome.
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

Scroll fade (immersive → solid chrome). Off by default; independent of collapse:

```objc
- (BOOL)ra_prefersImmersiveNavigationBar { return YES; } // skip inset push; content under clear bar
self.ra_fadeStyle = RANavigationBarFadeStyleScrollFade; // SolidTitleFade / None
self.ra_fadeIconStyle = RANavigationBarFadeIconStyleWhiteOnClear; // opt-in; default Unchanged
self.ra_scrollFadeDistance = 120.0; // library drives alpha from the primary scroll view
// or: self.ra_fadeAlpha = progress; // page-driven 0…1 (unset fade styles start at 0)
```

```swift
override func ra_prefersImmersiveNavigationBar() -> Bool { true }
fadeStyle = .scrollFade          // clear → solid background + title
fadeIconStyle = .whiteOnClear    // white icons on cover → original on solid
scrollFadeDistance = 120         // library drives alpha from the primary scroll view
// or: fadeStyle = .scrollFade; fadeAlpha = progress // page-driven
```

Swipe-hide bars (system `hidesBarsOnSwipe`). Works with the proxy bar and with vertical-rail handoff; hides the toolbar together:

```swift
navigationController?.hidesBarsOnSwipe = true
toolbarItems = [/* … */]
navigationController?.setToolbarHidden(false, animated: true)
```

## Demo

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

Root: Liquid Glass / height / collapse toggles, live chrome metrics, and a **Scroll Fade** row under Library demos. Bar buttons open System compare, System Interactions, RA Interactions, and Style Slots. On Duo Closed (`verticalBarEdge`), chrome hands off to the system side rail and returns to the proxy on horizontal layouts. See [Examples/RANavigationBarDemo/README.md](Examples/RANavigationBarDemo/README.md).

[Changelog](CHANGELOG.md) · [Roadmap](Docs/ROADMAP.md)

## License

MIT © RebornAce
