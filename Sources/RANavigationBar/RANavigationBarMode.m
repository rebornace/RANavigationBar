//
//  RANavigationBarMode.m
//  RANavigationBar
//

#import "RANavigationBarMode.h"

CGFloat RANavigationContentRowHeight(RANavigationHeightStrategy strategy,
                                     CGFloat customContentHeight,
                                     CGFloat systemBarHeight)
{
    switch (strategy) {
        case RANavigationHeightStrategySystem:
            return systemBarHeight > 0.0 ? systemBarHeight : 44.0;
        case RANavigationHeightStrategyCustom:
            return customContentHeight > 0.0 ? customContentHeight : 44.0;
        case RANavigationHeightStrategyStatusPlus44:
        default:
            return 44.0;
    }
}
