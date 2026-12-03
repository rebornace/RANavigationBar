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
@end
