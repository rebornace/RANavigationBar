//
//  RANavigationBarMode.m
//  RANavigationBar
//

#import "RANavigationBarMode.h"
#import <UIKit/UIKit.h>

CGFloat RANavigationPreferredSystemContentRowHeight(void)
{
    if (@available(iOS 26.0, *)) {
        // iOS 26–27 Liquid Glass content row. Duo’s visible system bar measures ≈58;
        // prefer the live UINavigationBar bounds when available (System height strategy).
        return 54.0;
    }
    return 44.0;
}

BOOL RANavigationLiquidGlassModeIsActive(RANavigationLiquidGlassMode mode)
{
    switch (mode) {
        case RANavigationLiquidGlassModeDisabled:
            return NO;
        case RANavigationLiquidGlassModeEnabled:
            if (@available(iOS 26.0, *)) {
                return YES;
            }
            return NO;
        case RANavigationLiquidGlassModeSystem:
            // Treat current OS default as Liquid Glass on iOS 26+ (independent of Info.plist compat key).
            if (@available(iOS 26.0, *)) {
                return YES;
            }
            return NO;
    }
    return NO;
}

CGFloat RANavigationContentRowHeight(RANavigationHeightStrategy strategy,
                                     CGFloat customContentHeight,
                                     CGFloat systemBarHeight)
{
    switch (strategy) {
        case RANavigationHeightStrategySystem: {
            if (systemBarHeight > 0.0) {
                return systemBarHeight;
            }
            return RANavigationPreferredSystemContentRowHeight();
        }
        case RANavigationHeightStrategyCustom:
            return customContentHeight > 0.0 ? customContentHeight : 44.0;
        case RANavigationHeightStrategyStatusPlus44:
        default:
            return 44.0;
    }
}
