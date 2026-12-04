//
//  RANavigationBarUtilities.h
//  RANavigationBar
//
//  Private helpers for chrome metrics, flat colors, and the back indicator.
//

#import <UIKit/UIKit.h>

/// YES when building against the iOS 26+ SDK (Liquid Glass types such as UIGlassEffect exist).
/// Older Xcode builds compile a blur / flat fallback instead of referencing missing symbols.
/// Define RANAV_FORCE_NO_IOS26_SDK=1 to test the pre-iOS-26 SDK code path on a new Xcode.
#if !defined(RANAV_FORCE_NO_IOS26_SDK) && defined(__IPHONE_26_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= 260000)
#define RANAV_HAS_IOS26_SDK 1
#else
#define RANAV_HAS_IOS26_SDK 0
#endif

NS_ASSUME_NONNULL_BEGIN

/// Non-collapsible top padding for chrome layout (collapse floor).
/// Prefer window `safeAreaInsets.top` over `statusBarFrame.height` — on iPhone Duo the status
/// UI is a side island, so the status bar frame is not the top chrome inset.
FOUNDATION_EXPORT CGFloat RANavigationBarStatusBarHeight(void);

/// Same as `RANavigationBarStatusBarHeight`, but strips a Duo quirk: when the system
/// navigation bar is hidden yet `window.safeAreaInsets.top` still includes the bar row
/// (hidden bar parked at `y == -safeTop`), returns `safeTop - barHeight` (≈24 on Duo).
FOUNDATION_EXPORT CGFloat RANavigationBarTopSafeInset(UIWindow * _Nullable window,
                                                      UINavigationController * _Nullable navigationController);

/// YES when the status chrome is a side island (iPhone Duo): `statusBarFrame` is a short
/// full-width strip (height ≲ 8) rather than a top bar. Safe-area left/right stay 0.
FOUNDATION_EXPORT BOOL RANavigationBarHasSideStatusChrome(UIWindow * _Nullable window);

/// Largest trailing safe inset across the window scene (Duo side-status island width signal).
/// Returns 0 when no asymmetric trailing island is present.
FOUNDATION_EXPORT CGFloat RANavigationBarSideStatusTrailingSafeInset(UIWindow * _Nullable window);

/// Leading/trailing padding for proxy-bar buttons.
/// On Duo, trailing tracks live `safe.right + 16` when published; if side chrome is present but
/// `safe.right` is 0 (time|wifi capsule), uses ~134+16 (≈ measured system trail). Leading ≈24.
FOUNDATION_EXPORT void RANavigationBarChromeHorizontalInsets(UIWindow * _Nullable window,
                                                             CGFloat *leadingInset,
                                                             CGFloat *trailingInset);

/// Duo / iOS 27 vertical-bar edge from traits (`0` none, `1` leading, `2` trailing).
/// Returns `0` on older SDKs / OS. Custom proxy chrome cannot become a system vertical rail —
/// use this to hand layout back to `UINavigationBar` while the edge is active.
FOUNDATION_EXPORT NSInteger RANavigationBarVerticalBarEdge(UITraitCollection * _Nullable traits);

FOUNDATION_EXPORT UIColor *RANavigationBarTextColor(void);
FOUNDATION_EXPORT UIImage *RANavigationBarImageWithColor(UIColor *color);
FOUNDATION_EXPORT UIImage *RANavigationBarBackImage(void);

/// No-op when the system content-pop gesture is unavailable.
FOUNDATION_EXPORT void RANavigationBarSetInteractiveContentPopEnabled(UINavigationController *navigationController,
                                                                      BOOL enabled);

NS_ASSUME_NONNULL_END
