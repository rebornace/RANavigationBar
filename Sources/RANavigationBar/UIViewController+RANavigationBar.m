//
//  UIViewController+RANavigationBar.m
//  RANavigationBar
//

#import "UIViewController+RANavigationBar.h"
#import "RANavigationProxyBar.h"
#import "RANavigationController.h"
#import <objc/runtime.h>

@implementation UIViewController (RANavigationBar)

- (RANavigationProxyBar *)ra_navigationBar
{
    return objc_getAssociatedObject(self, @selector(ra_navigationBar));
}

- (BOOL)ra_prefersImmersiveNavigationBar
{
    return NO;
}

- (BOOL)ra_ownsNavigationChrome
{
    return [self ra_prefersImmersiveNavigationBar];
}

- (CGFloat)ra_navigationChromeHeight
{
    if ([self ra_ownsNavigationChrome]) {
        CGFloat status = 0.0;
        if (@available(iOS 13.0, *)) {
            status = self.view.window.windowScene.statusBarManager.statusBarFrame.size.height;
        }
        if (status < 1.0) { status = 20.0; }
        return status + 44.0;
    }
    RANavigationProxyBar *bar = self.ra_navigationBar;
    if (bar) {
        return bar.barHeight;
    }
    UINavigationController *nav = self.navigationController;
    if ([nav isKindOfClass:[RANavigationController class]]) {
        RANavigationController *raNav = (RANavigationController *)nav;
        CGFloat status = 0.0;
        if (@available(iOS 13.0, *)) {
            status = self.view.window.windowScene.statusBarManager.statusBarFrame.size.height;
        }
        if (status < 1.0) { status = 20.0; }
        CGFloat row = RANavigationContentRowHeight(raNav.ra_heightStrategy,
                                                   raNav.ra_customChromeContentHeight,
                                                   44.0);
        return status + row;
    }
    CGFloat status = 0.0;
    if (@available(iOS 13.0, *)) {
        status = self.view.window.windowScene.statusBarManager.statusBarFrame.size.height;
    }
    if (status < 1.0) { status = 20.0; }
    return status + 44.0;
}

- (UIColor *)ra_navigationProxyBarBackgroundColor
{
    return UIColor.whiteColor;
}

- (void)ra_alignSubviewTopToChrome:(UIView *)subview
{
    if (!subview) { return; }
    CGFloat top = [self ra_navigationChromeHeight];
    [self ra_setViewTopConstraintConstant:top forSubview:subview];
}

- (BOOL)ra_setViewTopConstraintConstant:(CGFloat)constant forSubview:(UIView *)subview
{
    if (!subview || !self.isViewLoaded) { return NO; }
    for (NSLayoutConstraint *c in self.view.constraints) {
        BOOL involves = (c.firstItem == subview || c.secondItem == subview);
        if (!involves) { continue; }
        BOOL isTop = (c.firstAttribute == NSLayoutAttributeTop ||
                      c.secondAttribute == NSLayoutAttributeTop);
        if (!isTop) { continue; }
        c.constant = constant;
        return YES;
    }
    return NO;
}

@end

@implementation UINavigationController (RANavigationInteractivePop)

- (void)ra_setInteractivePopEnabled:(BOOL)enabled
{
    self.interactivePopGestureRecognizer.enabled = enabled;
}

@end
