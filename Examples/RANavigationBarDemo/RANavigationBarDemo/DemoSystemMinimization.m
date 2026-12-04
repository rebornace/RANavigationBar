#import "DemoSystemMinimization.h"

void DemoApplySystemNavigationMinimization(UINavigationItem *item, NSInteger segmentIndex)
{
    if (!item) {
        return;
    }
#if defined(__IPHONE_27_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0)
    if (@available(iOS 27.0, *)) {
        UIBarMinimization *minimization = [item.navigationBarMinimization copy];
        switch (segmentIndex) {
            case 1:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorOnScrollDown;
                break;
            case 2:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorOnScrollUp;
                break;
            default:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorNever;
                break;
        }
        minimization.safeAreaAdjustment = UIBarMinimizationSafeAreaAdjustmentEnabled;
        minimization.restorationBehavior = UIBarMinimizationRestorationBehaviorAutomatic;
        item.navigationBarMinimization = minimization;
    }
#else
    (void)segmentIndex;
#endif
}

NSString *DemoVerticalBarEdgeDescription(UITraitCollection *traits)
{
#if defined(__IPHONE_27_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0)
    if (!traits) {
        return @"vEdge:n/a";
    }
    if (@available(iOS 27.0, *)) {
        switch (traits.verticalBarEdge) {
            case UIVerticalBarEdgeLeading:
                return @"vEdge:leading";
            case UIVerticalBarEdgeTrailing:
                return @"vEdge:trailing";
            case UIVerticalBarEdgeUnspecified:
            default:
                return @"vEdge:none";
        }
    }
#endif
    (void)traits;
    return @"vEdge:n/a";
}
