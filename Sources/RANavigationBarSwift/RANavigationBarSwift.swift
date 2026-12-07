import UIKit
#if canImport(RANavigationBar)
import RANavigationBar
#endif

/// Swift-facing aliases for the Objective-C core.
public enum RANavigationHeight: Int {
    case statusPlus44 = 0
    case system = 1
    case custom = 2

    public var objcValue: RANavigationHeightStrategy {
        RANavigationHeightStrategy(rawValue: rawValue) ?? .statusPlus44
    }
}

public enum RALiquidGlass: Int {
    case disabled = 0
    case enabled = 1
    case system = 2

    public var objcValue: RANavigationLiquidGlassMode {
        RANavigationLiquidGlassMode(rawValue: rawValue) ?? .disabled
    }

    public var isActive: Bool {
        RANavigationLiquidGlassModeIsActive(objcValue)
    }
}

public enum RAMinimization: Int {
    case automatic = 0
    case never = 1
    case onScrollDown = 2
    case onScrollUp = 3

    public var objcValue: RANavigationBarMinimizationBehavior {
        RANavigationBarMinimizationBehavior(rawValue: rawValue) ?? .automatic
    }
}

public enum RAMinimizationRestoration: Int {
    case automatic = 0
    case atScrollEdge = 1

    public var objcValue: RANavigationBarMinimizationRestoration {
        RANavigationBarMinimizationRestoration(rawValue: rawValue) ?? .automatic
    }
}

public enum RAFadeStyle: Int {
    case none = 0
    case scrollFade = 1
    case solidTitleFade = 2

    public var objcValue: RANavigationBarFadeStyle {
        RANavigationBarFadeStyle(rawValue: rawValue) ?? .none
    }
}

public enum RAFadeIconStyle: Int {
    /// Leave button images / tints alone while fading (default).
    case unchanged = 0
    /// Clear cover: white template icons; solid chrome: restore `AlwaysOriginal`.
    case whiteOnClear = 1

    public var objcValue: RANavigationBarFadeIconStyle {
        RANavigationBarFadeIconStyle(rawValue: rawValue) ?? .unchanged
    }
}

public var preferredSystemContentRowHeight: CGFloat {
    RANavigationPreferredSystemContentRowHeight()
}

public extension RANavigationBarAppearance {
    var navigationHeight: RANavigationHeight {
        get { RANavigationHeight(rawValue: Int(heightStrategy.rawValue)) ?? .statusPlus44 }
        set { heightStrategy = newValue.objcValue }
    }

    var liquidGlass: RALiquidGlass {
        get { RALiquidGlass(rawValue: Int(liquidGlassMode.rawValue)) ?? .disabled }
        set { liquidGlassMode = newValue.objcValue }
    }

    var minimization: RAMinimization {
        get { RAMinimization(rawValue: Int(minimizationBehavior.rawValue)) ?? .never }
        set { minimizationBehavior = newValue.objcValue }
    }

    var restoration: RAMinimizationRestoration {
        get { RAMinimizationRestoration(rawValue: Int(minimizationRestoration.rawValue)) ?? .automatic }
        set { minimizationRestoration = newValue.objcValue }
    }
}

public extension RANavigationController {
    var heightStrategy: RANavigationHeight {
        get { RANavigationHeight(rawValue: Int(ra_heightStrategy.rawValue)) ?? .statusPlus44 }
        set { ra_heightStrategy = newValue.objcValue }
    }

    var liquidGlassMode: RALiquidGlass {
        get { RALiquidGlass(rawValue: Int(ra_liquidGlassMode.rawValue)) ?? .disabled }
        set { ra_liquidGlassMode = newValue.objcValue }
    }

    var customChromeContentHeight: CGFloat {
        get { ra_customChromeContentHeight }
        set { ra_customChromeContentHeight = newValue }
    }
}

public extension UIViewController {
    var navigationChromeHeight: CGFloat {
        ra_navigationChromeHeight()
    }

    var minimization: RAMinimization {
        get { RAMinimization(rawValue: Int(ra_minimizationBehavior.rawValue)) ?? .automatic }
        set { ra_minimizationBehavior = newValue.objcValue }
    }

    var minimizationRestoration: RAMinimizationRestoration {
        get { RAMinimizationRestoration(rawValue: Int(ra_minimizationRestoration.rawValue)) ?? .automatic }
        set { ra_minimizationRestoration = newValue.objcValue }
    }

    var fadeStyle: RAFadeStyle {
        get { RAFadeStyle(rawValue: Int(ra_fadeStyle.rawValue)) ?? .none }
        set { ra_fadeStyle = newValue.objcValue }
    }

    var fadeAlpha: CGFloat {
        get { ra_fadeAlpha }
        set { ra_fadeAlpha = newValue }
    }

    /// Points of scroll over which `scrollFade` goes 0→1. `0` = page sets `fadeAlpha` itself.
    var scrollFadeDistance: CGFloat {
        get { ra_scrollFadeDistance }
        set { ra_scrollFadeDistance = newValue }
    }

    /// Icon treatment while fading. Prefer `.whiteOnClear` on cover / hero pages.
    var fadeIconStyle: RAFadeIconStyle {
        get { RAFadeIconStyle(rawValue: Int(ra_fadeIconStyle.rawValue)) ?? .unchanged }
        set { ra_fadeIconStyle = newValue.objcValue }
    }

    var interactivePopDisabled: Bool {
        get { ra_interactivePopDisabled }
        set { ra_interactivePopDisabled = newValue }
    }

    /// Resolved slot provider: `self` when conforming, else shared appearance `slotProvider`.
    var navigationBarSlotProvider: RANavigationBarSlotProviding? {
        ra_navigationBarSlotProvider()
    }

    func setupOpaqueSystemNavigationBar() {
        ra_setupOpaqueSystemNavigationBar()
    }
}

public extension RANavigationProxyBar {
    func setFadeStyle(_ style: RAFadeStyle) {
        ra_setFadeStyle(style.objcValue)
    }

    func setFadeAlpha(_ alpha: CGFloat) {
        ra_setFadeAlpha(alpha)
    }

    func setFadeIconStyle(_ style: RAFadeIconStyle) {
        ra_setFadeIconStyle(style.objcValue)
    }

    func syncTitleText(_ title: String?) {
        ra_syncTitleText(title)
    }

    func reloadContentSlots() {
        ra_reloadContentSlots()
    }
}

public extension UINavigationController {
    func setInteractivePopEnabled(_ enabled: Bool) {
        ra_setInteractivePopEnabled(enabled)
    }
}
