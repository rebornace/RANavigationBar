//
//  RANavigationBarAppearance.m
//  RANavigationBar
//

#import "RANavigationBarAppearanceInternal.h"
#import "RANavigationController.h"

static UIColor *RANavigationBarDefaultInkColor(void)
{
    return [UIColor colorWithRed:51.0 / 255.0 green:51.0 / 255.0 blue:51.0 / 255.0 alpha:1.0];
}

@interface RANavigationBarAppearance ()
@property (nonatomic, strong) NSHashTable<RANavigationController *> *navigationControllers;
@end

@implementation RANavigationBarAppearance

+ (instancetype)sharedAppearance
{
    static RANavigationBarAppearance *appearance;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        appearance = [[RANavigationBarAppearance alloc] init];
    });
    return appearance;
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _navigationControllers = [NSHashTable weakObjectsHashTable];
        _heightStrategy = RANavigationHeightStrategyStatusPlus44;
        _customContentHeight = 44.0;
        _liquidGlassMode = RANavigationLiquidGlassModeDisabled;
        _backgroundColor = [UIColor whiteColor];
        _titleColor = RANavigationBarDefaultInkColor();
        _tintColor = RANavigationBarDefaultInkColor();
        _titleFont = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    }
    return self;
}

- (void)setHeightStrategy:(RANavigationHeightStrategy)heightStrategy
{
    if (_heightStrategy == heightStrategy) {
        return;
    }
    _heightStrategy = heightStrategy;
    [self ra_propagate];
}

- (void)setCustomContentHeight:(CGFloat)customContentHeight
{
    if (fabs(_customContentHeight - customContentHeight) < 0.5) {
        return;
    }
    _customContentHeight = customContentHeight;
    [self ra_propagate];
}

- (void)setLiquidGlassMode:(RANavigationLiquidGlassMode)liquidGlassMode
{
    if (_liquidGlassMode == liquidGlassMode) {
        return;
    }
    _liquidGlassMode = liquidGlassMode;
    [self ra_propagate];
}

- (void)setMinimizationBehavior:(RANavigationBarMinimizationBehavior)minimizationBehavior
{
    if (_minimizationBehavior == minimizationBehavior) {
        return;
    }
    _minimizationBehavior = minimizationBehavior;
    [self ra_propagate];
}

- (void)setMinimizationRestoration:(RANavigationBarMinimizationRestoration)minimizationRestoration
{
    if (_minimizationRestoration == minimizationRestoration) {
        return;
    }
    _minimizationRestoration = minimizationRestoration;
    [self ra_propagate];
}

- (void)setBackgroundColor:(UIColor *)backgroundColor
{
    UIColor *color = backgroundColor ?: [UIColor whiteColor];
    if ([_backgroundColor isEqual:color]) {
        return;
    }
    _backgroundColor = [color copy];
    [self ra_propagate];
}

- (void)setTitleColor:(UIColor *)titleColor
{
    UIColor *color = titleColor ?: RANavigationBarDefaultInkColor();
    if ([_titleColor isEqual:color]) {
        return;
    }
    _titleColor = [color copy];
    [self ra_propagate];
}

- (void)setTitleFont:(UIFont *)titleFont
{
    UIFont *font = titleFont ?: [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    if ([_titleFont isEqual:font]) {
        return;
    }
    _titleFont = [font copy];
    [self ra_propagate];
}

- (void)setTintColor:(UIColor *)tintColor
{
    UIColor *color = tintColor ?: RANavigationBarDefaultInkColor();
    if ([_tintColor isEqual:color]) {
        return;
    }
    _tintColor = [color copy];
    [self ra_propagate];
}

- (void)ra_registerNavigationController:(RANavigationController *)navigationController
{
    if (!navigationController) {
        return;
    }
    [self.navigationControllers addObject:navigationController];
}

- (void)ra_propagate
{
    for (RANavigationController *navigationController in self.navigationControllers.allObjects) {
        [navigationController ra_noteSharedAppearanceChanged];
    }
}

@end
