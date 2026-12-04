//
//  RANavigationController.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import "RANavigationBarMode.h"

NS_ASSUME_NONNULL_BEGIN

@class RANavigationProxyBar;

/// Drop-in UINavigationController that hides the system bar and drives per-VC proxy chrome.
/// New instances copy height and Liquid Glass from `RANavigationBarAppearance.sharedAppearance`.
/// Assigning the geometry properties below detaches this stack from later global geometry changes.
/// This object stays the navigation delegate. An assigned delegate is forwarded after chrome updates.
@interface RANavigationController : UINavigationController <UINavigationControllerDelegate>

@property (nonatomic, assign) RANavigationHeightStrategy ra_heightStrategy;
@property (nonatomic, assign) CGFloat ra_customChromeContentHeight;
@property (nonatomic, assign) RANavigationLiquidGlassMode ra_liquidGlassMode;

@property (nonatomic, readonly, nullable) RANavigationProxyBar *ra_navigationProxyBar;

/// YES while Duo / iOS 27 has moved chrome onto the system vertical rail.
/// Proxy bars are hidden and the real `UINavigationBar` is shown so symbol items can sit in the side rail.
@property (nonatomic, readonly, getter=ra_isUsingSystemVerticalBar) BOOL ra_usingSystemVerticalBar;

/// Honors `UINavigationController.hidesBarsOnSwipe`: swipe up hides the proxy (or vertical-rail)
/// bar together with the toolbar; swipe down / return to top restores them. Progressive
/// `ra_minimizationBehavior` is suspended while swipe-hide is enabled.

- (nullable RANavigationProxyBar *)ra_navigationBarForViewController:(UIViewController *)vc;

- (void)ra_syncNavigationProxyForViewController:(UIViewController *)vc;

- (void)ra_syncNavigationProxyContentForViewController:(UIViewController *)vc
                                        transitionSafe:(BOOL)transitionSafe;

- (void)ra_syncNavigationBarOnWillAppearForViewController:(UIViewController *)vc;
- (void)ra_handleViewControllerDidLayoutSubviews:(UIViewController *)vc;

@end

NS_ASSUME_NONNULL_END
