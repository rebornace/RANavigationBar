//
//  RANavigationBarMode.h
//  RANavigationBar
//

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

/// Height policy for the custom navigation chrome.
typedef NS_ENUM(NSInteger, RANavigationHeightStrategy) {
    /// Classic custom chrome: top safe inset + 44.
    RANavigationHeightStrategyStatusPlus44 = 0,
    /// Follow the system navigation bar intrinsic height (incl. Liquid Glass geometry when active).
    RANavigationHeightStrategySystem,
    /// Use `ra_customChromeContentHeight` (content row only; status bar added by the library).
    RANavigationHeightStrategyCustom,
};

/// Liquid Glass participation for the navigation chrome (iOS 26+).
/// Independent of Info.plist `UIDesignRequiresCompatibility`.
typedef NS_ENUM(NSInteger, RANavigationLiquidGlassMode) {
    /// Stable custom chrome; suppress shared Liquid Glass button backgrounds.
    RANavigationLiquidGlassModeDisabled = 0,
    /// Prefer system Liquid Glass materials / geometry when available.
    RANavigationLiquidGlassModeEnabled,
    /// Follow OS default for the current process / SDK.
    RANavigationLiquidGlassModeSystem,
};

/// Scroll-driven collapse of the navigation bar (mirrors UIKit's iOS 27 `UIBarMinimizationBehavior`).
typedef NS_ENUM(NSInteger, RANavigationBarMinimizationBehavior) {
    /// Per-page value only: follow the shared appearance. As the shared value it means Never.
    RANavigationBarMinimizationBehaviorAutomatic = 0,
    /// The bar never collapses.
    RANavigationBarMinimizationBehaviorNever,
    /// Collapses while scrolling down, comes back when scrolling up.
    RANavigationBarMinimizationBehaviorOnScrollDown,
    /// Collapses while scrolling up, comes back when scrolling down.
    RANavigationBarMinimizationBehaviorOnScrollUp,
};

/// How a collapsed bar comes back.
typedef NS_ENUM(NSInteger, RANavigationBarMinimizationRestoration) {
    /// Comes back as soon as the user scrolls the other way.
    RANavigationBarMinimizationRestorationAutomatic = 0,
    /// Comes back only at the top of the content (`OnScrollDown` only).
    RANavigationBarMinimizationRestorationAtScrollEdge,
};

/// Scroll-driven chrome fade (immersive → solid). Independent of minimization/collapse.
typedef NS_ENUM(NSInteger, RANavigationBarFadeStyle) {
    /// Opaque chrome from `ra_navigationProxyBarBackgroundColor` / appearance (default).
    RANavigationBarFadeStyleNone = 0,
    /// Background clear→solid and title clear→opaque with `fadeAlpha`.
    RANavigationBarFadeStyleScrollFade,
    /// Solid background stays opaque; only the title fades with `fadeAlpha`.
    RANavigationBarFadeStyleSolidTitleFade,
};

/// How fade styles treat bar-button icons. Default leaves tints alone (safe for Liquid Glass / template items).
typedef NS_ENUM(NSInteger, RANavigationBarFadeIconStyle) {
    /// Do not change button images or tints while fading (default).
    RANavigationBarFadeIconStyleUnchanged = 0,
    /// ScrollFade at ~0: white template icons; as the bar solidifies (and SolidTitleFade): restore `AlwaysOriginal`.
    /// Skipped while Liquid Glass material is active on the proxy bar.
    RANavigationBarFadeIconStyleWhiteOnClear,
};

/// Resolves content-row height (excluding status bar) for a strategy.
FOUNDATION_EXPORT CGFloat RANavigationContentRowHeight(RANavigationHeightStrategy strategy,
                                                       CGFloat customContentHeight,
                                                       CGFloat systemBarHeight);

/// Whether Liquid Glass materials should be active for `mode` on the current OS.
FOUNDATION_EXPORT BOOL RANavigationLiquidGlassModeIsActive(RANavigationLiquidGlassMode mode);

/// Preferred content-row height when following system geometry (≈54 on iOS 26+ Liquid Glass, else 44).
FOUNDATION_EXPORT CGFloat RANavigationPreferredSystemContentRowHeight(void);

NS_ASSUME_NONNULL_END
