//
//  RANavigationProxyBar.m
//  RANavigationBar
//
//  纯 frame 布局（不用 UIStackView）。标题按系统栏规则：左右取较大占位作对称边距，保证视觉居中。
//  按钮只根据 UIBarButtonItem 的 image/title/target 重建，绝不挪走 customView。
//

#import "RANavigationProxyBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import "RANavigationBarUtilities.h"
#import "RANavigationBarAppearance.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static const CGFloat kRAProxyContentRowHeight = 44.0;
/*
 代理栏对齐「升级前」不透明系统栏：
 - 侧边 inset = 16（容器外缘距屏幕两侧）
 - 纯图标：44 命中区内用 UIImageView 钉在所属侧外缘（勿靠 contentHorizontalAlignment，iOS 26/27 易仍居中）
 - 纯文字：宽度=文案宽，外缘贴容器外缘；勿撑满 44 再对齐
 - 按钮用 UIButtonTypeCustom；禁止 ±12 外拉（4 只属于大图沉浸栏）
 */
static const CGFloat kRAProxySideInset = 16.0;
static const CGFloat kRAProxyBarButtonSpacing = 8.0;
static const CGFloat kRAProxyBarButtonSide = 44.0;

static const void *kRAProxyTitlePlaceholderKey = &kRAProxyTitlePlaceholderKey;
static const void *kRAProxyObservedItemBoxKey = &kRAProxyObservedItemBoxKey;

@interface RANavigationProxyBarWeakBox : NSObject
@property (nonatomic, weak) RANavigationProxyBar *bar;
@end

@implementation RANavigationProxyBarWeakBox
@end

@interface RANavigationProxyBar ()
@property (nonatomic, strong) UIView *backgroundView;
@property (nonatomic, strong, nullable) UIVisualEffectView *glassEffectView;
@property (nonatomic, strong, nullable) UIColor *solidBackgroundColor;
@property (nonatomic, strong) UIView *contentRow;
@property (nonatomic, strong) UIView *leftContainer;
@property (nonatomic, strong) UIView *rightContainer;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *hostedTitleView;
@property (nonatomic, weak) UINavigationItem *hostedNavigationItem;
@property (nonatomic, weak) UIViewController *boundViewController;
@property (nonatomic, weak) UINavigationController *boundNavigationController;
@property (nonatomic, assign) CGFloat ra_lastAppliedTrailingSafe;
@property (nonatomic, assign) CGFloat ra_lastAppliedLeadingSafe;
@property (nonatomic, weak) id lastBackTarget;
@property (nonatomic, assign) SEL lastBackAction;
@property (nonatomic, assign) BOOL lastCanGoBack;
@property (nonatomic, assign) BOOL isApplyingNavigationItem;
@property (nonatomic, assign) BOOL pendingItemSync;
@property (nonatomic, strong) NSMutableArray<UIView *> *leftButtonViews;
@property (nonatomic, strong) NSMutableArray<UIView *> *rightButtonViews;
/// 上次镜像指纹；相同则跳过清容器重建，减轻连点卡顿。
@property (nonatomic, copy) NSString *ra_lastAppliedItemFingerprint;
- (void)ra_handleObservedNavigationItemChanged:(UINavigationItem *)item;
@end

#pragma mark - UINavigationItem auto-sync

static void RAProxySwizzleNavigationItemMethod(Class cls, SEL originalSelector, SEL swizzledSelector)
{
    Method originalMethod = class_getInstanceMethod(cls, originalSelector);
    Method swizzledMethod = class_getInstanceMethod(cls, swizzledSelector);
    if (!originalMethod || !swizzledMethod) {
        return;
    }
    BOOL didAdd = class_addMethod(cls,
                                  originalSelector,
                                  method_getImplementation(swizzledMethod),
                                  method_getTypeEncoding(swizzledMethod));
    if (didAdd) {
        class_replaceMethod(cls,
                            swizzledSelector,
                            method_getImplementation(originalMethod),
                            method_getTypeEncoding(originalMethod));
    } else {
        method_exchangeImplementations(originalMethod, swizzledMethod);
    }
}

@implementation UINavigationItem (RANavigationProxyAutoSync)

+ (void)load
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        Class cls = [UINavigationItem class];
        RAProxySwizzleNavigationItemMethod(cls, @selector(setTitle:), @selector(ra_proxy_setTitle:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setTitleView:), @selector(ra_proxy_setTitleView:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setLeftBarButtonItem:animated:), @selector(ra_proxy_setLeftBarButtonItem:animated:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setLeftBarButtonItems:animated:), @selector(ra_proxy_setLeftBarButtonItems:animated:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setRightBarButtonItem:animated:), @selector(ra_proxy_setRightBarButtonItem:animated:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setRightBarButtonItems:animated:), @selector(ra_proxy_setRightBarButtonItems:animated:));
        RAProxySwizzleNavigationItemMethod(cls, @selector(setHidesBackButton:animated:), @selector(ra_proxy_setHidesBackButton:animated:));
    });
}

- (void)ra_proxy_notifyBoundBarIfNeeded
{
    if (![NSThread isMainThread]) {
        return;
    }
    RANavigationProxyBarWeakBox *box = objc_getAssociatedObject(self, kRAProxyObservedItemBoxKey);
    RANavigationProxyBar *bar = box.bar;
    if (!bar || bar.isApplyingNavigationItem) {
        return;
    }
    [bar ra_handleObservedNavigationItemChanged:self];
}

- (void)ra_proxy_setTitle:(NSString *)title
{
    [self ra_proxy_setTitle:title];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setTitleView:(UIView *)titleView
{
    [self ra_proxy_setTitleView:titleView];
    if ([RANavigationProxyBar ra_isPlaceholderTitleView:titleView]) {
        return;
    }
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setLeftBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)animated
{
    [self ra_proxy_setLeftBarButtonItem:item animated:animated];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setLeftBarButtonItems:(NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated
{
    [self ra_proxy_setLeftBarButtonItems:items animated:animated];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setRightBarButtonItem:(UIBarButtonItem *)item animated:(BOOL)animated
{
    [self ra_proxy_setRightBarButtonItem:item animated:animated];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setRightBarButtonItems:(NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated
{
    [self ra_proxy_setRightBarButtonItems:items animated:animated];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

- (void)ra_proxy_setHidesBackButton:(BOOL)hidesBackButton animated:(BOOL)animated
{
    [self ra_proxy_setHidesBackButton:hidesBackButton animated:animated];
    [self ra_proxy_notifyBoundBarIfNeeded];
}

@end

#pragma mark - RANavigationProxyBar

@implementation RANavigationProxyBar

+ (BOOL)ra_isPlaceholderTitleView:(UIView *)view
{
    if (!view) {
        return NO;
    }
    return [objc_getAssociatedObject(view, kRAProxyTitlePlaceholderKey) boolValue];
}

- (CGFloat)barHeight
{
    return [self ra_resolvedStatusBarHeight] + [self ra_resolvedContentRowHeight];
}

- (CGFloat)maxMinimizedAmount
{
    return [self ra_resolvedContentRowHeight];
}

- (void)setMinimizedAmount:(CGFloat)minimizedAmount
{
    CGFloat maxAmount = self.maxMinimizedAmount;
    CGFloat clamped = MAX(0.0, MIN(minimizedAmount, maxAmount));
    if (fabs(_minimizedAmount - clamped) < 0.01) {
        return;
    }
    _minimizedAmount = clamped;
    self.alpha = maxAmount > 0.0 ? 1.0 - clamped / maxAmount : 1.0;
    [self ra_relayoutIfHosted];
}

- (void)ra_setBarBackgroundColor:(UIColor *)color
{
    self.solidBackgroundColor = color ?: [UIColor whiteColor];
    [self ra_refreshChromeMaterial];
}

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        [self ra_commonInit];
        if (CGRectIsEmpty(frame)) {
            CGFloat width = CGRectGetWidth(UIScreen.mainScreen.bounds);
            self.frame = CGRectMake(0, 0, width, self.barHeight);
        }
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

- (void)ra_commonInit
{
    _heightStrategy = RANavigationHeightStrategyStatusPlus44;
    _customContentHeight = kRAProxyContentRowHeight;
    _liquidGlassMode = RANavigationLiquidGlassModeDisabled;
    self.hidden = YES;
    self.backgroundColor = UIColor.clearColor;
    self.userInteractionEnabled = YES;
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    // 搜索条相对全宽 title 槽有 -28/-16 外探（升级前几何），不能裁掉。
    self.clipsToBounds = NO;
    _leftButtonViews = [NSMutableArray array];
    _rightButtonViews = [NSMutableArray array];

    _backgroundView = [[UIView alloc] initWithFrame:self.bounds];
    _backgroundView.backgroundColor = UIColor.whiteColor;
    _backgroundView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _backgroundView.userInteractionEnabled = NO;
    [self addSubview:_backgroundView];

    _contentRow = [[UIView alloc] initWithFrame:CGRectMake(0, [self ra_resolvedStatusBarHeight], CGRectGetWidth(self.bounds), [self ra_resolvedContentRowHeight])];
    _contentRow.backgroundColor = UIColor.whiteColor;
    _contentRow.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [self addSubview:_contentRow];

    // 标题在下，左右按钮在上，避免标题层挡住点击。
    _titleLabel = [[UILabel alloc] init];
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    _titleLabel.font = appearance.titleFont;
    _titleLabel.textColor = appearance.titleColor;
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
    [_contentRow addSubview:_titleLabel];

    _leftContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _leftContainer.clipsToBounds = NO;
    [_contentRow addSubview:_leftContainer];

    _rightContainer = [[UIView alloc] initWithFrame:CGRectZero];
    _rightContainer.clipsToBounds = NO;
    [_contentRow addSubview:_rightContainer];
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event
{
    if (self.hidden || self.alpha < 0.01 || !self.userInteractionEnabled) {
        return nil;
    }
    // 优先让搜索接到点击（它在左右钮之下，且可能略高出内容行）。
    if (self.hostedTitleView && !self.hostedTitleView.hidden) {
        CGPoint p = [self.hostedTitleView convertPoint:point fromView:self];
        UIView *hit = [self.hostedTitleView hitTest:p withEvent:event];
        if (hit) {
            // 落在左右按钮上时仍交给按钮。
            CGPoint inLeft = [self.leftContainer convertPoint:point fromView:self];
            CGPoint inRight = [self.rightContainer convertPoint:point fromView:self];
            if (CGRectContainsPoint(self.leftContainer.bounds, inLeft)) {
                UIView *leftHit = [self.leftContainer hitTest:inLeft withEvent:event];
                if (leftHit) {
                    return leftHit;
                }
            }
            if (CGRectContainsPoint(self.rightContainer.bounds, inRight)) {
                UIView *rightHit = [self.rightContainer hitTest:inRight withEvent:event];
                if (rightHit) {
                    return rightHit;
                }
            }
            return hit;
        }
    }
    return [super hitTest:point withEvent:event];
}

- (void)layoutSubviews
{
    [super layoutSubviews];

    CGFloat width = CGRectGetWidth(self.bounds);
    self.backgroundView.frame = self.bounds;
    if (self.glassEffectView) {
        self.glassEffectView.frame = self.bounds;
    }
    self.contentRow.frame = CGRectMake(0, [self ra_resolvedStatusBarHeight], width, [self ra_resolvedContentRowHeight]);

    CGFloat rowWidth = CGRectGetWidth(self.contentRow.bounds);
    if (rowWidth < 1.0) {
        rowWidth = width;
    }

    CGFloat leftWidth = [self ra_layoutButtons:self.leftButtonViews
                                    inContainer:self.leftContainer
                                       trailing:NO];
    CGFloat rightWidth = [self ra_layoutButtons:self.rightButtonViews
                                     inContainer:self.rightContainer
                                        trailing:YES];

    UIWindow *window = self.window ?: self.boundNavigationController.view.window;
    // Duo island width varies by fold posture (corner vs edge). Track live safe.right + margin.
    CGFloat leadingPad = kRAProxySideInset;
    CGFloat trailingPad = kRAProxySideInset;
    RANavigationBarChromeHorizontalInsets(window, &leadingPad, &trailingPad);
    UIEdgeInsets hostSafe = self.superview ? self.superview.safeAreaInsets : UIEdgeInsetsZero;
    CGFloat trailingSafe = MAX(RANavigationBarSideStatusTrailingSafeInset(window), hostSafe.right);
    CGFloat leadingSafe = MAX(window.safeAreaInsets.left, hostSafe.left);
    BOOL sideChrome = RANavigationBarHasSideStatusChrome(window) || (trailingSafe >= 40.0);
    leadingPad = MAX(leadingPad, leadingSafe);
    if (sideChrome) {
        CGFloat effectiveTrail = trailingSafe;
        // Unreported safe.right (time|wifi): never undercut the shared fallback (≈144+16).
        // Preferring a smaller last-published width left Push under the wider capsule.
        const CGFloat kDuoUnreportedIsland = 144.0;
        if (effectiveTrail < 40.0) {
            CGFloat sticky = self.ra_lastAppliedTrailingSafe >= 40.0
                ? self.ra_lastAppliedTrailingSafe
                : 0.0;
            effectiveTrail = MAX(sticky, kDuoUnreportedIsland);
        }
        // Always +16 for side chrome — Duo open/half-open windows are often w>h but system
        // UINavigationBar still uses safe.right+16 (not the landscape +4 shortcut).
        trailingPad = MAX(trailingPad, effectiveTrail + kRAProxySideInset);
    } else {
        trailingPad = MAX(trailingPad, trailingSafe);
    }
    if (trailingSafe >= 40.0) {
        self.ra_lastAppliedTrailingSafe = trailingSafe;
    }
    self.ra_lastAppliedLeadingSafe = leadingSafe;

    self.leftContainer.frame = CGRectMake(leadingPad, 0, leftWidth, [self ra_resolvedContentRowHeight]);
    self.rightContainer.frame = CGRectMake(rowWidth - rightWidth - trailingPad,
                                           0,
                                           rightWidth,
                                           [self ra_resolvedContentRowHeight]);

    // 系统 UINavigationBar：左右取较大一侧作对称边距 → 标题始终相对屏幕居中。
    CGFloat leftOccupied = leadingPad + leftWidth;
    CGFloat rightOccupied = trailingPad + rightWidth;
    CGFloat titleMargin = MAX(leftOccupied, rightOccupied);
    CGFloat titleWidth = MAX(0, rowWidth - titleMargin * 2.0);
    CGFloat titleX = titleMargin;

    if (self.hostedTitleView && self.hostedTitleView.superview == self.contentRow) {
        self.titleLabel.hidden = YES;
        BOOL isSearchHost = [self ra_hostedTitleViewLooksLikeSearchHost:self.hostedTitleView];
        if (isSearchHost) {
            // Full-width slot. Search title views lay out their field against the button containers.
            CGRect targetFrame = CGRectMake(0, 0, rowWidth, [self ra_resolvedContentRowHeight]);
            if (!CGRectEqualToRect(self.hostedTitleView.frame, targetFrame)) {
                self.hostedTitleView.frame = targetFrame;
            }
            self.hostedTitleView.userInteractionEnabled = YES;
            [self.hostedTitleView setNeedsLayout];
            [self.hostedTitleView layoutIfNeeded];
        } else {
            CGSize fit = [self.hostedTitleView sizeThatFits:CGSizeMake(titleWidth, [self ra_resolvedContentRowHeight])];
            fit.width = MIN(MAX(fit.width, 0), titleWidth);
            fit.height = MIN(MAX(fit.height, 0), [self ra_resolvedContentRowHeight]);
            CGFloat x = titleX + (titleWidth - fit.width) * 0.5;
            CGFloat y = ([self ra_resolvedContentRowHeight] - fit.height) * 0.5;
            self.hostedTitleView.frame = CGRectMake(x, y, fit.width, fit.height);
        }
    } else {
        self.titleLabel.hidden = NO;
        self.titleLabel.frame = CGRectMake(titleX, 0, titleWidth, [self ra_resolvedContentRowHeight]);
    }

    // 搜索需可点：先抬 title，再抬左右钮，避免钮容器盖住搜索，同时保证钮仍可点。
    if (self.hostedTitleView.superview == self.contentRow) {
        [self.contentRow bringSubviewToFront:self.hostedTitleView];
    }
    [self.contentRow bringSubviewToFront:self.leftContainer];
    [self.contentRow bringSubviewToFront:self.rightContainer];
}


- (CGFloat)ra_layoutButtons:(NSArray<UIView *> *)buttons
                 inContainer:(UIView *)container
                    trailing:(BOOL)trailing
{
    (void)container;
    if (buttons.count == 0) {
        return 0;
    }
    CGFloat total = 0;
    NSMutableArray<NSNumber *> *widths = [NSMutableArray arrayWithCapacity:buttons.count];
    for (UIView *view in buttons) {
        CGFloat w = [self ra_resolvedWidthForButtonView:view];
        [widths addObject:@(w)];
        total += w;
    }
    if (buttons.count > 1) {
        total += kRAProxyBarButtonSpacing * (CGFloat)(buttons.count - 1);
    }

    if (trailing) {
        CGFloat x = total;
        for (NSUInteger i = 0; i < buttons.count; i++) {
            CGFloat w = widths[i].doubleValue;
            x -= w;
            buttons[i].frame = CGRectMake(x, 0, w, [self ra_resolvedContentRowHeight]);
            if (i + 1 < buttons.count) {
                x -= kRAProxyBarButtonSpacing;
            }
        }
    } else {
        CGFloat x = 0;
        for (NSUInteger i = 0; i < buttons.count; i++) {
            CGFloat w = widths[i].doubleValue;
            buttons[i].frame = CGRectMake(x, 0, w, [self ra_resolvedContentRowHeight]);
            x += w + kRAProxyBarButtonSpacing;
        }
    }
    return total;
}

- (CGFloat)ra_resolvedWidthForButtonView:(UIView *)view
{
    CGFloat w = CGRectGetWidth(view.frame);
    if (w < 0.5) {
        w = CGRectGetWidth(view.bounds);
    }
    if (w < 0.5) {
        [view sizeToFit];
        w = CGRectGetWidth(view.bounds);
    }
    if (w < 0.5) {
        w = kRAProxyBarButtonSide;
    }
    return w;
}

- (BOOL)ra_hostedTitleViewLooksLikeSearchHost:(UIView *)host
{
    if (!host) {
        return NO;
    }
    NSString *name = NSStringFromClass(host.class);
    if ([name containsString:@"Search"]) {
        return YES;
    }
    for (UIView *sub in host.subviews) {
        if ([NSStringFromClass(sub.class) containsString:@"Search"]) {
            return YES;
        }
    }
    return NO;
}

#pragma mark - Binding & Auto-sync

- (void)ra_bindToViewController:(UIViewController *)vc
            navigationController:(UINavigationController *)nav
{
    self.boundViewController = vc;
    self.boundNavigationController = nav;
    if (!vc) {
        return;
    }
    UINavigationItem *item = vc.navigationItem;
    if (!item) {
        return;
    }
    RANavigationProxyBarWeakBox *existing = objc_getAssociatedObject(item, kRAProxyObservedItemBoxKey);
    if (existing.bar == self) {
        return;
    }
    RANavigationProxyBarWeakBox *box = [[RANavigationProxyBarWeakBox alloc] init];
    box.bar = self;
    objc_setAssociatedObject(item, kRAProxyObservedItemBoxKey, box, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)ra_handleObservedNavigationItemChanged:(UINavigationItem *)item
{
    UIViewController *vc = self.boundViewController;
    if (!vc || vc.navigationItem != item || self.hidden) {
        return;
    }
    // 正在交互式转场中不立即重建，避免干扰动画帧。
    if (self.boundNavigationController.transitionCoordinator.isInteractive) {
        return;
    }
    if (self.pendingItemSync) {
        return;
    }
    self.pendingItemSync = YES;
    // 合并同一帧内连续设置的 title / leftBarButtonItem / rightBarButtonItem，避免重复重建按钮。
    __weak typeof(self) weakSelf = self;
    __weak UINavigationItem *weakItem = item;
    dispatch_async(dispatch_get_main_queue(), ^{
        __strong typeof(weakSelf) self = weakSelf;
        __strong UINavigationItem *strongItem = weakItem;
        if (!self) {
            return;
        }
        self.pendingItemSync = NO;
        if (!strongItem || self.hidden || !self.boundViewController) {
            return;
        }
        UINavigationController *nav = self.boundNavigationController ?: self.boundViewController.navigationController;
        if (nav.transitionCoordinator.isInteractive) {
            return;
        }
        BOOL canGoBack = self.lastCanGoBack;
        if (nav) {
            NSUInteger idx = [nav.viewControllers indexOfObject:self.boundViewController];
            if (idx != NSNotFound) {
                canGoBack = (idx > 0);
            }
        }
        [UIView performWithoutAnimation:^{
            [self ra_applyNavigationItem:strongItem
                                canGoBack:canGoBack
                               backTarget:self.lastBackTarget
                               backAction:self.lastBackAction
                           transitionSafe:NO];
        }];
    });
}

#pragma mark - Layout in host / nav

- (void)ra_layoutInHostView:(UIView *)hostView
{
    if (!hostView) {
        return;
    }
    CGFloat width = CGRectGetWidth(hostView.bounds);
    if (width < 1.0) {
        width = UIScreen.mainScreen.bounds.size.width;
    }
    CGRect targetFrame = CGRectMake(0, -_minimizedAmount, width, self.barHeight);
    BOOL frameChanged = !CGRectEqualToRect(self.frame, targetFrame);
    if (frameChanged) {
        self.frame = targetFrame;
    }
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    if (self.superview != hostView) {
        [hostView addSubview:self];
    } else if (hostView.subviews.lastObject != self) {
        [hostView bringSubviewToFront:self];
    }
    // Always relayout button pads: Duo fold (fully/half open) can change trailing safe
    // inset without changing the bar frame, which used to leave Push under the side circle.
    UIEdgeInsets hostSafe = hostView.safeAreaInsets;
    UIEdgeInsets winSafe = (self.window ?: hostView.window).safeAreaInsets;
    CGFloat trailingSafe = MAX(hostSafe.right, winSafe.right);
    CGFloat leadingSafe = MAX(hostSafe.left, winSafe.left);
    BOOL safeChanged = fabs(trailingSafe - self.ra_lastAppliedTrailingSafe) > 0.5 ||
                       fabs(leadingSafe - self.ra_lastAppliedLeadingSafe) > 0.5;
    if (frameChanged || safeChanged) {
        [self setNeedsLayout];
        [self layoutIfNeeded];
    }
}

- (void)safeAreaInsetsDidChange
{
    [super safeAreaInsetsDidChange];
    [self setNeedsLayout];
}

- (void)ra_layoutInNavigationView:(UIView *)navView
{
    if (!navView) {
        return;
    }
    CGFloat width = CGRectGetWidth(navView.bounds);
    if (width < 1.0) {
        width = UIScreen.mainScreen.bounds.size.width;
    }
    CGRect targetFrame = CGRectMake(0, -_minimizedAmount, width, self.barHeight);
    BOOL frameChanged = !CGRectEqualToRect(self.frame, targetFrame);
    if (frameChanged) {
        self.frame = targetFrame;
    }
    self.autoresizingMask = UIViewAutoresizingFlexibleWidth;

    UIView *transitionView = [self ra_navigationTransitionViewInView:navView];
    if (transitionView) {
        NSUInteger transitionIndex = [navView.subviews indexOfObject:transitionView];
        NSUInteger selfIndex = (self.superview == navView) ? [navView.subviews indexOfObject:self] : NSNotFound;
        // 幂等：已在 transitionView 上方紧邻位置时不再重复 insertSubview，避免布局循环。
        if (selfIndex == NSNotFound || selfIndex < transitionIndex) {
            [navView insertSubview:self aboveSubview:transitionView];
        }
    } else if (self.superview != navView) {
        [navView addSubview:self];
    } else if (navView.subviews.lastObject != self) {
        [navView bringSubviewToFront:self];
    }
    if (frameChanged) {
        [self setNeedsLayout];
    }
}

- (nullable UIView *)ra_navigationTransitionViewInView:(UIView *)view
{
    for (UIView *subview in view.subviews) {
        if ([NSStringFromClass(subview.class) containsString:@"NavigationTransitionView"]) {
            return subview;
        }
    }
    return nil;
}

#pragma mark - Mirror navigation item

- (BOOL)ra_isPlaceholderView:(UIView *)view
{
    if (!view) {
        return NO;
    }
    if ([RANavigationProxyBar ra_isPlaceholderTitleView:view]) {
        return YES;
    }
    return (view.subviews.count == 0 &&
            CGRectGetWidth(view.bounds) < 1.0 &&
            CGRectGetHeight(view.bounds) < 1.0 &&
            self.hostedTitleView != nil);
}

- (NSString *)ra_fingerprintForNavigationItem:(UINavigationItem *)item canGoBack:(BOOL)canGoBack
{
    if (!item) {
        return @"";
    }
    NSArray<UIBarButtonItem *> *leftItems = item.leftBarButtonItems.count > 0
        ? item.leftBarButtonItems
        : (item.leftBarButtonItem ? @[ item.leftBarButtonItem ] : @[]);
    NSArray<UIBarButtonItem *> *rightItems = item.rightBarButtonItems.count > 0
        ? item.rightBarButtonItems
        : (item.rightBarButtonItem ? @[ item.rightBarButtonItem ] : @[]);
    UIView *titleView = item.titleView;
    if ([self ra_isPlaceholderView:titleView]) {
        titleView = self.hostedTitleView;
    }
    NSMutableString *fp = [NSMutableString stringWithFormat:@"%p|%@|%d|%d|tv:%p|",
                           item,
                           item.title ?: @"",
                           canGoBack ? 1 : 0,
                           item.hidesBackButton ? 1 : 0,
                           titleView];
    for (UIBarButtonItem *barItem in leftItems) {
        [fp appendFormat:@"L%p:%@:%p:%d|", barItem, barItem.title ?: @"", barItem.image, barItem.enabled ? 1 : 0];
    }
    for (UIBarButtonItem *barItem in rightItems) {
        [fp appendFormat:@"R%p:%@:%p:%d|", barItem, barItem.title ?: @"", barItem.image, barItem.enabled ? 1 : 0];
    }
    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    UIFont *titleFont = appearance.titleFont;
    [fp appendFormat:@"style:%@|%@|%@|%@|%g|",
     appearance.backgroundColor,
     appearance.titleColor,
     appearance.tintColor,
     titleFont.fontName ?: @"",
     titleFont.pointSize];
    return fp;
}

- (void)ra_applyNavigationItem:(UINavigationItem *)item
                      canGoBack:(BOOL)canGoBack
                     backTarget:(id)backTarget
                     backAction:(SEL)backAction
{
    [self ra_applyNavigationItem:item
                        canGoBack:canGoBack
                       backTarget:backTarget
                       backAction:backAction
                   transitionSafe:NO];
}

- (void)ra_applyNavigationItem:(UINavigationItem *)item
                      canGoBack:(BOOL)canGoBack
                     backTarget:(id)backTarget
                     backAction:(SEL)backAction
                 transitionSafe:(BOOL)transitionSafe
{
    self.lastCanGoBack = canGoBack;
    if (backTarget) {
        self.lastBackTarget = backTarget;
    }
    if (backAction) {
        self.lastBackAction = backAction;
    }

    self.isApplyingNavigationItem = YES;
    [CATransaction begin];
    [CATransaction setDisableActions:YES];

    if (!item) {
        [self ra_clearButtonContainers];
        if (!transitionSafe) {
            [self ra_clearHostedTitleViewRestoringNavigationItem:YES];
        } else if (self.hostedTitleView) {
            self.hostedTitleView.hidden = YES;
        }
        self.titleLabel.text = nil;
        self.titleLabel.hidden = NO;
        self.ra_lastAppliedItemFingerprint = @"";
        [self setNeedsLayout];
        [self layoutIfNeeded];
        [CATransaction commit];
        self.isApplyingNavigationItem = NO;
        return;
    }

    NSString *fingerprint = [self ra_fingerprintForNavigationItem:item canGoBack:canGoBack];
    fingerprint = [fingerprint stringByAppendingFormat:@"|safe:%d|glass:%ld",
                   transitionSafe ? 1 : 0,
                   (long)self.liquidGlassMode];
    if (self.ra_lastAppliedItemFingerprint.length > 0 &&
        [self.ra_lastAppliedItemFingerprint isEqualToString:fingerprint] &&
        self.hostedNavigationItem == item) {
        self.leftContainer.userInteractionEnabled = YES;
        self.rightContainer.userInteractionEnabled = YES;
        [CATransaction commit];
        self.isApplyingNavigationItem = NO;
        return;
    }

    RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
    self.titleLabel.font = appearance.titleFont;
    self.titleLabel.textColor = appearance.titleColor;

    [self ra_clearButtonContainers];

    BOOL keepHostedTitleForDestination = NO;
    if (!transitionSafe) {
        if (self.hostedNavigationItem != item) {
            [self ra_clearHostedTitleViewRestoringNavigationItem:YES];
        }
    } else if (self.hostedTitleView) {
        if (self.hostedNavigationItem == item) {
            keepHostedTitleForDestination = YES;
            self.hostedTitleView.hidden = NO;
        } else {
            self.hostedTitleView.hidden = YES;
        }
    }

    NSArray<UIBarButtonItem *> *leftItems = item.leftBarButtonItems.count > 0
        ? item.leftBarButtonItems
        : (item.leftBarButtonItem ? @[ item.leftBarButtonItem ] : @[]);
    NSArray<UIBarButtonItem *> *rightItems = item.rightBarButtonItems.count > 0
        ? item.rightBarButtonItems
        : (item.rightBarButtonItem ? @[ item.rightBarButtonItem ] : @[]);

    for (UIBarButtonItem *barItem in leftItems) {
        UIView *view = [self ra_buttonViewBuiltFromBarButtonItem:barItem leading:YES];
        if (view) {
            [self ra_addButtonView:view toContainer:self.leftContainer list:self.leftButtonViews];
        }
    }

    if (self.leftButtonViews.count == 0 && canGoBack && !item.hidesBackButton) {
        UIButton *backButton = [self ra_defaultBackButtonWithTarget:backTarget action:backAction];
        [self ra_addButtonView:backButton toContainer:self.leftContainer list:self.leftButtonViews];
    }

    for (UIBarButtonItem *barItem in rightItems) {
        UIView *view = [self ra_buttonViewBuiltFromBarButtonItem:barItem leading:NO];
        if (view) {
            [self ra_addButtonView:view toContainer:self.rightContainer list:self.rightButtonViews];
        }
    }

    UIView *titleView = item.titleView;
    if ([self ra_isPlaceholderView:titleView]) {
        titleView = self.hostedTitleView;
    }

    if (transitionSafe) {
        if (keepHostedTitleForDestination && self.hostedTitleView) {
            self.titleLabel.text = nil;
            self.titleLabel.hidden = YES;
            self.hostedTitleView.hidden = NO;
        } else {
            self.titleLabel.text = item.title ?: @"";
            self.titleLabel.hidden = NO;
            if (!self.hostedTitleView) {
                self.hostedNavigationItem = item;
            }
        }
    } else if (titleView) {
        if (self.hostedTitleView && self.hostedTitleView != titleView) {
            [self ra_clearHostedTitleViewRestoringNavigationItem:NO];
        }
        if (titleView.superview && titleView.superview != self.contentRow) {
            [titleView removeFromSuperview];
        }
        titleView.hidden = NO;
        self.titleLabel.text = nil;
        self.titleLabel.hidden = YES;
        self.hostedTitleView = titleView;
        self.hostedNavigationItem = item;
        if (titleView.superview != self.contentRow) {
            [self.contentRow insertSubview:titleView belowSubview:self.leftContainer];
        }
        if (item.titleView == titleView) {
            UIView *placeholder = [[UIView alloc] initWithFrame:CGRectZero];
            placeholder.userInteractionEnabled = NO;
            objc_setAssociatedObject(placeholder, kRAProxyTitlePlaceholderKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            item.titleView = placeholder;
        }
    } else {
        [self ra_clearHostedTitleViewRestoringNavigationItem:NO];
        self.titleLabel.text = item.title ?: @"";
        self.titleLabel.hidden = NO;
        self.hostedNavigationItem = item;
    }

    self.leftContainer.userInteractionEnabled = YES;
    self.rightContainer.userInteractionEnabled = YES;
    self.contentRow.userInteractionEnabled = YES;
    self.userInteractionEnabled = YES;
    self.ra_lastAppliedItemFingerprint = fingerprint;

    [self setNeedsLayout];
    [self layoutIfNeeded];
    [CATransaction commit];
    self.isApplyingNavigationItem = NO;
}

#pragma mark - Helpers

- (void)ra_clearHostedTitleViewRestoringNavigationItem:(BOOL)restore
{
    UIView *hosted = self.hostedTitleView;
    UINavigationItem *item = self.hostedNavigationItem;
    if (hosted) {
        [hosted endEditing:YES];
        if (hosted.superview == self || hosted.superview == self.contentRow) {
            [hosted removeFromSuperview];
        }
        if (restore && item) {
            UIView *current = item.titleView;
            BOOL currentIsPlaceholder = [self ra_isPlaceholderView:current];
            if (current == nil || currentIsPlaceholder || current == hosted) {
                BOOL prevApplying = self.isApplyingNavigationItem;
                self.isApplyingNavigationItem = YES;
                item.titleView = hosted;
                self.isApplyingNavigationItem = prevApplying;
            }
        }
    }
    self.hostedTitleView = nil;
    self.hostedNavigationItem = nil;
}

- (void)ra_detachHostedTitleViewForOwnedChrome
{
    [self endEditing:YES];
    [self ra_clearHostedTitleViewRestoringNavigationItem:YES];
}

- (void)ra_clearButtonContainers
{
    for (UIView *view in self.leftButtonViews) {
        [view removeFromSuperview];
    }
    for (UIView *view in self.rightButtonViews) {
        [view removeFromSuperview];
    }
    [self.leftButtonViews removeAllObjects];
    [self.rightButtonViews removeAllObjects];
}

- (void)ra_addButtonView:(UIView *)view
              toContainer:(UIView *)container
                     list:(NSMutableArray<UIView *> *)list
{
    if (!view || !container || !list) {
        return;
    }
    CGFloat w = [self ra_resolvedWidthForButtonView:view];
    view.translatesAutoresizingMaskIntoConstraints = YES;
    view.autoresizingMask = UIViewAutoresizingNone;
    view.frame = CGRectMake(0, 0, w, [self ra_resolvedContentRowHeight]);
    view.userInteractionEnabled = YES;
    [container addSubview:view];
    [list addObject:view];
}

- (nullable UIButtonConfiguration *)ra_liquidGlassButtonConfiguration
{
    if (![self ra_wantsLiquidGlassMaterial]) {
        return nil;
    }
#if RANAV_HAS_IOS26_SDK
    if (@available(iOS 26.0, *)) {
        // Match system navigation chrome: capsule glass control, not a flat custom hit target.
        UIButtonConfiguration *config = [UIButtonConfiguration glassButtonConfiguration];
        config.buttonSize = UIButtonConfigurationSizeSmall;
        config.cornerStyle = UIButtonConfigurationCornerStyleCapsule;
        return config;
    }
#endif
    return nil;
}

- (UIButton *)ra_makeProxyBarButtonLeading:(BOOL)leading tintColor:(UIColor *)tint
{
    UIColor *resolvedTint = tint ?: RANavigationBarTextColor();
    UIButtonConfiguration *glass = [self ra_liquidGlassButtonConfiguration];
    if (glass) {
        glass.baseForegroundColor = resolvedTint;
        UIButton *button = [UIButton buttonWithConfiguration:glass primaryAction:nil];
        button.tintColor = resolvedTint;
        return button;
    }

    // Flat mode: UIButtonTypeCustom avoids system Liquid Glass insets / recentering.
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.tintColor = resolvedTint;
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    button.adjustsImageWhenHighlighted = YES;
    button.contentHorizontalAlignment = leading
        ? UIControlContentHorizontalAlignmentLeft
        : UIControlContentHorizontalAlignmentRight;
    button.contentEdgeInsets = UIEdgeInsetsZero;
    button.imageEdgeInsets = UIEdgeInsetsZero;
    button.titleEdgeInsets = UIEdgeInsetsZero;
#pragma clang diagnostic pop
    return button;
}

- (UIButton *)ra_imageOnlyButtonWithImage:(UIImage *)image
                                   leading:(BOOL)leading
                                 tintColor:(UIColor *)tint
{
    UIColor *resolvedTint = tint ?: RANavigationBarTextColor();
    UIButtonConfiguration *glass = [self ra_liquidGlassButtonConfiguration];
    if (glass) {
        UIImage *templateImage = image;
        if (image.renderingMode != UIImageRenderingModeAlwaysOriginal) {
            templateImage = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }
        glass.image = templateImage;
        glass.baseForegroundColor = resolvedTint;
        UIButton *button = [UIButton buttonWithConfiguration:glass primaryAction:nil];
        button.tintColor = resolvedTint;
        CGFloat side = MAX(kRAProxyBarButtonSide, [self ra_resolvedContentRowHeight]);
        button.frame = CGRectMake(0, 0, side, [self ra_resolvedContentRowHeight]);
        return button;
    }

    UIButton *button = [self ra_makeProxyBarButtonLeading:leading tintColor:resolvedTint];
    button.frame = CGRectMake(0, 0, kRAProxyBarButtonSide, [self ra_resolvedContentRowHeight]);

    UIImageView *icon = [[UIImageView alloc] initWithImage:image];
    icon.userInteractionEnabled = NO;
    icon.contentMode = UIViewContentModeScaleAspectFit;
    if (image.renderingMode == UIImageRenderingModeAlwaysTemplate) {
        icon.tintColor = resolvedTint;
    }
    CGFloat iw = image.size.width > 0.5 ? image.size.width : 24.0;
    CGFloat ih = image.size.height > 0.5 ? image.size.height : 24.0;
    iw = MIN(iw, 28.0);
    ih = MIN(ih, 28.0);
    CGFloat y = ([self ra_resolvedContentRowHeight] - ih) * 0.5;
    CGFloat x = leading ? 0.0 : (kRAProxyBarButtonSide - iw);
    icon.frame = CGRectMake(x, y, iw, ih);
    [button addSubview:icon];
    return button;
}

- (UIButton *)ra_defaultBackButtonWithTarget:(id)target action:(SEL)action
{
    UIImage *image = RANavigationBarBackImage();
    UIButton *button = [self ra_imageOnlyButtonWithImage:image leading:YES tintColor:RANavigationBarTextColor()];
    if (target && action) {
        [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    }
    return button;
}

- (void)ra_extractTarget:(id *)outTarget
                   action:(SEL *)outAction
               fromButton:(UIButton *)src
{
    if (!src || !outTarget || !outAction || *outTarget) {
        return;
    }
    for (id t in src.allTargets) {
        NSArray<NSString *> *names = [src actionsForTarget:t forControlEvent:UIControlEventTouchUpInside];
        if (names.count > 0) {
            *outTarget = t;
            *outAction = NSSelectorFromString(names.firstObject);
            return;
        }
    }
}

/// 只读 item 的 image/title/target 新建按钮；customView 仅作外观备份，绝不挂原视图。
- (nullable UIView *)ra_buttonViewBuiltFromBarButtonItem:(UIBarButtonItem *)item
                                                 leading:(BOOL)leading
{
    if (!item) {
        return nil;
    }
    UIColor *tint = item.tintColor ?: RANavigationBarTextColor();
    UIImage *image = item.image;
    NSString *title = item.title;
    UIFont *titleFont = [UIFont systemFontOfSize:14];
    UIColor *titleColor = tint;
    id target = item.target;
    SEL action = item.action;
    BOOL imageOnRight = NO;
    UIButton *sourceButton = nil;

    if ([item.customView isKindOfClass:[UIButton class]]) {
        sourceButton = (UIButton *)item.customView;
    } else if (item.customView.subviews.count == 1 &&
               [item.customView.subviews.firstObject isKindOfClass:[UIButton class]]) {
        sourceButton = (UIButton *)item.customView.subviews.firstObject;
    }
    if (sourceButton) {
        if (!image) {
            image = sourceButton.currentImage;
        }
        if (title.length == 0) {
            title = sourceButton.currentTitle;
        }
        if (sourceButton.titleLabel.font) {
            titleFont = sourceButton.titleLabel.font;
        }
        UIColor *srcTitleColor = [sourceButton titleColorForState:UIControlStateNormal];
        if (srcTitleColor) {
            titleColor = srcTitleColor;
        }
        // 交易记录等：标题在左、箭头在右。
        if (image && title.length > 0) {
            imageOnRight = YES;
        }
        [self ra_extractTarget:&target action:&action fromButton:sourceButton];
    }

    if (!image && title.length == 0) {
        return nil;
    }

    UIButton *button = nil;
    UIButtonConfiguration *glass = [self ra_liquidGlassButtonConfiguration];
    if (image && title.length == 0) {
        // navi_close / 返回等：图标外缘 = 屏边 16（flat）；Liquid 时用 glass capsule。
        button = [self ra_imageOnlyButtonWithImage:image leading:leading tintColor:tint];
    } else if (glass) {
        if (image) {
            UIImage *templateImage = image;
            if (image.renderingMode != UIImageRenderingModeAlwaysOriginal) {
                templateImage = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            }
            glass.image = templateImage;
        }
        if (title.length > 0) {
            glass.title = title;
            glass.titleTextAttributesTransformer = ^NSDictionary<NSAttributedStringKey, id> *(NSDictionary<NSAttributedStringKey, id> *incoming) {
                NSMutableDictionary *attrs = incoming ? [incoming mutableCopy] : [NSMutableDictionary dictionary];
                attrs[NSFontAttributeName] = titleFont;
                return attrs;
            };
        }
        glass.baseForegroundColor = titleColor ?: tint;
        if (image && title.length > 0 && imageOnRight) {
            glass.imagePlacement = NSDirectionalRectEdgeTrailing;
            glass.imagePadding = 1.0;
        }
        button = [UIButton buttonWithConfiguration:glass primaryAction:nil];
        button.tintColor = tint;
        [button sizeToFit];
        CGFloat minW = (title.length > 0 && !image) ? ceil(MAX(CGRectGetWidth(button.bounds), 1.0)) : kRAProxyBarButtonSide;
        CGFloat w = MAX(minW, CGRectGetWidth(button.bounds));
        button.frame = CGRectMake(0, 0, w, [self ra_resolvedContentRowHeight]);
    } else {
        button = [self ra_makeProxyBarButtonLeading:leading tintColor:tint];
        if (image) {
            [button setImage:image forState:UIControlStateNormal];
        }
        if (title.length > 0) {
            [button setTitle:title forState:UIControlStateNormal];
            button.titleLabel.font = titleFont;
            [button setTitleColor:titleColor forState:UIControlStateNormal];
            [button setTitleColor:titleColor forState:UIControlStateHighlighted];
        }

        if (image && title.length > 0) {
            [button sizeToFit];
            CGFloat w = MAX(kRAProxyBarButtonSide, CGRectGetWidth(button.bounds) + 12.0);
            button.frame = CGRectMake(0, 0, w, [self ra_resolvedContentRowHeight]);
            if (imageOnRight) {
                [self ra_placeImageToTheRightOfTitleOnButton:button spacing:1.0];
            }
        } else {
            // 纯文字（保存等）：宽度=文案宽，外缘贴容器外缘（屏边 16），勿再撑到 44 留空。
            [button sizeToFit];
            CGFloat textW = ceil(MAX(CGRectGetWidth(button.bounds), 1.0));
            button.frame = CGRectMake(0, 0, textW, [self ra_resolvedContentRowHeight]);
        }
    }

    button.enabled = item.enabled;
    if (target && action) {
        [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    }
    return button;
}


- (CGFloat)ra_resolvedStatusBarHeight
{
    // Prefer top safe inset (not statusBarFrame). On Duo, window.safeTop is often 0 while
    // the system bar still sits at y≈24 — TopSafeInset handles that via side-status floor.
    UIWindow *window = self.window;
    if (!window) {
        for (UIView *view = self.superview; view; view = view.superview) {
            if (view.window) {
                window = view.window;
                break;
            }
        }
    }
    if (!window) {
        window = self.boundNavigationController.view.window;
    }
    if (window) {
        // Always consult TopSafeInset when we have a window. Duo must not fall through to
        // the ~2pt statusBarFrame strip (that path used to report statusFloor=2 vs system 24).
        return RANavigationBarTopSafeInset(window, self.boundNavigationController);
    }
    CGFloat height = RANavigationBarStatusBarHeight();
    return height > 0.0 ? height : 20.0;
}

- (CGFloat)ra_resolvedContentRowHeight
{
    CGFloat systemBar = 0.0;
    UINavigationBar *navigationBar = self.boundNavigationController.navigationBar;
    if (navigationBar) {
        systemBar = CGRectGetHeight(navigationBar.bounds);
        if (systemBar < 1.0) {
            systemBar = CGRectGetHeight(navigationBar.frame);
        }
    }
    return RANavigationContentRowHeight(self.heightStrategy, self.customContentHeight, systemBar);
}

- (void)setHeightStrategy:(RANavigationHeightStrategy)heightStrategy
{
    if (_heightStrategy == heightStrategy) {
        return;
    }
    _heightStrategy = heightStrategy;
    [self ra_relayoutIfHosted];
}

- (void)setCustomContentHeight:(CGFloat)customContentHeight
{
    if (fabs(_customContentHeight - customContentHeight) < 0.5) {
        return;
    }
    _customContentHeight = customContentHeight;
    [self ra_relayoutIfHosted];
}

- (void)setLiquidGlassMode:(RANavigationLiquidGlassMode)liquidGlassMode
{
    if (_liquidGlassMode == liquidGlassMode) {
        return;
    }
    _liquidGlassMode = liquidGlassMode;
    self.ra_lastAppliedItemFingerprint = nil;
    [self ra_refreshChromeMaterial];
    if (self.boundViewController.navigationItem) {
        [self ra_applyNavigationItem:self.boundViewController.navigationItem
                           canGoBack:self.lastCanGoBack
                          backTarget:self.lastBackTarget
                          backAction:self.lastBackAction
                      transitionSafe:NO];
    }
    [self ra_relayoutIfHosted];
}

- (BOOL)ra_wantsLiquidGlassMaterial
{
    return RANavigationLiquidGlassModeIsActive(self.liquidGlassMode);
}

- (void)ra_ensureGlassEffectView
{
    if (self.glassEffectView) {
        return;
    }
    UIVisualEffect *effect = nil;
#if RANAV_HAS_IOS26_SDK
    if (@available(iOS 26.0, *)) {
        // Clear bar glass so capsule button glass stays visible (system nav chrome pattern).
        UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
        glass.interactive = NO;
        effect = glass;
    }
#endif
    if (!effect) {
        effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
    }
    UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:effect];
    effectView.userInteractionEnabled = NO;
    effectView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    effectView.frame = self.bounds;
    effectView.clipsToBounds = YES;
    [self insertSubview:effectView aboveSubview:self.backgroundView];
    self.glassEffectView = effectView;
}

- (void)ra_refreshChromeMaterial
{
    UIColor *solid = self.solidBackgroundColor ?: [UIColor whiteColor];
    BOOL wantsGlass = [self ra_wantsLiquidGlassMaterial];
    self.backgroundColor = UIColor.clearColor;
    if (wantsGlass) {
        [self ra_ensureGlassEffectView];
        self.glassEffectView.hidden = NO;
        self.glassEffectView.frame = self.bounds;
        self.backgroundView.backgroundColor = UIColor.clearColor;
        self.backgroundView.hidden = YES;
        self.contentRow.backgroundColor = UIColor.clearColor;
#if RANAV_HAS_IOS26_SDK
        if (@available(iOS 26.0, *)) {
            UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
            glass.interactive = NO;
            CGFloat alpha = CGColorGetAlpha(solid.CGColor);
            if (alpha >= 0.01) {
                glass.tintColor = [solid colorWithAlphaComponent:0.18];
            }
            self.glassEffectView.effect = glass;
        }
#endif
    } else {
        self.glassEffectView.hidden = YES;
        self.backgroundView.hidden = NO;
        self.backgroundView.backgroundColor = solid;
        self.contentRow.backgroundColor = solid;
    }
}

- (void)ra_relayoutIfHosted
{
    UIView *host = self.superview;
    if (!host) {
        return;
    }
    if ([self ra_navigationTransitionViewInView:host]) {
        [self ra_layoutInNavigationView:host];
    } else {
        [self ra_layoutInHostView:host];
    }
}

- (void)ra_placeImageToTheRightOfTitleOnButton:(UIButton *)button spacing:(CGFloat)space
{
    if (!button) {
        return;
    }
    [button layoutIfNeeded];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    CGFloat imageWidth = CGRectGetWidth(button.imageView.bounds);
    CGFloat labelWidth = button.titleLabel.intrinsicContentSize.width;
    button.imageEdgeInsets = UIEdgeInsetsMake(0, labelWidth + space / 2.0, 0, -labelWidth - space / 2.0);
    button.titleEdgeInsets = UIEdgeInsetsMake(0, -imageWidth - space / 2.0, 0, imageWidth + space / 2.0);
#pragma clang diagnostic pop
}

@end
