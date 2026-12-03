//
//  RANavigationController.m
//  RANavigationBar
//
//  Scaffold: hide system bar + attach per-VC proxy chrome. Full gesture / inset
//  logic lands with the product extraction.
//

#import "RANavigationController.h"
#import "RANavigationProxyBar.h"
#import "UIViewController+RANavigationBar.h"
#import "UIBarButtonItem+RANavigationBar.h"
#import <objc/runtime.h>

@implementation RANavigationController

- (instancetype)initWithRootViewController:(UIViewController *)rootViewController
{
    self = [super initWithRootViewController:rootViewController];
    if (self) {
        [self ra_commonInit];
    }
    return self;
}

- (instancetype)initWithNavigationBarClass:(Class)navigationBarClass toolbarClass:(Class)toolbarClass
{
    self = [super initWithNavigationBarClass:navigationBarClass toolbarClass:toolbarClass];
    if (self) {
        [self ra_commonInit];
    }
    return self;
}

- (void)ra_commonInit
{
    self.delegate = self;
    _ra_heightStrategy = RANavigationHeightStrategyStatusPlus44;
    _ra_customChromeContentHeight = 44.0;
    _ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    [self setNavigationBarHidden:YES animated:NO];
}

#pragma mark - Proxy access

- (RANavigationProxyBar *)ra_navigationProxyBar
{
    return self.topViewController.ra_navigationBar;
}

- (RANavigationProxyBar *)ra_navigationBarForViewController:(UIViewController *)vc
{
    return vc.ra_navigationBar;
}

- (void)ra_ensureProxyBarForViewController:(UIViewController *)vc
{
    if (!vc || [vc ra_ownsNavigationChrome] || !vc.isViewLoaded) {
        return;
    }
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (!bar) {
        bar = [[RANavigationProxyBar alloc] initWithFrame:CGRectZero];
        objc_setAssociatedObject(vc, @selector(ra_navigationBar), bar, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    bar.heightStrategy = self.ra_heightStrategy;
    bar.customContentHeight = self.ra_customChromeContentHeight;
    bar.liquidGlassMode = self.ra_liquidGlassMode;
    [bar ra_setBarBackgroundColor:[vc ra_navigationProxyBarBackgroundColor]];
    [bar ra_layoutInHostView:vc.view];
    [bar ra_bindToViewController:vc navigationController:self];
    if (self.ra_liquidGlassMode == RANavigationLiquidGlassModeDisabled) {
        for (UIBarButtonItem *item in vc.navigationItem.leftBarButtonItems ?: @[]) {
            [item ra_disableLiquidGlassIfNeeded];
        }
        for (UIBarButtonItem *item in vc.navigationItem.rightBarButtonItems ?: @[]) {
            [item ra_disableLiquidGlassIfNeeded];
        }
    }
}

- (void)ra_syncNavigationProxyForViewController:(UIViewController *)vc
{
    [self ra_ensureProxyBarForViewController:vc];
    [self ra_syncNavigationProxyContentForViewController:vc transitionSafe:NO];
}

- (void)ra_syncNavigationProxyContentForViewController:(UIViewController *)vc
                                        transitionSafe:(BOOL)transitionSafe
{
    if (!vc || [vc ra_ownsNavigationChrome]) { return; }
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (!bar) { return; }
    BOOL canGoBack = self.viewControllers.count > 1;
    [bar ra_applyNavigationItem:vc.navigationItem
                      canGoBack:canGoBack
                     backTarget:self
                     backAction:@selector(ra_proxyBack:)
                 transitionSafe:transitionSafe];
}

- (void)ra_syncNavigationBarOnWillAppearForViewController:(UIViewController *)vc
{
    [self setNavigationBarHidden:YES animated:NO];
    [self ra_syncNavigationProxyForViewController:vc];
}

- (void)ra_handleViewControllerDidLayoutSubviews:(UIViewController *)vc
{
    if (!vc || [vc ra_ownsNavigationChrome]) { return; }
    RANavigationProxyBar *bar = vc.ra_navigationBar;
    if (bar) {
        [bar ra_layoutInHostView:vc.view];
    }
}

- (void)ra_proxyBack:(id)sender
{
    (void)sender;
    [self popViewControllerAnimated:YES];
}

#pragma mark - UINavigationControllerDelegate

- (void)navigationController:(UINavigationController *)navigationController
      willShowViewController:(UIViewController *)viewController
                    animated:(BOOL)animated
{
    (void)navigationController;
    (void)animated;
    [self setNavigationBarHidden:YES animated:NO];
    [self ra_ensureProxyBarForViewController:viewController];
}

- (void)navigationController:(UINavigationController *)navigationController
       didShowViewController:(UIViewController *)viewController
                    animated:(BOOL)animated
{
    (void)navigationController;
    (void)animated;
    [self ra_syncNavigationProxyForViewController:viewController];
}

@end
