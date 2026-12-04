//
//  RANavigationBarUtilities.m
//  RANavigationBar
//

#import "RANavigationBarUtilities.h"
#import "RANavigationBarAppearance.h"
#import "RANavigationProxyBar.h"

#if __has_include("resource_bundle_accessor.h")
#import "resource_bundle_accessor.h"
#define RANAV_HAS_SPM_RESOURCE_BUNDLE 1
#endif

static NSBundle *RANavigationBarAssetBundle(void)
{
#if RANAV_HAS_SPM_RESOURCE_BUNDLE
    // SwiftPM may expose this as an NSBundle * symbol or a zero-arg function.
    return SWIFTPM_MODULE_BUNDLE;
#else
    static NSBundle *bundle = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSBundle *classBundle = [NSBundle bundleForClass:[RANavigationProxyBar class]];
        NSArray<NSString *> *names = @[
            @"RANavigationBar_RANavigationBar",
            @"RANavigationBar",
        ];
        for (NSString *name in names) {
            NSURL *url = [classBundle URLForResource:name withExtension:@"bundle"];
            if (!url) {
                continue;
            }
            NSBundle *candidate = [NSBundle bundleWithURL:url];
            if (candidate) {
                bundle = candidate;
                break;
            }
        }
        if (!bundle) {
            bundle = classBundle ?: [NSBundle mainBundle];
        }
    });
    return bundle;
#endif
}

BOOL RANavigationBarHasSideStatusChrome(UIWindow *window)
{
    if (!window) {
        return NO;
    }
    CGRect status = CGRectZero;
    if (@available(iOS 13.0, *)) {
        status = window.windowScene.statusBarManager.statusBarFrame;
    }
    CGFloat h = CGRectGetHeight(status);
    CGFloat w = CGRectGetWidth(status);
    // Duo sometimes reports a ~2pt-tall, full-width status frame.
    if (h > 0.0 && h < 8.0 && w > h * 10.0) {
        return YES;
    }
    // More reliably (and when statusBarFrame is still zero): the side circle shows up as a
    // large *asymmetric* trailing safe-area inset (classic phones keep left≈right).
    // Check every window in the scene — fully/half-open Duo can put the island on a
    // sibling window while the key window still reports right=0 briefly.
    UIEdgeInsets safe = window.safeAreaInsets;
    if (safe.right >= 40.0 && safe.right > safe.left + 20.0) {
        return YES;
    }
    if (@available(iOS 13.0, *)) {
        for (UIWindow *candidate in window.windowScene.windows) {
            UIEdgeInsets inset = candidate.safeAreaInsets;
            if (inset.right >= 40.0 && inset.right > inset.left + 20.0) {
                return YES;
            }
        }
    }
    return NO;
}

CGFloat RANavigationBarSideStatusTrailingSafeInset(UIWindow *window)
{
    if (!window) {
        return 0.0;
    }
    CGFloat trailSafe = window.safeAreaInsets.right;
    if (@available(iOS 13.0, *)) {
        for (UIWindow *candidate in window.windowScene.windows) {
            trailSafe = MAX(trailSafe, candidate.safeAreaInsets.right);
        }
    }
    // Only treat asymmetric trailing insets as the side-status island.
    if (trailSafe >= 40.0 && trailSafe > window.safeAreaInsets.left + 20.0) {
        return trailSafe;
    }
    // Scene sibling may hold the island while this window's right is still 0.
    if (@available(iOS 13.0, *)) {
        for (UIWindow *candidate in window.windowScene.windows) {
            UIEdgeInsets inset = candidate.safeAreaInsets;
            if (inset.right >= 40.0 && inset.right > inset.left + 20.0) {
                return inset.right;
            }
        }
    }
    return 0.0;
}

void RANavigationBarChromeHorizontalInsets(UIWindow *window,
                                           CGFloat *leadingInset,
                                           CGFloat *trailingInset)
{
    const CGFloat kDefault = 16.0;
    // Duo Open (669) measured vs UINavigationBar Liquid Glass (Collapse=Never):
    //   leading platter/button minX ≈ 24; trailing shared platter maxX ≈ 519 → R ≈ 150.
    // time|wifi often reports safe.right==0 while the island still covers the trail —
    // fallback island 134 → trail 150 (not the older flat-chrome 144→160 guess).
    const CGFloat kDuoUnreportedIsland = 134.0;
    if (RANavigationBarHasSideStatusChrome(window)) {
        CGFloat trailSafe = RANavigationBarSideStatusTrailingSafeInset(window);
        BOOL unreported = (trailSafe < 40.0);
        if (unreported) {
            trailSafe = kDuoUnreportedIsland;
        }
        CGFloat duoTrailing = trailSafe + kDefault;
        // System uses ≈24 on both portrait and wide Duo open postures (not 36).
        const CGFloat duoLeading = 24.0;
        if (leadingInset) {
            *leadingInset = duoLeading;
        }
        if (trailingInset) {
            *trailingInset = MAX(kDefault, duoTrailing);
        }
        return;
    }
    if (leadingInset) {
        *leadingInset = kDefault;
    }
    if (trailingInset) {
        *trailingInset = kDefault;
    }
}

/// Vertical content floor above the nav content row on side-status devices (iPhone Duo).
/// System `UINavigationBar.frame.minY` is ≈24 in portrait and landscape; the ~2pt
/// `statusBarFrame` strip must not be used as layout padding.
static CGFloat RANavigationBarSideStatusTopFloor(UIWindow *window,
                                                 UINavigationController *navigationController)
{
    if (navigationController) {
        UINavigationBar *bar = navigationController.navigationBar;
        CGFloat y = CGRectGetMinY(bar.frame);
        CGFloat h = CGRectGetHeight(bar.bounds);
        if (h < 1.0) {
            h = CGRectGetHeight(bar.frame);
        }
        // Visible system bar: trust its origin (matches safe-area chrome above the row).
        if (!navigationController.isNavigationBarHidden && y > 0.5 && y < 120.0) {
            return y;
        }
        CGFloat safeTop = window.safeAreaInsets.top;
        // Hidden bar parked at -safeTop while safeTop still includes the content row
        // (e.g. safeTop 82, barH 58 → floor 24).
        if (h > 0.5 && safeTop > h + 1.0) {
            CGFloat parkedY = y;
            if (fabs((-parkedY) - safeTop) < 1.5 || safeTop >= 60.0) {
                return MAX(0.0, safeTop - h);
            }
        }
    }
    // Window safeTop is often 0 on Duo while the system bar still sits at y≈24.
    (void)window;
    return 24.0;
}

CGFloat RANavigationBarTopSafeInset(UIWindow *window, UINavigationController *navigationController)
{
    if (!window) {
        return RANavigationBarStatusBarHeight();
    }
    // Duo / side-status: never use the short status strip (~2pt) or a zero window top as
    // the chrome floor — system nav keeps a ~24pt floor + content row (≈58 with Liquid Glass).
    if (RANavigationBarHasSideStatusChrome(window)) {
        return RANavigationBarSideStatusTopFloor(window, navigationController);
    }

    CGFloat safeTop = window.safeAreaInsets.top;
    if (safeTop < 0.5) {
        return RANavigationBarStatusBarHeight();
    }
    // Classic phones: hiding the system bar usually already reports notch-only safeTop.
    // Only strip when the hidden bar is clearly parked inside safeTop.
    if (navigationController && navigationController.isNavigationBarHidden) {
        UINavigationBar *bar = navigationController.navigationBar;
        CGFloat barH = CGRectGetHeight(bar.bounds);
        if (barH < 1.0) {
            barH = CGRectGetHeight(bar.frame);
        }
        CGFloat parkedY = CGRectGetMinY(bar.frame);
        if (barH > 0.5 &&
            fabs((-parkedY) - safeTop) < 1.5 &&
            safeTop > barH + 1.0) {
            return MAX(0.0, safeTop - barH);
        }
    }
    return safeTop;
}

CGFloat RANavigationBarStatusBarHeight(void)
{
    // Top safe inset is the layout truth. statusBarFrame describes the status UI chrome
    // (a side island on Duo) and must not drive vertical navigation padding.
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) {
                continue;
            }
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            if (windowScene.activationState != UISceneActivationStateForegroundActive &&
                windowScene.activationState != UISceneActivationStateForegroundInactive) {
                continue;
            }
            UIWindow *key = nil;
            for (UIWindow *window in windowScene.windows) {
                if (window.isKeyWindow) {
                    key = window;
                    break;
                }
            }
            UIWindow *window = key ?: windowScene.windows.firstObject;
            if (window) {
                UIViewController *root = window.rootViewController;
                UINavigationController *nav = nil;
                if ([root isKindOfClass:[UINavigationController class]]) {
                    nav = (UINavigationController *)root;
                } else {
                    nav = root.navigationController;
                }
                // Prefer TopSafeInset even when window.safeTop is 0 (Duo side-status).
                if (window.safeAreaInsets.top > 0.5 || RANavigationBarHasSideStatusChrome(window)) {
                    return RANavigationBarTopSafeInset(window, nav);
                }
            }
            // Last resort only: some early-layout paths have not applied safe area yet.
            // Do NOT use a short Duo status strip (<8pt) as vertical padding.
            CGFloat statusFrameHeight = CGRectGetHeight(windowScene.statusBarManager.statusBarFrame);
            if (statusFrameHeight >= 8.0) {
                return statusFrameHeight;
            }
        }
    }
    return 20.0;
}

NSInteger RANavigationBarVerticalBarEdge(UITraitCollection *traits)
{
#if defined(__IPHONE_27_0) && (__IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0)
    if (!traits) {
        return 0;
    }
    if (@available(iOS 27.0, *)) {
        switch (traits.verticalBarEdge) {
            case UIVerticalBarEdgeLeading:
                return 1;
            case UIVerticalBarEdgeTrailing:
                return 2;
            case UIVerticalBarEdgeUnspecified:
            default:
                return 0;
        }
    }
#else
    (void)traits;
#endif
    return 0;
}

UIColor *RANavigationBarTextColor(void)
{
    return [RANavigationBarAppearance sharedAppearance].tintColor;
}

UIImage *RANavigationBarImageWithColor(UIColor *color)
{
    UIColor *fill = color ?: [UIColor clearColor];
    CGRect rect = CGRectMake(0.0, 0.0, 1.0, 1.0);
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.opaque = NO;
    format.scale = 1.0;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:rect.size format:format];
    return [renderer imageWithActions:^(UIGraphicsImageRendererContext *_Nonnull context) {
        (void)context;
        [fill setFill];
        UIRectFill(rect);
    }];
}

UIImage *RANavigationBarBackImage(void)
{
    static UIImage *image = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSMutableArray<NSBundle *> *bundles = [NSMutableArray array];
        NSBundle *assetBundle = RANavigationBarAssetBundle();
        if (assetBundle) {
            [bundles addObject:assetBundle];
        }
        NSBundle *classBundle = [NSBundle bundleForClass:[RANavigationProxyBar class]];
        if (classBundle && classBundle != assetBundle) {
            [bundles addObject:classBundle];
        }
        [bundles addObject:[NSBundle mainBundle]];

        UIImage *bundled = nil;
        for (NSBundle *bundle in bundles) {
            bundled = [UIImage imageNamed:@"RANavigationBarBack"
                                 inBundle:bundle
            compatibleWithTraitCollection:nil];
            if (bundled) {
                break;
            }
        }
        if (bundled) {
            image = [bundled imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
            return;
        }
        UIImageSymbolConfiguration *configuration =
            [UIImageSymbolConfiguration configurationWithPointSize:17.0 weight:UIImageSymbolWeightSemibold];
        UIImage *symbol = [UIImage systemImageNamed:@"chevron.backward" withConfiguration:configuration];
        if (!symbol) {
            symbol = [UIImage systemImageNamed:@"chevron.backward"];
        }
        image = [symbol imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] ?: [[UIImage alloc] init];
    });
    return image;
}

void RANavigationBarSetInteractiveContentPopEnabled(UINavigationController *navigationController, BOOL enabled)
{
    if (!navigationController) {
        return;
    }
    SEL getter = NSSelectorFromString(@"interactiveContentPopGestureRecognizer");
    if (![navigationController respondsToSelector:getter]) {
        return;
    }
    IMP implementation = [navigationController methodForSelector:getter];
    if (!implementation) {
        return;
    }
    UIGestureRecognizer *(*function)(id, SEL) = (void *)implementation;
    UIGestureRecognizer *gesture = function(navigationController, getter);
    if ([gesture isKindOfClass:[UIGestureRecognizer class]]) {
        gesture.enabled = enabled;
    }
}
