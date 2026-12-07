import UIKit
import RANavigationBar
import RANavigationBarSwift

/// Immersive cover under a clear proxy bar → solid chrome via library `scrollFade`.
final class DemoScrollFadeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let rows = (1...40).map { "Row \($0) — scroll to solidify the bar" }

    /// Keep the proxy bar, but let content start at y=0 (no library inset push).
    override func ra_prefersImmersiveNavigationBar() -> Bool { true }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Scroll Fade"
        view.backgroundColor = .systemBackground
        minimization = .never

        // Library-owned fade: clear → white (and title clear → opaque) over 120pt of scroll.
        // Unset fadeAlpha defaults to 0 for fade styles; white icons on the clear cover.
        fadeStyle = .scrollFade
        fadeIconStyle = .whiteOnClear
        scrollFadeDistance = 120

        navigationItem.leftBarButtonItem = DemoBarButtons.closeItem(
            target: self,
            action: #selector(close)
        )
        navigationItem.rightBarButtonItem = DemoBarButtons.starItem(
            target: self,
            action: #selector(starTapped)
        )

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = makeHeroHeader()
        tableView.contentInsetAdjustmentBehavior = .never
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    override func ra_navigationProxyBarBackgroundColor() -> UIColor {
        .white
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

    private func makeHeroHeader() -> UIView {
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 280))
        let image = UIView()
        image.backgroundColor = UIColor.systemIndigo.withAlphaComponent(0.9)
        image.translatesAutoresizingMaskIntoConstraints = false

        let caption = UILabel()
        caption.numberOfLines = 0
        caption.font = .preferredFont(forTextStyle: .body)
        caption.textColor = .white
        caption.text = "Content starts under the bar (prefersImmersive). Scroll — chrome fades clear → white; icons go white → original."
        caption.translatesAutoresizingMaskIntoConstraints = false

        header.addSubview(image)
        header.addSubview(caption)
        NSLayoutConstraint.activate([
            image.topAnchor.constraint(equalTo: header.topAnchor),
            image.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            image.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            image.bottomAnchor.constraint(equalTo: header.bottomAnchor),
            caption.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 20),
            caption.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -20),
            caption.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -24)
        ])
        return header
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }

    @objc private func starTapped() {
        let alert = UIAlertController(
            title: "Star",
            message: "fadeIconStyle.whiteOnClear flips icons white on the cover, then back to original on solid chrome.",
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}
