import UIKit
import RANavigationBar
import RANavigationBarSwift

/// Hosts height + Liquid Glass mode switches and a scrollable colorful body so glass is visible.
final class DemoRootViewController: UIViewController {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let liquidControl = UISegmentedControl(items: ["Off", "On", "System"])
    private let heightControl = UISegmentedControl(items: ["Status+44", "System", "Custom 60"])
    private let minimizeControl = UISegmentedControl(items: ["Never", "Scroll down", "Scroll up"])
    private let metricsLabel = DemoChromeMetrics.makeLabel()

    private var rows: [String] {
        (1...40).map { "Row \($0) — scroll under the chrome" }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "RANavigationBar"
        view.backgroundColor = .systemBackground

        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "System",
            style: .plain,
            target: self,
            action: #selector(openSystemCompare)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Push",
            style: .plain,
            target: self,
            action: #selector(pushDetail)
        )

        configureControls()
        configureTable()
        syncControlsFromNavigation()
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
        refreshMetrics()
    }


    private func configureControls() {
        liquidControl.selectedSegmentIndex = 0
        heightControl.selectedSegmentIndex = 0
        liquidControl.addTarget(self, action: #selector(modesChanged), for: .valueChanged)
        heightControl.addTarget(self, action: #selector(modesChanged), for: .valueChanged)
        minimizeControl.selectedSegmentIndex = 0
        minimizeControl.addTarget(self, action: #selector(minimizeChanged), for: .valueChanged)

        let stack = UIStackView(arrangedSubviews: [
            label("Liquid Glass"),
            liquidControl,
            label("Height"),
            heightControl,
            label("Collapse on scroll"),
            minimizeControl,
            metricsLabel
        ])
        stack.axis = .vertical
        stack.spacing = 8
        stack.isLayoutMarginsRelativeArrangement = true
        stack.layoutMargins = UIEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)

        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 160))
        stack.translatesAutoresizingMaskIntoConstraints = false
        header.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: header.topAnchor),
            stack.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            stack.bottomAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        tableView.tableHeaderView = header
        // Force correct header size after Auto Layout.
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

    private func syncControlsFromNavigation() {
        guard let nav = navigationController as? RANavigationController else { return }
        switch nav.liquidGlassMode {
        case .disabled: liquidControl.selectedSegmentIndex = 0
        case .enabled: liquidControl.selectedSegmentIndex = 1
        case .system: liquidControl.selectedSegmentIndex = 2
        }
        switch nav.heightStrategy {
        case .statusPlus44: heightControl.selectedSegmentIndex = 0
        case .system: heightControl.selectedSegmentIndex = 1
        case .custom: heightControl.selectedSegmentIndex = 2
        }
    }

    @objc private func modesChanged() {
        guard let nav = navigationController as? RANavigationController else { return }
        switch liquidControl.selectedSegmentIndex {
        case 1: nav.liquidGlassMode = .enabled
        case 2: nav.liquidGlassMode = .system
        default: nav.liquidGlassMode = .disabled
        }
        switch heightControl.selectedSegmentIndex {
        case 1:
            nav.heightStrategy = .system
        case 2:
            nav.customChromeContentHeight = 60
            nav.heightStrategy = .custom
        default:
            nav.heightStrategy = .statusPlus44
        }
        title = summaryTitle(nav: nav)
        tableView.reloadData()
    }

    @objc private func minimizeChanged() {
        switch minimizeControl.selectedSegmentIndex {
        case 1: minimization = .onScrollDown
        case 2: minimization = .onScrollUp
        default: minimization = .never
        }
        refreshMetrics()
    }

    private func refreshMetrics() {
        let bar = ra_navigationBar
        metricsLabel.text = DemoChromeMetrics.text(
            for: self,
            scrollView: tableView,
            proxyBarFrame: bar?.frame,
            chromeHeight: navigationChromeHeight
        )
        // Avoid resizing the header every layout pass (can feedback on Duo rotation).
    }

    private func summaryTitle(nav: RANavigationController) -> String {
        let liquid: String
        switch nav.liquidGlassMode {
        case .enabled: liquid = "Glass On"
        case .system: liquid = "Glass System"
        default: liquid = "Glass Off"
        }
        let height: String
        switch nav.heightStrategy {
        case .system: height = "H:System"
        case .custom: height = "H:60"
        default: height = "H:44"
        }
        return "\(liquid) · \(height)"
    }

    @objc private func pushDetail() {
        let detail = DemoDetailViewController()
        navigationController?.pushViewController(detail, animated: true)
    }

    @objc private func openSystemCompare() {
        let root = DemoSystemCompareViewController()
        let nav = UINavigationController(rootViewController: root)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }
}

extension DemoRootViewController: UITableViewDataSource, UITableViewDelegate {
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
