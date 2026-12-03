//
//  RANavigationProxyBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import <RANavigationBar/RANavigationBarMode.h>

NS_ASSUME_NONNULL_BEGIN

/// Per-VC custom navigation chrome hosted on the view controller's view.
@interface RANavigationProxyBar : UIView

@property (nonatomic, readonly) CGFloat barHeight;
@property (nonatomic, assign) RANavigationHeightStrategy heightStrategy;
@property (nonatomic, assign) CGFloat customContentHeight;
@property (nonatomic, assign) RANavigationLiquidGlassMode liquidGlassMode;

- (void)ra_layoutInHostView:(UIView *)hostView;
- (void)ra_layoutInNavigationView:(UIView *)navView;

- (void)ra_bindToViewController:(UIViewController *)vc
           navigationController:(nullable UINavigationController *)nav;

- (void)ra_applyNavigationItem:(UINavigationItem *)item
                     canGoBack:(BOOL)canGoBack
                    backTarget:(nullable id)backTarget
                    backAction:(nullable SEL)backAction;

- (void)ra_applyNavigationItem:(UINavigationItem *)item
                     canGoBack:(BOOL)canGoBack
                    backTarget:(nullable id)backTarget
                    backAction:(nullable SEL)backAction
                transitionSafe:(BOOL)transitionSafe;

- (void)ra_setBarBackgroundColor:(UIColor *)color;
- (void)ra_detachHostedTitleViewForOwnedChrome;

+ (BOOL)ra_isPlaceholderTitleView:(nullable UIView *)view;

@end

NS_ASSUME_NONNULL_END
