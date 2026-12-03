//
//  RANavigationBarMode.h
//  RANavigationBar
//

#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

/// Height policy for the custom navigation chrome.
typedef NS_ENUM(NSInteger, RANavigationHeightStrategy) {
    /// Classic custom chrome: status-bar height + 44.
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

/// Resolves content-row height (excluding status bar) for a strategy.
FOUNDATION_EXPORT CGFloat RANavigationContentRowHeight(RANavigationHeightStrategy strategy,
                                                       CGFloat customContentHeight,
                                                       CGFloat systemBarHeight);

NS_ASSUME_NONNULL_END
