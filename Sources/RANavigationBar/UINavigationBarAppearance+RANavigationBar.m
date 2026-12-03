//
//  UINavigationBarAppearance+RANavigationBar.m
//  RANavigationBar
//

#import "UINavigationBarAppearance+RANavigationBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import "RANavigationBarUtilities.h"
#import "RANavigationController.h"

#import <objc/runtime.h>

static const void *kRAChromeUnderlayViewKey = &kRAChromeUnderlayViewKey;
static const void *kRAChromeUnderlayColorKey = &kRAChromeUnderlayColorKey;


static UIColor *RANavigationBarRGBA(CGFloat r, CGFloat g, CGFloat b, CGFloat a)
{
    return [UIColor colorWithRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:a];
}

static void RAHideTopScrollEdgeEffect(UIScrollView *scrollView)
{
    if (!scrollView) {
        return;
    }
    if (@available(iOS 26.0, *)) {
        @try {
            id effect = [scrollView valueForKey:@"topEdgeEffect"];
            if ([effect respondsToSelector:@selector(setHidden:)]) {
                [effect setValue:@YES forKey:@"hidden"];
            }
        } @catch (__unused NSException *exception) {
        }
    }
}

@implementation UINavigationBarAppearance (RANavigationBar)

+ (UINavigationController *)ra_navigationControllerForNavigationBar:(UINavigationBar *)navigationBar
{
    for (UIResponder *responder = navigationBar; responder; responder = responder.nextResponder) {
        if ([responder isKindOfClass:[UINavigationController class]]) {
            return (UINavigationController *)responder;
        }
    }
    return nil;
}

+ (instancetype)ra_liquidGlassAppearanceWithTintColor:(UIColor *)tintColor
{
    UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
    [app configureWithTransparentBackground];
    app.backgroundColor = [UIColor clearColor];
    app.shadowColor = [UIColor clearColor];
    app.shadowImage = RANavigationBarImageWithColor([UIColor clearColor]);
    UIColor *resolvedTint = tintColor ?: RANavigationBarTextColor();
    app.titleTextAttributes = @{NSForegroundColorAttributeName: resolvedTint};
    [app setBackIndicatorImage:RANavigationBarBackImage()
          transitionMaskImage:RANavigationBarBackImage()];
    NSDictionary *barButtonAttrs = @{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: resolvedTint,
    };
    UIBarButtonItemAppearance *buttonAppearance = [[UIBarButtonItemAppearance alloc] init];
    [buttonAppearance.normal setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.highlighted setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.disabled setTitleTextAttributes:barButtonAttrs];
    app.buttonAppearance = buttonAppearance;
    app.doneButtonAppearance = buttonAppearance;
    // Keep backgroundEffect nil on the appearance object; proxy chrome supplies UIGlassEffect.
    app.backgroundEffect = nil;
    return app;
}

+ (instancetype)ra_opaqueAppearanceWithBackgroundColor:(UIColor *)backgroundColor
                                              tintColor:(UIColor *)tintColor
                                            shadowColor:(UIColor *)shadowColor
{
    UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
    [app configureWithOpaqueBackground];
    // iOS 26+：仅 Opaque 仍可能叠 Liquid Glass，必须清空 effect
    app.backgroundEffect = nil;
    app.backgroundColor = backgroundColor;
    UIColor *lineColor = shadowColor ?: backgroundColor;
    app.shadowColor = lineColor;
    app.shadowImage = RANavigationBarImageWithColor(lineColor);
    app.titleTextAttributes = @{NSForegroundColorAttributeName: tintColor ?: RANavigationBarTextColor()};
    [app setBackIndicatorImage:RANavigationBarBackImage()
          transitionMaskImage:RANavigationBarBackImage()];

    NSDictionary *barButtonAttrs = [UIBarButtonItem ra_defaultTitleTextAttributes];
    if (tintColor) {
        NSMutableDictionary *mutableAttrs = [barButtonAttrs mutableCopy];
        mutableAttrs[NSForegroundColorAttributeName] = tintColor;
        barButtonAttrs = mutableAttrs;
    }
    UIBarButtonItemAppearance *buttonAppearance = [[UIBarButtonItemAppearance alloc] init];
    [buttonAppearance.normal setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.highlighted setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.disabled setTitleTextAttributes:barButtonAttrs];
    app.buttonAppearance = buttonAppearance;
    app.doneButtonAppearance = buttonAppearance;
    return app;
}

+ (instancetype)ra_scrollFadeAppearanceWithAlpha:(CGFloat)alpha
                                        tintColor:(UIColor *)tintColor
                                       titleColor:(UIColor *)titleColor
{
    UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
    BOOL opaque = (alpha >= 0.999);
    if (opaque) {
        [app configureWithOpaqueBackground];
    } else {
        // 全透明：Transparent + 清 effect + clearColor（不要半透明白，否则发雾）
        [app configureWithTransparentBackground];
    }
    app.backgroundEffect = nil;
    UIColor *barColor = opaque ? RANavigationBarRGBA(255, 255, 255, 1.0) : [UIColor clearColor];
    if (!opaque && alpha > 0.001) {
        // 渐隐段：用实色白乘 alpha，禁止系统再叠 blur material
        barColor = RANavigationBarRGBA(255, 255, 255, alpha);
    }
    app.backgroundColor = barColor;
    app.shadowColor = [UIColor clearColor];
    app.shadowImage = RANavigationBarImageWithColor([UIColor clearColor]);
    app.titleTextAttributes = @{NSForegroundColorAttributeName: titleColor ?: RANavigationBarRGBA(51, 51, 51, alpha)};
    [app setBackIndicatorImage:RANavigationBarBackImage()
          transitionMaskImage:RANavigationBarBackImage()];

    NSDictionary *barButtonAttrs = @{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: tintColor ?: (opaque ? RANavigationBarTextColor() : [UIColor whiteColor]),
    };
    UIBarButtonItemAppearance *buttonAppearance = [[UIBarButtonItemAppearance alloc] init];
    [buttonAppearance.normal setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.highlighted setTitleTextAttributes:barButtonAttrs];
    [buttonAppearance.disabled setTitleTextAttributes:barButtonAttrs];
    app.buttonAppearance = buttonAppearance;
    app.doneButtonAppearance = buttonAppearance;
    return app;
}

+ (void)ra_setBackgroundImage:(UIImage *)image onNavigationBar:(UINavigationBar *)navigationBar
{
    if (!navigationBar) {
        return;
    }
    // Default = 44pt 主体；TopAttached = 贴状态栏安全区。只设其一会出现「上下两截、到色时间差」。
    [navigationBar setBackgroundImage:image forBarMetrics:UIBarMetricsDefault];
    [navigationBar setBackgroundImage:image forBarPosition:UIBarPositionTopAttached barMetrics:UIBarMetricsDefault];
}

+ (void)ra_setChromeUnderlayColor:(UIColor *)color onNavigationBar:(UINavigationBar *)navigationBar
{
    if (!navigationBar) {
        return;
    }
    UINavigationController *nav = [self ra_navigationControllerForNavigationBar:navigationBar];
    if (!nav) {
        return;
    }

    UIView *underlay = objc_getAssociatedObject(nav, kRAChromeUnderlayViewKey);
    if (!underlay) {
        underlay = [[UIView alloc] initWithFrame:CGRectZero];
        underlay.userInteractionEnabled = NO;
        underlay.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        objc_setAssociatedObject(nav, kRAChromeUnderlayViewKey, underlay, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    // 不读 navigationBarHidden：沉浸→系统 会先 paint 再 unhide；若这里因 hidden 藏垫层，状态栏区仍透。
    // 沉浸页由 BaseNav 在 hide 时显式传 nil 清垫层。
    CGFloat colorAlpha = color ? CGColorGetAlpha(color.CGColor) : 0.0;
    BOOL hide = !color || colorAlpha < 0.01;
    objc_setAssociatedObject(nav, kRAChromeUnderlayColorKey, hide ? nil : color, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    // 与升级前一致：status + 44。勿改用 bar.maxY——iOS 27 内容区已是 54，maxY 会把垫层再抬高一截。
    CGFloat height = [self ra_chromeUnderlayHeightForNavigationBar:navigationBar];
    CGRect underlayFrame = CGRectMake(0, 0, CGRectGetWidth(nav.view.bounds), height);
    if (!CGRectEqualToRect(underlay.frame, underlayFrame)) {
        underlay.frame = underlayFrame;
    }
    underlay.backgroundColor = hide ? [UIColor clearColor] : color;
    underlay.hidden = hide;

    if (hide) {
        // 沉浸页自绘顶栏在 TransitionView 内；垫层若仍挂在 nav.view 且位于其之上会整条盖白。
        [underlay removeFromSuperview];
    } else {
        if (underlay.superview != nav.view) {
            [nav.view insertSubview:underlay atIndex:0];
        }
        // 垫在系统导航栏之下、内容之上：优先插到 navigationBar 下面。
        if (navigationBar.superview == nav.view) {
            [nav.view insertSubview:underlay belowSubview:navigationBar];
        }
    }
}

+ (void)ra_applyAppearance:(UINavigationBarAppearance *)appearance
            toNavigationBar:(UINavigationBar *)navigationBar
{
    [self ra_applyAppearance:appearance toNavigationBar:navigationBar translucent:NO];
}

+ (void)ra_applyAppearance:(UINavigationBarAppearance *)appearance
            toNavigationBar:(UINavigationBar *)navigationBar
                translucent:(BOOL)translucent
{
    if (!appearance || !navigationBar) {
        return;
    }
    navigationBar.standardAppearance = appearance;
    navigationBar.scrollEdgeAppearance = appearance;
    navigationBar.compactAppearance = appearance;
    if (@available(iOS 15.0, *)) {
        navigationBar.compactScrollEdgeAppearance = appearance;
    }
    navigationBar.translucent = translucent;
    UIColor *bg = appearance.backgroundColor;
    if (bg) {
        navigationBar.backgroundColor = bg;
        [self ra_setBackgroundImage:RANavigationBarImageWithColor(bg) onNavigationBar:navigationBar];
        [self ra_setChromeUnderlayColor:bg onNavigationBar:navigationBar];
    }
}

+ (void)ra_hideScrollEdgeEffectViewsInView:(UIView *)view
{
    if (!view) {
        return;
    }
    NSString *name = NSStringFromClass(view.class);
    // iOS 26 and later can leave a backdrop view after the top edge effect is hidden.
    if ([name containsString:@"ScrollEdgeEffect"] || [name containsString:@"BackdropView"]) {
        view.hidden = YES;
        view.alpha = 0;
        view.userInteractionEnabled = NO;
    }
    for (UIView *sub in view.subviews) {
        [self ra_hideScrollEdgeEffectViewsInView:sub];
    }
}

+ (void)ra_disableTopScrollEdgeFrostOnScrollView:(UIScrollView *)scrollView
{
    if (!scrollView) {
        return;
    }
    if (@available(iOS 26.0, *)) {
        // soft/hard Scroll Edge Effect = 设计师看到的「磨砂透明」
        RAHideTopScrollEdgeEffect(scrollView);
        [self ra_hideScrollEdgeEffectViewsInView:scrollView];
    }
}

+ (void)ra_disableTopScrollEdgeFrostInViewHierarchy:(UIView *)root
{
    if (!root) {
        return;
    }
    if (@available(iOS 26.0, *)) {
        if ([root isKindOfClass:[UIScrollView class]]) {
            RAHideTopScrollEdgeEffect((UIScrollView *)root);
        }
        [self ra_hideScrollEdgeEffectViewsInView:root];
        for (UIView *subview in root.subviews) {
            [self ra_disableTopScrollEdgeFrostInViewHierarchy:subview];
        }
    }
}

+ (void)ra_applyScrollFadeToNavigationBar:(UINavigationBar *)navigationBar
                                     alpha:(CGFloat)alpha
                                 tintColor:(UIColor *)tintColor
                                titleColor:(UIColor *)titleColor
{
    [self ra_applyScrollFadeToNavigationBar:navigationBar
                                       alpha:alpha
                                   tintColor:tintColor
                                  titleColor:titleColor
                        associatedScrollView:nil];
}

+ (void)ra_applyScrollFadeImmediateToNavigationBar:(UINavigationBar *)navigationBar
                                              alpha:(CGFloat)alpha
                                          tintColor:(UIColor *)tintColor
                                         titleColor:(UIColor *)titleColor
                               associatedScrollView:(UIScrollView *)scrollView
{
    if (!navigationBar) {
        return;
    }

    CGFloat clamped = MAX(0.0, MIN(1.0, alpha));
    BOOL fullyClear = (clamped <= 0.001);
    BOOL opaque = (clamped >= 0.999);
    UIColor *resolvedTint = tintColor ?: (fullyClear ? [UIColor whiteColor] : RANavigationBarTextColor());
    UIColor *resolvedTitle = titleColor ?: RANavigationBarRGBA(51, 51, 51, clamped);
    UIColor *barImageColor = fullyClear ? [UIColor clearColor] : RANavigationBarRGBA(255, 255, 255, clamped);

    navigationBar.tintColor = resolvedTint;
    navigationBar.barTintColor = fullyClear ? [UIColor clearColor] : nil;
    navigationBar.backgroundColor = fullyClear ? [UIColor clearColor] : barImageColor;
    [self ra_setBackgroundImage:RANavigationBarImageWithColor(barImageColor) onNavigationBar:navigationBar];
    [self ra_setChromeUnderlayColor:fullyClear ? nil : barImageColor onNavigationBar:navigationBar];
    [navigationBar setShadowImage:[UIImage new]];
    [navigationBar setTitleTextAttributes:@{NSForegroundColorAttributeName: resolvedTitle}];

    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *app =
        [self ra_scrollFadeAppearanceWithAlpha:clamped
                                      tintColor:resolvedTint
                                     titleColor:resolvedTitle];
        [self ra_applyAppearance:app toNavigationBar:navigationBar translucent:!opaque];
    } else {
        navigationBar.translucent = !opaque;
    }

    if (!opaque) {
        [self ra_disableTopScrollEdgeFrostOnScrollView:scrollView];
        UIView *host = scrollView ?: navigationBar.superview;
        [self ra_disableTopScrollEdgeFrostInViewHierarchy:host];
    }
}

+ (void)ra_applyScrollFadeToNavigationBar:(UINavigationBar *)navigationBar
                                     alpha:(CGFloat)alpha
                                 tintColor:(UIColor *)tintColor
                                titleColor:(UIColor *)titleColor
                      associatedScrollView:(UIScrollView *)scrollView
{
    [self ra_applyScrollFadeImmediateToNavigationBar:navigationBar
                                                alpha:alpha
                                            tintColor:tintColor
                                           titleColor:titleColor
                                 associatedScrollView:scrollView];

    // Run again next turn so a scroll view that appears with the first layout drops edge frost.
    if (alpha < 0.999) {
        __weak UINavigationBar *weakBar = navigationBar;
        __weak UIScrollView *weakScroll = scrollView;
        UIColor *tint = tintColor;
        UIColor *title = titleColor;
        CGFloat capturedAlpha = alpha;
        dispatch_async(dispatch_get_main_queue(), ^{
            UINavigationBar *bar = weakBar;
            if (!bar) {
                return;
            }
            UIScrollView *scroll = weakScroll;
            if (!scroll) {
                UINavigationController *nav = [self ra_navigationControllerForNavigationBar:bar];
                UIView *host = nav.topViewController.isViewLoaded ? nav.topViewController.view : nil;
                if (host) {
                    [self ra_disableTopScrollEdgeFrostInViewHierarchy:host];
                }
            }
            [UIView performWithoutAnimation:^{
                [self ra_applyScrollFadeImmediateToNavigationBar:bar
                                                            alpha:capturedAlpha
                                                        tintColor:tint
                                                       titleColor:title
                                             associatedScrollView:scroll];
            }];
        });
    }
}

+ (void)ra_applySolidBarWithTitleAlphaToNavigationBar:(UINavigationBar *)navigationBar
                                                 alpha:(CGFloat)alpha
                                             tintColor:(UIColor *)tintColor
                                            titleColor:(UIColor *)titleColor
                                  associatedScrollView:(UIScrollView *)scrollView
{
    if (!navigationBar) {
        return;
    }

    CGFloat clamped = MAX(0.0, MIN(1.0, alpha));
    UIColor *barColor = [UIColor whiteColor];
    UIColor *resolvedTint = tintColor ?: RANavigationBarTextColor();
    UIColor *resolvedTitle = titleColor ?: RANavigationBarRGBA(51, 51, 51, clamped);

    navigationBar.tintColor = resolvedTint;
    navigationBar.barTintColor = barColor;
    navigationBar.backgroundColor = barColor;
    [self ra_setBackgroundImage:RANavigationBarImageWithColor(barColor) onNavigationBar:navigationBar];
    [self ra_setChromeUnderlayColor:barColor onNavigationBar:navigationBar];
    [navigationBar setShadowImage:RANavigationBarImageWithColor(barColor)];
    [navigationBar setTitleTextAttributes:@{NSForegroundColorAttributeName: resolvedTitle}];

    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *app =
        [self ra_opaqueAppearanceWithBackgroundColor:barColor
                                            tintColor:resolvedTint
                                          shadowColor:barColor];
        app.titleTextAttributes = @{NSForegroundColorAttributeName: resolvedTitle};
        [self ra_applyAppearance:app toNavigationBar:navigationBar translucent:NO];
    } else {
        navigationBar.translucent = NO;
    }

    [self ra_disableTopScrollEdgeFrostOnScrollView:scrollView];
}

+ (void)ra_applyOpaqueTransitionHoldToNavigationBar:(UINavigationBar *)navigationBar
                                          titleAlpha:(CGFloat)titleAlpha
{
    if (!navigationBar) {
        return;
    }
    CGFloat clamped = MAX(0.0, MIN(1.0, titleAlpha));
    UIColor *barColor = [UIColor whiteColor];
    // 标题跟目标页 alpha（0 则转场中不显示）；按钮保持黑色，避免个人主页/粮坑「更多」被误藏。
    UIColor *titleColor = RANavigationBarRGBA(51, 51, 51, clamped);

    navigationBar.tintColor = RANavigationBarTextColor();
    navigationBar.barTintColor = barColor;
    navigationBar.backgroundColor = barColor;
    [self ra_setBackgroundImage:RANavigationBarImageWithColor(barColor) onNavigationBar:navigationBar];
    // 转场中必须先垫上状态栏区，否则会出现「栏体白、状态栏透」两截。
    [self ra_setChromeUnderlayColor:barColor onNavigationBar:navigationBar];
    [navigationBar setShadowImage:RANavigationBarImageWithColor(barColor)];
    [navigationBar setTitleTextAttributes:@{NSForegroundColorAttributeName: titleColor}];

    if (@available(iOS 15.0, *)) {
        UINavigationBarAppearance *app =
        [self ra_opaqueAppearanceWithBackgroundColor:barColor
                                            tintColor:RANavigationBarTextColor()
                                          shadowColor:barColor];
        app.titleTextAttributes = @{NSForegroundColorAttributeName: titleColor};
        [self ra_applyAppearance:app toNavigationBar:navigationBar translucent:NO];
    } else {
        navigationBar.translucent = NO;
    }
}


+ (CGFloat)ra_chromeUnderlayHeightForNavigationBar:(UINavigationBar *)navigationBar
{
    CGFloat row = 44.0;
    UINavigationController *nav = [self ra_navigationControllerForNavigationBar:navigationBar];
    if ([nav isKindOfClass:[RANavigationController class]]) {
        RANavigationController *raNav = (RANavigationController *)nav;
        CGFloat systemBar = CGRectGetHeight(navigationBar.bounds);
        if (systemBar < 1.0) {
            systemBar = 44.0;
        }
        row = RANavigationContentRowHeight(raNav.ra_heightStrategy,
                                           raNav.ra_customChromeContentHeight,
                                           systemBar);
    }
    return RANavigationBarStatusBarHeight() + row;
}

@end
