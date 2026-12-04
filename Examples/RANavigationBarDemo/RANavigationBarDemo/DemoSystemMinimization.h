#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Applies iOS 27 system bar minimization when the SDK and OS both support it.
/// Compiles to a no-op on Xcode 16 / pre-iOS 27 SDKs (CI).
void DemoApplySystemNavigationMinimization(UINavigationItem *item, NSInteger segmentIndex);

/// Duo vertical-bar edge readout for chrome metrics (`leading` / `trailing` / `none` / `n/a`).
NSString *DemoVerticalBarEdgeDescription(UITraitCollection * _Nullable traits);

NS_ASSUME_NONNULL_END
