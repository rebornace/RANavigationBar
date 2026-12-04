import UIKit
import RANavigationBar
import RANavigationBarSwift

final class DemoDetailViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let content = UILabel()
    private let depth: Int

    convenience init() {
        self.init(depth: 1)
    }

    init(depth: Int) {
        self.depth = depth
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = depth == 1 ? "Detail" : "Detail \(depth)"
        view.backgroundColor = .systemBackground
        // Same Star symbol as System compare detail for Duo side-rail A/B.
        navigationItem.rightBarButtonItems = [
            DemoBarButtons.symbolItem(
                systemName: "chevron.right",
                title: "Push",
                target: self,
                action: #selector(pushDeeper)
            ),
            DemoBarButtons.starItem(
                target: self,
                action: #selector(starPlaceholder)
            )
        ]

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        content.numberOfLines = 0
        content.font = .preferredFont(forTextStyle: .body)
        content.text = """
        Push deeper, then long-press Back for the stack history menu (RA proxy, iOS 14+).

        Tap Back still pops one level. Fullscreen swipe pop still works.

        Toggle Liquid Glass / height on the previous screen, then come back — chrome should follow the navigation controller configuration.
        """

        let band = UIView()
        band.translatesAutoresizingMaskIntoConstraints = false
        band.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.25)

        view.addSubview(scrollView)
        scrollView.addSubview(band)
        scrollView.addSubview(content)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            band.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            band.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            band.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            band.heightAnchor.constraint(equalToConstant: 180),

            content.topAnchor.constraint(equalTo: band.bottomAnchor, constant: 20),
            content.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            content.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            content.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -40)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let nav = navigationController as? RANavigationController {
            nav.ra_syncNavigationBarOnWillAppear(for: self)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let nav = navigationController as? RANavigationController {
            nav.ra_handleViewControllerDidLayoutSubviews(self)
        }
    }

    @objc private func starPlaceholder() {
        // No-op: mirrors System compare detail Star for chrome layout comparison.
    }

    @objc private func pushDeeper() {
        navigationController?.pushViewController(DemoDetailViewController(depth: depth + 1), animated: true)
    }
}
