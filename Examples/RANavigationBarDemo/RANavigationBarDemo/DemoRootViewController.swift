import UIKit
import RANavigationBar
import RANavigationBarSwift

/// Hosts height + Liquid Glass mode switches and a scrollable colorful body so glass is visible.
final class DemoRootViewController: UIViewController {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let liquidControl = UISegmentedControl(items: ["Off", "On", "System"])
    private let heightControl = UISegmentedControl(items: ["Status+44", "System", "Custom 60"])
    private let minimizeControl = UISegmentedControl(items: ["Never", "Scroll down", "Scroll up"])
    private let chromeNote = UILabel()
    private let metricsLabel = DemoChromeMetrics.makeLabel()

    private enum RootRow: Int, CaseIterable {
        case scrollFade
        case colorSample

        static func row(at indexPath: IndexPath) -> RootRow {
            indexPath.section == 0 ? .scrollFade : .colorSample
        }
    }

    private var colorRows: [String] {
        (1...40).map { "Row \($0) — scroll under the chrome" }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "RANavigationBar"
        view.backgroundColor = .systemBackground

        // Match System compare trailing symbols (Push + Share) for Duo side-rail A/B.
        navigationItem.leftBarButtonItems = [
            DemoBarButtons.systemCompareItem(target: self, action: #selector(openSystemCompare)),
            DemoBarButtons.systemInteractionsItem(target: self, action: #selector(openSystemInteractions)),
            DemoBarButtons.raInteractionsItem(target: self, action: #selector(openRAInteractions)),
            DemoBarButtons.styleSlotsItem(target: self, action: #selector(openStyleSlots))
        ]
        navigationItem.rightBarButtonItems = DemoBarButtons.pushAndShareItems(
            target: self,
            push: #selector(pushDetail),
            share: #selector(sharePlaceholder(_:))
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
        // UIAction avoids missed `valueChanged` delivery with some proxy-bar hit-test paths.
        liquidControl.addAction(UIAction { [weak self] _ in
            self?.modesChanged()
        }, for: .valueChanged)
        heightControl.addAction(UIAction { [weak self] _ in
            self?.modesChanged()
        }, for: .valueChanged)
        minimizeControl.selectedSegmentIndex = 0
        minimizeControl.addAction(UIAction { [weak self] _ in
            self?.minimizeChanged()
        }, for: .valueChanged)

        chromeNote.numberOfLines = 0
        chromeNote.font = .preferredFont(forTextStyle: .footnote)
        chromeNote.textColor = .systemRed
        chromeNote.text = "Glass Off — Duo Closed uses system side rail (vEdge). Open keeps proxy."

        let stack = UIStackView(arrangedSubviews: [
            label("Liquid Glass"),
            liquidControl,
            label("Height"),
            heightControl,
            label("Collapse on scroll"),
            minimizeControl,
            chromeNote,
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

    private func modesChanged() {
        // Drive UI from the segment itself — do not gate on `isActive` (that only reflects OS support).
        let glassSelected = liquidControl.selectedSegmentIndex != 0
        if glassSelected {
            chromeNote.textColor = .systemGreen
            chromeNote.text = "Glass On — Duo Closed hands off to system side rail; Open keeps proxy platters."
            title = "GLASS ON"
        } else {
            chromeNote.textColor = .systemRed
            chromeNote.text = "Glass Off — Duo Closed uses system side rail (vEdge). Open keeps proxy."
            title = "GLASS OFF"
        }
        resizeHeaderIfNeeded()

        guard let nav = navigationController as? RANavigationController else {
            chromeNote.text = "Glass control fired, but navigationController is not RANavigationController"
            return
        }

        let appearance = RANavigationBarAppearance.shared()
        switch liquidControl.selectedSegmentIndex {
        case 1:
            appearance.liquidGlass = .enabled
            nav.liquidGlassMode = .enabled
        case 2:
            appearance.liquidGlass = .system
            nav.liquidGlassMode = .system
        default:
            appearance.liquidGlass = .disabled
            nav.liquidGlassMode = .disabled
        }

        if glassSelected {
            appearance.backgroundColor = .clear
            appearance.tintColor = .label
            appearance.titleColor = .label
            if heightControl.selectedSegmentIndex == 0 {
                heightControl.selectedSegmentIndex = 1
            }
            // Let list color show through the chromeless bar (system Liquid Glass look).
            view.backgroundColor = .systemGroupedBackground
            tableView.backgroundColor = .systemGroupedBackground
            nav.view.backgroundColor = .systemGroupedBackground
        } else {
            appearance.backgroundColor = .white
            appearance.tintColor = UIColor(red: 51 / 255, green: 51 / 255, blue: 51 / 255, alpha: 1)
            appearance.titleColor = appearance.tintColor
            view.backgroundColor = .systemBackground
            tableView.backgroundColor = .systemGroupedBackground
            nav.view.backgroundColor = .white
        }

        switch heightControl.selectedSegmentIndex {
        case 1:
            appearance.navigationHeight = .system
            nav.heightStrategy = .system
        case 2:
            appearance.customContentHeight = 60
            appearance.navigationHeight = .custom
            nav.customChromeContentHeight = 60
            nav.heightStrategy = .custom
        default:
            appearance.navigationHeight = .statusPlus44
            nav.heightStrategy = .statusPlus44
        }

        nav.ra_syncNavigationBarOnWillAppear(for: self)
        title = summaryTitle(nav: nav)
        resizeHeaderIfNeeded()
        tableView.reloadData()
        refreshMetrics()
    }

    private func resizeHeaderIfNeeded() {
        guard let header = tableView.tableHeaderView else { return }
        header.setNeedsLayout()
        header.layoutIfNeeded()
        let size = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        if abs(header.frame.height - size.height) > 0.5 {
            header.frame.size.height = size.height
            tableView.tableHeaderView = header
        }
    }

    private func minimizeChanged() {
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

    @objc private func sharePlaceholder(_ sender: Any?) {
        let sheet = UIActivityViewController(activityItems: ["RANavigationBar Demo"], applicationActivities: nil)
        // Duo / regular width requires a popover anchor; vertical-rail taps may not map to barButtonItem.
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

    @objc private func openSystemCompare() {
        let root = DemoSystemCompareViewController()
        let nav = UINavigationController(rootViewController: root)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func openSystemInteractions() {
        let hub = DemoSystemInteractionsViewController()
        let nav = UINavigationController(rootViewController: hub)
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func openRAInteractions() {
        let hub = DemoRAInteractionsViewController()
        let nav = RANavigationController(rootViewController: hub)
        if let current = navigationController as? RANavigationController {
            nav.liquidGlassMode = current.liquidGlassMode
            nav.heightStrategy = current.heightStrategy
            nav.customChromeContentHeight = current.customChromeContentHeight
        }
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }

    @objc private func openStyleSlots() {
        navigationController?.pushViewController(DemoStyleSlotsViewController(), animated: true)
    }

    @objc private func openScrollFade() {
        let page = DemoScrollFadeViewController()
        let nav = RANavigationController(rootViewController: page)
        nav.liquidGlassMode = .disabled
        if let current = navigationController as? RANavigationController {
            nav.heightStrategy = current.heightStrategy
            nav.customChromeContentHeight = current.customChromeContentHeight
        }
        nav.modalPresentationStyle = .fullScreen
        present(nav, animated: true)
    }
}

extension DemoRootViewController: UITableViewDataSource, UITableViewDelegate {
    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? 1 : colorRows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Library demos" : "Scroll under chrome"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        switch RootRow.row(at: indexPath) {
        case .scrollFade:
            config.text = "Scroll Fade"
            config.secondaryText = "Immersive header → solid chrome (fadeStyle / scrollFadeDistance)"
            config.secondaryTextProperties.numberOfLines = 0
            cell.accessoryType = .disclosureIndicator
            cell.backgroundColor = .secondarySystemGroupedBackground
        case .colorSample:
            config.text = colorRows[indexPath.row]
            let hue = CGFloat(indexPath.row % 12) / 12.0
            config.secondaryText = "Hue \(String(format: "%.2f", hue))"
            cell.accessoryType = .none
            cell.backgroundColor = UIColor(hue: hue, saturation: 0.35, brightness: 0.95, alpha: 1)
        }
        cell.contentConfiguration = config
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch RootRow.row(at: indexPath) {
        case .scrollFade:
            openScrollFade()
        case .colorSample:
            pushDetail()
        }
    }
}
