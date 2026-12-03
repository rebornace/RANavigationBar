//
//  UIBarButtonItem+RANavigationBar.m
//  RANavigationBar
//

#import "UIBarButtonItem+RANavigationBar.h"
#import <objc/runtime.h>

static const void *kRAFlatBackItemKey = &kRAFlatBackItemKey;
static const void *kRAEdgeAlignedKey = &kRAEdgeAlignedKey;
static const CGFloat kRABarButtonEdgePull = 12.0;
static const CGFloat kRABarButtonSide = 44.0;

@implementation UIBarButtonItem (RANavigationBar)

+ (NSDictionary<NSAttributedStringKey, id> *)ra_defaultTitleTextAttributes
{
    return @{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.2 alpha:1.0],
    };
}

- (void)ra_disableLiquidGlassIfNeeded
{
    if (@available(iOS 26.0, *)) {
        if (![NSThread isMainThread] || self.isProxy) {
            return;
        }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
        if ([self respondsToSelector:@selector(setHidesSharedBackground:)] &&
            !self.hidesSharedBackground) {
            self.hidesSharedBackground = YES;
        }
#pragma clang diagnostic pop
    }
}

- (void)ra_applyDefaultTitleStyle
{
    [self ra_disableLiquidGlassIfNeeded];
    if (self.title.length == 0) {
        return;
    }
    NSDictionary *attrs = [UIBarButtonItem ra_defaultTitleTextAttributes];
    [self setTitleTextAttributes:attrs forState:UIControlStateNormal];
    [self setTitleTextAttributes:attrs forState:UIControlStateHighlighted];
    [self setTitleTextAttributes:attrs forState:UIControlStateDisabled];
}

+ (instancetype)ra_itemWithTitle:(NSString *)title
                          target:(id)target
                          action:(SEL)action
{
    UIBarButtonItem *item = [[self alloc] initWithTitle:title
                                                  style:UIBarButtonItemStylePlain
                                                 target:target
                                                 action:action];
    [item ra_applyDefaultTitleStyle];
    return item;
}

+ (instancetype)ra_flatBackItemWithTarget:(id)target action:(SEL)action
{
    UIImage *image = [UIImage systemImageNamed:@"chevron.backward"];
    UIBarButtonItem *item = [[self alloc] initWithImage:image
                                                  style:UIBarButtonItemStylePlain
                                                 target:target
                                                 action:action];
    objc_setAssociatedObject(item, kRAFlatBackItemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [item ra_disableLiquidGlassIfNeeded];
    return item;
}

+ (instancetype)ra_proxyBarBackItemWithTarget:(id)target action:(SEL)action
{
    return [self ra_flatBackItemWithTarget:target action:action];
}

- (BOOL)ra_isFlatBackItem
{
    return [objc_getAssociatedObject(self, kRAFlatBackItemKey) boolValue];
}

- (BOOL)ra_isEdgeAligned
{
    return [objc_getAssociatedObject(self, kRAEdgeAlignedKey) boolValue];
}

- (instancetype)ra_itemByAligningToBarEdgeLeading:(BOOL)isLeading
{
    if (self.ra_isEdgeAligned || !self.image) {
        return self;
    }
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setImage:self.image forState:UIControlStateNormal];
    button.frame = CGRectMake(0, 0, kRABarButtonSide, kRABarButtonSide);
    CGFloat pull = kRABarButtonEdgePull;
    if (isLeading) {
        button.imageEdgeInsets = UIEdgeInsetsMake(0, -pull, 0, pull);
    } else {
        button.imageEdgeInsets = UIEdgeInsetsMake(0, pull, 0, -pull);
    }
    [button addTarget:self.target action:self.action forControlEvents:UIControlEventTouchUpInside];
    UIBarButtonItem *wrapped = [[UIBarButtonItem alloc] initWithCustomView:button];
    objc_setAssociatedObject(wrapped, kRAEdgeAlignedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.ra_isFlatBackItem) {
        objc_setAssociatedObject(wrapped, kRAFlatBackItemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return wrapped;
}

@end
