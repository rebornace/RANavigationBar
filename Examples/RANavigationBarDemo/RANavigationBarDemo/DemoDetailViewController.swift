import UIKit
import RANavigationBar
import RANavigationBarSwift

final class DemoDetailViewController: UIViewController {
    private let scrollView = UIScrollView()
    private let content = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Detail"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Done",
            style: .done,
            target: self,
            action: #selector(popSelf)
        )

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        content.numberOfLines = 0
        content.font = .preferredFont(forTextStyle: .body)
        content.text = """
        Push another page to exercise the fullscreen pop gesture.

        Toggle Liquid Glass / height on the previous screen, then come back — chrome should follow the navigation controller configuration.

        When Liquid Glass is On (iOS 26+), the proxy bar uses UIGlassEffect. Classic Off mode keeps opaque STATUS+44 chrome.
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

    @objc private func popSelf() {
        navigationController?.popViewController(animated: true)
    }
}
