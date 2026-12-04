import UIKit

/// Shared SF Symbol bar items for RA proxy vs system UINavigationBar compare.
/// Uses image + title + target/action so the proxy bar can rebuild tappable buttons
/// (primaryAction-only items do not wire through `RANavigationProxyBar`).
enum DemoBarButtons {
    static func symbolItem(
        systemName: String,
        title: String,
        target: AnyObject,
        action: Selector
    ) -> UIBarButtonItem {
        let item = UIBarButtonItem(
            image: UIImage(systemName: systemName),
            style: .plain,
            target: target,
            action: action
        )
        // Keep title empty so RA proxy renders icon-only (same look as system vertical rail).
        // VoiceOver / overflow still get a name via accessibilityLabel.
        item.accessibilityLabel = title
        return item
    }

    /// Trailing pair used on both RA root and System compare list.
    static func pushAndShareItems(
        target: AnyObject,
        push: Selector,
        share: Selector
    ) -> [UIBarButtonItem] {
        [
            symbolItem(systemName: "chevron.right", title: "Push", target: target, action: push),
            symbolItem(systemName: "square.and.arrow.up", title: "Share", target: target, action: share)
        ]
    }

    static func closeItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "xmark", title: "Close", target: target, action: action)
    }

    static func systemCompareItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "rectangle.split.2x1", title: "System", target: target, action: action)
    }

    static func styleSlotsItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "paintpalette.fill", title: "Style Slots", target: target, action: action)
    }

    static func scrollFadeItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "rectangle.opacity", title: "Scroll Fade", target: target, action: action)
    }

    static func systemInteractionsItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "list.bullet.rectangle", title: "System Interactions", target: target, action: action)
    }

    static func raInteractionsItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "square.stack.3d.up.fill", title: "RA Interactions", target: target, action: action)
    }

    static func starItem(target: AnyObject, action: Selector) -> UIBarButtonItem {
        symbolItem(systemName: "star", title: "Star", target: target, action: action)
    }
}
