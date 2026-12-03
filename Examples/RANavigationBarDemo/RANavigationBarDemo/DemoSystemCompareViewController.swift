import UIKit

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
        navigationItem.leftBarButtonItem = UIBarButtonItem(
            title: "Close",
            style: .plain,
            target: self,
            action: #selector(close)
        )
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Push",
            style: .plain,
            target: self,
            action: #selector(pushDetail)
        )

        configureHeader()
        configureTable()
        applySystemMinimization()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        refreshMetrics()
    }


    private func configureHeader() {
        behaviorControl.selectedSegmentIndex = 1
        behaviorControl.addTarget(self, action: #selector(behaviorChanged), for: .valueChanged)

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .footnote)
        note.textColor = .secondaryLabel
        note.text = "Plain UINavigationController + UINavigationBar. Same list as the RA demo. Compare collapse feel with RA’s proxy bar."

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
        guard #available(iOS 27.0, *) else { return }
        var minimization = navigationItem.navigationBarMinimization
        switch behaviorControl.selectedSegmentIndex {
        case 1:
            minimization.minimizationBehavior = .onScrollDown
        case 2:
            minimization.minimizationBehavior = .onScrollUp
        default:
            minimization.minimizationBehavior = .never
        }
        minimization.safeAreaAdjustment = .enabled
        minimization.restorationBehavior = .automatic
        navigationItem.navigationBarMinimization = minimization
    }

    @objc private func pushDetail() {
        let detail = DemoSystemCompareDetailViewController()
        navigationController?.pushViewController(detail, animated: true)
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
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "System Detail"
        view.backgroundColor = .systemBackground

        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.text = "System UINavigationController push. Pop to return to the system comparison list."
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            label.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])

        if #available(iOS 27.0, *) {
            var minimization = navigationItem.navigationBarMinimization
            minimization.minimizationBehavior = .onScrollDown
            minimization.safeAreaAdjustment = .enabled
            navigationItem.navigationBarMinimization = minimization
        }
    }
}
