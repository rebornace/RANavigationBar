//
//  RANavigationBarAppearance.h
//  RANavigationBar
//

#import <UIKit/UIKit.h>
#import "RANavigationBarMode.h"
#import "RANavigationBarSlotProviding.h"

NS_ASSUME_NONNULL_BEGIN

/// Process-wide navigation chrome. Set this once at launch, before creating navigation stacks.
/// Every new RANavigationController copies the height and Liquid Glass values.
/// Later changes update stacks that have not assigned their own geometry.
/// Background, title, and tint always come from here, including stacks with a local geometry override.
/// A view controller can still override the bar color with `-ra_navigationProxyBarBackgroundColor`.
/// Optional `slotProvider` fills constrained background / title slots; layout stays library-owned.
@interface RANavigationBarAppearance : NSObject

+ (instancetype)sharedAppearance;

@property (nonatomic, assign) RANavigationHeightStrategy heightStrategy;
/// Content-row height used when `heightStrategy` is `RANavigationHeightStrategyCustom`. Top safe inset is added separately.
@property (nonatomic, assign) CGFloat customContentHeight;
@property (nonatomic, assign) RANavigationLiquidGlassMode liquidGlassMode;

/// Scroll-driven collapse for every page. Default Never. Pages can override with `ra_minimizationBehavior`.
@property (nonatomic, assign) RANavigationBarMinimizationBehavior minimizationBehavior;
@property (nonatomic, assign) RANavigationBarMinimizationRestoration minimizationRestoration;

@property (nonatomic, copy) UIColor *backgroundColor;
@property (nonatomic, copy) UIColor *titleColor;
/// Nil uses the system 17pt semibold font.
@property (nonatomic, copy, nullable) UIFont *titleFont;
@property (nonatomic, copy) UIColor *tintColor;

/// Global fallback for constrained content slots when a page does not supply its own.
/// Weak — the host owns the provider. Buttons remain on `UINavigationItem`.
@property (nonatomic, weak, nullable) id<RANavigationBarSlotProviding> slotProvider;

@end

NS_ASSUME_NONNULL_END
