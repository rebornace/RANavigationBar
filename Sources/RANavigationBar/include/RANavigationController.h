//
//  RANavigationController.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import <RANavigationBar/RANavigationBarMode.h>

NS_ASSUME_NONNULL_BEGIN

@class RANavigationProxyBar;

/// Drop-in UINavigationController that hides the system bar and drives per-VC proxy chrome.
@interface RANavigationController : UINavigationController <UINavigationControllerDelegate>

@property (nonatomic, assign) RANavigationHeightStrategy ra_heightStrategy;
@property (nonatomic, assign) CGFloat ra_customChromeContentHeight;
@property (nonatomic, assign) RANavigationLiquidGlassMode ra_liquidGlassMode;

@property (nonatomic, readonly, nullable) RANavigationProxyBar *ra_navigationProxyBar;

- (nullable RANavigationProxyBar *)ra_navigationBarForViewController:(UIViewController *)vc;

- (void)ra_syncNavigationProxyForViewController:(UIViewController *)vc;

- (void)ra_syncNavigationProxyContentForViewController:(UIViewController *)vc
                                        transitionSafe:(BOOL)transitionSafe;

- (void)ra_syncNavigationBarOnWillAppearForViewController:(UIViewController *)vc;
- (void)ra_handleViewControllerDidLayoutSubviews:(UIViewController *)vc;

@end

NS_ASSUME_NONNULL_END
