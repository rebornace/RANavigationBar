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

CGFloat RANavigationBarStatusBarHeight(void)
{
    CGFloat height = 0.0;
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
            height = CGRectGetHeight(windowScene.statusBarManager.statusBarFrame);
            if (height > 0.5) {
                return height;
            }
            for (UIWindow *window in windowScene.windows) {
                if (window.isKeyWindow && window.safeAreaInsets.top > 0.5) {
                    return window.safeAreaInsets.top;
                }
            }
            UIWindow *fallback = windowScene.windows.firstObject;
            if (fallback.safeAreaInsets.top > 0.5) {
                return fallback.safeAreaInsets.top;
            }
        }
    }
    return height > 0.5 ? height : 20.0;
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
