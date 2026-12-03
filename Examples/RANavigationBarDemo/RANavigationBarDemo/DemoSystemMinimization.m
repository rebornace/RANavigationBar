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
