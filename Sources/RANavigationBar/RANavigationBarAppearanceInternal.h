//
//  RANavigationBarAppearanceInternal.h
//  RANavigationBar
//

#import "RANavigationBarAppearance.h"
#import "RANavigationController.h"

@interface RANavigationBarAppearance (RARegistry)
- (void)ra_registerNavigationController:(RANavigationController *)navigationController;
@end

@interface RANavigationController (RASharedAppearance)
- (void)ra_noteSharedAppearanceChanged;
/// Re-reads the scroll-collapse configuration for the page on top and attaches to its scroll view.
- (void)ra_refreshMinimizationForViewController:(UIViewController *)viewController;
@end
