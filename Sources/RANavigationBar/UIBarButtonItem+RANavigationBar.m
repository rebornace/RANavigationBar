//
//  UIBarButtonItem+RANavigationBar.m
//  RANavigationBar
//

#import "UIBarButtonItem+RANavigationBar.h"
#import "RANavigationBarUtilities.h"
#import <objc/runtime.h>

static const void *kRAFlatBackItemKey = &kRAFlatBackItemKey;
static const void *kRAEdgeAlignedKey = &kRAEdgeAlignedKey;

/// System bars inset bar content by about 16pt. Pull icons outward 12pt to sit near a 4pt custom inset.
static const CGFloat kRABarButtonEdgePull = 12.0;
static const CGFloat kRABarButtonSide = 44.0;

@implementation UIBarButtonItem (RANavigationBar)

+ (void)load
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        // 改 title 后系统可能短暂回落到默认大字号，统一在 setTitle: 后重刷样式
        Method original = class_getInstanceMethod(self, @selector(setTitle:));
        Method swizzled = class_getInstanceMethod(self, @selector(ra_setTitle:));
        if (original && swizzled) {
            method_exchangeImplementations(original, swizzled);
        }
    });
}

+ (NSDictionary<NSAttributedStringKey, id> *)ra_defaultTitleTextAttributes
{
    return @{
        NSFontAttributeName: [UIFont systemFontOfSize:14],
        NSForegroundColorAttributeName: RANavigationBarTextColor(),
    };
}

- (void)ra_setHidesSharedBackground:(BOOL)hidden
{
    if (@available(iOS 26.0, *)) {
        // Appearance proxies and background threads crash if they write the real item.
        if (![NSThread isMainThread] || self.isProxy) {
            return;
        }
        SEL setter = NSSelectorFromString(@"setHidesSharedBackground:");
        if (![self respondsToSelector:setter]) {
            return;
        }
        @try {
            NSNumber *current = [self valueForKey:@"hidesSharedBackground"];
            if (current.boolValue != hidden) {
                [self setValue:@(hidden) forKey:@"hidesSharedBackground"];
            }
        } @catch (__unused NSException *exception) {
        }
        // Prefer sharing a platter with neighbors when glass is visible.
        if (!hidden) {
            SEL shareSetter = NSSelectorFromString(@"setSharesBackground:");
            if ([self respondsToSelector:shareSetter]) {
                @try {
                    if (![[self valueForKey:@"sharesBackground"] boolValue]) {
                        [self setValue:@YES forKey:@"sharesBackground"];
                    }
                } @catch (__unused NSException *exception) {
                }
            }
        }
    }
}

- (void)ra_disableLiquidGlassIfNeeded
{
    [self ra_setHidesSharedBackground:YES];
}

- (void)ra_enableLiquidGlassIfNeeded
{
    [self ra_setHidesSharedBackground:NO];
}

- (void)ra_applyDefaultTitleStyle
{
    if (self.title.length == 0) {
        return;
    }
    NSDictionary *attrs = [UIBarButtonItem ra_defaultTitleTextAttributes];
    [self setTitleTextAttributes:attrs forState:UIControlStateNormal];
    [self setTitleTextAttributes:attrs forState:UIControlStateHighlighted];
    [self setTitleTextAttributes:attrs forState:UIControlStateDisabled];
}

- (void)ra_setTitle:(NSString *)title
{
    [self ra_setTitle:title];
    [self ra_applyDefaultTitleStyle];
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

+ (UIView *)ra_edgeAlignedWrapWithContentView:(UIView *)content
                                     isLeading:(BOOL)isLeading
{
    CGFloat pull = kRABarButtonEdgePull;
    CGFloat side = MAX(kRABarButtonSide, MAX(CGRectGetWidth(content.bounds), CGRectGetHeight(content.bounds)));
    if (side < 1) {
        side = kRABarButtonSide;
    }
    UIView *wrap = [[UIView alloc] initWithFrame:CGRectMake(0, 0, side, side)];
    wrap.clipsToBounds = NO;
    content.translatesAutoresizingMaskIntoConstraints = YES;
    content.frame = CGRectMake(isLeading ? -pull : pull, 0, side, side);
    [wrap addSubview:content];
    wrap.translatesAutoresizingMaskIntoConstraints = NO;
    NSLayoutConstraint *w = [wrap.widthAnchor constraintEqualToConstant:side];
    NSLayoutConstraint *h = [wrap.heightAnchor constraintEqualToConstant:side];
    w.active = YES;
    h.active = YES;
    return wrap;
}

+ (instancetype)ra_flatBackItemWithTarget:(id)target action:(SEL)action
{
    UIImage *image = RANavigationBarBackImage();
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.frame = CGRectMake(0, 0, kRABarButtonSide, kRABarButtonSide);
    button.tintColor = RANavigationBarTextColor();
    [button setImage:image forState:UIControlStateNormal];
    if (target && action) {
        [button addTarget:target action:action forControlEvents:UIControlEventTouchUpInside];
    }
    UIView *wrap = [self ra_edgeAlignedWrapWithContentView:button isLeading:YES];
    UIBarButtonItem *item = [[self alloc] initWithCustomView:wrap];
    objc_setAssociatedObject(item, kRAFlatBackItemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(item, kRAEdgeAlignedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [item ra_disableLiquidGlassIfNeeded];
    return item;
}

+ (instancetype)ra_proxyBarBackItemWithTarget:(id)target action:(SEL)action
{
    // 用 image item，代理栏按 image/title 重建按钮，避免 customView 被系统栏抢走。
    UIImage *image = RANavigationBarBackImage();
    UIBarButtonItem *item = [[self alloc] initWithImage:image
                                                  style:UIBarButtonItemStylePlain
                                                 target:target
                                                 action:action];
    item.tintColor = RANavigationBarTextColor();
    objc_setAssociatedObject(item, kRAFlatBackItemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [item ra_disableLiquidGlassIfNeeded];
    return item;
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
    if (self.ra_isEdgeAligned) {
        [self ra_disableLiquidGlassIfNeeded];
        return self;
    }
    // 系统 Fixed/Flexible space 不要包
    if (self.width != 0 && self.image == nil && self.title.length == 0 && self.customView == nil) {
        return self;
    }

    UIView *content = nil;
    if (self.customView) {
        content = self.customView;
        // 从原父级卸下再包一层
        [content removeFromSuperview];
        if (CGRectGetWidth(content.bounds) < 1 || CGRectGetHeight(content.bounds) < 1) {
            content.frame = CGRectMake(0, 0, kRABarButtonSide, kRABarButtonSide);
        }
    } else if (self.image) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(0, 0, kRABarButtonSide, kRABarButtonSide);
        [button setImage:[self.image imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate] forState:UIControlStateNormal];
        button.tintColor = self.tintColor ?: RANavigationBarTextColor();
        if (self.target && self.action) {
            [button addTarget:self.target action:self.action forControlEvents:UIControlEventTouchUpInside];
        }
        content = button;
    } else if (self.title.length > 0) {
        UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
        button.frame = CGRectMake(0, 0, kRABarButtonSide, kRABarButtonSide);
        [button setTitle:self.title forState:UIControlStateNormal];
        button.titleLabel.font = [UIFont systemFontOfSize:14];
        [button setTitleColor:RANavigationBarTextColor() forState:UIControlStateNormal];
        [button sizeToFit];
        CGFloat w = MAX(CGRectGetWidth(button.bounds), kRABarButtonSide);
        button.frame = CGRectMake(0, 0, w, kRABarButtonSide);
        if (self.target && self.action) {
            [button addTarget:self.target action:self.action forControlEvents:UIControlEventTouchUpInside];
        }
        content = button;
    } else {
        [self ra_disableLiquidGlassIfNeeded];
        return self;
    }

    UIView *wrap = [[self class] ra_edgeAlignedWrapWithContentView:content isLeading:isLeading];
    UIBarButtonItem *item = [[UIBarButtonItem alloc] initWithCustomView:wrap];
    objc_setAssociatedObject(item, kRAEdgeAlignedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.ra_isFlatBackItem) {
        objc_setAssociatedObject(item, kRAFlatBackItemKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    item.enabled = self.enabled;
    item.accessibilityLabel = self.accessibilityLabel;
    [item ra_disableLiquidGlassIfNeeded];
    return item;
}

@end
