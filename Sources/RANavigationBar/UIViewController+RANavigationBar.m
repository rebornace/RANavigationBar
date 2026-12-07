//
//  UIViewController+RANavigationBar.m
//  RANavigationBar
//

#import "UIViewController+RANavigationBar.h"
#import "RANavigationController.h"
#import "RANavigationProxyBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import "UINavigationBarAppearance+RANavigationBar.h"
#import "RANavigationBarUtilities.h"
#import "RANavigationBarMode.h"
#import "RANavigationBarAppearance.h"
#import "RANavigationBarAppearanceInternal.h"

#import <objc/runtime.h>

#if __has_include("UINavigationController+FDFullscreenPopGesture.h") || __has_include(<FDFullscreenPopGesture/UINavigationController+FDFullscreenPopGesture.h>)
#define RANAV_HAS_FD_FULLSCREEN_POP 1
#else
#define RANAV_HAS_FD_FULLSCREEN_POP 0
#endif

#if __has_include("UINavigationController+FDFullscreenPopGesture.h")
#import "UINavigationController+FDFullscreenPopGesture.h"
#elif __has_include(<FDFullscreenPopGesture/UINavigationController+FDFullscreenPopGesture.h>)
#import <FDFullscreenPopGesture/UINavigationController+FDFullscreenPopGesture.h>
#endif

static const void *kRAViewControllerNavigationBarKey = &kRAViewControllerNavigationBarKey;
static const void *kRAInteractivePopDisabledKey = &kRAInteractivePopDisabledKey;
static const void *kRAMinimizationBehaviorKey = &kRAMinimizationBehaviorKey;
static const void *kRAMinimizationRestorationKey = &kRAMinimizationRestorationKey;
static const void *kRAFadeStyleKey = &kRAFadeStyleKey;
static const void *kRAFadeAlphaKey = &kRAFadeAlphaKey;
static const void *kRAScrollFadeDistanceKey = &kRAScrollFadeDistanceKey;
static const void *kRAFadeIconStyleKey = &kRAFadeIconStyleKey;

static void RANavigationSwizzle(Class cls, SEL original, SEL swizzled)
{
    Method originalMethod = class_getInstanceMethod(cls, original);
    Method swizzledMethod = class_getInstanceMethod(cls, swizzled);
    if (!originalMethod || !swizzledMethod) {
        return;
    }
    method_exchangeImplementations(originalMethod, swizzledMethod);
}

@interface UIViewController (RANavigationBarInternal)
- (void)ra_minimizationConfigurationDidChange;
- (void)ra_fadeConfigurationDidChange;
- (void)ra_setNavigationBar:(nullable RANavigationProxyBar *)bar;
- (void)ra_applyNavigationBarButtonTitleStyle;
- (void)ra_syncFadeToNavigationBar;
- (void)ra_attachScrollFadeTrackingIfNeeded;
- (void)ra_applyScrollFadeAlphaFromPrimaryScrollView;
- (nullable UIScrollView *)ra_primaryScrollViewForFade;
@end

@implementation UIViewController (RANavigationBar)

+ (void)load
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        RANavigationSwizzle(self, @selector(viewWillAppear:), @selector(ra_viewWillAppear:));
        RANavigationSwizzle(self, @selector(viewWillDisappear:), @selector(ra_viewWillDisappear:));
        RANavigationSwizzle(self, @selector(viewDidLayoutSubviews), @selector(ra_viewDidLayoutSubviews));
    });
}

- (nullable RANavigationProxyBar *)ra_navigationBar
{
    return objc_getAssociatedObject(self, kRAViewControllerNavigationBarKey);
}

- (void)ra_setNavigationBar:(nullable RANavigationProxyBar *)bar
{
    objc_setAssociatedObject(self, kRAViewControllerNavigationBarKey, bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)setRa_interactivePopDisabled:(BOOL)ra_interactivePopDisabled
{
    objc_setAssociatedObject(self,
                             kRAInteractivePopDisabledKey,
                             ra_interactivePopDisabled ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)ra_interactivePopDisabled
{
    return [objc_getAssociatedObject(self, kRAInteractivePopDisabledKey) boolValue];
}

- (void)setRa_minimizationBehavior:(RANavigationBarMinimizationBehavior)behavior
{
    objc_setAssociatedObject(self, kRAMinimizationBehaviorKey, @(behavior), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_minimizationConfigurationDidChange];
}

- (RANavigationBarMinimizationBehavior)ra_minimizationBehavior
{
    return (RANavigationBarMinimizationBehavior)[objc_getAssociatedObject(self, kRAMinimizationBehaviorKey) integerValue];
}

- (void)setRa_minimizationRestoration:(RANavigationBarMinimizationRestoration)restoration
{
    objc_setAssociatedObject(self, kRAMinimizationRestorationKey, @(restoration), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_minimizationConfigurationDidChange];
}

- (RANavigationBarMinimizationRestoration)ra_minimizationRestoration
{
    return (RANavigationBarMinimizationRestoration)[objc_getAssociatedObject(self, kRAMinimizationRestorationKey) integerValue];
}

- (void)ra_minimizationConfigurationDidChange
{
    UINavigationController *nav = self.navigationController;
    if ([nav isKindOfClass:[RANavigationController class]] && nav.topViewController == self) {
        [(RANavigationController *)nav ra_refreshMinimizationForViewController:self];
    }
}

- (void)setRa_fadeStyle:(RANavigationBarFadeStyle)style
{
    objc_setAssociatedObject(self, kRAFadeStyleKey, @(style), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_fadeConfigurationDidChange];
}

- (RANavigationBarFadeStyle)ra_fadeStyle
{
    NSNumber *value = objc_getAssociatedObject(self, kRAFadeStyleKey);
    return value ? (RANavigationBarFadeStyle)value.integerValue : RANavigationBarFadeStyleNone;
}

- (void)setRa_fadeAlpha:(CGFloat)alpha
{
    CGFloat clamped = MAX(0.0, MIN(1.0, alpha));
    objc_setAssociatedObject(self, kRAFadeAlphaKey, @(clamped), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_syncFadeToNavigationBar];
}

- (CGFloat)ra_fadeAlpha
{
    NSNumber *value = objc_getAssociatedObject(self, kRAFadeAlphaKey);
    if (value) {
        return value.doubleValue;
    }
    return (self.ra_fadeStyle == RANavigationBarFadeStyleNone) ? 1.0 : 0.0;
}

- (void)setRa_scrollFadeDistance:(CGFloat)distance
{
    objc_setAssociatedObject(self, kRAScrollFadeDistanceKey, @(MAX(0.0, distance)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_attachScrollFadeTrackingIfNeeded];
}

- (CGFloat)ra_scrollFadeDistance
{
    NSNumber *value = objc_getAssociatedObject(self, kRAScrollFadeDistanceKey);
    return value ? value.doubleValue : 0.0;
}

- (void)setRa_fadeIconStyle:(RANavigationBarFadeIconStyle)style
{
    objc_setAssociatedObject(self, kRAFadeIconStyleKey, @(style), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self ra_syncFadeToNavigationBar];
}

- (RANavigationBarFadeIconStyle)ra_fadeIconStyle
{
    NSNumber *value = objc_getAssociatedObject(self, kRAFadeIconStyleKey);
    return value ? (RANavigationBarFadeIconStyle)value.integerValue : RANavigationBarFadeIconStyleUnchanged;
}

- (void)ra_fadeConfigurationDidChange
{
    [self ra_syncFadeToNavigationBar];
}

- (void)ra_attachScrollFadeTrackingIfNeeded
{
    static const void *kRAFadeTrackedScrollKey = &kRAFadeTrackedScrollKey;
    UIScrollView *previous = objc_getAssociatedObject(self, kRAFadeTrackedScrollKey);
    BOOL wants = (self.ra_fadeStyle == RANavigationBarFadeStyleScrollFade && self.ra_scrollFadeDistance >= 1.0);
    UIScrollView *scroll = wants ? [self ra_primaryScrollViewForFade] : nil;
    if (previous && previous != scroll) {
        [previous.panGestureRecognizer removeTarget:self action:@selector(ra_handleScrollFadePan:)];
        objc_setAssociatedObject(self, kRAFadeTrackedScrollKey, nil, OBJC_ASSOCIATION_ASSIGN);
    }
    if (scroll && scroll != previous) {
        [scroll.panGestureRecognizer addTarget:self action:@selector(ra_handleScrollFadePan:)];
        objc_setAssociatedObject(self, kRAFadeTrackedScrollKey, scroll, OBJC_ASSOCIATION_ASSIGN);
    }
}

- (void)ra_handleScrollFadePan:(UIPanGestureRecognizer *)pan
{
    (void)pan;
    [self ra_applyScrollFadeAlphaFromPrimaryScrollView];
}

- (void)ra_applyScrollFadeAlphaFromPrimaryScrollView
{
    if (self.ra_fadeStyle != RANavigationBarFadeStyleScrollFade) {
        return;
    }
    CGFloat distance = self.ra_scrollFadeDistance;
    if (distance < 1.0) {
        return;
    }
    UIScrollView *scroll = [self ra_primaryScrollViewForFade];
    if (!scroll) {
        return;
    }
    CGFloat y = scroll.contentOffset.y + scroll.adjustedContentInset.top;
    CGFloat alpha = MAX(0.0, MIN(1.0, y / distance));
    if (fabs(alpha - self.ra_fadeAlpha) < 0.002) {
        return;
    }
    objc_setAssociatedObject(self, kRAFadeAlphaKey, @(alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.ra_navigationBar ra_setFadeAlpha:alpha];
}

- (void)ra_syncFadeToNavigationBar
{
    RANavigationProxyBar *bar = self.ra_navigationBar;
    if (bar) {
        [bar ra_setFadeIconStyle:self.ra_fadeIconStyle];
        [bar ra_setFadeStyle:self.ra_fadeStyle];
        [bar ra_setFadeAlpha:self.ra_fadeAlpha];
        NSString *title = self.navigationItem.title.length > 0 ? self.navigationItem.title : self.title;
        [bar ra_syncTitleText:title];
    }
    [self ra_attachScrollFadeTrackingIfNeeded];
}

- (nullable UIScrollView *)ra_primaryScrollViewForFade
{
    if (!self.isViewLoaded) {
        return nil;
    }
    for (NSString *key in @[ @"tableView", @"collectionView", @"scrollView" ]) {
        @try {
            id value = [self valueForKey:key];
            if ([value isKindOfClass:[UIScrollView class]] && [(UIView *)value isDescendantOfView:self.view]) {
                return value;
            }
        } @catch (__unused NSException *exception) {
        }
    }
    CGFloat width = CGRectGetWidth(self.view.bounds);
    for (UIView *subview in self.view.subviews) {
        if ([subview isKindOfClass:[UIScrollView class]] &&
            CGRectGetWidth(subview.frame) >= width * 0.9 &&
            ((UIScrollView *)subview).isScrollEnabled) {
            return (UIScrollView *)subview;
        }
    }
    return nil;
}

- (void)ra_updateScrollFadeFromScrollViewIfNeeded
{
    [self ra_attachScrollFadeTrackingIfNeeded];
    [self ra_applyScrollFadeAlphaFromPrimaryScrollView];
}

- (BOOL)ra_prefersImmersiveNavigationBar
{
    return NO;
}

- (BOOL)ra_ownsNavigationChrome
{
    return NO;
}

- (CGFloat)ra_navigationChromeHeight
{
    UINavigationController *nav = self.navigationController;
    if ([nav isKindOfClass:[RANavigationController class]] &&
        ((RANavigationController *)nav).ra_usingSystemVerticalBar) {
        // Vertical rail lives in the side safe-area; no top chrome height to reserve.
        return 0.0;
    }
    RANavigationProxyBar *bar = self.ra_navigationBar;
    if (bar && !bar.hidden && bar.superview) {
        return bar.barHeight - bar.minimizedAmount;
    }
    CGFloat status = RANavigationBarStatusBarHeight();
    if ([nav isKindOfClass:[RANavigationController class]]) {
        RANavigationController *raNav = (RANavigationController *)nav;
        CGFloat systemBar = CGRectGetHeight(raNav.navigationBar.bounds);
        if (systemBar < 1.0) {
            systemBar = CGRectGetHeight(raNav.navigationBar.frame);
        }
        CGFloat row = RANavigationContentRowHeight(raNav.ra_heightStrategy,
                                                   raNav.ra_customChromeContentHeight,
                                                   systemBar);
        return status + row;
    }
    if (!nav || nav.isNavigationBarHidden || [self ra_ownsNavigationChrome]) {
        return status + 44.0;
    }
    CGFloat barHeight = CGRectGetHeight(nav.navigationBar.bounds);
    if (barHeight < 1.0) {
        barHeight = CGRectGetHeight(nav.navigationBar.frame);
    }
    if (barHeight < 1.0) {
        barHeight = 44.0;
    }
    return status + barHeight;
}

- (UIColor *)ra_navigationProxyBarBackgroundColor
{
    return [RANavigationBarAppearance sharedAppearance].backgroundColor ?: [UIColor whiteColor];
}

- (nullable id<RANavigationBarSlotProviding>)ra_navigationBarSlotProvider
{
    if ([self conformsToProtocol:@protocol(RANavigationBarSlotProviding)]) {
        return (id<RANavigationBarSlotProviding>)self;
    }
    return [RANavigationBarAppearance sharedAppearance].slotProvider;
}

- (nullable UIView *)ra_navigationBarBackgroundSlotView
{
    return nil;
}

- (nullable UIView *)ra_navigationBarTitleSlotView
{
    return nil;
}

- (void)ra_setupOpaqueSystemNavigationBar
{
    [self ra_setupOpaqueSystemNavigationBarWithBackgroundColor:[UIColor whiteColor]
                                                      tintColor:RANavigationBarTextColor()];
}

- (void)ra_setupOpaqueSystemNavigationBarWithBackgroundColor:(UIColor *)backgroundColor
                                                    tintColor:(UIColor *)tintColor
{
    UIColor *barColor = backgroundColor ?: [UIColor whiteColor];
    UIColor *tint = tintColor ?: RANavigationBarTextColor();
    UIBarButtonItem *backItem = [[UIBarButtonItem alloc] initWithTitle:@""
                                                                 style:UIBarButtonItemStylePlain
                                                                target:nil
                                                                action:nil];
    self.navigationItem.backBarButtonItem = backItem;

    UINavigationBar *navigationBar = self.navigationController.navigationBar;
    if (!navigationBar || [self.navigationController isKindOfClass:[RANavigationController class]]) {
        return;
    }

    UIImage *backImage = RANavigationBarBackImage();
    navigationBar.backIndicatorImage = backImage;
    navigationBar.backIndicatorTransitionMaskImage = backImage;
    navigationBar.shadowImage = [[UIImage alloc] init];
    navigationBar.barTintColor = barColor;
    navigationBar.tintColor = tint;
    navigationBar.translucent = NO;
    navigationBar.titleTextAttributes = @{ NSForegroundColorAttributeName: tint };
    navigationBar.backgroundColor = barColor;

    UINavigationBarAppearance *appearance =
        [UINavigationBarAppearance ra_opaqueAppearanceWithBackgroundColor:barColor
                                                                tintColor:tint
                                                              shadowColor:barColor];
    [UINavigationBarAppearance ra_applyAppearance:appearance
                                  toNavigationBar:navigationBar
                                      translucent:NO];
}

- (void)ra_alignSubviewTopToChrome:(UIView *)subview
{
    if (!subview || subview.superview != self.view) {
        return;
    }
    CGFloat top = [self ra_navigationChromeHeight];
    if (top < 1.0) {
        top = self.view.safeAreaInsets.top;
    }
    [self ra_setViewTopConstraintConstant:top forSubview:subview];
}

- (BOOL)ra_setViewTopConstraintConstant:(CGFloat)constant forSubview:(UIView *)subview
{
    if (!subview || subview.superview != self.view) {
        return NO;
    }
    for (NSLayoutConstraint *constraint in self.view.constraints) {
        if (constraint.firstItem == subview &&
            constraint.firstAttribute == NSLayoutAttributeTop &&
            constraint.secondItem == self.view &&
            constraint.secondAttribute == NSLayoutAttributeTop) {
            if (fabs(constraint.constant - constant) > 0.5) {
                constraint.constant = constant;
            }
            return YES;
        }
    }
    return NO;
}

- (void)ra_viewDidLayoutSubviews
{
    [self ra_viewDidLayoutSubviews];
    RANavigationProxyBar *bar = self.ra_navigationBar;
    if (bar && !bar.hidden) {
        [bar ra_layoutInHostView:self.view];
    }
    UINavigationController *nav = self.navigationController;
    if ([nav isKindOfClass:[RANavigationController class]] && self.parentViewController == nav) {
        [(RANavigationController *)nav ra_handleViewControllerDidLayoutSubviews:self];
    }
}

- (void)ra_viewWillDisappear:(BOOL)animated
{
    [self ra_viewWillDisappear:animated];
    if (!self.isViewLoaded) {
        return;
    }
    BOOL ownsProxy = (self.ra_navigationBar != nil) ||
        [self.navigationController isKindOfClass:[RANavigationController class]];
    if (!ownsProxy || !(self.isMovingFromParentViewController || self.isBeingDismissed)) {
        return;
    }
    [self.view endEditing:YES];
    if (!self.navigationController.transitionCoordinator.isInteractive) {
        [self.navigationController.view endEditing:YES];
    }
}

- (void)ra_viewWillAppear:(BOOL)animated
{
    [self ra_viewWillAppear:animated];
    UINavigationController *nav = self.navigationController;
    if (![nav isKindOfClass:[RANavigationController class]] || self.parentViewController != nav) {
        return;
    }
    [UIView performWithoutAnimation:^{
        [self ra_applyNavigationBarButtonTitleStyle];
    }];
    [(RANavigationController *)nav ra_syncNavigationBarOnWillAppearForViewController:self];
}

- (void)ra_applyNavigationBarButtonTitleStyle
{
    BOOL suppressGlass = YES;
    if ([self.navigationController isKindOfClass:[RANavigationController class]]) {
        RANavigationController *raNav = (RANavigationController *)self.navigationController;
        suppressGlass = (raNav.ra_liquidGlassMode == RANavigationLiquidGlassModeDisabled);
    }
    NSMutableArray<UIBarButtonItem *> *items = [NSMutableArray array];
    if (self.navigationItem.leftBarButtonItem) {
        [items addObject:self.navigationItem.leftBarButtonItem];
    }
    if (self.navigationItem.rightBarButtonItem) {
        [items addObject:self.navigationItem.rightBarButtonItem];
    }
    if (self.navigationItem.leftBarButtonItems.count > 0) {
        [items addObjectsFromArray:self.navigationItem.leftBarButtonItems];
    }
    if (self.navigationItem.rightBarButtonItems.count > 0) {
        [items addObjectsFromArray:self.navigationItem.rightBarButtonItems];
    }
    for (UIBarButtonItem *item in items) {
        [item ra_applyDefaultTitleStyle];
        if (suppressGlass) {
            [item ra_disableLiquidGlassIfNeeded];
        }
    }
}

@end

@implementation UINavigationController (RANavigationInteractivePop)

- (void)ra_setInteractivePopEnabled:(BOOL)enabled
{
    BOOL canPop = enabled && (self.viewControllers.count > 1);
    UIPanGestureRecognizer *fullscreenPan = nil;
#if RANAV_HAS_FD_FULLSCREEN_POP
    fullscreenPan = self.fd_fullscreenPopGestureRecognizer;
#endif
    BOOL installed = fullscreenPan &&
        [self.interactivePopGestureRecognizer.view.gestureRecognizers containsObject:fullscreenPan];
    if (installed) {
        self.interactivePopGestureRecognizer.enabled = NO;
        RANavigationBarSetInteractiveContentPopEnabled(self, NO);
        BOOL active = (fullscreenPan.state == UIGestureRecognizerStateBegan ||
                       fullscreenPan.state == UIGestureRecognizerStateChanged);
        if (!active) {
            fullscreenPan.enabled = canPop;
        }
    } else {
        self.interactivePopGestureRecognizer.enabled = canPop;
        RANavigationBarSetInteractiveContentPopEnabled(self, canPop);
    }
}

@end
