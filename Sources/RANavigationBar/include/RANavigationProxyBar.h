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

/// Immersive / scroll-fade mode. Default `RANavigationBarFadeStyleNone`.
@property (nonatomic, assign, readonly) RANavigationBarFadeStyle fadeStyle;
/// Fade progress 0…1 (0 = fully clear chrome for ScrollFade). Default 1 when style is `None`.
@property (nonatomic, assign, readonly) CGFloat fadeAlpha;
/// Icon treatment while fading. Default `Unchanged`.
@property (nonatomic, assign, readonly) RANavigationBarFadeIconStyle fadeIconStyle;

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

/// Configure immersive / scroll-fade style (`None` / `ScrollFade` / `SolidTitleFade`).
- (void)ra_setFadeStyle:(RANavigationBarFadeStyle)style;

/// Update fade progress (0…1). O(1) paint of background + title (+ optional icon style).
- (void)ra_setFadeAlpha:(CGFloat)alpha;

/// Configure fade icon policy (`Unchanged` / `WhiteOnClear`).
- (void)ra_setFadeIconStyle:(RANavigationBarFadeIconStyle)style;

/// Same-frame title label sync when there is no hosted `titleView`.
- (void)ra_syncTitleText:(nullable NSString *)title;

/// Refresh constrained background / title slots from the bound view controller + appearance.
- (void)ra_reloadContentSlots;

+ (BOOL)ra_isPlaceholderTitleView:(nullable UIView *)view;

@end

NS_ASSUME_NONNULL_END
