//
//  RANavigationProxyBar.m
//  RANavigationBar
//
//  Scaffold: wire full proxy-bar layout/sync in a follow-up extraction from product code.
//

#import "RANavigationProxyBar.h"

static const CGFloat kRAProxyContentRowHeight = 44.0;

@implementation RANavigationProxyBar

- (instancetype)initWithFrame:(CGRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _heightStrategy = RANavigationHeightStrategyStatusPlus44;
        _customContentHeight = kRAProxyContentRowHeight;
        _liquidGlassMode = RANavigationLiquidGlassModeDisabled;
        self.backgroundColor = UIColor.whiteColor;
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    }
    return self;
}

- (CGFloat)barHeight
{
    CGFloat status = 0.0;
    if (@available(iOS 13.0, *)) {
        UIWindow *window = self.window;
        if (!window) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:[UIWindowScene class]]) { continue; }
                UIWindowScene *ws = (UIWindowScene *)scene;
                if (ws.activationState != UISceneActivationStateForegroundActive &&
                    ws.activationState != UISceneActivationStateForegroundInactive) {
                    continue;
                }
                window = ws.windows.firstObject;
                if (window) { break; }
            }
        }
        status = window.windowScene.statusBarManager.statusBarFrame.size.height;
    }
    if (status < 1.0) {
        status = 20.0;
    }
    CGFloat systemBar = 44.0;
    CGFloat row = RANavigationContentRowHeight(self.heightStrategy,
                                               self.customContentHeight,
                                               systemBar);
    return status + row;
}

- (void)ra_layoutInHostView:(UIView *)hostView
{
    if (!hostView) { return; }
    if (self.superview != hostView) {
        [hostView addSubview:self];
    }
    CGFloat width = CGRectGetWidth(hostView.bounds);
    CGFloat height = self.barHeight;
    self.frame = CGRectMake(0, 0, width, height);
    [hostView bringSubviewToFront:self];
}

- (void)ra_layoutInNavigationView:(UIView *)navView
{
    [self ra_layoutInHostView:navView];
}

- (void)ra_bindToViewController:(UIViewController *)vc
           navigationController:(UINavigationController *)nav
{
    (void)vc;
    (void)nav;
    // TODO: KVO / navigationItem observation + sync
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
    (void)item;
    (void)canGoBack;
    (void)backTarget;
    (void)backAction;
    (void)transitionSafe;
    // TODO: mirror title / bar button items into chrome
}

- (void)ra_setBarBackgroundColor:(UIColor *)color
{
    self.backgroundColor = color ?: UIColor.whiteColor;
}

- (void)ra_detachHostedTitleViewForOwnedChrome
{
    // TODO: resign first responder / detach hosted titleView
}

+ (BOOL)ra_isPlaceholderTitleView:(UIView *)view
{
    (void)view;
    return NO;
}

@end
