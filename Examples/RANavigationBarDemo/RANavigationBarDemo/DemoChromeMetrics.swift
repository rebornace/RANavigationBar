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

    /// Leading / trailing insets of nav-bar button clusters in window coordinates.
    /// Prefers `_UINavigationBarPlatterView` (Liquid Glass); falls back to `UIButton` frames.
    static func barButtonEdgePads(inHost host: UIView?, window: UIWindow?) -> (leading: CGFloat, trailing: CGFloat, source: String)? {
        guard let host, let window else { return nil }
        let width = window.bounds.width
        guard width > 1 else { return nil }

        var platters: [CGRect] = []
        var buttons: [CGRect] = []
        func walk(_ view: UIView) {
            let name = NSStringFromClass(type(of: view))
            let frame = view.convert(view.bounds, to: window)
            let plausible = frame.width >= 20 && frame.height >= 20 && frame.height <= 56
                && frame.minY < 120 && frame.maxX > 0 && frame.minX < width
            if plausible {
                if name.contains("Platter") {
                    platters.append(frame)
                } else if view is UIButton {
                    buttons.append(frame)
                    // RA proxy hosts the 36pt glass item inside a wider side container —
                    // prefer that container so pads match system platter outer edges.
                    if let parent = view.superview {
                        let parentFrame = parent.convert(parent.bounds, to: window)
                        let parentOK = parentFrame.width >= frame.width + 1
                            && parentFrame.height >= 20 && parentFrame.height <= 56
                            && parentFrame.minY < 120
                        if parentOK {
                            platters.append(parentFrame)
                        }
                    }
                } else if view is UIVisualEffectView, frame.height >= 36, frame.height <= 48 {
                    platters.append(frame)
                }
            }
            for child in view.subviews {
                walk(child)
            }
        }
        walk(host)

        let frames: [CGRect]
        let source: String
        if !platters.isEmpty {
            frames = platters
            source = "platter"
        } else if !buttons.isEmpty {
            frames = buttons
            source = "button"
        } else {
            return nil
        }

        guard let minX = frames.map(\.minX).min(),
              let maxX = frames.map(\.maxX).max() else {
            return nil
        }
        return (minX, width - maxX, source)
    }

    static func text(
        for viewController: UIViewController,
        scrollView: UIScrollView?,
        proxyBarFrame: CGRect? = nil,
        chromeHeight: CGFloat? = nil,
        buttonHost: UIView? = nil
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
        let vEdge = DemoVerticalBarEdgeDescription(viewController.traitCollection)
        let host = buttonHost
            ?? viewController.ra_navigationBar
            ?? viewController.navigationController?.navigationBar
        let pads: String = {
            guard let edge = barButtonEdgePads(inHost: host, window: window) else {
                return "btnPad:—"
            }
            return String(format: "btnPad L=%.1f R=%.1f (%@)", edge.leading, edge.trailing, edge.source)
        }()
        return String(
            format: "%@ status(%.0f×%.0f) winT/R:%.0f/%.0f viewT/R:%.0f/%.0f(+%.0f/%+.0f) adjT:%.0f %@ %@ %@",
            vEdge,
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
            bar,
            pads
        )
    }
}
