//
//  UIBarButtonItem+RANavigationBar.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface UIBarButtonItem (RANavigationBar)

+ (NSDictionary<NSAttributedStringKey, id> *)ra_defaultTitleTextAttributes;

/// 14pt title color for Normal, Highlighted, and Disabled.
/// Does not change Liquid Glass. Call `ra_disableLiquidGlassIfNeeded` for that.
- (void)ra_applyDefaultTitleStyle;

/// iOS 26+: hide shared Liquid Glass background on bar button items.
- (void)ra_disableLiquidGlassIfNeeded;

/// iOS 26+: show shared Liquid Glass background again (system vertical rail / Glass On).
- (void)ra_enableLiquidGlassIfNeeded;

+ (instancetype)ra_itemWithTitle:(NSString *)title
                          target:(nullable id)target
                          action:(nullable SEL)action;

+ (instancetype)ra_flatBackItemWithTarget:(nullable id)target action:(nullable SEL)action;
+ (instancetype)ra_proxyBarBackItemWithTarget:(nullable id)target action:(nullable SEL)action;

- (BOOL)ra_isFlatBackItem;
- (BOOL)ra_isEdgeAligned;
- (instancetype)ra_itemByAligningToBarEdgeLeading:(BOOL)isLeading;

@end

NS_ASSUME_NONNULL_END
