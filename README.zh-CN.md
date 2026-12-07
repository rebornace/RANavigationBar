# RANavigationBar

[English](README.md) | **简体中文**

可配置高度和样式的 UIKit 导航栏，可选 iOS 26+ Liquid Glass。

## 安装

iOS 13+。Xcode：File → Add Package Dependencies → `https://github.com/rebornace/RANavigationBar.git`。

```swift
.package(url: "https://github.com/rebornace/RANavigationBar.git", from: "0.1.6")
```

- Objective-C：链接 `RANavigationBar`，然后 `@import RANavigationBar;`
- Swift：链接 `RANavigationBarSwift`，然后 `import RANavigationBarSwift`

## 使用

启动时设一次。之后新建的导航栈会使用这套配置。

```objc
@import RANavigationBar;

RANavigationBarAppearance *appearance = [RANavigationBarAppearance sharedAppearance];
appearance.liquidGlassMode = RANavigationLiquidGlassModeEnabled; // Disabled / System
appearance.heightStrategy = RANavigationHeightStrategyStatusPlus44; // System / Custom
appearance.customContentHeight = 44.0;
appearance.backgroundColor = UIColor.whiteColor;
appearance.titleColor = [UIColor colorWithWhite:0.2 alpha:1.0];
appearance.tintColor = appearance.titleColor;
appearance.titleFont = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];

RANavigationController *nav =
    [[RANavigationController alloc] initWithRootViewController:root];
```

```swift
import RANavigationBarSwift

let appearance = RANavigationBarAppearance.shared()
appearance.liquidGlass = .enabled // .disabled / .system
appearance.navigationHeight = .statusPlus44 // .system / .custom
appearance.customContentHeight = 44
appearance.backgroundColor = .white
appearance.titleColor = UIColor(white: 0.2, alpha: 1)
appearance.tintColor = appearance.titleColor
appearance.titleFont = .systemFont(ofSize: 17, weight: .semibold)

let nav = RANavigationController(rootViewController: root)
```

单独一条导航栈：

```objc
nav.ra_liquidGlassMode = RANavigationLiquidGlassModeDisabled;
nav.ra_heightStrategy = RANavigationHeightStrategyCustom;
nav.ra_customChromeContentHeight = 60.0;
```

单独一个页面：

```objc
- (UIColor *)ra_navigationProxyBarBackgroundColor { return UIColor.clearColor; }
- (BOOL)ra_prefersImmersiveNavigationBar { return YES; } // 保留代理栏；内容从 y=0 铺顶
- (BOOL)ra_ownsNavigationChrome { return YES; }         // 隐藏代理栏；页面自绘顶栏
CGFloat top = [self ra_navigationChromeHeight];
```

返回历史（代理栏，iOS 14+）：长按返回可跳到栈中任一页面；轻点仍只返回一层。竖栏交接时继续用系统返回菜单。

样式插槽（布局仍由库管理，只填背景 / 标题内容）：

```objc
// 实现 RANavigationBarSlotProviding，或设置 appearance.slotProvider。
- (UIView *)ra_navigationBarBackgroundSlotViewForBar:(RANavigationProxyBar *)bar
                                      viewController:(UIViewController *)viewController {
    return self.gradientView; // 由库按栏 bounds 布局
}
// 一般标题 / 按钮优先用 navigationItem.titleView 与 left/right items。
// 整页自绘：-ra_ownsNavigationChrome 返回 YES。
```

滚动收起（对标 iOS 27 系统导航栏）。默认关闭，由页面的主滚动视图驱动：

```objc
appearance.minimizationBehavior = RANavigationBarMinimizationBehaviorOnScrollDown; // OnScrollUp / Never
appearance.minimizationRestoration = RANavigationBarMinimizationRestorationAtScrollEdge; // Automatic
self.ra_minimizationBehavior = RANavigationBarMinimizationBehaviorNever; // 单页覆盖
```

```swift
appearance.minimization = .onScrollDown // .onScrollUp / .never
appearance.restoration = .atScrollEdge // .automatic
minimization = .never // 页面内单独设置
```

滚动渐隐（沉浸 → 实色顶栏）。默认关闭，与滚动收起互不替代：

```objc
- (BOOL)ra_prefersImmersiveNavigationBar { return YES; } // 不自动下推 inset；内容铺在透明栏下
self.ra_fadeStyle = RANavigationBarFadeStyleScrollFade; // SolidTitleFade / None
self.ra_fadeIconStyle = RANavigationBarFadeIconStyleWhiteOnClear; // 可选；默认 Unchanged
self.ra_scrollFadeDistance = 120.0; // 由主滚动视图自动驱动 alpha
// 或：self.ra_fadeAlpha = progress; // 页面自己算 0…1（未设置时渐隐样式从 0 起）
```

```swift
override func ra_prefersImmersiveNavigationBar() -> Bool { true }
fadeStyle = .scrollFade          // 背景透明→实色，标题同步淡入
fadeIconStyle = .whiteOnClear    // 封面白图标 → 实底资源原色
scrollFadeDistance = 120         // 由主滚动视图自动驱动 alpha
// 或：fadeStyle = .scrollFade; fadeAlpha = progress // 页面自己算进度
```

滑动隐藏顶栏（系统 `hidesBarsOnSwipe`）。代理栏与竖向轨交接都支持，并一并隐藏 toolbar：

```swift
navigationController?.hidesBarsOnSwipe = true
toolbarItems = [/* … */]
navigationController?.setToolbarHidden(false, animated: true)
```

## 示例

```bash
open Examples/RANavigationBarDemo/RANavigationBarDemo.xcodeproj
```

根页：Liquid Glass / 高度 / 收起开关、实时 chrome 指标，以及 **Library demos → Scroll Fade**。导航按钮可进 System 对照、System Interactions、RA Interactions、Style Slots。Duo Closed（`verticalBarEdge`）时交回系统侧栏，横栏再切回 proxy。详见 [Examples/RANavigationBarDemo/README.zh-CN.md](Examples/RANavigationBarDemo/README.zh-CN.md)。

[更新日志](CHANGELOG.md) · [路线图](Docs/ROADMAP.zh-CN.md)

## 许可证

MIT © RebornAce
