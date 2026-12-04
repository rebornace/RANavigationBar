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

/// Duo vertical-rail handoff: proxy bar is gone, so collapse hides/shows the system `UINavigationBar`.
/// `progress` is 0…1 during the gesture; `commit` YES snaps to hidden (progress≥0.5) or shown.
@property (nonatomic, copy, nullable) void (^applySystemVerticalCollapse)(CGFloat progress, BOOL commit);

/// `UINavigationController.hidesBarsOnSwipe` — binary hide/show of chrome + toolbar (not progressive collapse).
@property (nonatomic, copy, nullable) void (^applyBarsHidden)(BOOL hidden, BOOL animated);

/// Attach to the page that is now on top and re-read its configuration.
/// Safe to call repeatedly. Pages that opt out are left untouched.
- (void)attachToViewController:(nullable UIViewController *)viewController;

/// Current swipe-hide latch (YES while bars are held hidden by `hidesBarsOnSwipe`).
@property (nonatomic, assign, readonly) BOOL barsHiddenBySwipe;

@end

NS_ASSUME_NONNULL_END
