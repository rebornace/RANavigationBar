#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Applies iOS 27 system bar minimization when the SDK and OS both support it.
/// Compiles to a no-op on Xcode 16 / pre-iOS 27 SDKs (CI).
void DemoApplySystemNavigationMinimization(UINavigationItem *item, NSInteger segmentIndex);

NS_ASSUME_NONNULL_END
