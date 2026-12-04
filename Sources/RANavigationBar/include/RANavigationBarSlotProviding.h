//
//  RANavigationBarSlotProviding.h
//  RANavigationBar
//
//  Constrained content slots for style extension. The library owns bar geometry
//  (height, safe area, collapse, Duo pads, vertical-rail handoff). Apps fill
//  background / title slots; ordinary buttons stay on UINavigationItem.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@class RANavigationProxyBar;
@class UIViewController;

/// Optional content provider for proxy-chrome slots.
/// Prefer `navigationItem.titleView` / left/right bar button items when they are enough.
@protocol RANavigationBarSlotProviding <NSObject>
@optional

/// Full-bar background chrome. Hosted in a library-owned container matching bar bounds.
/// Return nil to keep appearance / Liquid Glass default paint.
- (nullable UIView *)ra_navigationBarBackgroundSlotViewForBar:(RANavigationProxyBar *)bar
                                               viewController:(UIViewController *)viewController;

/// Title-band content used only when `navigationItem.titleView` is nil.
/// Library sizes the title band between leading/trailing button occupancy.
- (nullable UIView *)ra_navigationBarTitleSlotViewForBar:(RANavigationProxyBar *)bar
                                          viewController:(UIViewController *)viewController;

@end

NS_ASSUME_NONNULL_END
