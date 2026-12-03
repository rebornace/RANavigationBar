//
//  UIViewController+RANavigationBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>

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

/// Proxy bar background. Default white; return clearColor to show page background.
- (UIColor *)ra_navigationProxyBarBackgroundColor;

- (void)ra_alignSubviewTopToChrome:(UIView *)subview;
- (BOOL)ra_setViewTopConstraintConstant:(CGFloat)constant forSubview:(UIView *)subview;

@end

@interface UINavigationController (RANavigationInteractivePop)

/// Unified interactive-pop toggle (system full-screen gesture on iOS 26+, FD-style elsewhere when present).
- (void)ra_setInteractivePopEnabled:(BOOL)enabled;

@end

NS_ASSUME_NONNULL_END
