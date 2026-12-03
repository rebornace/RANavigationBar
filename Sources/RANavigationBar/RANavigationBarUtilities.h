//
//  RANavigationBarUtilities.h
//  RANavigationBar
//
//  Private helpers for chrome metrics, flat colors, and the back indicator.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT CGFloat RANavigationBarStatusBarHeight(void);
FOUNDATION_EXPORT UIColor *RANavigationBarTextColor(void);
FOUNDATION_EXPORT UIImage *RANavigationBarImageWithColor(UIColor *color);
FOUNDATION_EXPORT UIImage *RANavigationBarBackImage(void);

/// No-op when the system content-pop gesture is unavailable.
FOUNDATION_EXPORT void RANavigationBarSetInteractiveContentPopEnabled(UINavigationController *navigationController,
                                                                      BOOL enabled);

NS_ASSUME_NONNULL_END
