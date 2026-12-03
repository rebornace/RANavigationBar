//
//  RANavigationProxyBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import "RANavigationBarMode.h"

NS_ASSUME_NONNULL_BEGIN

/// Per-VC custom navigation chrome hosted on the view controller's view.
@interface RANavigationProxyBar : UIView

/// Full (expanded) height: status bar + content row.
@property (nonatomic, readonly) CGFloat barHeight;
/// How far the bar has collapsed upward, 0...`maxMinimizedAmount`. The bar slides up and fades.
@property (nonatomic, assign) CGFloat minimizedAmount;
/// Content-row height: the most the bar can collapse.
@property (nonatomic, readonly) CGFloat maxMinimizedAmount;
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
