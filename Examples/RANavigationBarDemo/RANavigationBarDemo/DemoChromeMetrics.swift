import UIKit

/// Live readout so Duo vs classic phones show statusBarFrame vs safe-area divergence.
enum DemoChromeMetrics {
    static func makeLabel() -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        label.textColor = .secondaryLabel
        label.text = "metrics…"
        return label
    }

    static func text(
        for viewController: UIViewController,
        scrollView: UIScrollView?,
        proxyBarFrame: CGRect? = nil,
        chromeHeight: CGFloat? = nil
    ) -> String {
        let window = viewController.view.window
        let scene = window?.windowScene
        let statusFrame = scene?.statusBarManager?.statusBarFrame ?? .zero
        let winSafe = window?.safeAreaInsets ?? .init(top: -1, left: -1, bottom: -1, right: -1)
        let viewSafe = viewController.view.safeAreaInsets
        let extra = viewController.additionalSafeAreaInsets
        let adjTop = scrollView?.adjustedContentInset.top ?? -1
        let bar = proxyBarFrame.map { String(format: "bar(y:%.0f h:%.0f)", $0.origin.y, $0.height) } ?? {
            if let navBar = viewController.navigationController?.navigationBar {
                let f = navBar.frame
                return String(format: "sysBar(y:%.0f h:%.0f)", f.origin.y, f.height)
            }
            return "bar:—"
        }()
        let chrome = chromeHeight.map { String(format: "chrome:%.0f", $0) } ?? "chrome:—"
        return String(
            format: "status(%.0f×%.0f) winT/R:%.0f/%.0f viewT/R:%.0f/%.0f(+%.0f/%+.0f) adjT:%.0f %@ %@",
            statusFrame.width,
            statusFrame.height,
            winSafe.top,
            winSafe.right,
            viewSafe.top,
            viewSafe.right,
            extra.top,
            extra.right,
            adjTop,
            chrome,
            bar
        )
    }
}
