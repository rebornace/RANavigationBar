import UIKit

/// Pure system `UINavigationController` hub for special navigation interactions.
/// Use as an A/B reference against RANavigationBar (no RANavigationController here).
final class DemoSystemInteractionsViewController: UITableViewController {
    private enum Scene: Int, CaseIterable {
        case largeTitle
        case search
        case backHistory
        case titleMenu
        case itemGroups
        case toolbarSwipe

        var title: String {
            switch self {
            case .largeTitle: return "Large Title"
            case .search: return "Search"
            case .backHistory: return "Back History Menu"
            case .titleMenu: return "Title Menu"
            case .itemGroups: return "Item Groups / Overflow"
            case .toolbarSwipe: return "Toolbar + Swipe Hide"
            }
        }

        var subtitle: String {
            switch self {
            case .largeTitle:
                return "Scroll — large title collapses to inline (then minimize on iOS 27)."
            case .search:
                return "Scroll — search hides; try placement if iOS 16+."
            case .backHistory:
                return "Push a few pages, then long-press Back."
            case .titleMenu:
                return "Tap the navigation title (iOS 16+)."
            case .itemGroups:
                return "If trailing actions do not fit, the whole set collapses into … More."
            case .toolbarSwipe:
                return "Swipe up on the list — bars hide; swipe down to restore."
            }
        }
    }

    init() {
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "System Interactions"
        navigationItem.largeTitleDisplayMode = .never
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        navigationItem.leftBarButtonItem = DemoBarButtons.closeItem(
            target: self,
            action: #selector(close)
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }

    override func numberOfSections(in tableView: UITableView) -> Int { 1 }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Scene.allCases.count
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "Plain UINavigationBar — try each gesture"
    }

    override func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "This stack is not RANavigationController. Use it to feel system-only interactions before designing RA hooks."
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let scene = Scene.allCases[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = scene.title
        config.secondaryText = scene.subtitle
        config.secondaryTextProperties.numberOfLines = 0
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let scene = Scene.allCases[indexPath.row]
        switch scene {
        case .largeTitle:
            navigationController?.pushViewController(DemoSystemLargeTitleViewController(), animated: true)
        case .search:
            navigationController?.pushViewController(DemoSystemSearchViewController(), animated: true)
        case .backHistory:
            navigationController?.pushViewController(
                DemoSystemBackHistoryViewController(depth: 1, maxDepth: 5),
                animated: true
            )
        case .titleMenu:
            navigationController?.pushViewController(DemoSystemTitleMenuViewController(), animated: true)
        case .itemGroups:
            navigationController?.pushViewController(DemoSystemItemGroupsViewController(), animated: true)
        case .toolbarSwipe:
            navigationController?.pushViewController(DemoSystemToolbarSwipeViewController(), animated: true)
        }
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}

// MARK: - Large Title

private final class DemoSystemLargeTitleViewController: UITableViewController {
    private let rows = (1...50).map { "Row \($0) — scroll to collapse the large title" }

    init() {
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Articles"
        navigationItem.largeTitleDisplayMode = .always
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = noteHeader(
            """
            Try: scroll down — large title shrinks to inline.
            On iOS 27, minimization OnScrollDown runs after the large title collapses.
            """
        )
        DemoApplySystemNavigationMinimization(navigationItem, 1)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = true
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }
}

// MARK: - Search

private final class DemoSystemSearchViewController: UITableViewController, UISearchResultsUpdating {
    private var allRows = (1...40).map { "Result \($0)" }
    private var filtered: [String] = []
    private let search = UISearchController(searchResultsController: nil)

    init() {
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Search"
        navigationItem.largeTitleDisplayMode = .never
        filtered = allRows
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = noteHeader(
            """
            Try: scroll the list — search bar hides (`hidesSearchBarWhenScrolling`).
            Tap the search field, type to filter. On iOS 16+ placement is stacked when available.
            """
        )

        search.searchResultsUpdater = self
        search.obscuresBackgroundDuringPresentation = false
        search.searchBar.placeholder = "Filter rows"
        navigationItem.searchController = search
        navigationItem.hidesSearchBarWhenScrolling = true
        definesPresentationContext = true

        if #available(iOS 16.0, *) {
            navigationItem.preferredSearchBarPlacement = .stacked
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }

    func updateSearchResults(for searchController: UISearchController) {
        let text = searchController.searchBar.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if text.isEmpty {
            filtered = allRows
        } else {
            filtered = allRows.filter { $0.localizedCaseInsensitiveContains(text) }
        }
        tableView.reloadData()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        filtered.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = filtered[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }
}

// MARK: - Back history

private final class DemoSystemBackHistoryViewController: UIViewController {
    private let depth: Int
    private let maxDepth: Int

    init(depth: Int, maxDepth: Int) {
        self.depth = depth
        self.maxDepth = maxDepth
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Level \(depth)"
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .body)
        note.textColor = .label
        note.text = depth < maxDepth
            ? "Push deeper, then long-press the Back button to open the system history menu."
            : "Long-press Back now — the system lists prior titles in this stack."
        note.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(note)

        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        if depth < maxDepth {
            button.setTitle("Push Level \(depth + 1)", for: .normal)
            button.addTarget(self, action: #selector(pushNext), for: .touchUpInside)
        } else {
            button.setTitle("Stack complete — long-press Back", for: .normal)
            button.isEnabled = false
        }
        view.addSubview(button)

        NSLayoutConstraint.activate([
            note.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            note.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            button.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            button.topAnchor.constraint(equalTo: note.bottomAnchor, constant: 24)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }

    @objc private func pushNext() {
        navigationController?.pushViewController(
            DemoSystemBackHistoryViewController(depth: depth + 1, maxDepth: maxDepth),
            animated: true
        )
    }
}

// MARK: - Title menu

private final class DemoSystemTitleMenuViewController: UIViewController {
    private let status = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Document"
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never

        status.numberOfLines = 0
        status.font = .preferredFont(forTextStyle: .body)
        status.text = "Try: tap the title “Document” to open the system title menu (iOS 16+)."
        status.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(status)
        NSLayoutConstraint.activate([
            status.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            status.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            status.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])

        if #available(iOS 16.0, *) {
            navigationItem.titleMenuProvider = { [weak self] _ in
                UIMenu(children: [
                    UIAction(title: "Rename", image: UIImage(systemName: "pencil")) { _ in
                        self?.status.text = "Title menu: Rename"
                    },
                    UIAction(title: "Duplicate", image: UIImage(systemName: "plus.square.on.square")) { _ in
                        self?.status.text = "Title menu: Duplicate"
                    },
                    UIAction(title: "Move…", image: UIImage(systemName: "folder")) { _ in
                        self?.status.text = "Title menu: Move"
                    }
                ])
            }
        } else {
            status.text = "titleMenuProvider requires iOS 16+. This build is older — only the title shows."
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }
}

// MARK: - Item groups / overflow

private final class DemoSystemItemGroupsViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Overflow"
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .body)
        note.text = """
        Try: on a narrow width or Duo Closed side rail, trailing items collapse into an overflow menu (…).
        iOS 16+ uses leadingItemGroups / trailingItemGroups.
        """
        note.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(note)
        NSLayoutConstraint.activate([
            note.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            note.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])

        if #available(iOS 16.0, *) {
            let specs: [(String, String)] = [
                ("square.and.arrow.up", "Share"),
                ("bookmark", "Bookmark"),
                ("flag", "Flag"),
                ("tag", "Tag"),
                ("folder", "Move"),
                ("trash", "Delete"),
                ("info.circle", "Info")
            ]
            let items = specs.map { symbol, title in
                UIBarButtonItem(image: UIImage(systemName: symbol), style: .plain, target: self, action: #selector(itemTapped(_:)))
                    .withAccessibilityLabel(title)
            }
            // representativeItem = … More: when the group is constrained, system collapses to More
            // and the menu lists every bar button in the group.
            let more = UIBarButtonItem(image: UIImage(systemName: "ellipsis.circle"), style: .plain, target: nil, action: nil)
            more.accessibilityLabel = "More"
            let group = UIBarButtonItemGroup(barButtonItems: items, representativeItem: more)
            navigationItem.trailingItemGroups = [group]
            note.text = """
            Trailing item group with a … More representative.
            When the group cannot fit, system collapses the whole set into More (not partial icons + overflow).
            Tap More for a menu of all actions.
            """
        } else {
            navigationItem.rightBarButtonItems = (1...5).map { index in
                UIBarButtonItem(
                    image: UIImage(systemName: "circle.fill"),
                    style: .plain,
                    target: self,
                    action: #selector(itemTapped(_:))
                ).withAccessibilityLabel("Action \(index)")
            }
            note.text = (note.text ?? "") + "\n\nItem groups need iOS 16+; falling back to many rightBarButtonItems."
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.isToolbarHidden = true
        navigationController?.hidesBarsOnSwipe = false
    }

    @objc private func itemTapped(_ sender: Any?) {
        let alert = UIAlertController(title: "Bar item", message: "System trailing / overflow action", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - Toolbar + swipe hide

private final class DemoSystemToolbarSwipeViewController: UITableViewController {
    private let rows = (1...40).map { "Row \($0) — swipe up to hide bars" }

    init() {
        super.init(style: .insetGrouped)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Swipe Hide"
        navigationItem.largeTitleDisplayMode = .never
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = noteHeader(
            """
            Try: swipe up on the list — navigation bar and toolbar hide (`hidesBarsOnSwipe`).
            Swipe down to bring them back. Toolbar actions are system UIToolbar items.
            """
        )

        let action = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(toolbarAction))
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let compose = UIBarButtonItem(image: UIImage(systemName: "square.and.pencil"), style: .plain, target: self, action: #selector(toolbarAction))
        toolbarItems = [action, flex, compose]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.navigationBar.prefersLargeTitles = false
        navigationController?.setToolbarHidden(false, animated: animated)
        navigationController?.hidesBarsOnSwipe = true
        // Opaque bar + extended layout makes hidesBarsOnSwipe more reliable across iOS versions.
        extendedLayoutIncludesOpaqueBars = true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.hidesBarsOnSwipe = true
        navigationController?.setToolbarHidden(false, animated: false)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Leave the shared system nav stack in a normal state for sibling scenes.
        if isMovingFromParent {
            navigationController?.hidesBarsOnSwipe = false
            navigationController?.setToolbarHidden(true, animated: animated)
            navigationController?.setNavigationBarHidden(false, animated: animated)
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }

    @objc private func toolbarAction() {
        let alert = UIAlertController(title: "Toolbar", message: "System toolbar item", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - Helpers

private extension UIBarButtonItem {
    func withAccessibilityLabel(_ label: String) -> UIBarButtonItem {
        accessibilityLabel = label
        return self
    }
}

private func noteHeader(_ text: String) -> UIView {
    let label = UILabel()
    label.numberOfLines = 0
    label.font = .preferredFont(forTextStyle: .footnote)
    label.textColor = .secondaryLabel
    label.text = text
    label.translatesAutoresizingMaskIntoConstraints = false

    let header = UIView(frame: CGRect(x: 0, y: 0, width: 320, height: 120))
    header.addSubview(label)
    NSLayoutConstraint.activate([
        label.topAnchor.constraint(equalTo: header.topAnchor, constant: 12),
        label.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
        label.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
        label.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12)
    ])
    header.layoutIfNeeded()
    let size = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
    header.frame.size.height = size.height
    return header
}
