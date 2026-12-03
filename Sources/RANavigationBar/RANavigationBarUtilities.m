//
//  RANavigationBarUtilities.m
//  RANavigationBar
//

#import "RANavigationBarUtilities.h"
#import "RANavigationProxyBar.h"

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
    return [UIColor colorWithRed:51.0 / 255.0 green:51.0 / 255.0 blue:51.0 / 255.0 alpha:1.0];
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
        NSBundle *libraryBundle = [NSBundle bundleForClass:[RANavigationProxyBar class]];
        NSArray<NSBundle *> *bundles = @[ [NSBundle mainBundle], libraryBundle ];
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
