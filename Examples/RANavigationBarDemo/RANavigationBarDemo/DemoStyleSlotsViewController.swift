import UIKit
import RANavigationBar
import RANavigationBarSwift

/// Mature-app style sample: gradient background slot + logo titleView + badge trailing item.
/// Layout (height / safe area / collapse) stays library-owned.
final class DemoStyleSlotsViewController: UIViewController, RANavigationBarSlotProviding {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let gradientBackground = GradientSlotView()
    private var badgeCount = 3

    private var rows: [String] {
        (1...30).map { "Slot row \($0) — chrome layout still comes from RANavigationBar" }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = nil

        navigationItem.titleView = makeLogoTitleView()
        navigationItem.rightBarButtonItem = makeBadgeItem()

        minimization = .onScrollDown
        minimizationRestoration = .automatic

        configureTable()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if let nav = navigationController as? RANavigationController {
            nav.ra_syncNavigationBarOnWillAppear(for: self)
        }
        ra_navigationBar?.ra_reloadContentSlots()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        if let nav = navigationController as? RANavigationController {
            nav.ra_handleViewControllerDidLayoutSubviews(self)
        }
    }

    override func ra_navigationProxyBarBackgroundColor() -> UIColor {
        .clear
    }

    func ra_navigationBarBackgroundSlotView(
        for bar: RANavigationProxyBar,
        viewController: UIViewController
    ) -> UIView? {
        gradientBackground
    }

    func ra_navigationBarTitleSlotView(
        for bar: RANavigationProxyBar,
        viewController: UIViewController
    ) -> UIView? {
        // Prefer navigationItem.titleView; title slot stays nil here on purpose.
        nil
    }

    private func makeLogoTitleView() -> UIView {
        let icon = UIImageView(image: UIImage(systemName: "seal.fill"))
        icon.tintColor = .white
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false

        let label = UILabel()
        label.text = "Brand"
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView(arrangedSubviews: [icon, label])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false

        let host = UIView()
        host.addSubview(stack)
        NSLayoutConstraint.activate([
            icon.widthAnchor.constraint(equalToConstant: 22),
            icon.heightAnchor.constraint(equalToConstant: 22),
            stack.topAnchor.constraint(equalTo: host.topAnchor),
            stack.bottomAnchor.constraint(equalTo: host.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: host.trailingAnchor)
        ])
        host.frame = CGRect(x: 0, y: 0, width: 96, height: 44)
        return host
    }

    private func makeBadgeItem() -> UIBarButtonItem {
        // Proxy rebuilds from image/title/target — avoid customView so the badge text survives.
        let item = UIBarButtonItem(
            image: UIImage(systemName: "bell.fill"),
            style: .plain,
            target: self,
            action: #selector(badgeTapped)
        )
        item.title = "\(badgeCount)"
        item.tintColor = .white
        item.accessibilityLabel = "Notifications"
        return item
    }

    private func configureTable() {
        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .footnote)
        note.textColor = .secondaryLabel
        note.text = "Background uses RANavigationBarSlotProviding. Title uses navigationItem.titleView. Badge uses a trailing bar button item. Collapse still follows the library minimizer."
        note.translatesAutoresizingMaskIntoConstraints = false
        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 88))
        header.addSubview(note)
        NSLayoutConstraint.activate([
            note.topAnchor.constraint(equalTo: header.topAnchor, constant: 12),
            note.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
            note.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            note.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12)
        ])
        header.layoutIfNeeded()
        let size = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
        header.frame.size.height = size.height
        tableView.tableHeaderView = header
    }

    @objc private func badgeTapped() {
        badgeCount = 0
        navigationItem.rightBarButtonItem = makeBadgeItem()
    }
}

extension DemoStyleSlotsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }
}

private final class GradientSlotView: UIView {
    private let gradient = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        gradient.colors = [
            UIColor.systemIndigo.cgColor,
            UIColor.systemTeal.cgColor
        ]
        gradient.startPoint = CGPoint(x: 0, y: 0)
        gradient.endPoint = CGPoint(x: 1, y: 1)
        layer.insertSublayer(gradient, at: 0)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }
}
