//
//  UIViewController+RANavigationBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import "RANavigationBarMode.h"

NS_ASSUME_NONNULL_BEGIN

@class RANavigationProxyBar;

@interface UIViewController (RANavigationBar)

@property (nonatomic, readonly, nullable) RANavigationProxyBar *ra_navigationBar;

/// Immersive / self-drawn top chrome. Default NO.
- (BOOL)ra_prefersImmersiveNavigationBar;

/// YES = page owns top chrome; proxy bar stays hidden. Default: same as immersive.
- (BOOL)ra_ownsNavigationChrome;

/// Resolved chrome height for layout (status + content row under current strategy).
- (CGFloat)ra_navigationChromeHeight;

/// Scroll-driven collapse for this page. Automatic (default) follows `RANavigationBarAppearance`.
/// Tracks the page's main scroll view; the safe area and scroll insets shrink as the bar collapses.
@property (nonatomic, assign) RANavigationBarMinimizationBehavior ra_minimizationBehavior;
/// Per-page restoration. Automatic follows the shared appearance.
@property (nonatomic, assign) RANavigationBarMinimizationRestoration ra_minimizationRestoration;

/// Proxy bar background. Default white; return clearColor to show page background.
- (UIColor *)ra_navigationProxyBarBackgroundColor;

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
