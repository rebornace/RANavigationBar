//
//  UINavigationBarAppearance+RANavigationBar.h
//  RANavigationBar
//
//  Opaque and scroll-fade styling for a system UINavigationBar.
//  RANavigationController hides that bar; use these helpers for stacks that keep it.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UINavigationBarAppearance (RANavigationBar)

/// Opaque fill with the background effect removed. A nil shadow color matches the background.
+ (instancetype)ra_opaqueAppearanceWithBackgroundColor:(UIColor *)backgroundColor
                                             tintColor:(nullable UIColor *)tintColor
                                           shadowColor:(nullable UIColor *)shadowColor;

/// iOS 26+: transparent bar configured for system Liquid Glass. Falls back to translucent blur on older OS.
+ (instancetype)ra_liquidGlassAppearanceWithTintColor:(nullable UIColor *)tintColor;

/// Transparent while alpha is below 1, opaque white at alpha 1. Background effect stays nil.
+ (instancetype)ra_scrollFadeAppearanceWithAlpha:(CGFloat)alpha
                                       tintColor:(nullable UIColor *)tintColor
                                      titleColor:(nullable UIColor *)titleColor;

/// Writes the image for both the default and top-attached bar positions.
+ (void)ra_setBackgroundImage:(UIImage *)image onNavigationBar:(UINavigationBar *)navigationBar;

/// Covers the status-bar band with `color`. Pass nil or a clear color to remove the underlay.
/// Height follows RANavigationController's strategy when the bar belongs to one, otherwise status + 44.
+ (void)ra_setChromeUnderlayColor:(nullable UIColor *)color onNavigationBar:(UINavigationBar *)navigationBar;

+ (void)ra_applyAppearance:(UINavigationBarAppearance *)appearance
           toNavigationBar:(UINavigationBar *)navigationBar;

+ (void)ra_applyAppearance:(UINavigationBarAppearance *)appearance
           toNavigationBar:(UINavigationBar *)navigationBar
               translucent:(BOOL)translucent;

+ (void)ra_applyScrollFadeToNavigationBar:(UINavigationBar *)navigationBar
                                    alpha:(CGFloat)alpha
                                tintColor:(nullable UIColor *)tintColor
                               titleColor:(nullable UIColor *)titleColor;

+ (void)ra_applyScrollFadeToNavigationBar:(UINavigationBar *)navigationBar
                                    alpha:(CGFloat)alpha
                                tintColor:(nullable UIColor *)tintColor
                               titleColor:(nullable UIColor *)titleColor
                     associatedScrollView:(nullable UIScrollView *)scrollView;

/// Solid white bar whose title fades with `alpha`.
+ (void)ra_applySolidBarWithTitleAlphaToNavigationBar:(UINavigationBar *)navigationBar
                                                alpha:(CGFloat)alpha
                                            tintColor:(nullable UIColor *)tintColor
                                           titleColor:(nullable UIColor *)titleColor
                                 associatedScrollView:(nullable UIScrollView *)scrollView;

/// Opaque white hold used while a pop transition is in flight.
+ (void)ra_applyOpaqueTransitionHoldToNavigationBar:(UINavigationBar *)navigationBar
                                         titleAlpha:(CGFloat)titleAlpha;

/// Hides the top scroll-edge frost / soft blur on iOS 26 and later.
+ (void)ra_disableTopScrollEdgeFrostOnScrollView:(nullable UIScrollView *)scrollView;
+ (void)ra_disableTopScrollEdgeFrostInViewHierarchy:(nullable UIView *)root;

@end

NS_ASSUME_NONNULL_END
