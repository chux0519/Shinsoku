import UIKit

/// kb-inline-01 K5a (#53 option B, DESIGN.md §6 "Keyboard dictated text"): the live-text pane that replaces Insert +
/// Record while recording, polishing or reviewing. Committed words in text-primary, the pending tail in
/// text-tertiary; when the text outgrows the pane only the last whole lines are shown behind a leading "…" (no
/// scrolling, decision 10). Danger outline only while the mic is live (KB2). One VoiceOver element: label
/// "Live text", value = the committed text (partials are never announced).
final class KeyboardLivePane: UIView {
    enum Look: Equatable {
        /// Mic live: committed + pending, danger outline.
        case listening
        /// Mic off, words still coming / being polished: everything dimmed.
        case dimmed
        /// Review: the text to insert, text-primary.
        case review
        /// K5b (#58): the dictation ended in a failure; the words stay, warning outline, a title says what happened.
        case warning
    }

    private let label = UILabel()
    private var committed = ""
    private var pending = ""
    private var look = Look.listening
    private var title: String?
    private static let insets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 12)

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = KeyboardTheme.raised
        layer.cornerRadius = 14
        layer.cornerCurve = .continuous
        label.numberOfLines = 0
        label.lineBreakMode = .byWordWrapping
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: Self.insets.left),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -Self.insets.right),
            label.topAnchor.constraint(equalTo: topAnchor, constant: Self.insets.top),
            label.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor, constant: -Self.insets.bottom),
        ])
        isAccessibilityElement = true
        accessibilityLabel = String(localized: "Live text", comment: "VoiceOver label of the keyboard's live-text pane")
        accessibilityTraits = .updatesFrequently
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    /// `title` (K5b): a first line in semibold warning colour (e.g. "Connection lost").
    func show(committed: String, pending: String, look: Look, title: String? = nil) {
        guard committed != self.committed || pending != self.pending || look != self.look || title != self.title
        else { return }
        self.committed = committed
        self.pending = pending
        self.look = look
        self.title = title
        let words = look == .listening ? committed : committed + pending
        accessibilityValue = [title, words].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: ". ")
        layer.borderWidth = look == .listening || look == .warning ? 1.5 : 0
        render()
    }

    private var outline: UIColor { look == .warning ? KeyboardTheme.warning : KeyboardTheme.danger }

    /// Landscape keyboards (176 pt) use 15 pt, 2 lines; portrait 17 pt (DESIGN §3, research #53).
    var compact = false {
        didSet { if compact != oldValue { render() } }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        render()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        layer.borderColor = outline.resolvedColor(with: traitCollection).cgColor
        render()
    }

    private var lastRendered: (width: CGFloat, height: CGFloat, text: NSAttributedString)?

    private func render() {
        layer.borderColor = outline.resolvedColor(with: traitCollection).cgColor
        let width = bounds.width - Self.insets.left - Self.insets.right
        let height = bounds.height - Self.insets.top - Self.insets.bottom
        guard width > 0, height > 0 else { return }
        let font = UIFont.systemFont(ofSize: compact ? 15 : 17)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineHeightMultiple = 1.2
        paragraph.lineBreakMode = .byWordWrapping
        let primary: UIColor = look == .dimmed ? KeyboardTheme.textTertiary : KeyboardTheme.text
        let body = NSMutableAttributedString(string: committed, attributes: [
            .font: font, .foregroundColor: primary, .paragraphStyle: paragraph,
        ])
        body.append(NSAttributedString(string: pending, attributes: [
            .font: font, .foregroundColor: KeyboardTheme.textTertiary, .paragraphStyle: paragraph,
        ]))
        let lineHeight = font.lineHeight * paragraph.lineHeightMultiple
        let maxLines = max(1, Int((height + 0.5) / lineHeight))
        // The title line stays; the words get the remaining lines (last whole lines, decision 10).
        let fitted: NSAttributedString
        if let title, !title.isEmpty {
            let titled = NSMutableAttributedString(string: title, attributes: [
                .font: UIFont.systemFont(ofSize: compact ? 14 : 15, weight: .semibold),
                .foregroundColor: look == .warning ? KeyboardTheme.warning : KeyboardTheme.textSecondary,
                .paragraphStyle: paragraph,
            ])
            if body.length > 0 {
                titled.append(NSAttributedString(string: "\n", attributes: [.font: font, .paragraphStyle: paragraph]))
                titled.append(KeyboardTailLines.fit(body, width: width, maxLines: max(1, maxLines - 1)))
            }
            fitted = titled
        } else {
            fitted = KeyboardTailLines.fit(body, width: width, maxLines: maxLines)
        }
        if let last = lastRendered, last.width == width, last.height == height, last.text == fitted { return }
        lastRendered = (width, height, fitted)
        label.attributedText = fitted
    }
}

/// "Last whole lines behind a leading …" (decision 10): lays the text out at `width`; if it needs more than
/// `maxLines`, drops whole lines from the top and prefixes "…" until it fits. Attributes (committed vs pending
/// colour) are kept per character, so pending stays the dimmed tail.
enum KeyboardTailLines {
    static func fit(_ text: NSAttributedString, width: CGFloat, maxLines: Int) -> NSAttributedString {
        let starts = lineStarts(text, width: width)
        guard text.length > 0, starts.count > maxLines else { return text }
        let ellipsisAttributes = text.attributes(at: 0, effectiveRange: nil)
        let ns = text.string as NSString
        var candidate = text
        for drop in (starts.count - maxLines)..<starts.count {
            var from = starts[drop]
            // Skip the whitespace the previous line ended with.
            while from < ns.length,
                  let scalar = UnicodeScalar(ns.character(at: from)),
                  CharacterSet.whitespacesAndNewlines.contains(scalar) {
                from += 1
            }
            let next = NSMutableAttributedString(string: "…", attributes: ellipsisAttributes)
            next.append(text.attributedSubstring(from: NSRange(location: from, length: ns.length - from)))
            candidate = next
            if lineStarts(next, width: width).count <= maxLines { return next }
        }
        return candidate // one word longer than the pane: the label clips it
    }

    /// Character index where each laid-out line starts.
    static func lineStarts(_ text: NSAttributedString, width: CGFloat) -> [Int] {
        let storage = NSTextStorage(attributedString: text)
        let layout = NSLayoutManager()
        let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        container.lineBreakMode = .byWordWrapping
        layout.addTextContainer(container)
        storage.addLayoutManager(layout)
        layout.ensureLayout(for: container)
        var starts: [Int] = []
        var glyph = 0
        while glyph < layout.numberOfGlyphs {
            var range = NSRange()
            layout.lineFragmentRect(forGlyphAt: glyph, effectiveRange: &range)
            starts.append(layout.characterIndexForGlyph(at: range.location))
            glyph = NSMaxRange(range)
        }
        return starts
    }
}
