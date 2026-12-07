//
//  UIViewController+RANavigationBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import "RANavigationBarMode.h"
#import "RANavigationBarSlotProviding.h"

NS_ASSUME_NONNULL_BEGIN

@class RANavigationProxyBar;

@interface UIViewController (RANavigationBar)

@property (nonatomic, readonly, nullable) RANavigationProxyBar *ra_navigationBar;

/// Immersive cover page: keep the proxy bar, but skip library safe-area / scroll-inset / top-constraint push
/// so content can start at `y = 0` under a clear chrome. Use with `ra_fadeStyle`. Default NO.
/// Independent of `ra_ownsNavigationChrome`.
- (BOOL)ra_prefersImmersiveNavigationBar;

/// YES = page fully owns top chrome; proxy bar stays hidden (reader, custom header, tab root). Default NO.
- (BOOL)ra_ownsNavigationChrome;

/// Resolved chrome height for layout (status + content row under current strategy).
- (CGFloat)ra_navigationChromeHeight;

/// Scroll-driven collapse for this page. Automatic (default) follows `RANavigationBarAppearance`.
/// Tracks the page's main scroll view; the safe area and scroll insets shrink as the bar collapses.
@property (nonatomic, assign) RANavigationBarMinimizationBehavior ra_minimizationBehavior;
/// Per-page restoration. Automatic follows the shared appearance.
@property (nonatomic, assign) RANavigationBarMinimizationRestoration ra_minimizationRestoration;

/// Immersive / scroll-fade style for this page's proxy bar. Default `None`.
@property (nonatomic, assign) RANavigationBarFadeStyle ra_fadeStyle;
/// Fade progress 0…1. When unset: `1` for `None`, `0` for fade styles. When `ra_scrollFadeDistance` &gt; 0
/// and style is `ScrollFade`, the library updates this from the page's primary scroll view.
@property (nonatomic, assign) CGFloat ra_fadeAlpha;
/// Distance in points over which ScrollFade goes 0→1 from the top. `0` (default) = page-driven only.
@property (nonatomic, assign) CGFloat ra_scrollFadeDistance;
/// Icon treatment while fading. Default `Unchanged`. Prefer `WhiteOnClear` on cover / hero pages.
@property (nonatomic, assign) RANavigationBarFadeIconStyle ra_fadeIconStyle;

/// Proxy bar background. Default white; return clearColor to show page background.
- (UIColor *)ra_navigationProxyBarBackgroundColor;

/// Per-page slot provider. Default: `self` when it conforms to `RANavigationBarSlotProviding`,
/// otherwise `RANavigationBarAppearance.sharedAppearance.slotProvider`.
- (nullable id<RANavigationBarSlotProviding>)ra_navigationBarSlotProvider;

/// Convenience background slot. Default nil. Prefer implementing `RANavigationBarSlotProviding`
/// when you need both background and title slots.
- (nullable UIView *)ra_navigationBarBackgroundSlotView;

/// Convenience title slot used only when `navigationItem.titleView` is nil. Default nil.
- (nullable UIView *)ra_navigationBarTitleSlotView;

/// Per-controller interactive-pop lock. Honored by the built-in pan and by FDFullscreenPopGesture when linked.
@property (nonatomic, assign) BOOL ra_interactivePopDisabled;

/// Opaque system bar for a stack that is not using RANavigationController.
/// No-op inside RANavigationController; that class keeps the system bar hidden.
- (void)ra_setupOpaqueSystemNavigationBar;
- (void)ra_setupOpaqueSystemNavigationBarWithBackgroundColor:(UIColor *)backgroundColor
                                                    tintColor:(nullable UIColor *)tintColor;

- (void)ra_alignSubviewTopToChrome:(UIView *)subview;
- (BOOL)ra_setViewTopConstraintConstant:(CGFloat)constant forSubview:(UIView *)subview;

@end

@interface UINavigationController (RANavigationInteractivePop)

/// Turns interactive pop on or off.
/// RANavigationController keeps one fullscreen pan installed and decides in its gesture delegate.
/// Other navigation controllers toggle FD's pan when that pod is linked, otherwise the system edge pan.
- (void)ra_setInteractivePopEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
