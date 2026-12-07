//
//  RANavigationProxyBar.m
//  RANavigationBar
//
//  纯 frame 布局（不用 UIStackView）。标题按系统栏规则：左右取较大占位作对称边距，保证视觉居中。
//  按钮只根据 UIBarButtonItem 的 image/title/target 重建，绝不挪走 customView。
//

#import "RANavigationProxyBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import "UIViewController+RANavigationBar.h"
#import "RANavigationBarUtilities.h"
#import "RANavigationBarAppearance.h"
#import "RANavigationBarSlotProviding.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static const CGFloat kRAProxyContentRowHeight = 44.0;
/*
 代理栏对齐「升级前」不透明系统栏：
 - 侧边 inset = 16（容器外缘距屏幕两侧）
 - 纯图标：44 命中区内用 UIImageView 钉在所属侧外缘（勿靠 contentHorizontalAlignment，iOS 26/27 易仍居中）
 - 纯文字：宽度=文案宽，外缘贴容器外缘；勿撑满 44 再对齐
 - 按钮用 UIButtonTypeCustom；禁止 ±12 外拉（4 只属于大图沉浸栏）

 Liquid Glass（对齐系统 _UINavigationBarPlatterView）：
 - platter 高 44、内边距 4；item 高 36、间距 16；图标左右 inset 7
 - item 宽 = imageWidth + 14（随 SF Symbol 变化，不是固定 44）
 - symbol：body + large + medium
 */
static const CGFloat kRAProxySideInset = 16.0;
static const CGFloat kRAProxyBarButtonSpacing = 8.0;
static const CGFloat kRAProxyBarButtonSide = 44.0;
static const CGFloat kRAProxyGlassPlatterHeight = 44.0;
static const CGFloat kRAProxyGlassPlatterPadding = 4.0;
static const CGFloat kRAProxyGlassItemHeight = 36.0;
static const CGFloat kRAProxyGlassItemSpacing = 16.0;
static const CGFloat kRAProxyGlassIconInset = 7.0;

static const void *kRAProxyTitlePlaceholderKey = &kRAProxyTitlePlaceholderKey;
static const void *kRAProxyObservedItemBoxKey = &kRAProxyObservedItemBoxKey;
static const void *kRAProxyGlassIconImageWidthKey = &kRAProxyGlassIconImageWidthKey;
static const void *kRAProxyIconBaseImageKey = &kRAProxyIconBaseImageKey;

@interface RANavigationProxyBarWeakBox : NSObject
@property (nonatomic, weak) RANavigationProxyBar *bar;
@end

@implementation RANavigationProxyBarWeakBox
@end

@interface RANavigationProxyBar ()
@property (nonatomic, strong) UIView *backgroundView;
@property (nonatomic, strong) UIView *backgroundSlotContainer;
@property (nonatomic, strong, nullable) UIView *hostedBackgroundSlotView;
@property (nonatomic, strong, nullable) UIView *hostedTitleSlotView;
@property (nonatomic, strong, nullable) UIVisualEffectView *glassEffectView;
@property (nonatomic, strong, nullable) UIColor *solidBackgroundColor;
@property (nonatomic, assign, readwrite) RANavigationBarFadeStyle fadeStyle;
@property (nonatomic, assign, readwrite) CGFloat fadeAlpha;
@property (nonatomic, assign, readwrite) RANavigationBarFadeIconStyle fadeIconStyle;
@property (nonatomic, strong) UIView *contentRow;
@property (nonatomic, strong) UIView *leftContainer;
@property (nonatomic, strong) UIView *rightContainer;
/// Shared Liquid Glass capsule behind each side’s button cluster (system shared-background look).
@property (nonatomic, strong, nullable) UIVisualEffectView *leftSharedGlassView;
@property (nonatomic, strong, nullable) UIVisualEffectView *rightSharedGlassView;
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

- (void)ra_setFadeStyle:(RANavigationBarFadeStyle)style
{
    if (_fadeStyle == style) {
        return;
    }
    _fadeStyle = style;
    [self ra_refreshChromeMaterial];
    if (style == RANavigationBarFadeStyleNone &&
        self.fadeIconStyle == RANavigationBarFadeIconStyleWhiteOnClear) {
        [self ra_updateFadeButtonIconsTransparent:NO];
    }
}

- (void)ra_setFadeAlpha:(CGFloat)alpha
{
    CGFloat clamped = MAX(0.0, MIN(1.0, alpha));
    if (fabs(_fadeAlpha - clamped) < 0.002) {
        return;
    }
    _fadeAlpha = clamped;
    [self ra_applyFadeAppearance];
}

- (void)ra_setFadeIconStyle:(RANavigationBarFadeIconStyle)style
{
    if (_fadeIconStyle == style) {
        return;
    }
    _fadeIconStyle = style;
    if (self.fadeStyle == RANavigationBarFadeStyleNone) {
        if (style == RANavigationBarFadeIconStyleWhiteOnClear) {
            [self ra_updateFadeButtonIconsTransparent:NO];
        }
        return;
    }
    [self ra_applyFadeAppearance];
}

- (void)ra_syncTitleText:(NSString *)title
{
    if (self.hostedTitleView && self.hostedTitleView.superview == self.contentRow) {
        return;
    }
    NSString *resolved = title ?: @"";
    if (![self.titleLabel.text isEqualToString:resolved]) {
        self.titleLabel.text = resolved;
    }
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
    _fadeStyle = RANavigationBarFadeStyleNone;
    _fadeAlpha = 1.0;
    _fadeIconStyle = RANavigationBarFadeIconStyleUnchanged;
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

    _backgroundSlotContainer = [[UIView alloc] initWithFrame:self.bounds];
    _backgroundSlotContainer.backgroundColor = UIColor.clearColor;
    _backgroundSlotContainer.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _backgroundSlotContainer.userInteractionEnabled = NO;
    _backgroundSlotContainer.hidden = YES;
    [self addSubview:_backgroundSlotContainer];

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
    self.backgroundSlotContainer.frame = self.bounds;
    if (self.hostedBackgroundSlotView) {
        self.hostedBackgroundSlotView.frame = self.backgroundSlotContainer.bounds;
    }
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
    // Match measured UINavigationBar edges (demo metrics `btnPad`): classic 16;
    // Duo Open Liquid Glass ≈ L24 / R150 (unreported island 134+16).
    CGFloat leadingPad = kRAProxySideInset;
    CGFloat trailingPad = kRAProxySideInset;
    RANavigationBarChromeHorizontalInsets(window, &leadingPad, &trailingPad);
    UIEdgeInsets hostSafe = self.superview ? self.superview.safeAreaInsets : UIEdgeInsetsZero;
    CGFloat trailingSafe = MAX(RANavigationBarSideStatusTrailingSafeInset(window), hostSafe.right);
    CGFloat leadingSafe = MAX(window.safeAreaInsets.left, hostSafe.left);
    BOOL sideChrome = RANavigationBarHasSideStatusChrome(window) || (trailingSafe >= 40.0);
    leadingPad = MAX(leadingPad, leadingSafe);
    if (sideChrome) {
        // Keep Duo leading even if ChromeHorizontalInsets missed HasSideStatusChrome.
        leadingPad = MAX(leadingPad, 24.0);
        CGFloat effectiveTrail = trailingSafe;
        const CGFloat kDuoUnreportedIsland = 134.0;
        if (effectiveTrail < 40.0) {
            CGFloat sticky = self.ra_lastAppliedTrailingSafe >= 40.0
                ? self.ra_lastAppliedTrailingSafe
                : 0.0;
            effectiveTrail = MAX(sticky, kDuoUnreportedIsland);
        }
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

    // Prefer system-like centered title (symmetric margins). When trailing items / Duo pads
    // would crush the title to ~0, fall back to the leftover gap between left and right.
    CGFloat leftOccupied = leadingPad + leftWidth;
    CGFloat rightOccupied = trailingPad + rightWidth;
    const CGFloat kMinTitleWidth = 72.0;
    CGFloat symmetricWidth = rowWidth - MAX(leftOccupied, rightOccupied) * 2.0;
    CGFloat asymmetricWidth = rowWidth - leftOccupied - rightOccupied;
    CGFloat titleWidth;
    CGFloat titleX;
    if (symmetricWidth >= kMinTitleWidth) {
        titleWidth = MAX(0.0, symmetricWidth);
        titleX = MAX(leftOccupied, rightOccupied);
    } else {
        titleWidth = MAX(0.0, asymmetricWidth);
        titleX = leftOccupied;
    }

    UIView *titleContent = nil;
    if (self.hostedTitleView && self.hostedTitleView.superview == self.contentRow) {
        titleContent = self.hostedTitleView;
    } else if (self.hostedTitleSlotView && self.hostedTitleSlotView.superview == self.contentRow) {
        titleContent = self.hostedTitleSlotView;
    }
    if (titleContent) {
        self.titleLabel.hidden = YES;
        BOOL isSearchHost = [self ra_hostedTitleViewLooksLikeSearchHost:titleContent];
        if (isSearchHost) {
            // Full-width slot. Search title views lay out their field against the button containers.
            CGRect targetFrame = CGRectMake(0, 0, rowWidth, [self ra_resolvedContentRowHeight]);
            if (!CGRectEqualToRect(titleContent.frame, targetFrame)) {
                titleContent.frame = targetFrame;
            }
            titleContent.userInteractionEnabled = YES;
            [titleContent setNeedsLayout];
            [titleContent layoutIfNeeded];
        } else {
            CGSize fit = [titleContent sizeThatFits:CGSizeMake(titleWidth, [self ra_resolvedContentRowHeight])];
            fit.width = MIN(MAX(fit.width, 0), titleWidth);
            fit.height = MIN(MAX(fit.height, 0), [self ra_resolvedContentRowHeight]);
            CGFloat x = titleX + (titleWidth - fit.width) * 0.5;
            CGFloat y = ([self ra_resolvedContentRowHeight] - fit.height) * 0.5;
            titleContent.frame = CGRectMake(x, y, fit.width, fit.height);
        }
    } else {
        self.titleLabel.hidden = NO;
        self.titleLabel.frame = CGRectMake(titleX, 0, titleWidth, [self ra_resolvedContentRowHeight]);
    }

    [self ra_updateSharedButtonGlassForLeading:YES];
    [self ra_updateSharedButtonGlassForLeading:NO];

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
    BOOL glass = [self ra_wantsLiquidGlassMaterial];
    CGFloat rowH = [self ra_resolvedContentRowHeight];
    CGFloat spacing = glass ? kRAProxyGlassItemSpacing : kRAProxyBarButtonSpacing;
    CGFloat pad = glass ? kRAProxyGlassPlatterPadding : 0.0;
    // System pins the 44pt platter to the top of the content row (not vertically centered in 54).
    CGFloat platterH = glass ? MIN(kRAProxyGlassPlatterHeight, rowH) : rowH;
    CGFloat platterY = 0.0;
    CGFloat itemH = glass ? MIN(kRAProxyGlassItemHeight, platterH) : rowH;
    CGFloat itemY = glass ? (platterY + kRAProxyGlassPlatterPadding) : 0.0;
    BOOL groupedGlass = glass && buttons.count > 1;

    CGFloat total = pad;
    NSMutableArray<NSNumber *> *widths = [NSMutableArray arrayWithCapacity:buttons.count];
    for (UIView *view in buttons) {
        CGFloat w = [self ra_resolvedWidthForButtonView:view];
        if (glass) {
            NSNumber *iconW = objc_getAssociatedObject(view, kRAProxyGlassIconImageWidthKey);
            if (groupedGlass && iconW) {
                // Grouped system items: width = image + 7 + 7.
                w = ceil(iconW.doubleValue + kRAProxyGlassIconInset * 2.0);
            } else if (!groupedGlass) {
                // Solo system icon: 36×36 item inside a 44 circle.
                w = kRAProxyGlassItemHeight;
            }
        }
        [widths addObject:@(w)];
        total += w;
    }
    if (buttons.count > 1) {
        total += spacing * (CGFloat)(buttons.count - 1);
    }
    total += pad;
    if (glass && !groupedGlass) {
        // Solo platter is always a 44×44 circle (padding already included via 4+36+4).
        total = kRAProxyGlassPlatterHeight;
        pad = kRAProxyGlassPlatterPadding;
        itemY = platterY + pad;
        widths[0] = @(kRAProxyGlassItemHeight);
    }

    if (trailing) {
        CGFloat x = total - pad;
        for (NSUInteger i = 0; i < buttons.count; i++) {
            CGFloat w = widths[i].doubleValue;
            x -= w;
            buttons[i].frame = CGRectMake(x, itemY, w, itemH);
            [self ra_recenterGlassIconInButton:buttons[i]];
            if (i + 1 < buttons.count) {
                x -= spacing;
            }
        }
    } else {
        CGFloat x = pad;
        for (NSUInteger i = 0; i < buttons.count; i++) {
            CGFloat w = widths[i].doubleValue;
            buttons[i].frame = CGRectMake(x, itemY, w, itemH);
            [self ra_recenterGlassIconInButton:buttons[i]];
            x += w + spacing;
        }
    }
    return total;
}

- (void)ra_recenterGlassIconInButton:(UIView *)button
{
    if (![self ra_wantsLiquidGlassMaterial] || ![button isKindOfClass:[UIButton class]]) {
        return;
    }
    UIImageView *icon = nil;
    for (UIView *sub in button.subviews) {
        if ([sub isKindOfClass:[UIImageView class]]) {
            icon = (UIImageView *)sub;
            break;
        }
    }
    if (!icon) {
        return;
    }
    CGFloat iw = CGRectGetWidth(icon.bounds);
    CGFloat ih = CGRectGetHeight(icon.bounds);
    if (iw < 0.5 || ih < 0.5) {
        iw = icon.image.size.width;
        ih = icon.image.size.height;
    }
    CGFloat bw = CGRectGetWidth(button.bounds);
    CGFloat bh = CGRectGetHeight(button.bounds);
    icon.frame = CGRectMake((bw - iw) * 0.5, (bh - ih) * 0.5, iw, ih);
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
    if (self.fadeStyle != RANavigationBarFadeStyleNone) {
        [self ra_applyFadeAppearance];
    }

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

    [self ra_reloadContentSlots];
    // Buttons were just rebuilt; re-apply fade paint + optional WhiteOnClear icons.
    if (self.fadeStyle != RANavigationBarFadeStyleNone) {
        [self ra_applyFadeAppearance];
    }
    [self setNeedsLayout];
    [self layoutIfNeeded];
    [CATransaction commit];
    self.isApplyingNavigationItem = NO;
}

- (void)ra_reloadContentSlots
{
    UIViewController *vc = self.boundViewController;
    id<RANavigationBarSlotProviding> provider = [vc ra_navigationBarSlotProvider];

    UIView *background = [vc ra_navigationBarBackgroundSlotView];
    if (!background &&
        [provider respondsToSelector:@selector(ra_navigationBarBackgroundSlotViewForBar:viewController:)]) {
        background = [provider ra_navigationBarBackgroundSlotViewForBar:self viewController:vc];
    }
    [self ra_installBackgroundSlotView:background];

    BOOL hasItemTitle = (self.hostedTitleView != nil);
    UIView *titleSlot = nil;
    if (!hasItemTitle) {
        titleSlot = [vc ra_navigationBarTitleSlotView];
        if (!titleSlot &&
            [provider respondsToSelector:@selector(ra_navigationBarTitleSlotViewForBar:viewController:)]) {
            titleSlot = [provider ra_navigationBarTitleSlotViewForBar:self viewController:vc];
        }
    }
    [self ra_installTitleSlotView:titleSlot];
    [self ra_refreshChromeMaterial];
}

- (void)ra_installBackgroundSlotView:(UIView *)slotView
{
    if (self.hostedBackgroundSlotView == slotView) {
        self.backgroundSlotContainer.hidden = (slotView == nil);
        if (slotView) {
            slotView.frame = self.backgroundSlotContainer.bounds;
        }
        return;
    }
    [self.hostedBackgroundSlotView removeFromSuperview];
    self.hostedBackgroundSlotView = nil;
    if (!slotView) {
        self.backgroundSlotContainer.hidden = YES;
        return;
    }
    if (slotView.superview && slotView.superview != self.backgroundSlotContainer) {
        [slotView removeFromSuperview];
    }
    slotView.frame = self.backgroundSlotContainer.bounds;
    slotView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.backgroundSlotContainer addSubview:slotView];
    self.hostedBackgroundSlotView = slotView;
    self.backgroundSlotContainer.hidden = NO;
    // Keep slots under the content row / button glass.
    [self insertSubview:self.backgroundSlotContainer belowSubview:self.contentRow];
}

- (void)ra_installTitleSlotView:(UIView *)slotView
{
    if (self.hostedTitleSlotView == slotView) {
        if (slotView) {
            self.titleLabel.hidden = YES;
            slotView.hidden = NO;
        }
        return;
    }
    [self.hostedTitleSlotView removeFromSuperview];
    self.hostedTitleSlotView = nil;
    if (!slotView || self.hostedTitleView) {
        if (!self.hostedTitleView) {
            NSString *title = self.boundViewController.navigationItem.title ?: @"";
            self.titleLabel.text = title;
            self.titleLabel.hidden = NO;
        }
        return;
    }
    if (slotView.superview && slotView.superview != self.contentRow) {
        [slotView removeFromSuperview];
    }
    self.titleLabel.text = nil;
    self.titleLabel.hidden = YES;
    slotView.hidden = NO;
    self.hostedTitleSlotView = slotView;
    if (slotView.superview != self.contentRow) {
        [self.contentRow insertSubview:slotView belowSubview:self.leftContainer];
    }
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
    CGFloat h = CGRectGetHeight(view.frame);
    if (h < 0.5) {
        h = [self ra_wantsLiquidGlassMaterial] ? kRAProxyGlassItemHeight : [self ra_resolvedContentRowHeight];
    }
    view.translatesAutoresizingMaskIntoConstraints = YES;
    view.autoresizingMask = UIViewAutoresizingNone;
    view.frame = CGRectMake(0, 0, w, h);
    view.userInteractionEnabled = YES;
    [container addSubview:view];
    [list addObject:view];
}

- (nullable UIImage *)ra_barSymbolImageFromImage:(UIImage *)image
{
    if (!image) {
        return nil;
    }
    UIImageSymbolConfiguration *style =
        [UIImageSymbolConfiguration configurationWithTextStyle:UIFontTextStyleBody
                                                         scale:UIImageSymbolScaleLarge];
    UIImageSymbolConfiguration *weight =
        [UIImageSymbolConfiguration configurationWithWeight:UIImageSymbolWeightMedium];
    UIImageSymbolConfiguration *combined = [style configurationByApplyingConfiguration:weight];
    UIImage *configured = [image imageByApplyingSymbolConfiguration:combined];
    if (!configured) {
        configured = image;
    }
    if (configured.renderingMode != UIImageRenderingModeAlwaysOriginal) {
        configured = [configured imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return configured;
}

- (UIButton *)ra_makeProxyBarButtonLeading:(BOOL)leading tintColor:(UIColor *)tint
{
    UIColor *resolvedTint = tint ?: RANavigationBarTextColor();
    // Always flat controls. Liquid Glass for a side cluster is one shared platter behind
    // the group (system `sharesBackground`), not per-button `glassButtonConfiguration`.
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.tintColor = resolvedTint;
    BOOL glass = [self ra_wantsLiquidGlassMaterial];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    button.adjustsImageWhenHighlighted = YES;
    // Glass platter items center content; classic flat chrome pins to the outer edge.
    if (glass) {
        button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentCenter;
    } else {
        button.contentHorizontalAlignment = leading
            ? UIControlContentHorizontalAlignmentLeft
            : UIControlContentHorizontalAlignmentRight;
    }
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
    UIButton *button = [self ra_makeProxyBarButtonLeading:leading tintColor:resolvedTint];
    BOOL glass = [self ra_wantsLiquidGlassMaterial];
    UIImage *templateImage = glass ? [self ra_barSymbolImageFromImage:image] : image;
    if (!glass && templateImage.renderingMode != UIImageRenderingModeAlwaysOriginal) {
        templateImage = [templateImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }

    UIImageView *icon = [[UIImageView alloc] initWithImage:templateImage];
    icon.userInteractionEnabled = NO;
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.tintColor = resolvedTint;
    // Remember the source asset (pre-template) for WhiteOnClear fade icon flips.
    [self ra_rememberBaseImage:image forIconView:icon];

    CGFloat iw = templateImage.size.width > 0.5 ? templateImage.size.width : 24.0;
    CGFloat ih = templateImage.size.height > 0.5 ? templateImage.size.height : 24.0;
    if (!glass) {
        iw = MIN(iw, 28.0);
        ih = MIN(ih, 28.0);
        CGFloat side = kRAProxyBarButtonSide;
        button.frame = CGRectMake(0, 0, side, [self ra_resolvedContentRowHeight]);
        CGFloat y = ([self ra_resolvedContentRowHeight] - ih) * 0.5;
        CGFloat x = leading ? 0.0 : (side - iw);
        icon.frame = CGRectMake(x, y, iw, ih);
    } else {
        // Solo system icon platter is a 44 circle with a 36×36 item; grouped items use image+14.
        // Width is finalized in layout once the side’s button count is known — start as solo.
        CGFloat itemH = kRAProxyGlassItemHeight;
        CGFloat itemW = itemH; // 36×36 inside 44 circle
        button.frame = CGRectMake(0, 0, itemW, itemH);
        icon.frame = CGRectMake((itemW - iw) * 0.5,
                                (itemH - ih) * 0.5,
                                iw,
                                ih);
        objc_setAssociatedObject(button, kRAProxyGlassIconImageWidthKey, @(iw), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [button addSubview:icon];
    return button;
}

- (UIButton *)ra_defaultBackButtonWithTarget:(id)target action:(SEL)action
{
    UIImage *image = RANavigationBarBackImage();
    UIColor *tint = [self ra_wantsLiquidGlassMaterial] ? UIColor.labelColor : RANavigationBarTextColor();
    UIButton *button = [self ra_imageOnlyButtonWithImage:image leading:YES tintColor:tint];
    if (target && action) {
        [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    }
    [self ra_attachBackHistoryMenuToButton:button];
    return button;
}

/// System-like long-press back history: list VCs below the top, pop to the chosen one.
/// Tap still pops one level via the existing target/action (`showsMenuAsPrimaryAction = NO`).
- (void)ra_attachBackHistoryMenuToButton:(UIButton *)button
{
    if (!button) {
        return;
    }
    if (@available(iOS 14.0, *)) {
        __weak typeof(self) weakSelf = self;
        UIDeferredMenuElement *deferred =
            [UIDeferredMenuElement elementWithUncachedProvider:^(void (^completion)(NSArray<UIMenuElement *> *)) {
                completion([weakSelf ra_backHistoryMenuElements] ?: @[]);
            }];
        button.menu = [UIMenu menuWithTitle:@"" children:@[ deferred ]];
        button.showsMenuAsPrimaryAction = NO;
        button.accessibilityHint = @"Long press to show previous screens";
    }
}

- (NSArray<UIMenuElement *> *)ra_backHistoryMenuElements
{
    UINavigationController *nav = self.boundNavigationController;
    NSArray<UIViewController *> *stack = nav.viewControllers;
    if (stack.count < 2) {
        return @[];
    }
    NSMutableArray<UIMenuElement *> *actions = [NSMutableArray array];
    // Nearest previous first (matches system back-history ordering).
    for (NSInteger i = (NSInteger)stack.count - 2; i >= 0; i--) {
        UIViewController *vc = stack[(NSUInteger)i];
        NSString *title = vc.navigationItem.title;
        if (title.length == 0) {
            title = vc.title;
        }
        if (title.length == 0) {
            title = @"Back";
        }
        UIAction *action = [UIAction actionWithTitle:title
                                               image:nil
                                          identifier:nil
                                             handler:^(__kindof UIAction * _Nonnull action) {
            if ([nav.viewControllers containsObject:vc]) {
                [nav popToViewController:vc animated:YES];
            }
        }];
        [actions addObject:action];
    }
    return actions;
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
    // Glass mode follows system labelColor when the item has no explicit tint.
    UIColor *tint = item.tintColor;
    if (!tint) {
        tint = [self ra_wantsLiquidGlassMaterial] ? UIColor.labelColor : RANavigationBarTextColor();
    }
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
    if (image && title.length == 0) {
        // navi_close / 返回等：图标外缘 = 屏边 16；Liquid Glass 由同侧 shared capsule 提供。
        button = [self ra_imageOnlyButtonWithImage:image leading:leading tintColor:tint];
    } else {
        button = [self ra_makeProxyBarButtonLeading:leading tintColor:tint];
        if (image) {
            UIImage *templateImage = image;
            if (image.renderingMode != UIImageRenderingModeAlwaysOriginal) {
                templateImage = [image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            }
            [button setImage:templateImage forState:UIControlStateNormal];
            [self ra_rememberBaseImage:image forButton:button];
        }
        if (title.length > 0) {
            [button setTitle:title forState:UIControlStateNormal];
            button.titleLabel.font = titleFont;
            [button setTitleColor:titleColor forState:UIControlStateNormal];
            [button setTitleColor:titleColor forState:UIControlStateHighlighted];
        }

        BOOL glass = [self ra_wantsLiquidGlassMaterial];
        if (image && title.length > 0) {
            [button sizeToFit];
            CGFloat w = MAX(kRAProxyBarButtonSide, CGRectGetWidth(button.bounds) + 12.0);
            CGFloat h = glass ? kRAProxyGlassItemHeight : [self ra_resolvedContentRowHeight];
            button.frame = CGRectMake(0, 0, w, h);
            if (imageOnRight) {
                [self ra_placeImageToTheRightOfTitleOnButton:button spacing:1.0];
            }
        } else {
            // 纯文字（保存等）：宽度=文案宽；Glass 时加左右 7 inset 对齐系统 item。
            [button sizeToFit];
            CGFloat textW = ceil(MAX(CGRectGetWidth(button.bounds), 1.0));
            if (glass) {
                textW += kRAProxyGlassIconInset * 2.0;
            }
            CGFloat h = glass ? kRAProxyGlassItemHeight : [self ra_resolvedContentRowHeight];
            button.frame = CGRectMake(0, 0, textW, h);
        }
    }

    button.enabled = item.enabled;
    if (target && action) {
        [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    }
    if (@available(iOS 14.0, *)) {
        // Forward UIBarButtonItem.menu. Image-only proxy buttons use a UIImageView subview;
        // UIKit menu presentation is more reliable with setImage: on the control itself.
        if (item.menu && !item.ra_isFlatBackItem) {
            if (image && button.currentImage == nil) {
                UIImage *menuImage = [self ra_barSymbolImageFromImage:image] ?: image;
                if (menuImage.renderingMode != UIImageRenderingModeAlwaysOriginal) {
                    menuImage = [menuImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
                }
                [button setImage:menuImage forState:UIControlStateNormal];
                [self ra_rememberBaseImage:image forButton:button];
                for (UIView *sub in button.subviews) {
                    if ([sub isKindOfClass:[UIImageView class]] && sub != button.imageView) {
                        sub.hidden = YES;
                    }
                }
            }
            button.menu = item.menu;
            button.showsMenuAsPrimaryAction = YES;
        }
    }
    if (item.ra_isFlatBackItem) {
        [self ra_attachBackHistoryMenuToButton:button];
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

- (UIVisualEffectView *)ra_makeSharedButtonGlassView
{
    UIVisualEffect *effect = nil;
#if RANAV_HAS_IOS26_SDK
    if (@available(iOS 26.0, *)) {
        // Regular glass matches system bar-button shared backgrounds (not Clear bar chrome).
        UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleRegular];
        glass.interactive = YES;
        effect = glass;
    }
#endif
    if (!effect) {
        effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterial];
    }
    UIVisualEffectView *view = [[UIVisualEffectView alloc] initWithEffect:effect];
    view.userInteractionEnabled = NO;
    view.clipsToBounds = YES;
    return view;
}

- (void)ra_updateSharedButtonGlassForLeading:(BOOL)leading
{
    UIView *container = leading ? self.leftContainer : self.rightContainer;
    NSArray<UIView *> *buttons = leading ? self.leftButtonViews : self.rightButtonViews;
    UIVisualEffectView *glass = leading ? self.leftSharedGlassView : self.rightSharedGlassView;

    if (![self ra_wantsLiquidGlassMaterial] || buttons.count == 0 || CGRectGetWidth(container.bounds) < 1.0) {
        glass.hidden = YES;
        return;
    }

    if (!glass) {
        glass = [self ra_makeSharedButtonGlassView];
        if (leading) {
            self.leftSharedGlassView = glass;
        } else {
            self.rightSharedGlassView = glass;
        }
        [container insertSubview:glass atIndex:0];
    } else if (glass.superview != container) {
        [container insertSubview:glass atIndex:0];
    } else {
        [container sendSubviewToBack:glass];
    }

    CGRect unionRect = CGRectNull;
    for (UIView *button in buttons) {
        if (button.hidden || button.alpha < 0.01) {
            continue;
        }
        CGRect frame = button.frame;
        if (CGRectGetWidth(frame) < 0.5 || CGRectGetHeight(frame) < 0.5) {
            continue;
        }
        unionRect = CGRectIsNull(unionRect) ? frame : CGRectUnion(unionRect, frame);
    }
    if (CGRectIsNull(unionRect) || CGRectGetWidth(unionRect) < 0.5) {
        glass.hidden = YES;
        return;
    }

    // System platter: top of content row, item cluster + 4pt padding, height 44.
    CGFloat rowH = [self ra_resolvedContentRowHeight];
    CGFloat platterH = MIN(kRAProxyGlassPlatterHeight, rowH);
    CGFloat platterY = 0.0;
    CGFloat x = MAX(0.0, CGRectGetMinX(unionRect) - kRAProxyGlassPlatterPadding);
    CGFloat w = CGRectGetWidth(unionRect) + kRAProxyGlassPlatterPadding * 2.0;
    if (buttons.count == 1) {
        x = 0.0;
        w = kRAProxyGlassPlatterHeight;
    }
    w = MIN(w, MAX(0.0, CGRectGetWidth(container.bounds) - x));
    glass.frame = CGRectMake(x, platterY, w, platterH);
    glass.layer.cornerRadius = platterH * 0.5;
    glass.hidden = NO;

    // Keep hit targets above the shared material.
    for (UIView *button in buttons) {
        [container bringSubviewToFront:button];
    }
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

- (void)ra_applyFadeAppearance
{
    if (self.fadeStyle == RANavigationBarFadeStyleNone) {
        return;
    }
    // Fade owns backgroundView + title; keep contentRow clear so semi-transparent paint has no seam.
    self.backgroundColor = UIColor.clearColor;
    self.contentRow.backgroundColor = UIColor.clearColor;
    self.backgroundSlotContainer.hidden = YES;
    self.backgroundView.hidden = NO;
    if (self.glassEffectView) {
        self.glassEffectView.hidden = YES;
        self.glassEffectView.effect = nil;
    }
    UIColor *solid = self.solidBackgroundColor ?: [UIColor whiteColor];
    UIColor *titleFull = [RANavigationBarAppearance sharedAppearance].titleColor
        ?: [UIColor colorWithRed:51.0 / 255.0 green:51.0 / 255.0 blue:51.0 / 255.0 alpha:1.0];
    CGFloat a = self.fadeAlpha;
    switch (self.fadeStyle) {
        case RANavigationBarFadeStyleScrollFade: {
            // clear → solid (use solid's RGB with progressive alpha).
            CGFloat r = 1.0, g = 1.0, b = 1.0;
            [solid getRed:&r green:&g blue:&b alpha:NULL];
            self.backgroundView.backgroundColor = [UIColor colorWithRed:r green:g blue:b alpha:a];
            self.titleLabel.textColor = [titleFull colorWithAlphaComponent:a];
            if (self.fadeIconStyle == RANavigationBarFadeIconStyleWhiteOnClear) {
                [self ra_updateFadeButtonIconsTransparent:(a <= 0.001)];
            }
            break;
        }
        case RANavigationBarFadeStyleSolidTitleFade: {
            self.backgroundView.backgroundColor = solid;
            self.titleLabel.textColor = [titleFull colorWithAlphaComponent:a];
            if (self.fadeIconStyle == RANavigationBarFadeIconStyleWhiteOnClear) {
                // Solid white chrome: restore asset original colors if ScrollFade had whitened them.
                [self ra_updateFadeButtonIconsTransparent:NO];
            }
            break;
        }
        case RANavigationBarFadeStyleNone:
        default:
            break;
    }
}

- (void)ra_rememberBaseImage:(UIImage *)image forIconView:(UIImageView *)icon
{
    if (!icon || !image) {
        return;
    }
    if (!objc_getAssociatedObject(icon, kRAProxyIconBaseImageKey)) {
        objc_setAssociatedObject(icon, kRAProxyIconBaseImageKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)ra_rememberBaseImage:(UIImage *)image forButton:(UIButton *)button
{
    if (!button || !image) {
        return;
    }
    if (!objc_getAssociatedObject(button, kRAProxyIconBaseImageKey)) {
        objc_setAssociatedObject(button, kRAProxyIconBaseImageKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)ra_applyTransparentIconStyle:(BOOL)transparent toImageView:(UIImageView *)icon
{
    if (!icon) {
        return;
    }
    UIImage *base = objc_getAssociatedObject(icon, kRAProxyIconBaseImageKey);
    if (!base) {
        base = icon.image;
        [self ra_rememberBaseImage:base forIconView:icon];
    }
    if (!base) {
        return;
    }
    if (transparent) {
        icon.image = [base imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        icon.tintColor = UIColor.whiteColor;
    } else {
        icon.image = [base imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
        icon.tintColor = nil;
    }
}

- (void)ra_applyTransparentIconStyle:(BOOL)transparent toButton:(UIButton *)button
{
    if (!button) {
        return;
    }
    UIImage *current = [button imageForState:UIControlStateNormal];
    UIImage *base = objc_getAssociatedObject(button, kRAProxyIconBaseImageKey);
    if (!base) {
        base = current;
        [self ra_rememberBaseImage:base forButton:button];
    }
    if (!base) {
        return;
    }
    if (transparent) {
        [button setImage:[base imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        button.tintColor = UIColor.whiteColor;
    } else {
        [button setImage:[base imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal] forState:UIControlStateNormal];
        button.tintColor = nil;
    }
}

- (void)ra_updateFadeButtonIconsTransparent:(BOOL)transparent
{
    if ([self ra_wantsLiquidGlassMaterial]) {
        // Glass platters own tint / symbol rendering; don't fight them.
        return;
    }
    NSMutableArray<UIView *> *all = [NSMutableArray arrayWithCapacity:self.leftButtonViews.count + self.rightButtonViews.count];
    [all addObjectsFromArray:self.leftButtonViews];
    [all addObjectsFromArray:self.rightButtonViews];
    for (UIView *view in all) {
        if (![view isKindOfClass:[UIButton class]]) {
            continue;
        }
        UIButton *button = (UIButton *)view;
        BOOL updatedIconSubview = NO;
        for (UIView *sub in button.subviews) {
            if (![sub isKindOfClass:[UIImageView class]]) {
                continue;
            }
            UIImageView *icon = (UIImageView *)sub;
            // Only pinned icon UIImageViews we remembered at build time; skip UIKit's internal imageView.
            if (!objc_getAssociatedObject(icon, kRAProxyIconBaseImageKey) && icon == button.imageView) {
                continue;
            }
            if (!icon.image && !objc_getAssociatedObject(icon, kRAProxyIconBaseImageKey)) {
                continue;
            }
            updatedIconSubview = YES;
            [self ra_applyTransparentIconStyle:transparent toImageView:icon];
        }
        if (!updatedIconSubview && button.currentImage != nil) {
            [self ra_applyTransparentIconStyle:transparent toButton:button];
        }
    }
}

- (void)ra_refreshChromeMaterial
{
    UIColor *solid = self.solidBackgroundColor ?: [UIColor whiteColor];
    BOOL wantsGlass = [self ra_wantsLiquidGlassMaterial];
    BOOL hasBackgroundSlot = (self.hostedBackgroundSlotView != nil);
    self.backgroundColor = UIColor.clearColor;
    if (self.fadeStyle != RANavigationBarFadeStyleNone) {
        // Scroll fade takes over bar fill; slots / full-bar glass stay out of the way.
        [self ra_applyFadeAppearance];
        [self setNeedsLayout];
        return;
    }
    if (hasBackgroundSlot) {
        // App-owned background slot replaces default solid / full-bar glass paint.
        self.backgroundView.hidden = YES;
        self.backgroundView.backgroundColor = UIColor.clearColor;
        self.contentRow.backgroundColor = UIColor.clearColor;
        if (self.glassEffectView) {
            self.glassEffectView.hidden = YES;
            self.glassEffectView.effect = nil;
        }
        self.backgroundSlotContainer.hidden = NO;
        [self setNeedsLayout];
        return;
    }
    if (wantsGlass) {
        // System Liquid Glass navigation bars are chromeless: no full-bar fill / glass plate.
        // Only the button platters carry material (see left/right shared glass views).
        self.backgroundView.backgroundColor = UIColor.clearColor;
        self.backgroundView.hidden = YES;
        self.contentRow.backgroundColor = UIColor.clearColor;
        if (self.glassEffectView) {
            self.glassEffectView.hidden = YES;
            self.glassEffectView.effect = nil;
        }
        CGFloat alpha = CGColorGetAlpha(solid.CGColor);
        BOOL wantsTintedChrome = (alpha >= 0.01) && ![solid isEqual:[UIColor whiteColor]] && ![solid isEqual:[UIColor clearColor]];
        if (wantsTintedChrome) {
            // Host explicitly chose a non-default chrome color — restore a light bar glass tint.
            [self ra_ensureGlassEffectView];
            self.glassEffectView.hidden = NO;
            self.glassEffectView.frame = self.bounds;
#if RANAV_HAS_IOS26_SDK
            if (@available(iOS 26.0, *)) {
                UIGlassEffect *glass = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
                glass.interactive = NO;
                glass.tintColor = [solid colorWithAlphaComponent:0.18];
                self.glassEffectView.effect = glass;
            }
#endif
        }
    } else {
        self.glassEffectView.hidden = YES;
        self.backgroundView.hidden = NO;
        self.backgroundView.backgroundColor = solid;
        self.contentRow.backgroundColor = solid;
        self.leftSharedGlassView.hidden = YES;
        self.rightSharedGlassView.hidden = YES;
    }
    [self setNeedsLayout];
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
