//
//  RANavigationController.m
//  RANavigationBar
//
//  Hides the system navigation bar and gives each pushed controller its own proxy bar.
//  One fullscreen pan drives the system interactive transition. The system edge and
//  content pop gestures stay disabled, and their delegates are left alone.
//

#import "RANavigationController.h"
#import "RANavigationBarAppearanceInternal.h"
#import "RANavigationProxyBar.h"
#import "RANavigationBarMinimizer.h"
#import "UIViewController+RANavigationBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import "UINavigationBarAppearance+RANavigationBar.h"
#import "RANavigationBarUtilities.h"

#import <objc/runtime.h>
#import <objc/message.h>
#import <QuartzCore/QuartzCore.h>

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

static const void *kRAApplyingChromeLayoutKey = &kRAApplyingChromeLayoutKey;
static const void *kRATempInteractivePopDisabledKey = &kRATempInteractivePopDisabledKey;
static const void *kRADidAttachPopTargetKey = &kRADidAttachPopTargetKey;
static const void *kRALastChromeSafeRightKey = &kRALastChromeSafeRightKey;
static const void *kRALastChromeLayoutSizeKey = &kRALastChromeLayoutSizeKey;
static const void *kRALastChromeSafeInsetsKey = &kRALastChromeSafeInsetsKey;
static const void *kRAHingeInstalledKey = &kRAHingeInstalledKey;

@interface UIViewController (RANavigationBarInternal)
- (void)ra_setNavigationBar:(nullable RANavigationProxyBar *)bar;
@end

#pragma mark - Fullscreen pop

@interface RANavigationController (GesturePrivate)
@property (nonatomic, assign, readonly) BOOL ra_interactivePopAllowed;
- (BOOL)ra_isTransitioning;
@end

@interface RANavigationPopGestureDelegateProxy : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, weak) RANavigationController *navigationController;
@end

@implementation RANavigationPopGestureDelegateProxy

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer
{
    RANavigationController *nav = self.navigationController;
    if (!nav || nav.viewControllers.count <= 1) {
        return NO;
    }
    if (!nav.ra_interactivePopAllowed || [nav ra_isTransitioning]) {
        return NO;
    }
    UIViewController *topVC = nav.topViewController;
    if (!topVC || topVC.ra_interactivePopDisabled) {
        return NO;
    }
#if RANAV_HAS_FD_FULLSCREEN_POP
    if (topVC.fd_interactivePopDisabled) {
        return NO;
    }
#endif
    if (![gestureRecognizer isKindOfClass:[UIPanGestureRecognizer class]]) {
        return YES;
    }

    UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)gestureRecognizer;
    CGPoint translation = [pan translationInView:pan.view];
    CGPoint velocity = [pan velocityInView:pan.view];
    BOOL movingRight = (translation.x > 0.0) || (translation.x == 0.0 && velocity.x > 0.0);
    if (!movingRight) {
        return NO;
    }
    if (fabs(translation.y) > fabs(translation.x) && fabs(velocity.y) > fabs(velocity.x)) {
        return NO;
    }

    CGPoint location = [pan locationInView:nav.view];
    UIView *hitView = [nav.view hitTest:location withEvent:nil];
    for (UIView *view = hitView; view && view != nav.view; view = view.superview) {
        if ([view isKindOfClass:[UISlider class]] || [view isKindOfClass:[UISwitch class]]) {
            return NO;
        }
        if (![view isKindOfClass:[UIScrollView class]]) {
            continue;
        }
        UIScrollView *scroll = (UIScrollView *)view;
        if (!scroll.isScrollEnabled || scroll.contentSize.width <= CGRectGetWidth(scroll.bounds) + 1.0) {
            continue;
        }
        CGFloat minOffsetX = -scroll.adjustedContentInset.left;
        if (scroll.contentOffset.x > minOffsetX + 1.0) {
            return NO;
        }
    }
    return YES;
}

@end

#pragma mark - Delegate forwarding

static BOOL RANavigationForwardsDelegateSelector(SEL selector)
{
    return selector == @selector(navigationController:animationControllerForOperation:fromViewController:toViewController:)
        || selector == @selector(navigationController:interactionControllerForAnimationController:)
        || selector == @selector(navigationControllerPreferredInterfaceOrientationForPresentation:)
        || selector == @selector(navigationControllerSupportedInterfaceOrientations:);
}

@interface RANavigationController ()
@property (nonatomic, assign) BOOL ra_didCommonInit;
@property (nonatomic, assign) BOOL ra_followsSharedAppearance;
@property (nonatomic, assign) BOOL ra_suppressScrollOffsetCompensation;
@property (nonatomic, assign) BOOL ra_minimizationLiveUpdate;
@property (nonatomic, assign) BOOL ra_usingSystemVerticalBar;
/// Scroll-collapse cleared opaque chrome while vertical rail is active (buttons stay).
@property (nonatomic, assign) BOOL ra_systemVerticalBarChromeCollapsed;
/// 0 expanded → 1 collapsed; drives title fade independently of chrome clarity.
@property (nonatomic, assign) CGFloat ra_systemVerticalCollapseProgress;
/// Latched by `hidesBarsOnSwipe` — proxy and/or system bar + toolbar stay hidden until restore.
@property (nonatomic, assign) BOOL ra_swipeBarsHidden;
@property (nonatomic, strong) RANavigationBarMinimizer *ra_minimizer;
@property (nonatomic, strong) RANavigationPopGestureDelegateProxy *ra_popDelegateProxy;
@property (nonatomic, weak) id<UINavigationControllerDelegate> ra_forwardingDelegate;
#if !RANAV_HAS_FD_FULLSCREEN_POP
@property (nonatomic, strong) UIPanGestureRecognizer *ra_builtinFullscreenPopPan;
#endif
@end

@implementation RANavigationController

- (void)ra_commonInit
{
    if (self.ra_didCommonInit) {
        return;
    }
    self.ra_didCommonInit = YES;
    self.ra_followsSharedAppearance = YES;
    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    _ra_heightStrategy = appearance.heightStrategy;
    _ra_customChromeContentHeight = appearance.customContentHeight;
    _ra_liquidGlassMode = appearance.liquidGlassMode;
    [appearance ra_registerNavigationController:self];
    [super setDelegate:self];
}

- (RANavigationBarMinimizer *)ra_minimizer
{
    if (!_ra_minimizer) {
        RANavigationBarMinimizer *minimizer = [[RANavigationBarMinimizer alloc] init];
        __weak typeof(self) weakSelf = self;
        minimizer.applyLayout = ^(UIViewController *vc, BOOL commitSafeArea) {
            [weakSelf ra_applyMinimizedLayoutForViewController:vc commitSafeArea:commitSafeArea];
        };
        minimizer.applySystemVerticalCollapse = ^(CGFloat progress, BOOL commit) {
            [weakSelf ra_applySystemVerticalCollapseProgress:progress commit:commit];
        };
        minimizer.applyBarsHidden = ^(BOOL hidden, BOOL animated) {
            [weakSelf ra_applySwipeBarsHidden:hidden animated:animated];
        };
        _ra_minimizer = minimizer;
    }
    return _ra_minimizer;
}

- (void)setHidesBarsOnSwipe:(BOOL)hidesBarsOnSwipe
{
    BOOL previous = self.hidesBarsOnSwipe;
    [super setHidesBarsOnSwipe:hidesBarsOnSwipe];
    if (previous == hidesBarsOnSwipe) {
        return;
    }
    if (!hidesBarsOnSwipe && self.ra_swipeBarsHidden) {
        [self ra_applySwipeBarsHidden:NO animated:YES];
    }
    [self ra_refreshMinimizationForViewController:self.topViewController];
}

- (void)ra_applySwipeBarsHidden:(BOOL)hidden animated:(BOOL)animated
{
    self.ra_swipeBarsHidden = hidden;
    UIViewController *top = self.topViewController;
    void (^updates)(void) = ^{
        if (self.ra_usingSystemVerticalBar) {
            [super setNavigationBarHidden:hidden animated:NO];
            self.navigationBar.alpha = hidden ? 0.0 : 1.0;
            self.navigationBar.userInteractionEnabled = !hidden;
        } else if (top) {
            RANavigationProxyBar *bar = top.ra_navigationBar;
            if (bar) {
                bar.minimizedAmount = hidden ? bar.maxMinimizedAmount : 0.0;
            }
            [self ra_applyMinimizedLayoutForViewController:top commitSafeArea:YES];
        }
    };
    if (animated) {
        [UIView animateWithDuration:0.28
                              delay:0
                            options:UIViewAnimationOptionCurveEaseInOut | UIViewAnimationOptionBeginFromCurrentState
                         animations:updates
                         completion:nil];
    } else {
        updates();
    }
    [self setToolbarHidden:hidden animated:animated];
}

- (void)ra_applySystemVerticalCollapsedChrome:(BOOL)collapsed
{
    UINavigationBar *bar = self.navigationBar;
    RANavigationBarAppearance *shared = [RANavigationBarAppearance sharedAppearance];
    UIColor *tint = shared.tintColor ?: UIColor.labelColor;
    BOOL glass = RANavigationLiquidGlassModeIsActive(self.ra_liquidGlassMode);
    // System verticalBarEdge keeps side-rail buttons; only clear solid chrome on scroll.
    UINavigationBarAppearance *appearance = nil;
    if (!collapsed && !glass) {
        UIColor *bg = shared.backgroundColor ?: UIColor.systemBackgroundColor;
        appearance = [UINavigationBarAppearance ra_opaqueAppearanceWithBackgroundColor:bg
                                                                              tintColor:tint
                                                                            shadowColor:bg];
        bar.barTintColor = nil;
        bar.translucent = NO;
        bar.backgroundColor = bg;
        [UINavigationBarAppearance ra_setBackgroundImage:RANavigationBarImageWithColor(bg)
                                         onNavigationBar:bar];
        [bar setShadowImage:RANavigationBarImageWithColor(bg)];
    } else if (glass) {
        appearance = [UINavigationBarAppearance ra_liquidGlassAppearanceWithTintColor:tint];
        bar.barTintColor = UIColor.clearColor;
        bar.translucent = YES;
        bar.backgroundColor = UIColor.clearColor;
        [UINavigationBarAppearance ra_setBackgroundImage:RANavigationBarImageWithColor(UIColor.clearColor)
                                         onNavigationBar:bar];
        [bar setShadowImage:[UIImage new]];
    } else {
        // Fully clear — stamp a clear 1×1 image. nil images + translucent lets UIKit keep a frosted white slab.
        appearance = [UINavigationBarAppearance ra_scrollFadeAppearanceWithAlpha:0.0
                                                                       tintColor:tint
                                                                      titleColor:tint];
        bar.barTintColor = UIColor.clearColor;
        bar.translucent = YES;
        bar.backgroundColor = UIColor.clearColor;
        [UINavigationBarAppearance ra_setBackgroundImage:RANavigationBarImageWithColor(UIColor.clearColor)
                                         onNavigationBar:bar];
        [bar setShadowImage:[UIImage new]];
        UIScrollView *scroll = nil;
        UIViewController *top = self.topViewController;
        if (top.isViewLoaded) {
            for (NSString *key in @[ @"tableView", @"collectionView", @"scrollView" ]) {
                @try {
                    id value = [top valueForKey:key];
                    if ([value isKindOfClass:[UIScrollView class]]) {
                        scroll = value;
                        break;
                    }
                } @catch (__unused NSException *exception) {
                }
            }
        }
        [UINavigationBarAppearance ra_disableTopScrollEdgeFrostOnScrollView:scroll];
        [UINavigationBarAppearance ra_disableTopScrollEdgeFrostInViewHierarchy:bar];
        if (top.isViewLoaded) {
            [UINavigationBarAppearance ra_disableTopScrollEdgeFrostInViewHierarchy:top.view];
        }
    }
    bar.standardAppearance = appearance;
    bar.scrollEdgeAppearance = appearance;
    bar.compactAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        bar.compactScrollEdgeAppearance = appearance;
    }
    [UINavigationBarAppearance ra_setChromeUnderlayColor:nil onNavigationBar:bar];
    bar.tintColor = tint;
    bar.alpha = 1.0;
    bar.userInteractionEnabled = YES;
    // Keep button glass tied to Liquid Glass mode only — flipping on collapse can drop rail platters.
    [self ra_syncLiquidGlassOnBarButtonsEnabled:glass];
    // Chrome reassignment resets title attrs — re-apply scroll-linked title fade.
    [self ra_applySystemVerticalTitleAlpha:MAX(0.0, 1.0 - self.ra_systemVerticalCollapseProgress)];
}

- (void)ra_applySystemVerticalTitleAlpha:(CGFloat)titleAlpha
{
    if (!self.ra_usingSystemVerticalBar) {
        return;
    }
    UINavigationBar *bar = self.navigationBar;
    CGFloat clamped = MAX(0.0, MIN(1.0, titleAlpha));
    RANavigationBarAppearance *shared = [RANavigationBarAppearance sharedAppearance];
    UIColor *baseTitle = shared.titleColor ?: (shared.tintColor ?: UIColor.labelColor);
    UIColor *titleColor = [baseTitle colorWithAlphaComponent:clamped];
    NSDictionary *attrs = @{ NSForegroundColorAttributeName: titleColor };

    UINavigationBarAppearance *appearance = [bar.standardAppearance copy] ?: [[UINavigationBarAppearance alloc] init];
    appearance.titleTextAttributes = attrs;
    bar.standardAppearance = appearance;
    bar.scrollEdgeAppearance = appearance;
    bar.compactAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        bar.compactScrollEdgeAppearance = appearance;
    }
    [bar setTitleTextAttributes:attrs];
    // Slide the title up with the finger so it tracks scroll like system minimization.
    CGFloat lift = (1.0 - clamped) * 36.0;
    [bar setTitleVerticalPositionAdjustment:-lift forBarMetrics:UIBarMetricsDefault];
    if (@available(iOS 13.0, *)) {
        [bar setTitleVerticalPositionAdjustment:-lift forBarMetrics:UIBarMetricsDefaultPrompt];
    }

    UIView *titleView = self.topViewController.navigationItem.titleView;
    if (titleView) {
        titleView.alpha = clamped;
        titleView.transform = CGAffineTransformMakeTranslation(0.0, -lift);
    }
}

- (void)ra_applySystemVerticalCollapseProgress:(CGFloat)progress commit:(BOOL)commit
{
    if (!self.ra_usingSystemVerticalBar) {
        return;
    }
    self.ra_systemVerticalCollapseProgress = MAX(0.0, MIN(1.0, progress));
    // Never hide / fade the whole bar — that removes side-rail buttons.
    // Clear opaque chrome at threshold; title fades continuously with progress.
    BOOL collapsed = self.ra_systemVerticalCollapseProgress >= (commit ? 0.5 : 0.45);
    if (commit || collapsed != self.ra_systemVerticalBarChromeCollapsed) {
        self.ra_systemVerticalBarChromeCollapsed = collapsed;
        [self ra_applySystemVerticalCollapsedChrome:collapsed];
    } else {
        [self ra_applySystemVerticalTitleAlpha:MAX(0.0, 1.0 - self.ra_systemVerticalCollapseProgress)];
    }
}

- (void)ra_applySystemNavigationBarMinimizationToViewController:(UIViewController *)viewController
{
    if (!viewController) {
        return;
    }
#if defined(__IPHONE_27_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0)
    if (@available(iOS 27.0, *)) {
        RANavigationBarMinimizationBehavior behavior = viewController.ra_minimizationBehavior;
        if (behavior == RANavigationBarMinimizationBehaviorAutomatic) {
            behavior = [RANavigationBarAppearance sharedAppearance].minimizationBehavior;
        }
        if (behavior == RANavigationBarMinimizationBehaviorAutomatic) {
            behavior = RANavigationBarMinimizationBehaviorNever;
        }
        RANavigationBarMinimizationRestoration restoration = viewController.ra_minimizationRestoration;
        if (restoration == RANavigationBarMinimizationRestorationAutomatic) {
            restoration = [RANavigationBarAppearance sharedAppearance].minimizationRestoration;
        }

        UIBarMinimization *minimization = [viewController.navigationItem.navigationBarMinimization copy];
        switch (behavior) {
            case RANavigationBarMinimizationBehaviorOnScrollDown:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorOnScrollDown;
                break;
            case RANavigationBarMinimizationBehaviorOnScrollUp:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorOnScrollUp;
                break;
            case RANavigationBarMinimizationBehaviorNever:
            case RANavigationBarMinimizationBehaviorAutomatic:
            default:
                minimization.minimizationBehavior = UIBarMinimizationBehaviorNever;
                break;
        }
        switch (restoration) {
            case RANavigationBarMinimizationRestorationAtScrollEdge:
                minimization.restorationBehavior = UIBarMinimizationRestorationBehaviorAtScrollEdge;
                break;
            case RANavigationBarMinimizationRestorationAutomatic:
            default:
                minimization.restorationBehavior = UIBarMinimizationRestorationBehaviorAutomatic;
                break;
        }
        // Shrink safe area with the bar so the white chrome band does not linger.
        minimization.safeAreaAdjustment = UIBarMinimizationSafeAreaAdjustmentEnabled;
        viewController.navigationItem.navigationBarMinimization = minimization;
        return;
    }
#else
    (void)viewController;
#endif
}

- (void)ra_clearSystemNavigationBarMinimizationOnViewController:(UIViewController *)viewController
{
    if (!viewController) {
        return;
    }
#if defined(__IPHONE_27_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0)
    if (@available(iOS 27.0, *)) {
        UIBarMinimization *minimization = [viewController.navigationItem.navigationBarMinimization copy];
        minimization.minimizationBehavior = UIBarMinimizationBehaviorNever;
        minimization.safeAreaAdjustment = UIBarMinimizationSafeAreaAdjustmentAutomatic;
        minimization.restorationBehavior = UIBarMinimizationRestorationBehaviorAutomatic;
        viewController.navigationItem.navigationBarMinimization = minimization;
    }
#else
    (void)viewController;
#endif
}

- (void)ra_refreshMinimizationForViewController:(UIViewController *)viewController
{
    if (!viewController || viewController != self.topViewController) {
        return;
    }
    if (self.ra_usingSystemVerticalBar) {
        // Do not enable UIKit navigationBarMinimization here: on the handed-off system
        // bar it collapses like a top bar and removes side-rail buttons. Clear opaque
        // chrome ourselves; leave the rail buttons alone (system verticalBarEdge behavior).
        [self ra_clearSystemNavigationBarMinimizationOnViewController:viewController];
        [self.ra_minimizer attachToViewController:viewController];
        return;
    }
    if (self.ra_systemVerticalBarChromeCollapsed) {
        self.ra_systemVerticalBarChromeCollapsed = NO;
    }
    self.ra_systemVerticalCollapseProgress = 0.0;
    [self ra_clearSystemNavigationBarMinimizationOnViewController:viewController];
    [self.ra_minimizer attachToViewController:viewController];
}

/// Re-lays out a page whose bar just collapsed or restored. The scroll offset is left alone so
/// content keeps following the finger while the insets shrink. Safe-area is updated every frame
/// (system-like); didLayout re-entry is blocked via suppress + applying flags so Duo stays stable.
- (void)ra_applyMinimizedLayoutForViewController:(UIViewController *)vc
                                  commitSafeArea:(BOOL)commitSafeArea
{
    if (!vc.isViewLoaded || [vc ra_ownsNavigationChrome]) {
        return;
    }
    if ([objc_getAssociatedObject(vc, kRAApplyingChromeLayoutKey) boolValue]) {
        return;
    }
    objc_setAssociatedObject(vc, kRAApplyingChromeLayoutKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.ra_suppressScrollOffsetCompensation = YES;
    self.ra_minimizationLiveUpdate = !commitSafeArea;
    // Always pin top safe area with the chrome so the list header tracks the bar (not only on
    // finger-up). Horizontal page insets are intentionally untouched.
    [self ra_pinProxySafeAreaTopOnlyOnViewController:vc];
    [self ra_clampScrollViewTopInsetsToChromeForViewController:vc];
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (bar && !bar.hidden) {
        [bar ra_layoutInHostView:vc.view];
    }
    self.ra_minimizationLiveUpdate = NO;
    self.ra_suppressScrollOffsetCompensation = NO;
    objc_setAssociatedObject(vc, kRAApplyingChromeLayoutKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)ra_noteSharedAppearanceChanged
{
    if (self.ra_followsSharedAppearance) {
        RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
        _ra_heightStrategy = appearance.heightStrategy;
        _ra_customChromeContentHeight = appearance.customContentHeight;
        _ra_liquidGlassMode = appearance.liquidGlassMode;
    }
    [self ra_reapplyChromeConfigurationToStack];
}

- (instancetype)initWithNavigationBarClass:(Class)navigationBarClass toolbarClass:(Class)toolbarClass
{
    self = [super initWithNavigationBarClass:navigationBarClass toolbarClass:toolbarClass];
    if (self) {
        [self ra_commonInit];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        [self ra_commonInit];
    }
    return self;
}

- (void)setDelegate:(id<UINavigationControllerDelegate>)delegate
{
    if (delegate == self || delegate == nil) {
        self.ra_forwardingDelegate = nil;
    } else {
        self.ra_forwardingDelegate = delegate;
    }
    [super setDelegate:self];
}

- (void)setRa_heightStrategy:(RANavigationHeightStrategy)ra_heightStrategy
{
    self.ra_followsSharedAppearance = NO;
    if (_ra_heightStrategy == ra_heightStrategy) {
        return;
    }
    _ra_heightStrategy = ra_heightStrategy;
    [self ra_reapplyChromeConfigurationToStack];
}

- (void)setRa_customChromeContentHeight:(CGFloat)ra_customChromeContentHeight
{
    self.ra_followsSharedAppearance = NO;
    if (fabs(_ra_customChromeContentHeight - ra_customChromeContentHeight) < 0.5) {
        return;
    }
    _ra_customChromeContentHeight = ra_customChromeContentHeight;
    [self ra_reapplyChromeConfigurationToStack];
}

- (void)setRa_liquidGlassMode:(RANavigationLiquidGlassMode)ra_liquidGlassMode
{
    self.ra_followsSharedAppearance = NO;
    if (_ra_liquidGlassMode == ra_liquidGlassMode) {
        return;
    }
    _ra_liquidGlassMode = ra_liquidGlassMode;
    // Liquid Glass geometry is taller; keep classic height unless the host opted into System/Custom.
    if (RANavigationLiquidGlassModeIsActive(ra_liquidGlassMode) &&
        _ra_heightStrategy == RANavigationHeightStrategyStatusPlus44) {
        // Leave StatusPlus44 as an explicit classic lock; hosts that want 54 should set System.
    }
    [self ra_reapplyChromeConfigurationToStack];
}

- (void)ra_reapplyChromeConfigurationToStack
{
    if (!self.isViewLoaded) {
        return;
    }
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    if (self.ra_usingSystemVerticalBar) {
        [self ra_applySystemVerticalBarChrome];
        for (UIViewController *vc in self.viewControllers) {
            [self ra_invalidateChromeLayoutCacheForViewController:vc];
            [self ra_applySystemVerticalBarContentLayoutForViewController:vc];
        }
        [self ra_refreshMinimizationForViewController:self.topViewController];
        return;
    }
    for (UIViewController *vc in self.viewControllers) {
        NSUInteger idx = [self.viewControllers indexOfObject:vc];
        BOOL isRoot = (idx == 0);
        [self ra_invalidateChromeLayoutCacheForViewController:vc];
        [self ra_prepareNavigationChromeForViewController:vc
                                                   isRoot:isRoot
                                              applyLayout:YES
                                         allowScrollClamp:YES
                                           transitionSafe:NO];
    }
    [self ra_refreshMinimizationForViewController:self.topViewController];
}

- (void)ra_invalidateChromeLayoutCacheForViewController:(UIViewController *)vc
{
    if (!vc) {
        return;
    }
    objc_setAssociatedObject(vc, kRALastChromeLayoutSizeKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(vc, kRALastChromeSafeRightKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(vc, kRALastChromeSafeInsetsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)ra_refreshContentLayoutForCurrentChrome
{
    UIViewController *top = self.topViewController;
    if (!top.isViewLoaded) {
        return;
    }
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    [self ra_invalidateChromeLayoutCacheForViewController:top];
    if (self.ra_usingSystemVerticalBar) {
        [self ra_applySystemVerticalBarContentLayoutForViewController:top];
        [self ra_refreshMinimizationForViewController:top];
        return;
    }
    NSUInteger index = [self.viewControllers indexOfObject:top];
    BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count <= 1);
    [self ra_prepareNavigationChromeForViewController:top
                                               isRoot:isRoot
                                          applyLayout:YES
                                     allowScrollClamp:YES
                                       transitionSafe:NO];
    [self ra_refreshMinimizationForViewController:top];
}

- (BOOL)respondsToSelector:(SEL)aSelector
{
    if (RANavigationForwardsDelegateSelector(aSelector)) {
        return [self.ra_forwardingDelegate respondsToSelector:aSelector];
    }
    return [super respondsToSelector:aSelector];
}

- (BOOL)ra_interactivePopAllowed
{
    UIViewController *top = self.topViewController;
    if (!top) {
        return NO;
    }
    return ![objc_getAssociatedObject(top, kRATempInteractivePopDisabledKey) boolValue];
}

- (void)viewDidLoad
{
    [super viewDidLoad];
#if RANAV_HAS_FD_FULLSCREEN_POP
    self.fd_viewControllerBasedNavigationBarAppearanceEnabled = NO;
#endif
    self.view.backgroundColor = [UIColor whiteColor];
    [self ra_enforceSystemNavigationBarHidden];
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];
    [self ra_installHingeChromeRefreshIfNeeded];

    UIViewController *top = self.topViewController;
    if (top) {
        [self ra_prepareNavigationChromeForViewController:top
                                                   isRoot:(self.viewControllers.count <= 1)
                                              applyLayout:YES
                                         allowScrollClamp:YES
                                           transitionSafe:NO];
    }
}

/// Duo fully-open / half-open: hinge posture can move the side status circle without a
/// bounds change. Refresh proxy button pads + content safe area when the hinge updates.
/// `UIHingeInteraction` is not in Xcode 16 / early iOS 26 SDKs — resolve at runtime so CI
/// and older toolchains still compile.
- (void)ra_installHingeChromeRefreshIfNeeded
{
    if ([objc_getAssociatedObject(self, kRAHingeInstalledKey) boolValue]) {
        return;
    }
    Class hingeClass = NSClassFromString(@"UIHingeInteraction");
    SEL initSel = NSSelectorFromString(@"initWithUpdateHandler:");
    if (!hingeClass || ![hingeClass instancesRespondToSelector:initSel]) {
        return;
    }
    objc_setAssociatedObject(self, kRAHingeInstalledKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak typeof(self) weakSelf = self;
    void (^handler)(id, id) = ^(__unused id hingeInteraction, __unused id update) {
        RANavigationController *strongSelf = weakSelf;
        if (!strongSelf) {
            return;
        }
        UIViewController *top = strongSelf.topViewController;
        if (!top.isViewLoaded) {
            return;
        }
        // Clear cached geometry so didLayout / layoutInHost treat the island as changed.
        [strongSelf ra_invalidateChromeLayoutCacheForViewController:top];
        [strongSelf ra_refreshContentLayoutForCurrentChrome];
    };
    id interaction = ((id (*)(id, SEL, id))objc_msgSend)([hingeClass alloc], initSel, handler);
    if ([interaction conformsToProtocol:@protocol(UIInteraction)]) {
        [self.view addInteraction:interaction];
    }
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    [self ra_enforceSystemNavigationBarHidden];
    UIViewController *top = self.topViewController;
    if (top && !self.transitionCoordinator.isInteractive) {
        if (self.ra_usingSystemVerticalBar) {
            [self ra_applySystemVerticalBarContentLayoutForViewController:top];
        } else {
            [self ra_prepareNavigationChromeForViewController:top
                                                       isRoot:(self.viewControllers.count <= 1)
                                                  applyLayout:YES
                                             allowScrollClamp:YES
                                               transitionSafe:NO];
        }
    }
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];
}

- (void)traitCollectionDidChange:(UITraitCollection *)previousTraitCollection
{
    [super traitCollectionDidChange:previousTraitCollection];
    [self ra_refreshContentLayoutForCurrentChrome];
}

- (void)viewWillTransitionToSize:(CGSize)size
       withTransitionCoordinator:(id<UIViewControllerTransitionCoordinator>)coordinator
{
    [super viewWillTransitionToSize:size withTransitionCoordinator:coordinator];
    UIViewController *top = self.topViewController;
    [self ra_invalidateChromeLayoutCacheForViewController:top];
    __weak typeof(self) weakSelf = self;
    [coordinator animateAlongsideTransition:^(__unused id<UIViewControllerTransitionCoordinatorContext> context) {
        [weakSelf ra_refreshContentLayoutForCurrentChrome];
    } completion:^(__unused id<UIViewControllerTransitionCoordinatorContext> context) {
        // Safe-area / verticalBarEdge often settle after the size animation finishes.
        [weakSelf ra_refreshContentLayoutForCurrentChrome];
    }];
}

- (void)viewSafeAreaInsetsDidChange
{
    [super viewSafeAreaInsetsDidChange];
    if (self.transitionCoordinator.isInteractive) {
        return;
    }
    // Do not invalidate geometry caches here — clearing them every safe-area pass can loop.
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    UIViewController *top = self.topViewController;
    if (!top.isViewLoaded) {
        return;
    }
    if (self.ra_usingSystemVerticalBar) {
        [self ra_applySystemVerticalBarContentLayoutForViewController:top];
        [self ra_refreshMinimizationForViewController:top];
    } else {
        [self ra_applyContentLayoutUnderBarForViewController:top
                                            allowScrollClamp:YES
                                         allowLayoutIfNeeded:NO];
        [self ra_refreshMinimizationForViewController:top];
    }
}

#pragma mark - Public

- (nullable RANavigationProxyBar *)ra_navigationProxyBar
{
    return self.topViewController.ra_navigationBar;
}

- (nullable RANavigationProxyBar *)ra_navigationBarForViewController:(UIViewController *)vc
{
    return vc.ra_navigationBar;
}

- (void)ra_syncNavigationProxyForViewController:(UIViewController *)vc
{
    if (!vc) {
        return;
    }
    NSUInteger index = [self.viewControllers indexOfObject:vc];
    BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count == 0);
    BOOL allowLayout = !self.transitionCoordinator.isInteractive;
    [self ra_prepareNavigationChromeForViewController:vc
                                               isRoot:isRoot
                                          applyLayout:allowLayout
                                     allowScrollClamp:allowLayout
                                       transitionSafe:NO];
}

- (void)ra_syncNavigationProxyContentForViewController:(UIViewController *)vc
                                        transitionSafe:(BOOL)transitionSafe
{
    if (!vc) {
        return;
    }
    NSUInteger index = [self.viewControllers indexOfObject:vc];
    BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count == 0);
    [self ra_prepareNavigationChromeForViewController:vc
                                               isRoot:isRoot
                                          applyLayout:NO
                                     allowScrollClamp:NO
                                       transitionSafe:transitionSafe];
}

- (void)ra_syncNavigationBarOnWillAppearForViewController:(UIViewController *)vc
{
    if (!vc || [vc ra_ownsNavigationChrome]) {
        return;
    }
    NSUInteger index = [self.viewControllers indexOfObject:vc];
    BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count <= 1);
    BOOL interactive = self.transitionCoordinator.isInteractive;
    [self ra_prepareNavigationChromeForViewController:vc
                                               isRoot:isRoot
                                          applyLayout:!interactive
                                     allowScrollClamp:!interactive
                                       transitionSafe:NO];
}

- (void)ra_handleViewControllerDidLayoutSubviews:(UIViewController *)vc
{
    if (!vc || !vc.isViewLoaded || [vc ra_ownsNavigationChrome]) {
        return;
    }
    [self ra_updateSystemVerticalBarPresentationIfNeeded];

    CGSize boundsSize = vc.view.bounds.size;
    NSValue *prior = objc_getAssociatedObject(vc, kRALastChromeLayoutSizeKey);
    BOOL sizeChanged = !prior || !CGSizeEqualToSize(prior.CGSizeValue, boundsSize);
    UIEdgeInsets safe = vc.view.safeAreaInsets;
    NSValue *priorSafe = objc_getAssociatedObject(vc, kRALastChromeSafeInsetsKey);
    BOOL safeChanged = !priorSafe || !UIEdgeInsetsEqualToEdgeInsets(priorSafe.UIEdgeInsetsValue, safe);
    CGFloat safeRight = MAX(safe.right, vc.view.window.safeAreaInsets.right);
    NSNumber *priorRight = objc_getAssociatedObject(vc, kRALastChromeSafeRightKey);
    BOOL safeRightChanged = !priorRight || fabs(priorRight.doubleValue - safeRight) > 0.5;
    if (sizeChanged) {
        objc_setAssociatedObject(vc, kRALastChromeLayoutSizeKey, [NSValue valueWithCGSize:boundsSize], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!self.ra_usingSystemVerticalBar) {
            [self ra_cancelHiddenSystemBarSafeAreaContributionIfNeeded];
        }
    }
    if (safeChanged) {
        objc_setAssociatedObject(vc, kRALastChromeSafeInsetsKey, [NSValue valueWithUIEdgeInsets:safe], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (safeRightChanged) {
        objc_setAssociatedObject(vc, kRALastChromeSafeRightKey, @(safeRight), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    if (self.ra_usingSystemVerticalBar) {
        if (self.transitionCoordinator.isInteractive || CGRectGetWidth(vc.view.bounds) < 1.0) {
            return;
        }
        // Screen / fold changes while on the system rail still need content inset refresh —
        // proxy-era Never + chrome clamp would otherwise keep the old height.
        if (sizeChanged || safeChanged || safeRightChanged) {
            [self ra_applySystemVerticalBarContentLayoutForViewController:vc];
        }
        [self ra_refreshMinimizationForViewController:vc];
        return;
    }

    [vc ra_updateScrollFadeFromScrollViewIfNeeded];

    // Skip while the minimizer is writing insets; otherwise layout ↔ inset fights and can hang.
    if (self.ra_suppressScrollOffsetCompensation || self.ra_minimizationLiveUpdate) {
        RANavigationProxyBar *bar = vc.ra_navigationBar;
        if (bar && !bar.hidden) {
            [bar ra_layoutInHostView:vc.view];
        }
        return;
    }
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (bar && !bar.hidden) {
        [bar ra_layoutInHostView:vc.view];
    }
    if (self.transitionCoordinator.isInteractive || CGRectGetWidth(vc.view.bounds) < 1.0) {
        return;
    }
    // Rotation / fold: re-pin when size OR safe insets change (Duo hinge postures often keep
    // the same bounds while the side-status circle safe inset jumps).
    if (sizeChanged || safeChanged || safeRightChanged) {
        [self ra_applyContentLayoutUnderBarForViewController:vc
                                            allowScrollClamp:YES
                                         allowLayoutIfNeeded:NO];
    }
    [self ra_refreshMinimizationForViewController:vc];
}

#pragma mark - System bar

- (BOOL)ra_environmentWantsSystemVerticalBar
{
    if (RANavigationBarVerticalBarEdge(self.traitCollection) != 0) {
        return YES;
    }
    UIViewController *top = self.topViewController;
    if (top && RANavigationBarVerticalBarEdge(top.traitCollection) != 0) {
        return YES;
    }
    if (@available(iOS 13.0, *)) {
        UITraitCollection *windowTraits = self.view.window.windowScene.traitCollection;
        if (RANavigationBarVerticalBarEdge(windowTraits) != 0) {
            return YES;
        }
    }
    return NO;
}

- (void)ra_updateSystemVerticalBarPresentationIfNeeded
{
    BOOL want = [self ra_environmentWantsSystemVerticalBar];
    if (want == self.ra_usingSystemVerticalBar) {
        if (want) {
            // Avoid re-stamping expanded chrome every layout pass — that fights collapse.
            [self ra_refreshMinimizationForViewController:self.topViewController];
        }
        return;
    }
    self.ra_usingSystemVerticalBar = want;
    if (want) {
        [self ra_beginSystemVerticalBarPresentation];
    } else {
        [self ra_endSystemVerticalBarPresentation];
    }
}

- (void)ra_hideProxyBarsForSystemVerticalRail
{
    for (UIViewController *vc in self.viewControllers) {
        RANavigationProxyBar *bar = vc.ra_navigationBar;
        if (!bar) {
            continue;
        }
        bar.hidden = YES;
        if (bar.superview) {
            [bar removeFromSuperview];
        }
        [self ra_applySystemVerticalBarContentLayoutForViewController:vc];
    }
}

- (NSArray<UIScrollView *> *)ra_scrollViewsOfViewController:(UIViewController *)vc
{
    if (!vc.isViewLoaded) {
        return @[];
    }
    NSMutableArray<UIScrollView *> *scrolls = [NSMutableArray array];
    for (UIView *subview in vc.view.subviews) {
        if ([subview isKindOfClass:[UIScrollView class]]) {
            [scrolls addObject:(UIScrollView *)subview];
        }
    }
    for (NSString *key in @[ @"tableView", @"collectionView", @"scrollView" ]) {
        @try {
            id value = [vc valueForKey:key];
            if ([value isKindOfClass:[UIScrollView class]] && ![scrolls containsObject:value]) {
                [scrolls addObject:value];
            }
        } @catch (__unused NSException *exception) {
        }
    }
    return scrolls;
}

/// Undo proxy chrome clamps when the system vertical rail owns layout. Otherwise list
/// content keeps Never + old top inset after Closed/Open or Glass style switches.
- (void)ra_applySystemVerticalBarContentLayoutForViewController:(UIViewController *)vc
{
    if (!vc.isViewLoaded) {
        return;
    }
    UIEdgeInsets insets = vc.additionalSafeAreaInsets;
    BOOL changed = NO;
    if (fabs(insets.top) > 0.5) {
        insets.top = 0.0;
        changed = YES;
    }
    if (fabs(insets.left) > 0.5) {
        insets.left = 0.0;
        changed = YES;
    }
    if (fabs(insets.right) > 0.5) {
        insets.right = 0.0;
        changed = YES;
    }
    if (fabs(insets.bottom) > 0.5) {
        insets.bottom = 0.0;
        changed = YES;
    }
    if (changed) {
        vc.additionalSafeAreaInsets = insets;
    }

    [UIView performWithoutAnimation:^{
        for (UIScrollView *scroll in [self ra_scrollViewsOfViewController:vc]) {
            if (scroll.contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentNever) {
                scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentAutomatic;
            }
            UIEdgeInsets inset = scroll.contentInset;
            BOOL insetChanged = NO;
            if (fabs(inset.top) > 0.5) {
                inset.top = 0.0;
                insetChanged = YES;
            }
            if (fabs(inset.left) > 0.5) {
                inset.left = 0.0;
                insetChanged = YES;
            }
            if (fabs(inset.right) > 0.5) {
                inset.right = 0.0;
                insetChanged = YES;
            }
            if (insetChanged) {
                CGFloat oldAdjustedTop = scroll.adjustedContentInset.top;
                scroll.contentInset = inset;
                CGFloat delta = scroll.adjustedContentInset.top - oldAdjustedTop;
                if (fabs(delta) > 0.5) {
                    scroll.contentOffset = CGPointMake(0.0, scroll.contentOffset.y - delta);
                }
            }
            UIEdgeInsets indicator = scroll.verticalScrollIndicatorInsets;
            if (fabs(indicator.top) > 0.5 || fabs(indicator.left) > 0.5 || fabs(indicator.right) > 0.5) {
                indicator.top = 0.0;
                indicator.left = 0.0;
                indicator.right = 0.0;
                scroll.verticalScrollIndicatorInsets = indicator;
            }
            scroll.alwaysBounceHorizontal = NO;
            if (fabs(scroll.contentOffset.x) > 0.5) {
                scroll.contentOffset = CGPointMake(0.0, scroll.contentOffset.y);
            }
            [self ra_restoreScrollViewFullWidthIfNeeded:scroll onViewController:vc];
        }
        [vc.view setNeedsLayout];
        [vc.view layoutIfNeeded];
    }];
}

- (void)ra_syncLiquidGlassOnBarButtonsEnabled:(BOOL)enabled
{
    for (UIViewController *vc in self.viewControllers) {
        NSMutableArray<UIBarButtonItem *> *items = [NSMutableArray array];
        if (vc.navigationItem.leftBarButtonItem) {
            [items addObject:vc.navigationItem.leftBarButtonItem];
        }
        if (vc.navigationItem.rightBarButtonItem) {
            [items addObject:vc.navigationItem.rightBarButtonItem];
        }
        if (vc.navigationItem.leftBarButtonItems.count > 0) {
            [items addObjectsFromArray:vc.navigationItem.leftBarButtonItems];
        }
        if (vc.navigationItem.rightBarButtonItems.count > 0) {
            [items addObjectsFromArray:vc.navigationItem.rightBarButtonItems];
        }
        for (UIBarButtonItem *item in items) {
            if (enabled) {
                [item ra_enableLiquidGlassIfNeeded];
            } else {
                [item ra_disableLiquidGlassIfNeeded];
            }
        }
    }
}

- (void)ra_applySystemVerticalBarChrome
{
    if (self.isViewLoaded) {
        self.view.backgroundColor = UIColor.clearColor;
    }
    [self ra_applySystemVerticalCollapsedChrome:self.ra_systemVerticalBarChromeCollapsed];
}

- (void)ra_beginSystemVerticalBarPresentation
{
    [self ra_hideProxyBarsForSystemVerticalRail];
    UIEdgeInsets navInsets = self.additionalSafeAreaInsets;
    if (fabs(navInsets.top) > 0.5) {
        navInsets.top = 0.0;
        self.additionalSafeAreaInsets = navInsets;
    }
#if RANAV_HAS_FD_FULLSCREEN_POP
    for (UIViewController *vc in self.viewControllers) {
        vc.fd_prefersNavigationBarHidden = NO;
    }
#endif
    self.ra_systemVerticalBarChromeCollapsed = NO;
    self.ra_systemVerticalCollapseProgress = 0.0;
    [self ra_applySystemVerticalBarChrome];
    [UIView performWithoutAnimation:^{
        // Keep bars hidden if swipe-hide is latched (do not resurrect side-rail buttons).
        [super setNavigationBarHidden:self.ra_swipeBarsHidden animated:NO];
    }];
    if (self.ra_swipeBarsHidden) {
        self.navigationBar.alpha = 0.0;
        self.navigationBar.userInteractionEnabled = NO;
        [self setToolbarHidden:YES animated:NO];
    }
    // Do not call `[navigationBar setItems:animated:]` — UINavigationController owns the item stack.
    UIViewController *top = self.topViewController;
    for (UIViewController *vc in self.viewControllers) {
        [self ra_invalidateChromeLayoutCacheForViewController:vc];
        [self ra_applySystemVerticalBarContentLayoutForViewController:vc];
    }
    if (top.isViewLoaded) {
        [top.view setNeedsLayout];
    }
    [self ra_refreshMinimizationForViewController:top];
}

- (void)ra_endSystemVerticalBarPresentation
{
#if RANAV_HAS_FD_FULLSCREEN_POP
    for (UIViewController *vc in self.viewControllers) {
        vc.fd_prefersNavigationBarHidden = YES;
    }
#endif
    UIViewController *top = self.topViewController;
    if (top) {
        [self ra_clearSystemNavigationBarMinimizationOnViewController:top];
    }
    self.ra_systemVerticalBarChromeCollapsed = NO;
    self.ra_systemVerticalCollapseProgress = 0.0;
    [self.navigationBar setTitleVerticalPositionAdjustment:0 forBarMetrics:UIBarMetricsDefault];
    if (top.navigationItem.titleView) {
        top.navigationItem.titleView.alpha = 1.0;
        top.navigationItem.titleView.transform = CGAffineTransformIdentity;
    }
    self.navigationBar.alpha = 1.0;
    if (self.isViewLoaded) {
        UIColor *bg = [RANavigationBarAppearance sharedAppearance].backgroundColor;
        self.view.backgroundColor = bg ?: UIColor.whiteColor;
    }
    [self ra_enforceSystemNavigationBarHidden];
    if (top && ![top ra_ownsNavigationChrome]) {
        [self ra_invalidateChromeLayoutCacheForViewController:top];
        NSUInteger index = [self.viewControllers indexOfObject:top];
        BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count <= 1);
        [self ra_prepareNavigationChromeForViewController:top
                                                   isRoot:isRoot
                                              applyLayout:YES
                                         allowScrollClamp:YES
                                           transitionSafe:NO];
    }
}

- (void)ra_enforceSystemNavigationBarHidden
{
    if (self.ra_usingSystemVerticalBar) {
        if (self.ra_swipeBarsHidden) {
            if (!self.navigationBarHidden) {
                [UIView performWithoutAnimation:^{
                    [super setNavigationBarHidden:YES animated:NO];
                }];
            }
            self.navigationBar.alpha = 0.0;
            self.navigationBar.userInteractionEnabled = NO;
            return;
        }
        [self ra_applySystemVerticalCollapsedChrome:self.ra_systemVerticalBarChromeCollapsed];
        if (self.navigationBarHidden) {
            [UIView performWithoutAnimation:^{
                [super setNavigationBarHidden:NO animated:NO];
            }];
        }
        return;
    }
    [UINavigationBarAppearance ra_setChromeUnderlayColor:nil onNavigationBar:self.navigationBar];
    if (!self.navigationBarHidden) {
        [UIView performWithoutAnimation:^{
            [super setNavigationBarHidden:YES animated:NO];
        }];
    }
    if (self.navigationBar.alpha > 0.001) {
        self.navigationBar.alpha = 0;
    }
    if (self.navigationBar.userInteractionEnabled) {
        self.navigationBar.userInteractionEnabled = NO;
    }
    [self ra_cancelHiddenSystemBarSafeAreaContributionIfNeeded];
}

/// Duo keeps window.safeAreaInsets.top at the expanded chrome value even after the system
/// bar is hidden (e.g. 82 = 24 floor + 58 row). Classic phones already shrink to the notch.
/// A negative additional inset on the navigation controller cancels that ghost row so children
/// see the real floor (~24) and our proxy chrome can match system 24+row geometry.
- (void)ra_cancelHiddenSystemBarSafeAreaContributionIfNeeded
{
    if (!self.isViewLoaded || !self.view.window) {
        return;
    }
    CGFloat safeTop = self.view.window.safeAreaInsets.top;
    UINavigationBar *bar = self.navigationBar;
    CGFloat barH = CGRectGetHeight(bar.bounds);
    if (barH < 1.0) {
        barH = CGRectGetHeight(bar.frame);
    }
    CGFloat parkedY = CGRectGetMinY(bar.frame);
    BOOL duoGhost = self.isNavigationBarHidden &&
        barH > 0.5 &&
        fabs((-parkedY) - safeTop) < 1.5 &&
        safeTop > barH + 1.0;
    UIEdgeInsets insets = self.additionalSafeAreaInsets;
    CGFloat needed = duoGhost ? -barH : 0.0;
    if (fabs(insets.top - needed) > 0.5) {
        insets.top = needed;
        self.additionalSafeAreaInsets = insets;
    }
}

- (void)setNavigationBarHidden:(BOOL)hidden animated:(BOOL)animated
{
    (void)hidden;
    (void)animated;
    [self ra_enforceSystemNavigationBarHidden];
}

- (void)setNavigationBarHidden:(BOOL)hidden
{
    (void)hidden;
    [self ra_enforceSystemNavigationBarHidden];
}

#pragma mark - Stack

- (void)ra_prepareDestinationBeforePush:(UIViewController *)viewController isRoot:(BOOL)isRoot
{
    if (!viewController) {
        return;
    }
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
#if RANAV_HAS_FD_FULLSCREEN_POP
    viewController.fd_prefersNavigationBarHidden = !self.ra_usingSystemVerticalBar;
#endif
    [self ra_enforceSystemNavigationBarHidden];
    if (self.ra_usingSystemVerticalBar) {
        return;
    }
    if ([viewController ra_ownsNavigationChrome]) {
        [UIView performWithoutAnimation:^{
            (void)viewController.view;
        }];
        return;
    }
    [UIView performWithoutAnimation:^{
        (void)viewController.view;
        CGRect containerBounds = self.view.bounds;
        if (!CGRectIsEmpty(containerBounds) &&
            !CGSizeEqualToSize(viewController.view.bounds.size, containerBounds.size)) {
            viewController.view.frame = containerBounds;
        }
        [self ra_prepareNavigationChromeForViewController:viewController
                                                   isRoot:isRoot
                                              applyLayout:YES
                                         allowScrollClamp:YES
                                           transitionSafe:NO];
    }];
}

- (void)pushViewController:(UIViewController *)viewController animated:(BOOL)animated
{
    if (!viewController || [self.viewControllers containsObject:viewController]) {
        return;
    }
#if RANAV_HAS_FD_FULLSCREEN_POP
    self.fd_viewControllerBasedNavigationBarAppearanceEnabled = NO;
#endif
    [self ra_prepareDestinationBeforePush:viewController isRoot:(self.viewControllers.count == 0)];
    [super pushViewController:viewController animated:animated];
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];
}

- (void)setViewControllers:(NSArray<UIViewController *> *)viewControllers animated:(BOOL)animated
{
#if RANAV_HAS_FD_FULLSCREEN_POP
    self.fd_viewControllerBasedNavigationBarAppearanceEnabled = NO;
    for (UIViewController *vc in viewControllers) {
        vc.fd_prefersNavigationBarHidden = YES;
    }
#endif
    UIViewController *top = viewControllers.lastObject;
    if (top) {
        [self ra_prepareDestinationBeforePush:top isRoot:(viewControllers.count <= 1)];
    }
    [super setViewControllers:viewControllers animated:animated];
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];
}

#pragma mark - UINavigationControllerDelegate

- (void)navigationController:(UINavigationController *)navigationController
      willShowViewController:(UIViewController *)viewController
                    animated:(BOOL)animated
{
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    [self ra_enforceSystemNavigationBarHidden];

    id<UIViewControllerTransitionCoordinator> coordinator = viewController.transitionCoordinator;
    UIViewController *fromVC = [coordinator viewControllerForKey:UITransitionContextFromViewControllerKey];
    BOOL isInteractive = coordinator.isInteractive;
    if (fromVC && fromVC != viewController && !isInteractive) {
        [fromVC.view endEditing:YES];
    }

    NSUInteger index = [self.viewControllers indexOfObject:viewController];
    BOOL isRoot = (index == 0) || (index == NSNotFound && self.viewControllers.count <= 1);
    if (isInteractive) {
        if (![viewController ra_ownsNavigationChrome] && !viewController.ra_navigationBar) {
            [self ra_prepareNavigationChromeForViewController:viewController
                                                       isRoot:isRoot
                                                  applyLayout:NO
                                             allowScrollClamp:NO
                                               transitionSafe:NO];
        }
    } else {
        [self ra_prepareNavigationChromeForViewController:viewController
                                                   isRoot:isRoot
                                              applyLayout:YES
                                         allowScrollClamp:YES
                                           transitionSafe:NO];
    }
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];

    if (coordinator) {
        __weak typeof(self) weakSelf = self;
        __weak UIViewController *weakVC = viewController;
        __weak UIViewController *weakFromVC = fromVC;
        [coordinator animateAlongsideTransition:nil completion:^(id<UIViewControllerTransitionCoordinatorContext> context) {
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }
            if (!context.isCancelled && weakFromVC && weakFromVC != weakVC) {
                [weakFromVC.view endEditing:YES];
            }
            [self ra_updateInteractivePopGestures];
            UIViewController *activeVC = context.isCancelled
                ? (weakFromVC ?: self.topViewController)
                : (self.topViewController ?: weakVC);
            if (activeVC && ![activeVC ra_ownsNavigationChrome] && activeVC.isViewLoaded) {
                [self ra_applyContentLayoutUnderBarForViewController:activeVC
                                                    allowScrollClamp:YES
                                                 allowLayoutIfNeeded:YES];
            }
            [self ra_refreshMinimizationForViewController:activeVC];
        }];
    }

    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if (external && [external respondsToSelector:_cmd]) {
        [external navigationController:navigationController willShowViewController:viewController animated:animated];
    }
}

- (void)navigationController:(UINavigationController *)navigationController
       didShowViewController:(UIViewController *)viewController
                    animated:(BOOL)animated
{
    [self ra_installSingleFullscreenPopGestureIfNeeded];
    [self ra_updateInteractivePopGestures];
    if (viewController && ![viewController ra_ownsNavigationChrome] && viewController.isViewLoaded) {
        RANavigationProxyBar *bar = viewController.ra_navigationBar;
        if (bar && !bar.hidden) {
            [bar ra_layoutInHostView:viewController.view];
        }
        if (!self.transitionCoordinator.isInteractive) {
            [self ra_applyContentLayoutUnderBarForViewController:viewController
                                                allowScrollClamp:YES
                                             allowLayoutIfNeeded:YES];
        }
    }
    [self ra_refreshMinimizationForViewController:viewController];
    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if (external && [external respondsToSelector:_cmd]) {
        [external navigationController:navigationController didShowViewController:viewController animated:animated];
    }
}

- (id<UIViewControllerAnimatedTransitioning>)navigationController:(UINavigationController *)navigationController
                                  animationControllerForOperation:(UINavigationControllerOperation)operation
                                               fromViewController:(UIViewController *)fromVC
                                                 toViewController:(UIViewController *)toVC
{
    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if ([external respondsToSelector:_cmd]) {
        return [external navigationController:navigationController
               animationControllerForOperation:operation
                            fromViewController:fromVC
                              toViewController:toVC];
    }
    return nil;
}

- (id<UIViewControllerInteractiveTransitioning>)navigationController:(UINavigationController *)navigationController
                         interactionControllerForAnimationController:(id<UIViewControllerAnimatedTransitioning>)animationController
{
    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if ([external respondsToSelector:_cmd]) {
        return [external navigationController:navigationController
          interactionControllerForAnimationController:animationController];
    }
    return nil;
}

- (UIInterfaceOrientation)navigationControllerPreferredInterfaceOrientationForPresentation:(UINavigationController *)navigationController
{
    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if ([external respondsToSelector:_cmd]) {
        return [external navigationControllerPreferredInterfaceOrientationForPresentation:navigationController];
    }
    UIViewController *top = self.topViewController;
    return top ? [top preferredInterfaceOrientationForPresentation] : UIInterfaceOrientationPortrait;
}

- (UIInterfaceOrientationMask)navigationControllerSupportedInterfaceOrientations:(UINavigationController *)navigationController
{
    id<UINavigationControllerDelegate> external = self.ra_forwardingDelegate;
    if ([external respondsToSelector:_cmd]) {
        return [external navigationControllerSupportedInterfaceOrientations:navigationController];
    }
    UIViewController *top = self.topViewController;
    return top ? [top supportedInterfaceOrientations] : UIInterfaceOrientationMaskAll;
}

#pragma mark - Chrome

- (void)ra_prepareNavigationChromeForViewController:(UIViewController *)vc
                                             isRoot:(BOOL)isRoot
                                        applyLayout:(BOOL)applyLayout
                                   allowScrollClamp:(BOOL)allowScrollClamp
                                     transitionSafe:(BOOL)transitionSafe
{
    if (!vc) {
        return;
    }
    [self ra_updateSystemVerticalBarPresentationIfNeeded];
    if ([vc ra_ownsNavigationChrome]) {
        RANavigationProxyBar *existingBar = vc.ra_navigationBar;
        if (existingBar) {
            [existingBar ra_detachHostedTitleViewForOwnedChrome];
            existingBar.hidden = YES;
            [existingBar removeFromSuperview];
        }
        return;
    }
    if (self.ra_usingSystemVerticalBar) {
        RANavigationProxyBar *existingBar = vc.ra_navigationBar;
        if (existingBar) {
            existingBar.hidden = YES;
            [existingBar removeFromSuperview];
        }
        [self ra_applySystemVerticalBarChrome];
        if (applyLayout) {
            [self ra_applySystemVerticalBarContentLayoutForViewController:vc];
        }
        return;
    }

    [UIView performWithoutAnimation:^{
        [CATransaction begin];
        [CATransaction setDisableActions:YES];
        if (!vc.isViewLoaded) {
            (void)vc.view;
        }
        RANavigationProxyBar *bar = vc.ra_navigationBar;
        if (!bar) {
            bar = [[RANavigationProxyBar alloc] initWithFrame:CGRectZero];
            [vc ra_setNavigationBar:bar];
        }
        bar.heightStrategy = self.ra_heightStrategy;
        bar.customContentHeight = self.ra_customChromeContentHeight;
        bar.liquidGlassMode = self.ra_liquidGlassMode;
        [bar ra_bindToViewController:vc navigationController:self];
        if (!isRoot) {
            [self ra_installFlatBackIfNeededForViewController:vc isRoot:NO];
        }
        [self ra_disableLiquidGlassOnBarButtonsOfViewController:vc];
        [bar ra_layoutInHostView:vc.view];
        [bar ra_setBarBackgroundColor:[vc ra_navigationProxyBarBackgroundColor]];
        [bar ra_applyNavigationItem:vc.navigationItem
                          canGoBack:!isRoot
                         backTarget:self
                         backAction:@selector(ra_proxyBackAction)
                     transitionSafe:transitionSafe];
        [bar ra_setFadeIconStyle:vc.ra_fadeIconStyle];
        [bar ra_setFadeStyle:vc.ra_fadeStyle];
        [bar ra_setFadeAlpha:vc.ra_fadeAlpha];
        NSString *title = vc.navigationItem.title.length > 0 ? vc.navigationItem.title : vc.title;
        [bar ra_syncTitleText:title];
        bar.hidden = NO;
        [CATransaction commit];
        [vc ra_updateScrollFadeFromScrollViewIfNeeded];
    }];

    if (applyLayout && !self.transitionCoordinator.isInteractive) {
        [self ra_applyContentLayoutUnderBarForViewController:vc
                                            allowScrollClamp:allowScrollClamp
                                         allowLayoutIfNeeded:YES];
    }
}

- (void)ra_applyContentLayoutUnderBarForViewController:(UIViewController *)vc
                                      allowScrollClamp:(BOOL)allowScrollClamp
                                   allowLayoutIfNeeded:(BOOL)allowLayoutIfNeeded
{
    // Immersive cover pages keep the proxy bar but lay content from y=0 themselves.
    if (!vc || !vc.isViewLoaded || [vc ra_ownsNavigationChrome] || [vc ra_prefersImmersiveNavigationBar]) {
        return;
    }
    if (self.ra_usingSystemVerticalBar) {
        return;
    }
    if ([objc_getAssociatedObject(vc, kRAApplyingChromeLayoutKey) boolValue]) {
        return;
    }
    objc_setAssociatedObject(vc, kRAApplyingChromeLayoutKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    BOOL safeAreaChanged = [self ra_pinProxySafeAreaTopOnlyOnViewController:vc];
    if (allowLayoutIfNeeded && safeAreaChanged) {
        [UIView performWithoutAnimation:^{
            [vc.view layoutIfNeeded];
        }];
    }

    BOOL constraintsChanged = [self ra_alignTopPinnedNonListContentUnderProxyChromeForViewController:vc];
    if (allowLayoutIfNeeded && constraintsChanged) {
        [UIView performWithoutAnimation:^{
            [vc.view layoutIfNeeded];
        }];
    }
    if (allowScrollClamp) {
        [self ra_clampScrollViewTopInsetsToChromeForViewController:vc];
    }

    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (bar && !bar.hidden) {
        [bar ra_layoutInHostView:vc.view];
    }
    objc_setAssociatedObject(vc, kRAApplyingChromeLayoutKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)ra_pinProxySafeAreaTopOnlyOnViewController:(UIViewController *)vc
{
    if (!vc || !vc.isViewLoaded) {
        return NO;
    }
    UIEdgeInsets insets = vc.additionalSafeAreaInsets;
    // System top safe inset (window), not statusBarFrame — Duo's status island is on the side.
    // TopSafeInset also strips Duo's hidden-bar contribution still present in safeTop.
    CGFloat topInset = RANavigationBarTopSafeInset(vc.view.window, self);
    if (topInset < 0.5) {
        topInset = RANavigationBarStatusBarHeight();
    }
    CGFloat targetTop = [vc ra_navigationChromeHeight];
    if (targetTop < 1.0) {
        targetTop = topInset + 44.0;
    }
    CGFloat reported = vc.view.safeAreaInsets.top;
    CGFloat baseTop;
    if (reported < 0.5) {
        baseTop = topInset;
    } else {
        // Strip our own additional inset to recover the inherited system/parent floor.
        baseTop = reported - insets.top;
        if (baseTop < 0.0 || fabs(baseTop - topInset) > 80.0) {
            baseTop = topInset;
        }
    }
    // May be negative on Duo: inherited safe top stays ~82 with a hidden system bar, while
    // our chrome floor is ~24. Negative additional insets shrink the VC back to chrome height.
    CGFloat needed = targetTop - baseTop;
    BOOL changed = NO;
    if (fabs(insets.top - needed) > 0.5) {
        insets.top = needed;
        changed = YES;
    }
    // Duo side-status circle: when the island reports a trailing window safe inset
    // (time-above-wifi etc.), keep it so scroll content clears the circle — same as
    // system UINavigationController. Clear any previously injected right adjustment.
    if (fabs(insets.right) > 0.5) {
        insets.right = 0.0;
        changed = YES;
    }
    if (changed) {
        vc.additionalSafeAreaInsets = insets;
        return YES;
    }
    return NO;
}

- (BOOL)ra_alignTopPinnedNonListContentUnderProxyChromeForViewController:(UIViewController *)vc
{
    if (!vc.isViewLoaded) {
        return NO;
    }
    CGFloat top = [vc ra_navigationChromeHeight];
    if (top < 1.0) {
        return NO;
    }
    BOOL changed = NO;
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    for (NSLayoutConstraint *constraint in vc.view.constraints) {
        if (constraint.firstAttribute != NSLayoutAttributeTop ||
            constraint.secondAttribute != NSLayoutAttributeTop) {
            continue;
        }
        if (constraint.secondItem == vc.view) {
            UIView *first = (UIView *)constraint.firstItem;
            if (![first isKindOfClass:[UIView class]] || first.superview != vc.view || first == bar) {
                continue;
            }
            if ([first isKindOfClass:[UITableView class]] || [first isKindOfClass:[UICollectionView class]]) {
                continue;
            }
            if (constraint.constant < top - 0.5) {
                constraint.constant = top;
                changed = YES;
            }
        } else if (constraint.firstItem == vc.view) {
            UIView *second = (UIView *)constraint.secondItem;
            if (![second isKindOfClass:[UIView class]] || second.superview != vc.view || second == bar) {
                continue;
            }
            if ([second isKindOfClass:[UITableView class]] || [second isKindOfClass:[UICollectionView class]]) {
                continue;
            }
            if (constraint.constant > -top + 0.5) {
                constraint.constant = -top;
                changed = YES;
            }
        }
    }
    return changed;
}

- (void)ra_clampScrollViewTopInsetsToChromeForViewController:(UIViewController *)vc
{
    if (!vc || !vc.isViewLoaded) {
        return;
    }
    CGFloat chrome = [vc ra_navigationChromeHeight];
    NSMutableArray<UIScrollView *> *scrolls = [NSMutableArray array];
    for (UIView *subview in vc.view.subviews) {
        if ([subview isKindOfClass:[UIScrollView class]]) {
            [scrolls addObject:(UIScrollView *)subview];
        }
    }
    for (NSString *key in @[ @"tableView", @"collectionView", @"scrollView" ]) {
        @try {
            id value = [vc valueForKey:key];
            if ([value isKindOfClass:[UIScrollView class]] && ![scrolls containsObject:value]) {
                [scrolls addObject:value];
            }
        } @catch (__unused NSException *exception) {
        }
    }

    [UIView performWithoutAnimation:^{
        for (UIScrollView *scroll in scrolls) {
            if (CGRectIsEmpty(scroll.bounds)) {
                continue;
            }
            CGRect frameInVC = [scroll convertRect:scroll.bounds toView:vc.view];
            CGFloat top = CGRectGetMinY(frameInVC);
            CGFloat desiredTopInset = MAX(0, chrome - top);
            UIEdgeInsets inset = scroll.contentInset;
            CGFloat adjustedTop = scroll.adjustedContentInset.top;
            BOOL tooMuch = (adjustedTop > desiredTopInset + 0.5);
            BOOL tooLittle = (adjustedTop < desiredTopInset - 0.5);
            BOOL neverMismatch = (fabs(inset.top - desiredTopInset) > 0.5 &&
                                  scroll.contentInsetAdjustmentBehavior == UIScrollViewContentInsetAdjustmentNever);
            // Horizontal contentInset makes lists sideways-scrollable. Clear leftovers only;
            // Duo island clearance for cells uses insetsContentViewsToSafeArea / view safe area.
            BOOL staleHorizontalInset = fabs(inset.left) > 0.5 || fabs(inset.right) > 0.5;
            if (!tooMuch && !tooLittle && !neverMismatch && !staleHorizontalInset) {
                scroll.alwaysBounceHorizontal = NO;
                if (fabs(scroll.contentOffset.x) > 0.5) {
                    scroll.contentOffset = CGPointMake(0, scroll.contentOffset.y);
                }
                // Undo any trailing-constraint narrowing from earlier builds.
                [self ra_restoreScrollViewFullWidthIfNeeded:scroll onViewController:vc];
                continue;
            }
            CGFloat oldAdjustedTop = adjustedTop;
            BOOL wasNearTop = (scroll.contentOffset.y <= -oldAdjustedTop + 2.0);
            scroll.contentInsetAdjustmentBehavior = UIScrollViewContentInsetAdjustmentNever;
            // Full-width rows: Duo's trailing safe inset is for the side status chrome, not a
            // full-height content column. Insetting content views left a empty gutter and
            // combined badly with earlier horizontal contentInset (sideways scrolling).
            if ([scroll isKindOfClass:[UITableView class]]) {
                ((UITableView *)scroll).insetsContentViewsToSafeArea = NO;
            }
            inset = scroll.contentInset;
            BOOL insetChanged = NO;
            if (fabs(inset.top - desiredTopInset) > 0.5) {
                inset.top = desiredTopInset;
                insetChanged = YES;
            }
            if (fabs(inset.left) > 0.5) {
                inset.left = 0.0;
                insetChanged = YES;
            }
            if (fabs(inset.right) > 0.5) {
                inset.right = 0.0;
                insetChanged = YES;
            }
            if (insetChanged) {
                scroll.contentInset = inset;
            }
            scroll.alwaysBounceHorizontal = NO;
            if (fabs(scroll.contentOffset.x) > 0.5) {
                scroll.contentOffset = CGPointMake(0, scroll.contentOffset.y);
            }
            [self ra_restoreScrollViewFullWidthIfNeeded:scroll onViewController:vc];
            UIEdgeInsets indicator = scroll.verticalScrollIndicatorInsets;
            if (fabs(indicator.top - desiredTopInset) > 0.5 || fabs(indicator.right) > 0.5 || fabs(indicator.left) > 0.5) {
                indicator.top = desiredTopInset;
                indicator.left = 0.0;
                indicator.right = 0.0;
                scroll.verticalScrollIndicatorInsets = indicator;
            }
            if (self.ra_suppressScrollOffsetCompensation) {
                continue;
            }
            CGFloat newAdjustedTop = scroll.adjustedContentInset.top;
            CGFloat delta = newAdjustedTop - oldAdjustedTop;
            if (fabs(delta) > 0.5) {
                scroll.contentOffset = CGPointMake(0, scroll.contentOffset.y - delta);
            }
            if (wasNearTop) {
                CGFloat pinned = -desiredTopInset;
                if (fabs(scroll.contentOffset.y - pinned) > 0.5) {
                    scroll.contentOffset = CGPointMake(0, pinned);
                }
            }
        }
    }];
}

/// Reset leading/trailing edge constraints that an older build may have shifted for Duo.
- (void)ra_restoreScrollViewFullWidthIfNeeded:(UIScrollView *)scroll onViewController:(UIViewController *)vc
{
    if (!scroll || !vc.isViewLoaded) {
        return;
    }
    for (NSLayoutConstraint *c in vc.view.constraints) {
        if (c.firstItem != scroll && c.secondItem != scroll) {
            continue;
        }
        if ((c.firstAttribute == NSLayoutAttributeTrailing && c.secondAttribute == NSLayoutAttributeTrailing) ||
            (c.firstAttribute == NSLayoutAttributeLeading && c.secondAttribute == NSLayoutAttributeLeading)) {
            if ((c.firstItem == scroll && c.secondItem == vc.view) ||
                (c.firstItem == vc.view && c.secondItem == scroll)) {
                if (fabs(c.constant) > 0.5) {
                    c.constant = 0.0;
                }
            }
        }
    }
}

#pragma mark - Back items

- (void)ra_proxyBackAction
{
    [self popViewControllerAnimated:YES];
}

- (void)ra_handleFlatBack
{
    [self ra_proxyBackAction];
}

- (void)ra_installFlatBackIfNeededForViewController:(UIViewController *)viewController isRoot:(BOOL)isRoot
{
    if (isRoot || [viewController ra_ownsNavigationChrome]) {
        return;
    }
    UIBarButtonItem *existingLeft = viewController.navigationItem.leftBarButtonItem;
    NSArray<UIBarButtonItem *> *existingLefts = viewController.navigationItem.leftBarButtonItems;
    if (existingLeft.ra_isFlatBackItem) {
        if (existingLeft.ra_isEdgeAligned) {
            UIBarButtonItem *clean = [UIBarButtonItem ra_proxyBarBackItemWithTarget:self
                                                                              action:@selector(ra_handleFlatBack)];
            if (existingLefts.count > 1) {
                NSMutableArray<UIBarButtonItem *> *lefts = [existingLefts mutableCopy];
                lefts[0] = clean;
                viewController.navigationItem.leftBarButtonItems = lefts;
            } else {
                viewController.navigationItem.leftBarButtonItem = clean;
            }
        } else if (self.ra_liquidGlassMode == RANavigationLiquidGlassModeDisabled) {
            [existingLeft ra_disableLiquidGlassIfNeeded];
        }
        viewController.navigationItem.hidesBackButton = YES;
        return;
    }
    if (existingLeft != nil || existingLefts.count > 0) {
        return;
    }
    UIBarButtonItem *backItem = [UIBarButtonItem ra_proxyBarBackItemWithTarget:self
                                                                        action:@selector(ra_handleFlatBack)];
    viewController.navigationItem.hidesBackButton = YES;
    viewController.navigationItem.leftBarButtonItem = backItem;
}

- (void)ra_disableLiquidGlassOnBarButtonsOfViewController:(UIViewController *)viewController
{
    if (!viewController || self.ra_liquidGlassMode != RANavigationLiquidGlassModeDisabled) {
        return;
    }
    NSMutableArray<UIBarButtonItem *> *items = [NSMutableArray array];
    if (viewController.navigationItem.leftBarButtonItem) {
        [items addObject:viewController.navigationItem.leftBarButtonItem];
    }
    if (viewController.navigationItem.rightBarButtonItem) {
        [items addObject:viewController.navigationItem.rightBarButtonItem];
    }
    if (viewController.navigationItem.leftBarButtonItems.count > 0) {
        [items addObjectsFromArray:viewController.navigationItem.leftBarButtonItems];
    }
    if (viewController.navigationItem.rightBarButtonItems.count > 0) {
        [items addObjectsFromArray:viewController.navigationItem.rightBarButtonItems];
    }
    for (UIBarButtonItem *item in items) {
        [item ra_disableLiquidGlassIfNeeded];
    }
}

#pragma mark - Gesture

- (BOOL)ra_isTransitioning
{
    if (self.transitionCoordinator != nil) {
        return YES;
    }
    @try {
        if ([[self valueForKey:@"_isTransitioning"] boolValue]) {
            return YES;
        }
    } @catch (__unused NSException *exception) {
    }
    return NO;
}

- (UIPanGestureRecognizer *)ra_fullscreenPopGestureRecognizer
{
#if RANAV_HAS_FD_FULLSCREEN_POP
    return self.fd_fullscreenPopGestureRecognizer;
#else
    if (!self.ra_builtinFullscreenPopPan) {
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] init];
        pan.maximumNumberOfTouches = 1;
        self.ra_builtinFullscreenPopPan = pan;
    }
    return self.ra_builtinFullscreenPopPan;
#endif
}

- (void)ra_installSingleFullscreenPopGestureIfNeeded
{
    self.interactivePopGestureRecognizer.enabled = NO;
    RANavigationBarSetInteractiveContentPopEnabled(self, NO);

    UIView *gestureHostView = self.interactivePopGestureRecognizer.view;
    UIPanGestureRecognizer *pan = [self ra_fullscreenPopGestureRecognizer];
    if (!gestureHostView || !pan) {
        return;
    }
    if (!self.ra_popDelegateProxy) {
        self.ra_popDelegateProxy = [[RANavigationPopGestureDelegateProxy alloc] init];
    }
    self.ra_popDelegateProxy.navigationController = self;
    if (pan.delegate != self.ra_popDelegateProxy) {
        pan.delegate = self.ra_popDelegateProxy;
    }
    if (![gestureHostView.gestureRecognizers containsObject:pan]) {
        [gestureHostView addGestureRecognizer:pan];
    }
    if ([objc_getAssociatedObject(pan, kRADidAttachPopTargetKey) boolValue]) {
        return;
    }
    @try {
        NSArray *internalTargets = [self.interactivePopGestureRecognizer valueForKey:@"targets"];
        id internalTarget = [internalTargets.firstObject valueForKey:@"target"];
        SEL internalAction = NSSelectorFromString(@"handleNavigationTransition:");
        if (internalTarget && [internalTarget respondsToSelector:internalAction]) {
            [pan removeTarget:nil action:NULL];
            [pan addTarget:internalTarget action:internalAction];
            objc_setAssociatedObject(pan, kRADidAttachPopTargetKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    } @catch (__unused NSException *exception) {
    }
}

- (void)ra_updateInteractivePopGestures
{
    // Leave the pan enabled while a pop is in flight. UIKit can drop the stack to
    // one controller before willShow; disabling the recognizer cancels that pop.
    // gestureRecognizerShouldBegin: is what rejects a new pop.
    self.interactivePopGestureRecognizer.enabled = NO;
    RANavigationBarSetInteractiveContentPopEnabled(self, NO);
    UIPanGestureRecognizer *pan = [self ra_fullscreenPopGestureRecognizer];
    if (pan && !pan.enabled) {
        pan.enabled = YES;
    }
}

- (void)ra_setInteractivePopEnabled:(BOOL)enabled
{
    UIViewController *top = self.topViewController;
    if (top) {
        objc_setAssociatedObject(top,
                                 kRATempInteractivePopDisabledKey,
                                 enabled ? nil : @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self ra_updateInteractivePopGestures];
}

#pragma mark - Status bar

- (UIViewController *)childViewControllerForStatusBarStyle
{
    return self.topViewController;
}

- (UIViewController *)childViewControllerForStatusBarHidden
{
    return self.topViewController;
}

@end
