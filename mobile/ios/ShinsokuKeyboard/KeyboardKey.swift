import UIKit

/// One key of the Shinsoku keyboard (mirrors `SkKey` in DESIGN.md §5).
/// Pressed state is a fill change; disabled keys keep their size but dim their content.
final class KeyboardKey: UIControl {
    enum Style {
        case raised
        case accent
        /// K5a: Stop while the mic is live (DESIGN §2 danger; text on it like on accent).
        case danger
    }

    let style: Style
    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let detailLabel = UILabel()
    /// Title over detail; beside the icon on horizontal keys (Record), under it on vertical ones.
    private let textStack = UIStackView()
    private let stack = UIStackView()

    /// kb-visual-01 (DESIGN §3): capsule corners, radius = half the shorter side, capped at 24 so tall side keys
    /// stay rounded rectangles. A square key becomes a circle.
    var isCapsule = false {
        didSet { setNeedsLayout() }
    }

    /// kb-visual-01 (DESIGN §6): the title is not drawn; the accessibility label names the key.
    var isIconOnly = false {
        didSet { updateTextVisibility() }
    }

    init(style: Style, symbol: String?, title: String?, axis: NSLayoutConstraint.Axis = .horizontal,
         spacing: CGFloat? = nil) {
        self.style = style
        super.init(frame: .zero)
        layer.cornerRadius = KeyboardTheme.controlRadius
        layer.cornerCurve = .continuous

        iconView.contentMode = .scaleAspectFit
        iconView.setContentHuggingPriority(.required, for: .horizontal)
        iconView.setContentCompressionResistancePriority(.required, for: .horizontal)
        titleLabel.font = style == .raised ? KeyboardTheme.keyFont : KeyboardTheme.keyTitleFont
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        titleLabel.textAlignment = .center
        detailLabel.font = KeyboardTheme.captionFont
        detailLabel.lineBreakMode = .byTruncatingTail
        detailLabel.adjustsFontSizeToFitWidth = true
        detailLabel.minimumScaleFactor = 0.8
        detailLabel.textAlignment = .center
        detailLabel.isHidden = true

        textStack.axis = .vertical
        textStack.alignment = .center
        textStack.spacing = 2
        stack.axis = axis
        stack.alignment = .center
        stack.spacing = spacing ?? (axis == .horizontal ? 6 : 2)
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 8),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -8),
        ])
        setSymbol(symbol)
        setTitle(title)
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(detailLabel)
        stack.addArrangedSubview(iconView)
        stack.addArrangedSubview(textStack)

        isAccessibilityElement = true
        accessibilityTraits = .keyboardKey
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if isCapsule { layer.cornerRadius = min(min(bounds.width, bounds.height) / 2, 24) }
    }

    /// SF Symbols in regular weight (kb-visual-01: 16–18 pt, lighter than the old medium 20–22).
    func setSymbol(_ name: String?, pointSize: CGFloat = 17) {
        let config = UIImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        iconView.image = name.flatMap { UIImage(systemName: $0, withConfiguration: config) }
        iconView.isHidden = iconView.image == nil
    }

    func setTitle(_ title: String?) {
        titleLabel.text = title
        updateTextVisibility()
    }

    func setDetail(_ detail: String?) {
        detailLabel.text = detail
        updateTextVisibility()
    }

    /// An empty text block is hidden too, so an icon-only key keeps its glyph centred (no stack spacing).
    private func updateTextVisibility() {
        titleLabel.isHidden = isIconOnly || (titleLabel.text ?? "").isEmpty
        detailLabel.isHidden = (detailLabel.text ?? "").isEmpty
        textStack.isHidden = titleLabel.isHidden && detailLabel.isHidden
    }

    override var isHighlighted: Bool {
        didSet { updateAppearance() }
    }

    /// Dimmed keys still receive taps (so they can explain why nothing happened) but look disabled.
    var isDimmed = false {
        didSet { updateAppearance() }
    }

    /// Extra hit area beyond the visible key, for keys drawn smaller than 44 pt.
    var hitOutset: UIEdgeInsets = .zero

    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.inset(by: UIEdgeInsets(
            top: -hitOutset.top, left: -hitOutset.left, bottom: -hitOutset.bottom, right: -hitOutset.right
        )).contains(point)
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        updateAppearance()
    }

    private func updateAppearance() {
        let foreground: UIColor
        let secondary: UIColor
        switch style {
        case .raised:
            backgroundColor = isHighlighted ? KeyboardTheme.raisedPressed : KeyboardTheme.raised
            foreground = isDimmed ? KeyboardTheme.textTertiary : KeyboardTheme.text
            secondary = isDimmed ? KeyboardTheme.textTertiary : KeyboardTheme.textSecondary
        case .accent:
            backgroundColor = isHighlighted ? KeyboardTheme.accentPressed : KeyboardTheme.accent
            foreground = KeyboardTheme.onAccent
            secondary = KeyboardTheme.onAccent
        case .danger:
            backgroundColor = isHighlighted ? KeyboardTheme.dangerPressed : KeyboardTheme.danger
            foreground = KeyboardTheme.onAccent
            secondary = KeyboardTheme.onAccent
        }
        iconView.tintColor = foreground
        titleLabel.textColor = foreground
        detailLabel.textColor = secondary
    }
}
