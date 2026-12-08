import Network
import UIKit

/// kb-inline-01 K5b (#56 option C, #57 A): the profile tray. Tapping the profile control opens it over the key rows
/// (the status row stays): a header ("Profile", or "Redo with" right after an insert), ✕, a grid of profiles (2
/// columns on phones, 3 from 600 pt; `KeyboardTrayLayout`), the current one in accent-subtle with a check, and a
/// note when a field rule chose the profile. No scrolling: when more profiles exist than cells, the last cell opens
/// Shinsoku. VoiceOver: header, one button per profile (`.selected` on the current one), Close.
final class KeyboardProfileTray: UIView {
    struct Item: Equatable {
        let id: String
        let name: String
        let selected: Bool
    }

    enum Mode: Equatable {
        /// Picks the profile for the next dictation.
        case pick
        /// Right after an insert: re-polish the inserted words with the picked profile (#57).
        case redo
    }

    var onPick: ((String) -> Void)?
    var onAllProfiles: (() -> Void)?
    var onClose: (() -> Void)?

    private let header = UILabel()
    private let closeButton = UIButton(type: .system)
    private let grid = UIStackView()
    private let note = UILabel()
    private var items: [Item] = []
    private var noteText: String?
    private var laidOut: (width: CGFloat, height: CGFloat, items: [Item], note: String?)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = KeyboardTheme.frame
        header.font = KeyboardTheme.statusFont.withWeight(.semibold)
        header.textColor = KeyboardTheme.textSecondary
        header.accessibilityTraits = .header
        closeButton.setImage(UIImage(systemName: "xmark",
                                     withConfiguration: UIImage.SymbolConfiguration(pointSize: 14, weight: .semibold)),
                             for: .normal)
        closeButton.tintColor = KeyboardTheme.textSecondary
        closeButton.accessibilityLabel = String(localized: "Close", comment: "VoiceOver label of the profile tray's close button")
        closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
        closeButton.accessibilityIdentifier = "kb.tray.close"
        grid.axis = .vertical
        grid.spacing = KeyboardTrayLayout.rowSpacing
        grid.alignment = .fill
        note.font = KeyboardTheme.captionFont
        note.textColor = KeyboardTheme.textSecondary
        note.lineBreakMode = .byTruncatingTail
        note.adjustsFontSizeToFitWidth = true
        note.minimumScaleFactor = 0.85

        for v in [header, closeButton, grid, note] {
            v.translatesAutoresizingMaskIntoConstraints = false
            addSubview(v)
        }
        NSLayoutConstraint.activate([
            header.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            header.topAnchor.constraint(equalTo: topAnchor),
            header.heightAnchor.constraint(equalToConstant: KeyboardTrayLayout.headerHeight),
            closeButton.trailingAnchor.constraint(equalTo: trailingAnchor),
            closeButton.centerYAnchor.constraint(equalTo: header.centerYAnchor),
            closeButton.widthAnchor.constraint(equalToConstant: 44),
            closeButton.heightAnchor.constraint(equalToConstant: KeyboardTrayLayout.headerHeight),
            header.trailingAnchor.constraint(lessThanOrEqualTo: closeButton.leadingAnchor, constant: -8),
            grid.leadingAnchor.constraint(equalTo: leadingAnchor),
            grid.trailingAnchor.constraint(equalTo: trailingAnchor),
            grid.topAnchor.constraint(equalTo: header.bottomAnchor),
            note.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            note.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            note.bottomAnchor.constraint(equalTo: bottomAnchor),
            note.heightAnchor.constraint(equalToConstant: KeyboardTrayLayout.noteHeight),
        ])
        accessibilityViewIsModal = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(mode: Mode, items: [Item], note: String?) {
        header.text = mode == .redo
            ? String(localized: "Redo with", comment: "Header of the profile tray right after an insert: re-polish the inserted words with another profile")
            : String(localized: "Profile", comment: "Header of the profile tray in the keyboard")
        self.items = items
        noteText = note
        self.note.text = note
        self.note.isHidden = note == nil
        laidOut = nil
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        rebuildGrid()
    }

    /// The grid depends on the laid-out size (columns from the width, rows from the height).
    private func rebuildGrid() {
        let size = bounds.size
        guard size.width > 0, size.height > 0 else { return }
        if let l = laidOut, l.width == size.width, l.height == size.height, l.items == items, l.note == noteText {
            return
        }
        laidOut = (size.width, size.height, items, noteText)
        grid.arrangedSubviews.forEach { $0.removeFromSuperview() }
        let columns = KeyboardTrayLayout.columns(width: size.width)
        let rows = KeyboardTrayLayout.rows(height: size.height, note: noteText != nil)
        let cells = KeyboardTrayLayout.cells(items.map(\.id), capacity: rows * columns)
        var index = 0
        while index < cells.count {
            let row = UIStackView()
            row.axis = .horizontal
            row.spacing = KeyboardTrayLayout.rowSpacing
            row.distribution = .fillEqually
            for column in 0..<columns {
                let at = index + column
                if at < cells.count {
                    row.addArrangedSubview(cell(cells[at]))
                } else {
                    let filler = UIView()
                    filler.isAccessibilityElement = false
                    row.addArrangedSubview(filler)
                }
            }
            row.heightAnchor.constraint(equalToConstant: KeyboardTrayLayout.rowHeight).isActive = true
            grid.addArrangedSubview(row)
            index += columns
        }
    }

    private func cell(_ cell: KeyboardTrayLayout.Cell) -> UIView {
        let button = KeyboardTrayCell()
        switch cell {
        case .profile(let id):
            guard let item = items.first(where: { $0.id == id }) else { return UIView() }
            button.show(title: item.name, symbol: item.selected ? "checkmark" : nil, selected: item.selected)
            button.accessibilityLabel = item.name
            button.accessibilityIdentifier = "kb.tray.\(id)"
            button.accessibilityTraits = item.selected ? [.button, .selected] : .button
            button.addAction(UIAction { [weak self] _ in self?.onPick?(id) }, for: .touchUpInside)
        case .allProfiles:
            let title = String(localized: "All profiles", comment: "Last cell of the keyboard's profile tray when not all profiles fit: opens the app")
            button.show(title: title, symbol: "arrow.up.forward.app", selected: false)
            button.accessibilityLabel = title
            button.accessibilityIdentifier = "kb.tray.all"
            button.addAction(UIAction { [weak self] _ in self?.onAllProfiles?() }, for: .touchUpInside)
        }
        return button
    }

    @objc private func closeTapped() { onClose?() }

    override func accessibilityPerformEscape() -> Bool {
        onClose?()
        return true
    }
}

/// One profile in the tray: 36 pt, name leading, check (or another symbol) trailing.
final class KeyboardTrayCell: UIControl {
    private let title = UILabel()
    private let icon = UIImageView()
    private var selectedLook = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        layer.cornerRadius = KeyboardTheme.controlRadius
        layer.cornerCurve = .continuous
        title.font = KeyboardTheme.keyFont
        title.lineBreakMode = .byTruncatingTail
        title.adjustsFontSizeToFitWidth = true
        title.minimumScaleFactor = 0.85
        icon.contentMode = .scaleAspectFit
        icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 13, weight: .semibold)
        icon.setContentHuggingPriority(.required, for: .horizontal)
        icon.setContentCompressionResistancePriority(.required, for: .horizontal)
        let stack = UIStackView(arrangedSubviews: [title, icon])
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
        isAccessibilityElement = true
        accessibilityTraits = .button
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func show(title text: String, symbol: String?, selected: Bool) {
        title.text = text
        icon.image = symbol.flatMap { UIImage(systemName: $0) }
        icon.isHidden = icon.image == nil
        selectedLook = selected
        title.font = selected ? KeyboardTheme.keyTitleFont : KeyboardTheme.keyFont
        updateAppearance()
    }

    override var isHighlighted: Bool { didSet { updateAppearance() } }

    /// The 36 pt cell keeps a 44 pt target through the row spacing.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -3, dy: -4).contains(point)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateAppearance()
    }

    private func updateAppearance() {
        let base = selectedLook ? KeyboardTheme.accentSubtle : KeyboardTheme.raised
        backgroundColor = isHighlighted ? KeyboardTheme.raisedPressed : base
        title.textColor = KeyboardTheme.text
        icon.tintColor = selectedLook ? KeyboardTheme.accent : KeyboardTheme.textSecondary
    }
}

extension UIFont {
    func withWeight(_ weight: UIFont.Weight) -> UIFont { .systemFont(ofSize: pointSize, weight: weight) }
}

/// K5b: offline detection for the keyboard (coordinator contract: K5b owns it). Drives the Record key's path label
/// and `offline` for `KeyboardBackendFactory.make`. Unknown (before the first path update) counts as online, so a
/// keyboard that just appeared never claims to be offline without evidence.
@MainActor
final class KeyboardNetworkMonitor {
    var onChange: ((Bool) -> Void)?
    private(set) var offline = false
    /// Cancelled in `stop()` and when the monitor is released (NWPathMonitor cancels itself on deinit).
    private var monitor: NWPathMonitor?

    func start() {
        guard monitor == nil else { return }
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { [weak self] path in
            let offline = path.status != .satisfied
            Task { @MainActor [weak self] in
                guard let self, self.offline != offline else { return }
                self.offline = offline
                self.onChange?(offline)
            }
        }
        monitor.start(queue: DispatchQueue(label: "net.potafree.shinsoku.keyboard.network"))
        self.monitor = monitor
    }

    func stop() {
        monitor?.cancel()
        monitor = nil
    }


    #if SHINSOKU_HOST_RENDER
    func force(offline: Bool) { self.offline = offline }
    #endif
}
