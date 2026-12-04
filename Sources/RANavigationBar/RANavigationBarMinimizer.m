//
//  RANavigationBarMinimizer.m
//  RANavigationBar
//
//  Collapse tracks the finger via the pan gesture's translation (not contentOffset),
//  so shrinking insets mid-drag cannot feed back into the collapse amount.
//

#import "RANavigationBarMinimizer.h"
#import "RANavigationBarAppearance.h"
#import "RANavigationController.h"
#import "RANavigationProxyBar.h"
#import "UIViewController+RANavigationBar.h"

static const CFTimeInterval kRAAnimationDuration = 0.28;

@class RANavigationBarMinimizer;

@interface RAWeakLinkTarget : NSObject
@property (nonatomic, weak) RANavigationBarMinimizer *owner;
- (void)tick:(CADisplayLink *)link;
@end

@interface RANavigationBarMinimizer ()
- (void)ra_tick:(CADisplayLink *)link;
- (void)ra_applyAmount:(CGFloat)amount commitSafeArea:(BOOL)commitSafeArea;
@property (nonatomic, weak) UIViewController *viewController;
@property (nonatomic, weak) UIScrollView *scrollView;
@property (nonatomic, strong, nullable) CADisplayLink *displayLink;
@property (nonatomic, assign) RANavigationBarMinimizationBehavior behavior;
@property (nonatomic, assign) RANavigationBarMinimizationRestoration restoration;
@property (nonatomic, assign) BOOL tracking;
@property (nonatomic, assign) CGFloat amountAtTouchDown;
@property (nonatomic, assign) CGFloat peakAmountInGesture;
@property (nonatomic, assign) BOOL animating;
@property (nonatomic, assign) CFTimeInterval animationStart;
@property (nonatomic, assign) CGFloat animationFrom;
@property (nonatomic, assign) CGFloat animationTo;
@property (nonatomic, assign) BOOL applyingLayout;
@property (nonatomic, assign) BOOL drivesSystemVerticalBar;
@property (nonatomic, assign) CGFloat systemVerticalProgress;
@property (nonatomic, assign) BOOL hidesBarsOnSwipe;
@property (nonatomic, assign, readwrite) BOOL barsHiddenBySwipe;
@end

@implementation RAWeakLinkTarget
- (void)tick:(CADisplayLink *)link
{
    RANavigationBarMinimizer *owner = self.owner;
    if (!owner) {
        [link invalidate];
        return;
    }
    [owner ra_tick:link];
}
@end

@implementation RANavigationBarMinimizer

- (void)dealloc
{
    [self ra_stopLink];
    [self.scrollView.panGestureRecognizer removeTarget:self action:@selector(ra_handlePan:)];
}

#pragma mark - Attach

- (void)attachToViewController:(UIViewController *)viewController
{
    if (self.applyingLayout) {
        return;
    }
    UIViewController *previous = self.viewController;
    if (previous != viewController) {
        [self ra_detach];
    }
    if (!viewController || !viewController.isViewLoaded || [viewController ra_ownsNavigationChrome]) {
        return;
    }
    UINavigationController *nav = viewController.navigationController;
    BOOL systemVertical = [nav isKindOfClass:[RANavigationController class]] &&
        ((RANavigationController *)nav).ra_usingSystemVerticalBar;
    BOOL swipeHide = nav.hidesBarsOnSwipe;

    RANavigationBarMinimizationBehavior behavior = viewController.ra_minimizationBehavior;
    if (behavior == RANavigationBarMinimizationBehaviorAutomatic) {
        behavior = [RANavigationBarAppearance sharedAppearance].minimizationBehavior;
    }
    if (behavior == RANavigationBarMinimizationBehaviorAutomatic) {
        behavior = RANavigationBarMinimizationBehaviorNever;
    }
    // Progressive collapse and swipe-hide are different jobs. Prefer swipe-hide when enabled.
    if (swipeHide) {
        behavior = RANavigationBarMinimizationBehaviorNever;
    }
    RANavigationBarMinimizationRestoration restoration = viewController.ra_minimizationRestoration;
    if (restoration == RANavigationBarMinimizationRestorationAutomatic) {
        restoration = [RANavigationBarAppearance sharedAppearance].minimizationRestoration;
    }

    BOOL unchanged = (self.viewController == viewController &&
                      self.behavior == behavior &&
                      self.restoration == restoration &&
                      self.drivesSystemVerticalBar == systemVertical &&
                      self.hidesBarsOnSwipe == swipeHide &&
                      ((behavior == RANavigationBarMinimizationBehaviorNever && !swipeHide) || self.scrollView != nil));
    if (unchanged) {
        return;
    }
    self.viewController = viewController;
    self.behavior = behavior;
    self.restoration = restoration;
    self.drivesSystemVerticalBar = systemVertical;
    self.hidesBarsOnSwipe = swipeHide;

    UIScrollView *scroll = (behavior == RANavigationBarMinimizationBehaviorNever && !swipeHide)
        ? nil
        : [self ra_primaryScrollViewOfViewController:viewController];
    if (scroll != self.scrollView) {
        [self.scrollView.panGestureRecognizer removeTarget:self action:@selector(ra_handlePan:)];
        self.scrollView = scroll;
        [scroll.panGestureRecognizer addTarget:self action:@selector(ra_handlePan:)];
    }
    if (!scroll) {
        if (swipeHide) {
            // Keep current latch; nothing to track yet.
        } else if (systemVertical) {
            self.systemVerticalProgress = 0.0;
            if (self.applySystemVerticalCollapse) {
                self.applySystemVerticalCollapse(0.0, YES);
            }
        } else {
            [self ra_setAmount:0.0 animated:YES];
        }
    }
}

- (void)ra_detach
{
    [self ra_stopLink];
    self.animating = NO;
    self.tracking = NO;
    [self.scrollView.panGestureRecognizer removeTarget:self action:@selector(ra_handlePan:)];
    self.scrollView = nil;
    UIViewController *vc = self.viewController;
    BOOL wasSystemVertical = self.drivesSystemVerticalBar;
    CGFloat systemProgress = self.systemVerticalProgress;
    BOOL wasSwipeHidden = self.barsHiddenBySwipe;
    self.drivesSystemVerticalBar = NO;
    self.systemVerticalProgress = 0.0;
    self.hidesBarsOnSwipe = NO;
    self.barsHiddenBySwipe = NO;
    self.viewController = nil;
    if (wasSwipeHidden && self.applyBarsHidden) {
        self.applyBarsHidden(NO, NO);
    }
    if (wasSystemVertical && systemProgress > 0.0 && self.applySystemVerticalCollapse) {
        self.applySystemVerticalCollapse(0.0, YES);
    }
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (bar && bar.minimizedAmount > 0.0) {
        bar.minimizedAmount = 0.0;
        if (vc.isViewLoaded && self.applyLayout) {
            self.applyingLayout = YES;
            self.applyLayout(vc, YES);
            self.applyingLayout = NO;
        }
    }
}

- (UIScrollView *)ra_primaryScrollViewOfViewController:(UIViewController *)vc
{
    for (NSString *key in @[ @"tableView", @"collectionView", @"scrollView" ]) {
        @try {
            id value = [vc valueForKey:key];
            if ([value isKindOfClass:[UIScrollView class]] && [(UIView *)value isDescendantOfView:vc.view]) {
                return value;
            }
        } @catch (__unused NSException *exception) {
        }
    }
    CGFloat width = CGRectGetWidth(vc.view.bounds);
    for (UIView *subview in vc.view.subviews) {
        if ([subview isKindOfClass:[UIScrollView class]] &&
            CGRectGetWidth(subview.frame) >= width * 0.9 &&
            ((UIScrollView *)subview).isScrollEnabled) {
            return (UIScrollView *)subview;
        }
    }
    return nil;
}

#pragma mark - Gesture

- (void)ra_handlePan:(UIPanGestureRecognizer *)pan
{
    UIScrollView *scroll = self.scrollView;
    if (!scroll) {
        return;
    }
    if (self.hidesBarsOnSwipe) {
        [self ra_handleSwipeHidePan:pan scroll:scroll];
        return;
    }
    if (self.behavior == RANavigationBarMinimizationBehaviorNever) {
        return;
    }
    if (self.drivesSystemVerticalBar) {
        [self ra_handleSystemVerticalPan:pan scroll:scroll];
        return;
    }
    RANavigationProxyBar *bar = self.viewController.ra_navigationBar;
    if (!bar) {
        return;
    }

    switch (pan.state) {
        case UIGestureRecognizerStateBegan: {
            self.tracking = YES;
            self.animating = NO;
            self.amountAtTouchDown = bar.minimizedAmount;
            self.peakAmountInGesture = bar.minimizedAmount;
            [pan setTranslation:CGPointZero inView:scroll];
            [self ra_stopLink];
            break;
        }
        case UIGestureRecognizerStateChanged: {
            if (!self.tracking) {
                return;
            }
            CGPoint translation = [pan translationInView:scroll];
            // Finger up (negative y) while scrolling content down collapses onScrollDown.
            CGFloat travel = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown)
                ? -translation.y
                : translation.y;
            CGFloat target = self.amountAtTouchDown + travel;
            BOOL collapsesOnDown = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown);
            BOOL edgeOnly = collapsesOnDown &&
                self.restoration == RANavigationBarMinimizationRestorationAtScrollEdge;

            if (collapsesOnDown) {
                CGFloat topEdge = -scroll.adjustedContentInset.top;
                // Rubber-band / bounce at the top always restores.
                if (scroll.contentOffset.y <= topEdge + 0.5) {
                    target = 0.0;
                    self.peakAmountInGesture = 0.0;
                    self.amountAtTouchDown = 0.0;
                    [pan setTranslation:CGPointZero inView:scroll];
                } else if (edgeOnly) {
                    // AtScrollEdge: reverse scrolling inside one gesture must not expand the bar.
                    self.peakAmountInGesture = MAX(self.peakAmountInGesture, target);
                    target = self.peakAmountInGesture;
                }
            }
            // Live drag: applyLayout still pins top safe area each frame (header tracks the
            // bar); didLayout re-entry stays gated so Duo does not layout-loop.
            CGFloat max = bar.maxMinimizedAmount;
            [self ra_applyAmount:MAX(0.0, MIN(target, max)) commitSafeArea:NO];
            break;
        }
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed: {
            self.tracking = NO;
            [self ra_finishInteraction];
            break;
        }
        default:
            break;
    }
}

/// Binary sticky hide/show matching `UINavigationController.hidesBarsOnSwipe`.
- (void)ra_handleSwipeHidePan:(UIPanGestureRecognizer *)pan scroll:(UIScrollView *)scroll
{
    switch (pan.state) {
        case UIGestureRecognizerStateBegan: {
            self.tracking = YES;
            [pan setTranslation:CGPointZero inView:scroll];
            break;
        }
        case UIGestureRecognizerStateChanged: {
            if (!self.tracking) {
                return;
            }
            CGFloat topEdge = -scroll.adjustedContentInset.top;
            if (scroll.contentOffset.y <= topEdge + 1.0 && self.barsHiddenBySwipe) {
                self.barsHiddenBySwipe = NO;
                if (self.applyBarsHidden) {
                    self.applyBarsHidden(NO, YES);
                }
                [pan setTranslation:CGPointZero inView:scroll];
            }
            break;
        }
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed: {
            self.tracking = NO;
            CGFloat topEdge = -scroll.adjustedContentInset.top;
            if (scroll.contentOffset.y <= topEdge + 1.0) {
                if (self.barsHiddenBySwipe) {
                    self.barsHiddenBySwipe = NO;
                    if (self.applyBarsHidden) {
                        self.applyBarsHidden(NO, YES);
                    }
                }
                break;
            }
            CGPoint velocity = [pan velocityInView:scroll];
            CGPoint translation = [pan translationInView:scroll];
            // Finger up / content moving up → hide; finger down → show.
            BOOL hide = (velocity.y < -120.0) || (translation.y < -40.0 && velocity.y <= 0.0);
            BOOL show = (velocity.y > 120.0) || (translation.y > 40.0 && velocity.y >= 0.0);
            if (hide && !self.barsHiddenBySwipe) {
                self.barsHiddenBySwipe = YES;
                if (self.applyBarsHidden) {
                    self.applyBarsHidden(YES, YES);
                }
            } else if (show && self.barsHiddenBySwipe) {
                self.barsHiddenBySwipe = NO;
                if (self.applyBarsHidden) {
                    self.applyBarsHidden(NO, YES);
                }
            }
            break;
        }
        default:
            break;
    }
}

/// System vertical rail: opaque white chrome must clear on scroll, but side-rail buttons
/// stay visible (UIKit verticalBarEdge). Drive chrome-only collapse from the scroll pan.
- (void)ra_handleSystemVerticalPan:(UIPanGestureRecognizer *)pan scroll:(UIScrollView *)scroll
{
    const CGFloat kTravelForFullHide = 72.0;
    switch (pan.state) {
        case UIGestureRecognizerStateBegan: {
            self.tracking = YES;
            self.amountAtTouchDown = self.systemVerticalProgress * kTravelForFullHide;
            self.peakAmountInGesture = self.amountAtTouchDown;
            [pan setTranslation:CGPointZero inView:scroll];
            break;
        }
        case UIGestureRecognizerStateChanged: {
            if (!self.tracking) {
                return;
            }
            CGPoint translation = [pan translationInView:scroll];
            CGFloat travel = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown)
                ? -translation.y
                : translation.y;
            CGFloat target = self.amountAtTouchDown + travel;
            BOOL collapsesOnDown = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown);
            if (collapsesOnDown) {
                CGFloat topEdge = -scroll.adjustedContentInset.top;
                if (scroll.contentOffset.y <= topEdge + 0.5) {
                    target = 0.0;
                    self.peakAmountInGesture = 0.0;
                    self.amountAtTouchDown = 0.0;
                    [pan setTranslation:CGPointZero inView:scroll];
                } else if (self.restoration == RANavigationBarMinimizationRestorationAtScrollEdge) {
                    self.peakAmountInGesture = MAX(self.peakAmountInGesture, target);
                    target = self.peakAmountInGesture;
                }
            }
            CGFloat progress = MAX(0.0, MIN(1.0, target / kTravelForFullHide));
            self.systemVerticalProgress = progress;
            if (self.applySystemVerticalCollapse) {
                self.applySystemVerticalCollapse(progress, NO);
            }
            break;
        }
        case UIGestureRecognizerStateEnded:
        case UIGestureRecognizerStateCancelled:
        case UIGestureRecognizerStateFailed: {
            self.tracking = NO;
            BOOL collapsesOnDown = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown);
            if (collapsesOnDown &&
                self.restoration == RANavigationBarMinimizationRestorationAtScrollEdge) {
                CGFloat topEdge = -scroll.adjustedContentInset.top;
                if (scroll.contentOffset.y <= topEdge + 1.0) {
                    self.systemVerticalProgress = 0.0;
                }
            } else {
                CGPoint velocity = [scroll.panGestureRecognizer velocityInView:scroll];
                BOOL flickExpand = collapsesOnDown ? (velocity.y > 200.0) : (velocity.y < -200.0);
                BOOL flickCollapse = collapsesOnDown ? (velocity.y < -200.0) : (velocity.y > 200.0);
                if (flickExpand) {
                    self.systemVerticalProgress = 0.0;
                } else if (flickCollapse) {
                    self.systemVerticalProgress = 1.0;
                } else {
                    self.systemVerticalProgress = (self.systemVerticalProgress >= 0.5) ? 1.0 : 0.0;
                }
            }
            if (self.applySystemVerticalCollapse) {
                self.applySystemVerticalCollapse(self.systemVerticalProgress, YES);
            }
            break;
        }
        default:
            break;
    }
}

- (void)ra_finishInteraction
{
    if (self.drivesSystemVerticalBar) {
        return;
    }
    UIScrollView *scroll = self.scrollView;
    RANavigationProxyBar *bar = self.viewController.ra_navigationBar;
    if (!bar) {
        return;
    }

    BOOL collapsesOnDown = (self.behavior == RANavigationBarMinimizationBehaviorOnScrollDown);
    BOOL edgeOnly = collapsesOnDown &&
        self.restoration == RANavigationBarMinimizationRestorationAtScrollEdge;

    if (edgeOnly) {
        CGFloat topEdge = -scroll.adjustedContentInset.top;
        if (scroll.contentOffset.y <= topEdge + 1.0) {
            [self ra_setAmount:0.0 animated:YES];
        } else {
            // Leave height where the finger left it; still commit safe area once.
            [self ra_applyAmount:bar.minimizedAmount commitSafeArea:YES];
        }
        return;
    }

    CGFloat max = bar.maxMinimizedAmount;
    CGFloat amount = bar.minimizedAmount;
    if (amount <= 0.5) {
        [self ra_setAmount:0.0 animated:YES];
        return;
    }
    if (amount >= max - 0.5) {
        [self ra_setAmount:max animated:NO];
        return;
    }

    // Mid-state: snap to the nearer end. Prefer restore when the finger was moving that way.
    CGPoint velocity = [scroll.panGestureRecognizer velocityInView:scroll];
    BOOL flickExpand = collapsesOnDown ? (velocity.y > 200.0) : (velocity.y < -200.0);
    BOOL flickCollapse = collapsesOnDown ? (velocity.y < -200.0) : (velocity.y > 200.0);
    CGFloat target;
    if (flickExpand) {
        target = 0.0;
    } else if (flickCollapse) {
        target = max;
    } else {
        target = (amount > max * 0.5) ? max : 0.0;
    }
    [self ra_setAmount:target animated:YES];
}

#pragma mark - Amount / animation

- (void)ra_setAmount:(CGFloat)amount animated:(BOOL)animated
{
    RANavigationProxyBar *bar = self.viewController.ra_navigationBar;
    if (!bar) {
        return;
    }
    CGFloat max = bar.maxMinimizedAmount;
    CGFloat clamped = MAX(0.0, MIN(amount, max));
    if (fabs(bar.minimizedAmount - clamped) < 0.05 && !animated) {
        return;
    }

    if (!animated) {
        self.animating = NO;
        [self ra_stopLink];
        // Settled value: commit safe area once.
        [self ra_applyAmount:clamped commitSafeArea:YES];
        return;
    }

    if (fabs(bar.minimizedAmount - clamped) < 0.5) {
        [self ra_applyAmount:clamped commitSafeArea:YES];
        return;
    }
    self.animating = YES;
    self.animationStart = CACurrentMediaTime();
    self.animationFrom = bar.minimizedAmount;
    self.animationTo = clamped;
    [self ra_startLink];
}

- (void)ra_applyAmount:(CGFloat)amount commitSafeArea:(BOOL)commitSafeArea
{
    UIViewController *vc = self.viewController;
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (!bar) {
        return;
    }
    CGFloat before = bar.minimizedAmount;
    bar.minimizedAmount = amount;
    if (fabs(bar.minimizedAmount - before) < 0.05) {
        return;
    }
    if (self.applyLayout) {
        self.applyingLayout = YES;
        self.applyLayout(vc, commitSafeArea);
        self.applyingLayout = NO;
    }
}

- (void)ra_startLink
{
    if (self.displayLink) {
        return;
    }
    RAWeakLinkTarget *target = [[RAWeakLinkTarget alloc] init];
    target.owner = self;
    CADisplayLink *link = [CADisplayLink displayLinkWithTarget:target selector:@selector(tick:)];
    [link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    self.displayLink = link;
}

- (void)ra_stopLink
{
    [self.displayLink invalidate];
    self.displayLink = nil;
}

- (void)ra_tick:(CADisplayLink *)link
{
    if (!self.animating) {
        [self ra_stopLink];
        return;
    }
    CFTimeInterval t = (CACurrentMediaTime() - self.animationStart) / kRAAnimationDuration;
    CGFloat p = (CGFloat)MIN(1.0, MAX(0.0, t));
    CGFloat eased = 1.0 - (1.0 - p) * (1.0 - p) * (1.0 - p);
    BOOL finished = (p >= 1.0);
    [self ra_applyAmount:self.animationFrom + (self.animationTo - self.animationFrom) * eased
          commitSafeArea:finished];
    if (finished) {
        self.animating = NO;
        [self ra_stopLink];
    }
}

@end
