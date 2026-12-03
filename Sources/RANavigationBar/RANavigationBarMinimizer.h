//
//  RANavigationBarMinimizer.h
//  RANavigationBar
//
//  Drives scroll-based collapse of the proxy bar for the top view controller of one stack.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface RANavigationBarMinimizer : NSObject

/// Re-lays out `viewController` after the bar's collapsed amount changed.
/// `commitSafeArea` YES writes `additionalSafeAreaInsets` (gesture end / settled).
/// NO only moves the bar and scroll insets — avoids layout feedback freezes mid-drag.
@property (nonatomic, copy, nullable) void (^applyLayout)(UIViewController *viewController, BOOL commitSafeArea);

/// Attach to the page that is now on top and re-read its configuration.
/// Safe to call repeatedly. Pages that opt out are left untouched.
- (void)attachToViewController:(nullable UIViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
