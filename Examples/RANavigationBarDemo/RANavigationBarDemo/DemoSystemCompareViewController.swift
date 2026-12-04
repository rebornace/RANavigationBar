import UIKit
import RANavigationBar

/// Same colorful list as the RA demo root, hosted in a plain UINavigationController
/// so you can compare iOS 27 system bar minimization side by side.
final class DemoSystemCompareViewController: UIViewController {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let behaviorControl = UISegmentedControl(items: ["Never", "Scroll down", "Scroll up"])
    private let metricsLabel = DemoChromeMetrics.makeLabel()

    private var rows: [String] {
        (1...40).map { "Row \($0) — scroll under the chrome" }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "System Nav Bar"
        view.backgroundColor = .systemBackground
        applySystemChromeAppearance()
        // Same symbol set as RA root (Close here vs System there; trailing Push + Share match).
        navigationItem.leftBarButtonItem = DemoBarButtons.closeItem(
            target: self,
            action: #selector(close)
        )
        navigationItem.rightBarButtonItems = DemoBarButtons.pushAndShareItems(
            target: self,
            push: #selector(pushDetail),
            share: #selector(sharePlaceholder(_:))
        )

        configureHeader()
        configureTable()
        applySystemMinimization()
    }

    /// Keep system compare chromeless + label tint so Glass A/B matches the RA proxy.
    private func applySystemChromeAppearance() {
        guard let navigationBar = navigationController?.navigationBar else { return }
        let tint = UIColor.label
        let appearance = UINavigationBarAppearance.ra_liquidGlassAppearance(withTintColor: tint)
        UINavigationBarAppearance.ra_apply(appearance, to: navigationBar, translucent: true)
        navigationBar.tintColor = tint
        navigationBar.prefersLargeTitles = false
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshMetrics()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        refreshMetrics()
    }

    private func configureHeader() {
        behaviorControl.selectedSegmentIndex = 1
        behaviorControl.addTarget(self, action: #selector(behaviorChanged), for: .valueChanged)

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .footnote)
        note.textColor = .secondaryLabel
        note.text = """
        Plain UINavigationController + UINavigationBar. On iPhone Duo Closed (outer), symbol items move into the side rail — watch metrics `vEdge:trailing` / `leading`. Title-only buttons stay on the top bar. Trailing Push + Share match the RA demo root.
        """

        let stack = UIStackView(arrangedSubviews: [
            label("Collapse on scroll (system)"),
            behaviorControl,
            note,
            metricsLabel
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)

        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 120))
        stack.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: header.topAnchor),
            stack.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        let size = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        header.frame.size.height = size.height
        tableView.tableHeaderView = header
    }

    private func label(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: .subheadline)
        label.textColor = .secondaryLabel
        return label
    }

    private func configureTable() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func behaviorChanged() {
        applySystemMinimization()
        refreshMetrics()
    }

    private func refreshMetrics() {
        metricsLabel.text = DemoChromeMetrics.text(
            for: self,
            scrollView: tableView,
            chromeHeight: view.safeAreaInsets.top
        )
        if let header = tableView.tableHeaderView {
            header.setNeedsLayout()
            header.layoutIfNeeded()
            let size = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
            if abs(header.frame.height - size.height) > 0.5 {
                header.frame.size.height = size.height
                tableView.tableHeaderView = header
            }
        }
    }

    private func applySystemMinimization() {
        // ObjC helper: `navigationBarMinimization` is absent from Xcode 16 SDKs used in CI.
        DemoApplySystemNavigationMinimization(navigationItem, behaviorControl.selectedSegmentIndex)
    }

    @objc private func pushDetail() {
        let detail = DemoSystemCompareDetailViewController()
        navigationController?.pushViewController(detail, animated: true)
    }

    @objc private func sharePlaceholder(_ sender: Any?) {
        let sheet = UIActivityViewController(activityItems: ["RANavigationBar Demo"], applicationActivities: nil)
        if let popover = sheet.popoverPresentationController {
            if let item = sender as? UIBarButtonItem {
                popover.barButtonItem = item
            } else if let button = sender as? UIView {
                popover.sourceView = button
                popover.sourceRect = button.bounds
            } else if let item = navigationItem.rightBarButtonItems?.last {
                popover.barButtonItem = item
            } else {
                popover.sourceView = view
                popover.sourceRect = CGRect(x: view.bounds.maxX - 44, y: view.safeAreaInsets.top, width: 44, height: 44)
            }
        }
        present(sheet, animated: true)
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}

extension DemoSystemCompareViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        let hue = CGFloat(indexPath.row % 12) / 12.0
        config.secondaryText = "Hue \(String(format: "%.2f", hue))"
        cell.contentConfiguration = config
        cell.backgroundColor = UIColor(hue: hue, saturation: 0.35, brightness: 0.95, alpha: 1)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        pushDetail()
    }
}

final class DemoSystemCompareDetailViewController: UIViewController {
    private let metricsLabel = DemoChromeMetrics.makeLabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "System Detail"
        view.backgroundColor = .systemBackground

        navigationItem.rightBarButtonItem = DemoBarButtons.starItem(
            target: self,
            action: #selector(starPlaceholder)
        )

        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.text = "System UINavigationController push. On Duo Closed (outer), Back + Star should sit in the side rail. Pop to return. Star matches the RA detail page."

        metricsLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        view.addSubview(metricsLabel)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            metricsLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            metricsLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            metricsLabel.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 16)
        ])

        DemoApplySystemNavigationMinimization(navigationItem, 1)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        metricsLabel.text = DemoChromeMetrics.text(for: self, scrollView: nil, chromeHeight: view.safeAreaInsets.top)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        metricsLabel.text = DemoChromeMetrics.text(for: self, scrollView: nil, chromeHeight: view.safeAreaInsets.top)
    }

    @objc private func starPlaceholder() {
        // No-op: layout compare only.
    }
}
