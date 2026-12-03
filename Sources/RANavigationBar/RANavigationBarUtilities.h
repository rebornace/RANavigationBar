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

FOUNDATION_EXPORT CGFloat RANavigationBarStatusBarHeight(void);
FOUNDATION_EXPORT UIColor *RANavigationBarTextColor(void);
FOUNDATION_EXPORT UIImage *RANavigationBarImageWithColor(UIColor *color);
FOUNDATION_EXPORT UIImage *RANavigationBarBackImage(void);

/// No-op when the system content-pop gesture is unavailable.
FOUNDATION_EXPORT void RANavigationBarSetInteractiveContentPopEnabled(UINavigationController *navigationController,
                                                                      BOOL enabled);

NS_ASSUME_NONNULL_END
