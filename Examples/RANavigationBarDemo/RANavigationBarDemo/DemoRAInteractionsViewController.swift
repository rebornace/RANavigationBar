import UIKit
import RANavigationBar
import RANavigationBarSwift

/// RANavigationController hub that mirrors System Interactions using
/// library chrome + project-level page customization (slots / titleView / page UI).
/// Uses UIViewController + tableView (not UITableViewController) so the proxy bar
/// is not hosted inside the table view itself.
final class DemoRAInteractionsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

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
            case .toolbarSwipe: return "Toolbar + Scroll Hide"
            }
        }

        var subtitle: String {
            switch self {
            case .largeTitle:
                return "Scroll — page large title collapses into the RA inline title."
            case .search:
                return "Pull down — search slides out from under the RA bar (system-like)."
            case .backHistory:
                return "Library: long-press Back (same as system). Push a few pages."
            case .titleMenu:
                return "Tap the title control to open Rename / Duplicate / Move."
            case .itemGroups:
                return "If trailing actions do not fit, the whole set collapses into … More."
            case .toolbarSwipe:
                return "Library hidesBarsOnSwipe — swipe up hides RA bar + toolbar."
            }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "RA Interactions"
        view.backgroundColor = .systemBackground
        navigationItem.leftBarButtonItem = DemoBarButtons.closeItem(
            target: self,
            action: #selector(close)
        )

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

    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        Scene.allCases.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "RANavigationBar + page behaviors"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "Same scenes as System Interactions. Large title / search / title menu / overflow / toolbar are page-built on RA chrome; Back History is the library interaction."
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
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

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let scene = Scene.allCases[indexPath.row]
        let next: UIViewController
        switch scene {
        case .largeTitle: next = DemoRALargeTitleViewController()
        case .search: next = DemoRASearchViewController()
        case .backHistory: next = DemoRABackHistoryViewController(depth: 1, maxDepth: 5)
        case .titleMenu: next = DemoRATitleMenuViewController()
        case .itemGroups: next = DemoRAItemGroupsViewController()
        case .toolbarSwipe: next = DemoRAToolbarCollapseViewController()
        }
        navigationController?.pushViewController(next, animated: true)
    }

    @objc private func close() {
        dismiss(animated: true)
    }
}

// MARK: - Shared RA page helpers

private extension UIViewController {
    func ra_demoSyncChrome() {
        guard let nav = navigationController as? RANavigationController else { return }
        nav.ra_syncNavigationBarOnWillAppear(for: self)
    }

    func ra_demoHandleDidLayout() {
        guard let nav = navigationController as? RANavigationController else { return }
        nav.ra_handleViewControllerDidLayoutSubviews(self)
    }
}

private func raDemoNoteHeader(_ text: String) -> UIView {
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

// MARK: - Large title → inline title on scroll

private final class DemoRALargeTitleViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let largeTitleLabel = UILabel()
    private let rows = (1...50).map { "Row \($0) — scroll to collapse the large title" }
    private let pageTitle = "Articles"
    private let collapseDistance: CGFloat = 44
    private var showingInlineTitle = false

    override func viewDidLoad() {
        super.viewDidLoad()
        // Inline title appears only after the page large title collapses.
        title = nil
        view.backgroundColor = .systemBackground
        // Collapse the RA bar only after the large title has finished shrinking.
        minimization = .never
        minimizationRestoration = .automatic

        largeTitleLabel.text = pageTitle
        largeTitleLabel.font = .systemFont(ofSize: 34, weight: .bold)
        largeTitleLabel.textColor = .label
        largeTitleLabel.translatesAutoresizingMaskIntoConstraints = false

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .footnote)
        note.textColor = .secondaryLabel
        note.text = "Try: scroll down — large title shrinks into the RA inline title (same job as system large titles)."
        note.translatesAutoresizingMaskIntoConstraints = false

        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 96))
        header.addSubview(largeTitleLabel)
        header.addSubview(note)
        NSLayoutConstraint.activate([
            largeTitleLabel.topAnchor.constraint(equalTo: header.topAnchor, constant: 4),
            largeTitleLabel.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
            largeTitleLabel.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            note.topAnchor.constraint(equalTo: largeTitleLabel.bottomAnchor, constant: 8),
            note.leadingAnchor.constraint(equalTo: header.leadingAnchor, constant: 16),
            note.trailingAnchor.constraint(equalTo: header.trailingAnchor, constant: -16),
            note.bottomAnchor.constraint(equalTo: header.bottomAnchor, constant: -12)
        ])
        header.layoutIfNeeded()
        header.frame.size.height = header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = header
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ra_demoSyncChrome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
    }

    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        let insetTop = scrollView.adjustedContentInset.top
        let y = max(0, scrollView.contentOffset.y + insetTop)
        let progress = min(1, max(0, y / collapseDistance))

        largeTitleLabel.alpha = 1 - progress
        largeTitleLabel.transform = CGAffineTransform(translationX: 0, y: -progress * 12)

        let shouldShowInline = progress >= 0.85
        if shouldShowInline != showingInlineTitle {
            showingInlineTitle = shouldShowInline
            title = shouldShowInline ? pageTitle : nil
            // Title change is observed by the proxy bar; enable minimize only once inline.
            minimization = shouldShowInline ? .onScrollDown : .never
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = rows[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }
}

// MARK: - Search (scrolls under RA chrome — pull down to reveal)

/// Mimics `navigationItem.searchController` + `hidesSearchBarWhenScrolling`:
/// search lives in the scroll content under the proxy bar, starts tucked away, and
/// pulls out from under the navigation chrome.
private final class DemoRASearchViewController: UIViewController, UITableViewDataSource, UISearchBarDelegate, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let searchBar = UISearchBar()
    /// Opaque fill matching the page — Liquid Glass chrome is otherwise clear and would
    /// show the tucked search header through the bar.
    private let opaqueChromeBackground = UIView()
    private let allRows = (1...40).map { "Result \($0)" }
    private var filtered: [String] = []
    private var searchHeaderHeight: CGFloat = 56
    private var didApplyInitialHide = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Search"
        view.backgroundColor = .systemBackground
        filtered = allRows
        minimization = .never
        opaqueChromeBackground.backgroundColor = .systemBackground
        opaqueChromeBackground.isUserInteractionEnabled = false

        searchBar.placeholder = "Filter rows"
        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal
        searchBar.translatesAutoresizingMaskIntoConstraints = false

        let header = UIView(frame: CGRect(x: 0, y: 0, width: view.bounds.width, height: 56))
        header.backgroundColor = .systemBackground
        header.addSubview(searchBar)
        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: header.topAnchor),
            searchBar.leadingAnchor.constraint(equalTo: header.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: header.trailingAnchor),
            searchBar.bottomAnchor.constraint(equalTo: header.bottomAnchor)
        ])
        header.layoutIfNeeded()
        let fitted = max(56, header.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).height)
        header.frame.size.height = fitted
        searchHeaderHeight = fitted
        tableView.tableHeaderView = header

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.keyboardDismissMode = .onDrag
        // Full-bleed under the proxy bar so the search header can slide beneath chrome.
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
        .systemBackground
    }

    override func ra_navigationBarBackgroundSlotView() -> UIView? {
        // Slot replaces clear Liquid Glass bar fill so tucked search cannot show through.
        opaqueChromeBackground.backgroundColor = .systemBackground
        return opaqueChromeBackground
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        opaqueChromeBackground.backgroundColor = .systemBackground
        tableView.tableHeaderView?.backgroundColor = .systemBackground
        ra_navigationBar?.ra_reloadContentSlots()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        didApplyInitialHide = false
        opaqueChromeBackground.backgroundColor = .systemBackground
        ra_demoSyncChrome()
        ra_navigationBar?.ra_reloadContentSlots()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // After chrome insets settle, tuck search under the bar (system hide-on-scroll rest state).
        tuckSearchUnderChromeIfNeeded(force: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
        if !didApplyInitialHide, !tableView.isDragging, !tableView.isDecelerating {
            tuckSearchUnderChromeIfNeeded(force: true)
        }
    }

    /// contentOffset so the search header sits under the proxy bar; pull down reveals it.
    private func tuckSearchUnderChromeIfNeeded(force: Bool) {
        let inset = tableView.adjustedContentInset.top
        guard inset > 1, searchHeaderHeight > 1 else { return }
        let hiddenOffset = -inset + searchHeaderHeight
        if !force, abs(tableView.contentOffset.y - hiddenOffset) < 1 { return }
        if force || !didApplyInitialHide {
            tableView.setContentOffset(CGPoint(x: 0, y: hiddenOffset), animated: false)
            didApplyInitialHide = true
        }
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        let text = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        filtered = text.isEmpty ? allRows : allRows.filter { $0.localizedCaseInsensitiveContains(text) }
        tableView.reloadData()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        // If the user focuses search while tucked, reveal it fully under the chrome.
        let inset = tableView.adjustedContentInset.top
        let revealed = -inset
        if tableView.contentOffset.y > revealed + 1 {
            tableView.setContentOffset(CGPoint(x: 0, y: revealed), animated: true)
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { filtered.count }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        "Pull down — search slides out from under the RA bar (hidesSearchBarWhenScrolling)."
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = filtered[indexPath.row]
        cell.contentConfiguration = config
        return cell
    }
}

// MARK: - Back history (library)

private final class DemoRABackHistoryViewController: UIViewController {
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
        title = "RA Level \(depth)"
        view.backgroundColor = .systemBackground

        let note = UILabel()
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .body)
        note.text = depth < maxDepth
            ? "Push deeper, then long-press Back — this menu is provided by RANavigationBar."
            : "Long-press Back now. Compare with System Interactions → Back History Menu."
        note.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(note)

        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        if depth < maxDepth {
            button.setTitle("Push RA Level \(depth + 1)", for: .normal)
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
        ra_demoSyncChrome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
    }

    @objc private func pushNext() {
        navigationController?.pushViewController(
            DemoRABackHistoryViewController(depth: depth + 1, maxDepth: maxDepth),
            animated: true
        )
    }
}

// MARK: - Title menu via stable titleView host

/// Fixed-size host so the proxy bar cannot collapse the control to zero width after menu presentation.
private final class DemoRATitleMenuControl: UIView {
    let button = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        button.setTitle("Document", for: .normal)
        button.setImage(UIImage(systemName: "chevron.down.circle.fill"), for: .normal)
        button.semanticContentAttribute = .forceRightToLeft
        button.tintColor = .secondaryLabel
        button.setTitleColor(.label, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        button.imageEdgeInsets = UIEdgeInsets(top: 0, left: 4, bottom: 0, right: 0)
        button.translatesAutoresizingMaskIntoConstraints = false
        addSubview(button)
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: leadingAnchor),
            button.trailingAnchor.constraint(equalTo: trailingAnchor),
            button.topAnchor.constraint(equalTo: topAnchor),
            button.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize { CGSize(width: 140, height: 32) }

    override func sizeThatFits(_ size: CGSize) -> CGSize { intrinsicContentSize }
}

private final class DemoRATitleMenuViewController: UIViewController {
    private let status = UILabel()
    private let titleControl = DemoRATitleMenuControl()

    override func viewDidLoad() {
        super.viewDidLoad()
        // Keep a string title as fallback; proxy prefers titleView when hosted.
        title = "Document"
        view.backgroundColor = .systemBackground

        if #available(iOS 14.0, *) {
            titleControl.button.menu = UIMenu(children: [
                UIAction(title: "Rename", image: UIImage(systemName: "pencil")) { [weak self] _ in
                    self?.status.text = "Title menu: Rename"
                    self?.reassertTitleControl()
                },
                UIAction(title: "Duplicate", image: UIImage(systemName: "plus.square.on.square")) { [weak self] _ in
                    self?.status.text = "Title menu: Duplicate"
                    self?.reassertTitleControl()
                },
                UIAction(title: "Move…", image: UIImage(systemName: "folder")) { [weak self] _ in
                    self?.status.text = "Title menu: Move"
                    self?.reassertTitleControl()
                }
            ])
            titleControl.button.showsMenuAsPrimaryAction = true
        }
        navigationItem.titleView = titleControl

        status.numberOfLines = 0
        status.font = .preferredFont(forTextStyle: .body)
        status.text = "Try: tap the title “Document” to open Rename / Duplicate / Move."
        status.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(status)
        NSLayoutConstraint.activate([
            status.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            status.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            status.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reassertTitleControl()
        ra_demoSyncChrome()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
    }

    private func reassertTitleControl() {
        titleControl.button.setTitle("Document", for: .normal)
        titleControl.isHidden = false
        titleControl.alpha = 1
        // Proxy replaces titleView with a placeholder while hosting; only reassign when missing.
        if navigationItem.titleView == nil {
            navigationItem.titleView = titleControl
        } else if let current = navigationItem.titleView,
                  !RANavigationProxyBar.ra_isPlaceholderTitleView(current),
                  current !== titleControl {
            navigationItem.titleView = titleControl
        }
    }
}

// MARK: - Trailing overflow (system-like: … More → all actions)

private final class DemoRAItemGroupsViewController: UIViewController {
    private struct ActionSpec {
        let systemName: String
        let title: String
    }

    /// Intentionally more actions than a phone bar can show — same idea as system item groups.
    private let actions: [ActionSpec] = [
        .init(systemName: "square.and.arrow.up", title: "Share"),
        .init(systemName: "bookmark", title: "Bookmark"),
        .init(systemName: "flag", title: "Flag"),
        .init(systemName: "tag", title: "Tag"),
        .init(systemName: "folder", title: "Move"),
        .init(systemName: "trash", title: "Delete"),
        .init(systemName: "info.circle", title: "Info")
    ]

    private let note = UILabel()
    private var lastLaidOutWidth: CGFloat = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Overflow"
        view.backgroundColor = .systemBackground

        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .body)
        note.numberOfLines = 0
        note.font = .preferredFont(forTextStyle: .body)
        note.text = """
        System-like overflow: if the trailing actions cannot all fit, the whole set collapses into … More
        (not “show some + tuck the rest”). Tap More for a menu of every action.
        """
        note.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(note)
        NSLayoutConstraint.activate([
            note.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            note.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            note.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        ra_demoSyncChrome()
        relayoutTrailingItemsIfNeeded(force: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
        relayoutTrailingItemsIfNeeded(force: false)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        relayoutTrailingItemsIfNeeded(force: true)
    }

    private func relayoutTrailingItemsIfNeeded(force: Bool) {
        let width = view.bounds.width
        guard width > 1 else { return }
        if !force, abs(width - lastLaidOutWidth) < 0.5 { return }
        lastLaidOutWidth = width

        // All-or-nothing like UIBarButtonItemGroup + representativeItem:
        // fit every icon, otherwise collapse the entire set into a single … More.
        let itemWidth: CGFloat = 44
        let maxSlots = width < 500 ? 3 : max(3, Int(floor((width * 0.28) / itemWidth)))
        let fitsAll = actions.count <= maxSlots

        let items: [UIBarButtonItem]
        if fitsAll {
            items = actions.map { spec in
                DemoBarButtons.symbolItem(
                    systemName: spec.systemName,
                    title: spec.title,
                    target: self,
                    action: #selector(itemTapped(_:))
                )
            }
        } else {
            items = [makeMoreItem()]
        }

        title = "Overflow"
        navigationItem.rightBarButtonItems = items
        note.text = fitsAll
            ? "All \(actions.count) actions fit on the bar — no More control."
            : "Actions do not all fit → only … More is shown. Tap it for all \(actions.count) actions."
    }

    private func makeMoreItem() -> UIBarButtonItem {
        // Proxy rebuilds bar items into UIButtons from target/action (menu-only items are unreliable).
        DemoBarButtons.symbolItem(
            systemName: "ellipsis.circle",
            title: "More",
            target: self,
            action: #selector(showOverflowSheet(_:))
        )
    }

    @objc private func itemTapped(_ sender: Any?) {
        let name = (sender as? UIBarButtonItem)?.accessibilityLabel
            ?? (sender as? UIControl)?.accessibilityLabel
            ?? "Bar action"
        presentAction(name)
    }

    @objc private func showOverflowSheet(_ sender: Any?) {
        let sheet = UIAlertController(title: "Actions", message: nil, preferredStyle: .actionSheet)
        for spec in actions {
            sheet.addAction(UIAlertAction(title: spec.title, style: .default) { [weak self] _ in
                self?.presentAction(spec.title)
            })
        }
        sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        if let pop = sheet.popoverPresentationController {
            if let button = sender as? UIView {
                pop.sourceView = button
                pop.sourceRect = button.bounds
            } else {
                pop.sourceView = view
                pop.sourceRect = CGRect(
                    x: view.bounds.maxX - 56,
                    y: view.safeAreaInsets.top,
                    width: 44,
                    height: 44
                )
            }
        }
        present(sheet, animated: true)
    }

    private func presentAction(_ name: String) {
        let alert = UIAlertController(title: name, message: "RA trailing / overflow action", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - System toolbar + library hidesBarsOnSwipe

private final class DemoRAToolbarCollapseViewController: UIViewController, UITableViewDataSource {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let rows = (1...40).map { "Row \($0) — swipe up to hide bars" }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Swipe Hide"
        view.backgroundColor = .systemBackground
        // Progressive collapse off — library owns binary swipe-hide via hidesBarsOnSwipe.
        minimization = .never
        minimizationRestoration = .automatic

        tableView.dataSource = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.tableHeaderView = raDemoNoteHeader(
            """
            Try: swipe up — RANavigationController hides the proxy bar and the system toolbar together
            (`hidesBarsOnSwipe`). Swipe down / return to top to restore. Rotate stays consistent
            (including Duo vertical rail).
            """
        )
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let action = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), style: .plain, target: self, action: #selector(toolbarAction))
        let flex = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let compose = UIBarButtonItem(image: UIImage(systemName: "square.and.pencil"), style: .plain, target: self, action: #selector(toolbarAction))
        toolbarItems = [action, flex, compose]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setToolbarHidden(false, animated: animated)
        navigationController?.hidesBarsOnSwipe = true
        ra_demoSyncChrome()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.hidesBarsOnSwipe = true
        navigationController?.setToolbarHidden(false, animated: false)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent {
            navigationController?.hidesBarsOnSwipe = false
            navigationController?.setToolbarHidden(true, animated: animated)
        }
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        ra_demoHandleDidLayout()
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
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
