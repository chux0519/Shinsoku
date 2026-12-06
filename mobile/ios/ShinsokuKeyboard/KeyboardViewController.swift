import OSLog
import SwiftUI
import UIKit

/// Shinsoku keyboard (DESIGN.md §6): status row, main row (Insert latest · Record · Delete), edit row
/// (Space · Return). No title row, no scrolling, no settings. The status row also shows the active profile
/// (profile-01 P3): tap to cycle, long-press for the list.
///
/// kb-inline-01 K5a: Record records inside the keyboard (`KeyboardDictationController`, KB1–KB5; any start
/// failure opens the app as before). While recording / polishing / reviewing, the live-text pane replaces Insert +
/// Record and Stop · Cancel (As spoken · Cancel, Insert · Discard) take Delete's slot; the edit row stays. After an
/// insert the Insert key becomes Undo and the status row offers "What I said" while KB7 allows it.
final class KeyboardViewController: UIInputViewController {
    private enum Status {
        case ready
        case latestReady
        case noLatest
        case needsFullAccess
        case inserted
        case insertedAgain
        case opening
        case openFailed
        case profileLocked
        // K5a
        case listening(seconds: Int)
        case finishing
        case polishing
        case review
        case insertedPolishFailed
        case insertedInterrupted
        case undone
        case swappedToSpoken
        case swappedToPolished(profile: String)
        case cancelledKept
        case keptForInsert
        case nothingHeard

        var symbol: String {
            switch self {
            case .ready, .noLatest: return "mic"
            case .latestReady: return "text.badge.checkmark"
            case .needsFullAccess, .openFailed: return "exclamationmark.triangle"
            case .profileLocked: return "lock"
            case .inserted, .insertedAgain, .swappedToSpoken, .swappedToPolished: return "checkmark.circle"
            case .opening: return "arrow.up.forward.app"
            case .listening: return "record.circle"
            case .finishing, .polishing: return "ellipsis"
            case .review, .keptForInsert, .cancelledKept, .undone: return "text.insert"
            case .insertedPolishFailed, .insertedInterrupted: return "exclamationmark.triangle"
            case .nothingHeard: return "mic.slash"
            }
        }

        var text: String {
            switch self {
            case .ready: return String(localized: "Ready", comment: "Keyboard status: nothing new to insert")
            case .latestReady: return String(localized: "Latest text ready", comment: "Keyboard status: new dictated text can be inserted")
            case .noLatest: return String(localized: "Nothing yet — tap Record", comment: "Keyboard status: no dictated text exists yet; Record is the big key")
            case .needsFullAccess: return String(localized: "Turn on Full Access to insert", comment: "Keyboard status: inserting needs the system Full Access setting")
            case .inserted: return String(localized: "Inserted", comment: "Keyboard status: the latest text was inserted")
            case .insertedAgain: return String(localized: "Inserted again", comment: "Keyboard status: the same text was inserted a second time")
            case .opening: return String(localized: "Opening Shinsoku…", comment: "Keyboard status: opening the app to record")
            case .openFailed: return String(localized: "Open Shinsoku from the Home Screen", comment: "Keyboard status: the keyboard could not open the app")
            case .profileLocked: return String(localized: "Turn on Full Access to switch profiles", comment: "Keyboard status and VoiceOver hint: switching profiles needs Full Access")
            case .listening(let seconds):
                let time = String(format: "%d:%02d", seconds / 60, seconds % 60)
                return String(localized: "Listening · \(time)", comment: "Keyboard status while recording inside the keyboard; %@ is the elapsed time like 0:07")
            case .finishing: return String(localized: "Finishing…", comment: "Keyboard status: recording stopped, waiting for the last words")
            case .polishing: return String(localized: "Polishing…", comment: "Keyboard status: the dictated text is being polished")
            case .review: return String(localized: "Check the text, then insert", comment: "Keyboard status: review step before inserting (profile without auto insert)")
            case .insertedPolishFailed: return String(localized: "Polishing failed — inserted as spoken", comment: "Keyboard status: polishing failed, the spoken words were inserted")
            case .insertedInterrupted: return String(localized: "Connection lost — inserted what was heard", comment: "Keyboard status: recognition dropped, the words heard so far were inserted")
            case .undone: return String(localized: "Removed — Insert puts it back", comment: "Keyboard status after Undo")
            case .swappedToSpoken: return String(localized: "Replaced with what you said", comment: "Keyboard status after the What I said swap")
            case .swappedToPolished(let profile): return String(localized: "Back to \(profile)", comment: "Keyboard status after swapping back to the polished text; %@ is the profile name")
            case .cancelledKept: return String(localized: "Cancelled — Insert puts it back", comment: "Keyboard status: dictation cancelled, the words heard are kept for the Insert key")
            case .keptForInsert: return String(localized: "Not inserted — Insert puts it in", comment: "Keyboard status: the review was discarded, the text is kept for the Insert key")
            case .nothingHeard: return String(localized: "Nothing heard", comment: "Keyboard status: the dictation ended without words")
            }
        }

        var tint: UIColor {
            switch self {
            case .needsFullAccess, .openFailed, .profileLocked, .insertedPolishFailed, .insertedInterrupted:
                return KeyboardTheme.warning
            case .inserted, .insertedAgain, .swappedToSpoken, .swappedToPolished: return KeyboardTheme.success
            case .listening: return KeyboardTheme.danger
            default: return KeyboardTheme.textSecondary
            }
        }
    }

    private let statusIcon = UIImageView()
    private let statusLabel = UILabel()
    private let profileButton = KeyboardProfileButton()
    private let globeKey = KeyboardKey(style: .raised, symbol: "globe", title: nil)
    private let insertKey = KeyboardKey(style: .raised, symbol: "text.insert", title: String(localized: "Insert", comment: "Key title: inserts the latest dictated text"), axis: .vertical)
    private let recordKey = KeyboardKey(style: .accent, symbol: "mic.fill", title: String(localized: "Record", comment: "Key title: opens the app to record"), axis: .vertical)
    private let deleteKey = KeyboardKey(style: .raised, symbol: "delete.left", title: nil)
    private let spaceKey = KeyboardKey(style: .raised, symbol: nil, title: String(localized: "space", comment: "Key title of the space bar (lowercase, like the system keyboard)"))
    private let returnKey = KeyboardKey(style: .raised, symbol: nil, title: ReturnKeyTitle.title(for: .default).title)

    private var heightConstraint: NSLayoutConstraint?
    private var latest = LatestTextStore.State.none

    // K5a: dictation inside the keyboard.
    private let idleRow = UIStackView()
    private let activeRow = UIStackView()
    private let livePane = KeyboardLivePane()
    private let stopKey = KeyboardKey(style: .danger, symbol: "stop.fill", title: String(localized: "Stop", comment: "Key title: stops recording inside the keyboard"), axis: .vertical)
    private let asSpokenKey = KeyboardKey(style: .raised, symbol: "quote.bubble", title: String(localized: "As spoken", comment: "Key title while polishing: insert the spoken words now, skip polishing"), axis: .vertical)
    private let reviewInsertKey = KeyboardKey(style: .accent, symbol: "text.insert", title: String(localized: "Insert", comment: "Key title: inserts the latest dictated text"), axis: .vertical)
    private let cancelKey = KeyboardKey(style: .raised, symbol: nil, title: String(localized: "Cancel", comment: "Key title: cancels the dictation inside the keyboard"))
    private let swapChip = KeyboardKey(style: .raised, symbol: nil, title: nil)
    private let dictationBackend = KeyboardBackendSlot()
    private lazy var dictation = makeDictation()
    /// The profile the running dictation was started with (suffix, auto commit, name for "Back to …").
    private var dictationProfile: KeyboardPolishProfile?
    private var dictationProfileName = ""
    private var dictationDocument: String?
    /// The last dictation (KB7): in the field (Undo / swap), held for review, or removed / kept for the Insert key.
    private var record: KeyboardInsertion?
    /// `latestId` the record was published under (the Insert key puts this one back with Undo restored).
    private var recordLatestId: String?
    private var reviewing = false
    private let sideColumn = UIStackView()
    private var primaryRatios: [ObjectIdentifier: (tall: NSLayoutConstraint, wide: NSLayoutConstraint)] = [:]
    private var swapChipWidth: NSLayoutConstraint?
    private var renderedPhase = KeyboardDictationSession.Phase.idle
    private var listenStart: Date?
    private var listenTimer: Timer?
    private static let dictationLog = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "k5a")

    // Active profile (profile-01 P3). `shownProfile` is what the status row shows and what Record sends (PR1).
    private var profiles: [ProfileGroup.Profile] = []
    private var shownProfile: ProfileGroup.Profile?
    private var shownSource: String?
    private var fieldKind = FieldKind.other
    private static let profileLog = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "profile")

    private static let insertLabel = String(
        localized: "Insert latest text", comment: "VoiceOver label of the Insert key")

    private let deleteRepeater = KeyRepeater()
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    private let insertFeedback = UINotificationFeedbackGenerator()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = KeyboardTheme.frame
        NotificationCenter.default.addObserver(
            self, selector: #selector(hostDidBecomeActive), name: .NSExtensionHostDidBecomeActive, object: nil
        )
        buildLayout()
        wireActions()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        refreshState(reason: "viewWillAppear")
    }

    /// When the user comes back to the host app, the keyboard can stay on screen without a new
    /// viewWillAppear; re-read the App Group then too (the reason is logged).
    @objc private func hostDidBecomeActive() {
        refreshState(reason: "hostDidBecomeActive")
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        globeKey.isHidden = !needsInputModeSwitchKey
        heightConstraint?.constant = Self.preferredHeight(for: view.bounds.size, traits: traitCollection)
    }

    override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        updateReturnKey()
        // The focused field may have changed under the same keyboard session.
        if FieldKind.detect(textDocumentProxy) != fieldKind {
            refreshProfile(reason: "fieldChanged")
        }
        // KB4: a dictation made for another field is never inserted here; a review for it ends (it stays latest).
        if currentDocument != dictationDocument {
            if dictation.session.phase != .idle { dictation.dismissed() }
            if reviewing { endReview(status: nil) }
        }
        updateTakeBack()
    }

    override func selectionDidChange(_ textInput: UITextInput?) {
        super.selectionDidChange(textInput)
        updateTakeBack()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        deleteRepeater.stop()
        // KB4: hidden keyboard → the running dictation is kept, not inserted. KB7: Undo is forgotten.
        if dictation.session.phase != .idle { dictation.dismissed() }
        reviewing = false
        record = nil
        recordLatestId = nil
        updateDictationUI()
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        if dictation.session.phase != .idle { dictation.memoryWarning() }
    }

    // MARK: Layout

    /// Matches the system keyboard: 216 pt on portrait phones (226 on wide ones), 176 in landscape.
    private static func preferredHeight(for size: CGSize, traits: UITraitCollection) -> CGFloat {
        if traits.verticalSizeClass == .compact {
            return 176
        }
        return size.width >= 400 ? 226 : 216
    }

    private func buildLayout() {
        let statusRow = UIStackView()
        statusRow.axis = .horizontal
        statusRow.alignment = .center
        statusRow.spacing = 6
        statusIcon.contentMode = .scaleAspectFit
        statusIcon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 13, weight: .medium)
        statusIcon.setContentHuggingPriority(.required, for: .horizontal)
        statusLabel.font = KeyboardTheme.statusFont
        statusLabel.textColor = KeyboardTheme.textSecondary
        statusLabel.lineBreakMode = .byTruncatingTail
        statusLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let statusSpacer = UIView()
        statusSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        statusRow.addArrangedSubview(statusIcon)
        statusRow.addArrangedSubview(statusLabel)
        statusRow.addArrangedSubview(statusSpacer)
        statusRow.addArrangedSubview(profileButton)
        statusRow.addArrangedSubview(globeKey)
        // The status text truncates first; the profile name keeps up to 45 % of the row, then truncates too.
        profileButton.setContentCompressionResistancePriority(.defaultLow + 1, for: .horizontal)
        profileButton.setContentHuggingPriority(.required, for: .horizontal)
        profileButton.isHidden = true
        statusRow.isAccessibilityElement = false
        statusLabel.accessibilityTraits = .updatesFrequently

        let mainRow = idleRow
        [insertKey, recordKey, deleteKey].forEach(mainRow.addArrangedSubview)
        mainRow.axis = .horizontal
        mainRow.spacing = KeyboardTheme.spacing
        mainRow.alignment = .fill

        // K5a: pane + side column, same place and height as the main row (no height change while recording).
        let side = sideColumn
        [stopKey, asSpokenKey, reviewInsertKey, cancelKey].forEach(side.addArrangedSubview)
        side.axis = .vertical
        side.spacing = KeyboardTheme.spacing
        side.alignment = .fill
        [livePane, side].forEach(activeRow.addArrangedSubview)
        activeRow.axis = .horizontal
        activeRow.spacing = KeyboardTheme.spacing
        activeRow.alignment = .fill
        activeRow.isHidden = true
        let mainSlot = UIView()
        for row in [idleRow, activeRow] {
            row.translatesAutoresizingMaskIntoConstraints = false
            mainSlot.addSubview(row)
            NSLayoutConstraint.activate([
                row.leadingAnchor.constraint(equalTo: mainSlot.leadingAnchor),
                row.trailingAnchor.constraint(equalTo: mainSlot.trailingAnchor),
                row.topAnchor.constraint(equalTo: mainSlot.topAnchor),
                row.bottomAnchor.constraint(equalTo: mainSlot.bottomAnchor),
            ])
        }
        // The visible primary key of the side column is 1.5× Cancel: taller in portrait (stacked), wider in landscape
        // (side by side, so both keep the full 72 pt row). Only the visible key's ratio is active (renderPanel).
        for key in [stopKey, asSpokenKey, reviewInsertKey] {
            primaryRatios[ObjectIdentifier(key)] = (
                key.heightAnchor.constraint(equalTo: cancelKey.heightAnchor, multiplier: 1.5),
                key.widthAnchor.constraint(equalTo: cancelKey.widthAnchor, multiplier: 1.5))
        }
        swapChipWidth = swapChip.widthAnchor.constraint(equalToConstant: 44)
        swapChipWidth?.priority = .defaultHigh - 1 // yields only when even the status text is gone
        swapChipWidth?.isActive = true
        swapChip.isHidden = true
        swapChip.hitOutset = UIEdgeInsets(top: 9, left: 0, bottom: 9, right: 0)
        swapChip.setContentHuggingPriority(.required, for: .horizontal)
        swapChip.setContentCompressionResistancePriority(.defaultLow + 2, for: .horizontal)
        statusRow.insertArrangedSubview(swapChip, at: 3)

        let editRow = UIStackView(arrangedSubviews: [spaceKey, returnKey])
        editRow.axis = .horizontal
        editRow.spacing = KeyboardTheme.spacing
        editRow.alignment = .fill

        let column = UIStackView(arrangedSubviews: [statusRow, mainSlot, editRow])
        column.axis = .vertical
        column.spacing = KeyboardTheme.spacing
        column.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(column)

        let margin = KeyboardTheme.margin
        let height = view.heightAnchor.constraint(equalToConstant: 216)
        height.priority = .defaultHigh + 1
        heightConstraint = height

        // Edit row prefers 48 pt (never below 40); the main row takes the rest (never below 56).
        let editRowHeight = editRow.heightAnchor.constraint(equalToConstant: 48)
        editRowHeight.priority = .defaultHigh

        NSLayoutConstraint.activate([
            height,
            column.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: margin),
            column.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -margin),
            column.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            column.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -margin),

            statusRow.heightAnchor.constraint(equalToConstant: KeyboardTheme.statusRowHeight),
            globeKey.widthAnchor.constraint(equalToConstant: 44),
            globeKey.heightAnchor.constraint(equalToConstant: KeyboardTheme.statusRowHeight),
            profileButton.heightAnchor.constraint(equalToConstant: KeyboardTheme.statusRowHeight),
            profileButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            profileButton.widthAnchor.constraint(lessThanOrEqualTo: statusRow.widthAnchor, multiplier: 0.45),

            mainSlot.heightAnchor.constraint(greaterThanOrEqualToConstant: KeyboardTheme.minRecordHeight),
            swapChip.heightAnchor.constraint(equalToConstant: 26),
            // The side column takes Delete's share of the row (≈ 24 %), a little wider for two-word titles.
            side.widthAnchor.constraint(equalTo: activeRow.widthAnchor, multiplier: 0.27),
            editRowHeight,
            editRow.heightAnchor.constraint(greaterThanOrEqualToConstant: 40),

            // Record is the largest key; Insert and Delete share the rest.
            recordKey.widthAnchor.constraint(equalTo: mainRow.widthAnchor, multiplier: 0.42),
            insertKey.widthAnchor.constraint(equalTo: deleteKey.widthAnchor, multiplier: 1.4),

            returnKey.widthAnchor.constraint(equalTo: editRow.widthAnchor, multiplier: 0.3),
        ])

        // The globe key sits in the 28 pt status row; extend its hit area to 44 pt.
        globeKey.hitOutset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)

        insertKey.accessibilityLabel = Self.insertLabel
        recordKey.accessibilityLabel = String(localized: "Record", comment: "VoiceOver label of the Record key")
        recordKey.accessibilityHint = String(localized: "Starts dictation", comment: "VoiceOver hint of the Record key")
        stopKey.accessibilityLabel = String(localized: "Stop", comment: "VoiceOver label of the Stop key")
        stopKey.accessibilityHint = String(localized: "Stops recording and inserts the text", comment: "VoiceOver hint of the Stop key")
        asSpokenKey.accessibilityHint = String(localized: "Inserts your exact words without polishing", comment: "VoiceOver hint of the As spoken key")
        cancelKey.accessibilityHint = String(localized: "Inserts nothing. Insert puts the words back later.", comment: "VoiceOver hint of the Cancel key")
        swapChip.accessibilityHint = String(localized: "Replaces the inserted text", comment: "VoiceOver hint of the What I said / Back to chip")
        stopKey.setSymbol("stop.fill", pointSize: 20)
        deleteKey.accessibilityLabel = String(localized: "Delete", comment: "VoiceOver label of the Delete key")
        spaceKey.accessibilityLabel = String(localized: "Space", comment: "VoiceOver label of the space bar")
        returnKey.accessibilityLabel = ReturnKeyTitle.title(for: .default).label
        globeKey.accessibilityLabel = String(localized: "Next keyboard", comment: "VoiceOver label of the globe key")
        recordKey.setSymbol("mic.fill", pointSize: 22)
        deleteKey.setSymbol("delete.left", pointSize: 20)
    }

    private func wireActions() {
        insertKey.addTarget(self, action: #selector(insertKeyTapped), for: .touchUpInside)
        recordKey.addTarget(self, action: #selector(recordTouchDown), for: .touchDown)
        recordKey.addTarget(self, action: #selector(recordTapped), for: .touchUpInside)
        stopKey.addTarget(self, action: #selector(stopTapped), for: .touchUpInside)
        asSpokenKey.addTarget(self, action: #selector(asSpokenTapped), for: .touchUpInside)
        reviewInsertKey.addTarget(self, action: #selector(reviewInsertTapped), for: .touchUpInside)
        cancelKey.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)
        swapChip.addTarget(self, action: #selector(swapTapped), for: .touchUpInside)
        spaceKey.addTarget(self, action: #selector(insertSpace), for: .touchUpInside)
        returnKey.addTarget(self, action: #selector(insertReturn), for: .touchUpInside)
        globeKey.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
        profileButton.addTarget(self, action: #selector(cycleProfile), for: .touchUpInside)

        deleteKey.addTarget(self, action: #selector(deleteTouchDown), for: .touchDown)
        deleteKey.addTarget(self, action: #selector(deleteTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        deleteRepeater.onTick = { [weak self] wordMode in
            self?.deleteOnce(wordMode: wordMode)
        }
    }

    // MARK: State

    private func refreshState(reason: String) {
        updateReturnKey()
        refreshProfile(reason: reason)
        guard hasFullAccess else {
            latest = .none
            updateInsertKey()
            setStatus(.needsFullAccess, announce: false)
            return
        }
        latest = LatestTextStore.state(reason: reason)
        updateInsertKey()
        setStatus(latest == .new ? .latestReady : .ready, announce: false)
    }

    // MARK: Profile

    /// Resolves what the status row shows: with Full Access, the App Group's list and selection plus the field
    /// rule for the focused field; without it, the last profile shown, read-only (PR4).
    private func refreshProfile(reason: String) {
        fieldKind = FieldKind.detect(textDocumentProxy)
        if hasFullAccess {
            profiles = ProfileGroup.readProfiles()
            // pricing-01: no Shinsoku Pro → no field rule applies (the rules stay stored).
            let rules = KeyboardProfileResolver.readApplicableFieldRules()
            let resolved = KeyboardProfileResolver.resolve(
                selection: ProfileGroup.readSelection(),
                profiles: profiles,
                fieldRuleProfileId: rules[fieldKind]
            )
            shownProfile = resolved?.profile
            shownSource = resolved?.source
            if let profile = resolved?.profile {
                LastShownProfile.write(profile)
            }
        } else {
            profiles = []
            shownProfile = LastShownProfile.read()
            shownSource = nil
        }
        // Ids and wire names only; never profile names.
        let fullAccess = hasFullAccess
        let count = profiles.count
        let kind = fieldKind.rawValue
        let source = shownSource ?? "none"
        let shown = shownProfile?.id ?? "none"
        Self.profileLog.notice(
            "profile (\(reason, privacy: .public)): fullAccess=\(fullAccess) count=\(count) kind=\(kind, privacy: .public) source=\(source, privacy: .public) shown=\(shown, privacy: .public)"
        )
        updateProfileButton()
    }

    private func updateProfileButton() {
        guard let profile = shownProfile else {
            profileButton.isHidden = true
            profileButton.menu = nil
            return
        }
        let readOnly = !hasFullAccess
        profileButton.isHidden = false
        profileButton.show(name: profile.name, readOnly: readOnly)
        profileButton.accessibilityLabel = String(localized: "Profile", comment: "VoiceOver label of the profile button")
        profileButton.accessibilityValue = readOnly
            ? String(localized: "\(profile.name), read only",
                     comment: "VoiceOver value of the profile button without Full Access; %@ is the profile name")
            : profile.name
        guard !readOnly, profiles.count > 1 else {
            profileButton.menu = nil
            profileButton.accessibilityHint = readOnly ? Status.profileLocked.text : nil
            profileButton.accessibilityCustomActions = nil
            return
        }
        profileButton.accessibilityHint = String(
            localized: "Switches to the next profile. Long press for the list.",
            comment: "VoiceOver hint of the profile button")
        profileButton.menu = UIMenu(title: String(localized: "Profile", comment: "Title of the profile list menu"), children: profiles.map { candidate in
            UIAction(title: candidate.name, state: candidate.id == profile.id ? .on : .off) { [weak self] _ in
                self?.pickProfile(candidate)
            }
        })
        profileButton.accessibilityCustomActions = profiles.filter { $0.id != profile.id }.map { candidate in
            UIAccessibilityCustomAction(name: String(
                localized: "Use \(candidate.name)",
                comment: "VoiceOver action that switches to a profile; %@ is the profile name")) { [weak self] _ in
                self?.pickProfile(candidate)
                return true
            }
        }
    }

    @objc private func cycleProfile() {
        guard !dictationActive else { return } // decision 9: locked while listening
        guard hasFullAccess else {
            setStatus(.profileLocked)
            return
        }
        guard
            let next = KeyboardProfileResolver.next(after: shownProfile?.id, in: profiles),
            next.id != shownProfile?.id
        else { return }
        pickProfile(next)
    }

    /// A pick writes `{profileId, source: manual, at: now}`: the newest explicit event, which a field rule
    /// never overrides (PR2, strict precedence).
    private func pickProfile(_ profile: ProfileGroup.Profile) {
        guard hasFullAccess else {
            setStatus(.profileLocked)
            return
        }
        guard ProfileGroup.writeSelection(profileId: profile.id, source: "manual") else {
            Self.profileLog.error("profile pick: write failed")
            return
        }
        refreshProfile(reason: "manualPick")
        UIAccessibility.post(notification: .announcement, argument: String(
            localized: "Profile \(shownProfile?.name ?? profile.name)",
            comment: "VoiceOver announcement after a profile pick; %@ is the profile name"))
    }

    // MARK: Keys

    /// Never shows the text itself: not on screen, not in accessibility values. K5a: becomes Undo while KB7 allows.
    private func updateInsertKey() {
        if canUndo {
            insertKey.setSymbol("arrow.uturn.backward")
            insertKey.setTitle(String(localized: "Undo", comment: "Key title: removes the text the keyboard just inserted"))
            insertKey.isDimmed = false
            insertKey.accessibilityLabel = String(localized: "Undo", comment: "VoiceOver label of the Insert key while it is Undo")
            insertKey.accessibilityValue = nil
            insertKey.accessibilityHint = String(localized: "Removes the text just inserted", comment: "VoiceOver hint of the Undo key")
            return
        }
        insertKey.setSymbol("text.insert")
        insertKey.setTitle(String(localized: "Insert", comment: "Key title: inserts the latest dictated text"))
        insertKey.accessibilityHint = nil
        insertKey.isDimmed = !hasFullAccess || latest == .none
        insertKey.accessibilityLabel = Self.insertLabel
        switch (hasFullAccess, latest) {
        case (false, _):
            insertKey.accessibilityValue = String(localized: "Needs Full Access", comment: "VoiceOver value of the Insert key")
        case (true, .new):
            insertKey.accessibilityValue = String(localized: "New Shinsoku text", comment: "VoiceOver value of the Insert key")
        case (true, .inserted):
            insertKey.accessibilityValue = String(localized: "Already inserted", comment: "VoiceOver value of the Insert key")
        case (true, .none):
            insertKey.accessibilityValue = String(localized: "Nothing yet", comment: "VoiceOver value of the Insert key")
        }
    }

    private func updateReturnKey() {
        let title = ReturnKeyTitle.title(for: textDocumentProxy.returnKeyType ?? .default)
        returnKey.setTitle(title.title)
        returnKey.accessibilityLabel = title.label
    }

    private func setStatus(_ newStatus: Status, announce: Bool = true) {
        statusIcon.image = UIImage(systemName: newStatus.symbol)
        statusIcon.tintColor = newStatus.tint
        statusLabel.text = newStatus.text
        if announce {
            UIAccessibility.post(notification: .announcement, argument: newStatus.text)
        }
    }

    // MARK: Actions

    @objc private func insertKeyTapped() {
        if canUndo {
            undoTapped()
        } else if let record, !record.inField, recordLatestId != nil, recordLatestId == LatestTextStore.latest()?.id {
            // Insert after Undo / Cancel / Discard: the same dictation, with Undo again (KB7).
            guard let (next, edits) = KeyboardInsertRules.reinsert(record, hostSnapshot()) else { return }
            apply(edits)
            self.record = next
            if let id = recordLatestId { LatestTextStore.markInserted(id) }
            latest = .inserted
            insertFeedback.notificationOccurred(.success)
            setStatus(.inserted)
            updateTakeBack()
        } else {
            insertLatestText()
        }
    }

    private func insertLatestText() {
        guard hasFullAccess else {
            setStatus(.needsFullAccess)
            return
        }
        guard let entry = LatestTextStore.latest() else {
            latest = .none
            updateInsertKey()
            setStatus(.noLatest)
            return
        }
        let again = entry.id == LatestTextStore.lastInsertedId()
        let text = entry.text
        textDocumentProxy.insertText(text)
        LatestTextStore.markInserted(entry.id)
        latest = .inserted
        updateInsertKey()
        insertFeedback.notificationOccurred(.success)
        setStatus(again ? .insertedAgain : .inserted)
    }

    @objc private func insertSpace() {
        textDocumentProxy.insertText(" ")
    }

    @objc private func insertReturn() {
        textDocumentProxy.insertText("\n")
    }

    @objc private func deleteTouchDown() {
        deleteOnce(wordMode: false)
        deleteRepeater.start()
    }

    @objc private func deleteTouchUp() {
        deleteRepeater.stop()
    }

    private func deleteOnce(wordMode: Bool) {
        guard wordMode, let before = textDocumentProxy.documentContextBeforeInput, !before.isEmpty else {
            textDocumentProxy.deleteBackward()
            return
        }
        // Word mode: trailing whitespace plus the word before it.
        var count = 0
        var seenWord = false
        for character in before.reversed() {
            if character.isWhitespace || character.isNewline {
                if seenWord { break }
            } else {
                seenWord = true
            }
            count += 1
        }
        for _ in 0..<max(count, 1) {
            textDocumentProxy.deleteBackward()
        }
    }

    // MARK: K5a dictation

    private var currentDocument: String? { textDocumentProxy.documentIdentifier.uuidString }

    private var dictationActive: Bool { dictation.session.phase != .idle || reviewing }

    private func makeDictation() -> KeyboardDictationController {
        let controller = KeyboardDictationController(host: view, backend: dictationBackend)
        controller.onChange = { [weak self] _ in self?.updateDictationUI() }
        controller.openApp = { [weak self] _ in
            self?.updateDictationUI()
            self?.openDictationApp()
        }
        controller.insert = { [weak self] text, status in self?.finished(text, status) }
        controller.keepAsLatest = { [weak self] text, status in self?.kept(text, status) }
        controller.nothingHeard = { [weak self] in self?.setStatus(.nothingHeard) }
        return controller
    }

    @objc private func recordTapped() {
        guard dictation.session.phase == .idle, !reviewing else { return }
        let fullAccess = hasFullAccess
        // Gate inputs and settings are read at the tap (no key values leave the keychain reader; KB6).
        let config = fullAccess ? KeyboardProviderConfig.loadShared() : KeyboardProviderConfig()
        let profile = fullAccess ? KeyboardPolishProfile.loadShared(id: shownProfile?.id) : nil
        let backend = fullAccess && config.activeKeyPresent && config.streamsInKeyboard
            ? ProviderDictationBackend(config: config, profile: profile) : nil
        dictationBackend.current = backend
        var conditions = KeyboardDictationController.conditions(
            fullAccess: fullAccess, provider: config.speechProvider, keys: SharedKeychainKeyPresence(),
            appGroup: ProfileGroup.defaults)
        if backend == nil { conditions.keyPresent = false }
        dictationProfile = profile
        dictationProfileName = shownProfile?.name ?? ""
        dictationDocument = currentDocument
        record = nil
        recordLatestId = nil
        dictation.recordTapped(conditions, polish: config.polishes && profile != nil,
                               provider: config.speechProvider, profileId: shownProfile?.id)
        if dictation.session.phase == .starting {
            UIAccessibility.post(notification: .layoutChanged, argument: stopKey)
        }
    }

    @objc private func stopTapped() {
        let phase = dictation.session.phase
        guard phase == .starting || phase == .recording else { return }
        dictation.stopTapped()
    }

    @objc private func asSpokenTapped() {
        guard dictation.session.phase == .polishing else { return }
        dictation.asSpokenTapped()
    }

    @objc private func cancelTapped() {
        if reviewing {
            endReview(status: .keptForInsert)
        } else if dictation.session.phase != .idle {
            dictation.cancelTapped()
        }
    }

    /// A finished dictation for this field (KB4 insert): auto commit inserts now, otherwise review first.
    private func finished(_ text: String, _ status: KeyboardDictationSession.TextStatus) {
        let polished = status == .polished ? text : nil
        let spoken = status == .polished ? dictation.session.rawText : text
        let autoCommit = dictationProfile?.autoCommit ?? true
        let profileSuffix = dictationProfile?.commitSuffix ?? .space
        let suffix = autoCommit
            ? KeyboardInsertRules.autoInsertSuffix(profileSuffix, returnKeyIsSend: textDocumentProxy.returnKeyType == .send)
            : profileSuffix
        let new = KeyboardInsertion(polished: polished, spoken: spoken, suffix: suffix,
                                    documentId: currentDocument, at: Date(), inField: false)
        recordLatestId = LatestTextStore.publish(new.inserted)
        latest = .new
        guard autoCommit else {
            record = new
            reviewing = true
            updateDictationUI()
            setStatus(.review)
            UIAccessibility.post(notification: .layoutChanged, argument: livePane)
            return
        }
        let (placed, edits) = KeyboardInsertRules.insert(new, hostSnapshot())
        apply(edits)
        record = placed
        if let id = recordLatestId { LatestTextStore.markInserted(id) }
        latest = .inserted
        insertFeedback.notificationOccurred(.success)
        switch status {
        case .polishFailed: setStatus(.insertedPolishFailed)
        case .interrupted: setStatus(.insertedInterrupted)
        default: setStatus(.inserted)
        }
        updateDictationUI()
    }

    /// Not inserted here (dismissed / host changed / cancelled): the latest dictation for the Insert key and app.
    private func kept(_ text: String, _ status: KeyboardDictationSession.TextStatus) {
        let new = KeyboardInsertion(polished: nil, spoken: text, suffix: dictationProfile?.commitSuffix ?? .space,
                                    documentId: dictationDocument, at: Date(), inField: false)
        recordLatestId = LatestTextStore.publish(new.inserted)
        record = new
        latest = .new
        updateDictationUI()
        setStatus(status == .cancelled ? .cancelledKept : .latestReady)
    }

    @objc private func reviewInsertTapped() {
        guard reviewing, let record else { return }
        let (placed, edits) = KeyboardInsertRules.insert(record, hostSnapshot())
        apply(edits)
        self.record = placed
        if let id = recordLatestId { LatestTextStore.publish(placed.inserted, id: id); LatestTextStore.markInserted(id) }
        latest = .inserted
        reviewing = false
        insertFeedback.notificationOccurred(.success)
        updateDictationUI()
        setStatus(.inserted)
    }

    private func endReview(status: Status?) {
        reviewing = false
        if let record, let id = recordLatestId { LatestTextStore.publish(record.inserted, id: id) }
        updateDictationUI()
        if let status { setStatus(status) }
    }

    private func undoTapped() {
        guard let record, let (next, edits) = KeyboardInsertRules.undo(record, hostSnapshot()) else { return }
        apply(edits)
        self.record = next
        latest = .new
        LatestTextStore.markInserted(nil)
        setStatus(.undone)
        updateTakeBack()
    }

    @objc private func swapTapped() {
        guard let record else { return }
        if reviewing {
            var shown = record
            shown.toggleInReview()
            self.record = shown
            updateDictationUI()
            return
        }
        guard let (next, edits) = KeyboardInsertRules.swap(record, hostSnapshot()) else { return }
        apply(edits)
        self.record = next
        if let id = recordLatestId { LatestTextStore.publish(next.inserted, id: id); LatestTextStore.markInserted(id) }
        setStatus(next.variant == .spoken ? .swappedToSpoken : .swappedToPolished(profile: dictationProfileName))
        updateTakeBack()
    }

    private func hostSnapshot() -> KeyboardHostSnapshot {
        #if SHINSOKU_HOST_RENDER
        if let sceneSnapshot { return sceneSnapshot }
        #endif
        return KeyboardHostSnapshot(contextBefore: textDocumentProxy.documentContextBeforeInput,
                             contextAfter: textDocumentProxy.documentContextAfterInput,
                             selectedText: textDocumentProxy.selectedText,
                             documentId: currentDocument, now: Date())
    }

    private func apply(_ edits: [KeyboardHostEdit]) {
        for edit in edits {
            switch edit {
            case .deleteBackward(let count):
                for _ in 0..<count { textDocumentProxy.deleteBackward() }
            case .insert(let text):
                textDocumentProxy.insertText(text)
            }
        }
    }

    private var canUndo: Bool {
        guard !reviewing, let record else { return false }
        return KeyboardInsertRules.canTakeBack(record, hostSnapshot())
    }

    /// Insert ↔ Undo and the swap chip follow the host after every change (KB7).
    private func updateTakeBack() {
        updateInsertKey()
        updateSwapChip()
    }

    private func updateSwapChip() {
        guard let record, record.canSwap, reviewing || KeyboardInsertRules.canTakeBack(record, hostSnapshot()) else {
            swapChip.isHidden = true
            return
        }
        let title = record.variant == .polished
            ? String(localized: "What I said", comment: "Status chip: replace the polished text with the exact spoken words")
            : String(localized: "Back to \(dictationProfileName)", comment: "Status chip: back to the polished text; %@ is the profile name")
        swapChip.setTitle(title)
        // KeyboardKey has no intrinsic width: size the pill to its title (the status text truncates first).
        let titleWidth = (title as NSString).size(withAttributes: [.font: KeyboardTheme.keyFont]).width
        swapChipWidth?.constant = ceil(titleWidth) + 24
        swapChip.accessibilityLabel = title
        swapChip.isHidden = false
    }

    /// What the pane and side column show; from the session, or from a host-render scene.
    private struct Panel {
        var phase: KeyboardDictationSession.Phase
        var committed: String
        var pending: String
    }

    private func updateDictationUI() {
        let session = dictation.session
        renderPanel(Panel(phase: session.phase, committed: session.committed, pending: session.pending))
    }

    /// Shows the idle row or the pane + side column for the session phase / review.
    private func renderPanel(_ session: Panel) {
        let phase = session.phase
        // VoiceOver hears state changes only (never partials, never the same state twice).
        let entered = phase != renderedPhase
        renderedPhase = phase
        let active = phase != .idle || reviewing
        idleRow.isHidden = active
        activeRow.isHidden = !active
        let compact = isCompactHeight
        livePane.compact = compact
        sideColumn.axis = compact ? .horizontal : .vertical
        // Landscape side-by-side keys are 72 pt tall: title only (the symbols don't fit above the title).
        stopKey.setSymbol(compact ? nil : "stop.fill", pointSize: 20)
        asSpokenKey.setSymbol(compact ? nil : "quote.bubble")
        reviewInsertKey.setSymbol(compact ? nil : "text.insert")
        stopKey.isHidden = !(phase == .starting || phase == .recording || phase == .finishing)
        stopKey.isDimmed = phase == .finishing
        asSpokenKey.isHidden = phase != .polishing
        reviewInsertKey.isHidden = !reviewing
        for key in [stopKey, asSpokenKey, reviewInsertKey] {
            primaryRatios[ObjectIdentifier(key)]?.tall.isActive = !key.isHidden && !compact
            primaryRatios[ObjectIdentifier(key)]?.wide.isActive = !key.isHidden && compact
        }
        cancelKey.setTitle(reviewing
            ? String(localized: "Discard", comment: "Key title in review: do not insert (the text stays for the Insert key)")
            : String(localized: "Cancel", comment: "Key title: cancels the dictation inside the keyboard"))
        profileButton.isEnabled = !active
        profileButton.alpha = active ? 0.5 : 1

        switch phase {
        case .starting, .recording:
            livePane.show(committed: session.committed, pending: session.pending, look: .listening)
            if listenStart == nil {
                listenStart = Date()
                setStatus(.listening(seconds: 0))
                listenTimer = Timer.scheduledTimer(timeInterval: 1, target: self, selector: #selector(listenTick),
                                                   userInfo: nil, repeats: true)
            }
        case .finishing:
            stopListening()
            livePane.show(committed: session.committed, pending: session.pending, look: .dimmed)
            if entered { setStatus(.finishing, announce: false) }
        case .polishing:
            stopListening()
            livePane.show(committed: session.committed + session.pending, pending: "", look: .dimmed)
            if entered { setStatus(.polishing) }
        case .idle:
            stopListening()
            if reviewing, let record { livePane.show(committed: record.text, pending: "", look: .review) }
        }
        updateTakeBack()
    }

    @objc private func listenTick() {
        guard let start = listenStart else { return }
        setStatus(.listening(seconds: Int(Date().timeIntervalSince(start))), announce: false)
    }

    private var isCompactHeight: Bool {
        #if SHINSOKU_HOST_RENDER
        if let sceneCompact { return sceneCompact }
        #endif
        return traitCollection.verticalSizeClass == .compact
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if previousTraitCollection?.verticalSizeClass != traitCollection.verticalSizeClass, isViewLoaded {
            updateDictationUI()
        }
    }

    private func stopListening() {
        listenTimer?.invalidate()
        listenTimer = nil
        listenStart = nil
    }

    #if SHINSOKU_HOST_RENDER
    /// Host-render scenes (tool/k5a_render.sh, Mac Catalyst; never in the app or extension build): puts the real view
    /// controller into one K5a state without a host, recorder or provider.
    private var sceneSnapshot: KeyboardHostSnapshot?
    var sceneCompact: Bool?
    /// Catalyst has no App Group and no Full Access: the scenes show the profile control as a person with Full
    /// Access and three profiles sees it.
    override var hasFullAccess: Bool { true }

    func renderScene(_ name: String) {
        loadViewIfNeeded()
        let now = Date()
        func inserted(_ polished: String?, _ spoken: String, variant spokenShown: Bool = false) {
            var r = KeyboardInsertion(polished: polished, spoken: spoken, suffix: .space, documentId: nil, at: now,
                                      inField: false)
            if spokenShown { r.toggleInReview() }
            sceneSnapshot = KeyboardHostSnapshot(contextBefore: "Sure. " + r.inserted, contextAfter: "",
                                                 selectedText: nil, documentId: nil, now: now)
            record = KeyboardInsertRules.insert(r, sceneSnapshot!).0
        }
        dictationProfileName = "Dictation"
        profiles = [ProfileGroup.Profile(id: "dictation", name: "Dictation"),
                    ProfileGroup.Profile(id: "chat", name: "Chat"),
                    ProfileGroup.Profile(id: "review", name: "Review")]
        shownProfile = name == "review" ? profiles[2] : profiles[0]
        if name == "review" { dictationProfileName = "Review" }
        updateProfileButton()
        let long = "So I was thinking we could meet on Thursday instead, because the venue is booked on Wednesday "
            + "and half the team is travelling anyway. Let's ask Mia whether the projector works and whether "
            + "we need to bring our own adapters this time "
        switch name {
        case "idle":
            setStatus(.ready, announce: false)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
        case "listening":
            renderPanel(Panel(phase: .recording, committed: "Let's meet on Thursday ", pending: "instead of"))
            setStatus(.listening(seconds: 7), announce: false)
        case "listening-long":
            renderPanel(Panel(phase: .recording, committed: long, pending: "if that is ok"))
            setStatus(.listening(seconds: 42), announce: false)
        case "polishing":
            renderPanel(Panel(phase: .polishing, committed: "um let's meet on Thursday instead of Wednesday ", pending: ""))
        case "inserted":
            inserted("Let's meet on Thursday instead of Wednesday.", "um let's meet on Thursday instead of Wednesday")
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.inserted, announce: false)
        case "as-said":
            inserted("Let's meet on Thursday instead of Wednesday.", "um let's meet on Thursday instead of Wednesday",
                     variant: true)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.swappedToSpoken, announce: false)
        case "polish-failed":
            inserted(nil, "um let's meet on Thursday")
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.insertedPolishFailed, announce: false)
        case "undone":
            inserted("Let's meet on Thursday.", "um let's meet on Thursday")
            record = record.flatMap { KeyboardInsertRules.undo($0, sceneSnapshot!)?.0 }
            sceneSnapshot?.contextBefore = "Sure. "
            latest = .new
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.undone, announce: false)
        case "review":
            record = KeyboardInsertion(polished: "Please review the contract by Friday.", spoken: "please review the contract by friday",
                                       suffix: .none, documentId: nil, at: now, inField: false)
            reviewing = true
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.review, announce: false)
        default:
            break
        }
        updateTakeBack()
    }
    #endif

    @objc private func recordTouchDown() {
        haptic.prepare()
        haptic.impactOccurred()
    }

    @objc private func openDictationApp() {
        // PR1: record with exactly the profile the status row shows.
        guard let url = KeyboardProfileResolver.dictationURL(profileId: shownProfile?.id) else {
            return
        }
        setStatus(.opening)
        // Same path as before the redesign: SwiftUI's openURL first, the extension context as fallback.
        EnvironmentValues().openURL(url) { [weak self] accepted in
            if !accepted {
                self?.openWithExtensionContext(url)
            }
        }
    }

    private func openWithExtensionContext(_ url: URL) {
        extensionContext?.open(url) { [weak self] completed in
            DispatchQueue.main.async {
                if !completed {
                    self?.setStatus(.openFailed)
                }
            }
        }
    }
}

/// Title (lowercase, like the system keyboard) and VoiceOver label of the return key for the host's return key
/// type. We draw this key ourselves, so we localize it ourselves.
enum ReturnKeyTitle {
    static func title(for type: UIReturnKeyType) -> (title: String, label: String) {
        switch type {
        case .go:
            return (String(localized: "go", comment: "Return key title for Go"),
                    String(localized: "Go", comment: "VoiceOver label of the return key for Go"))
        case .google, .yahoo, .search:
            return (String(localized: "search", comment: "Return key title for Search"),
                    String(localized: "Search", comment: "VoiceOver label of the return key for Search"))
        case .join:
            return (String(localized: "join", comment: "Return key title for Join"),
                    String(localized: "Join", comment: "VoiceOver label of the return key for Join"))
        case .next:
            return (String(localized: "next", comment: "Return key title for Next"),
                    String(localized: "Next", comment: "VoiceOver label of the return key for Next"))
        case .route:
            return (String(localized: "route", comment: "Return key title for Route"),
                    String(localized: "Route", comment: "VoiceOver label of the return key for Route"))
        case .send:
            return (String(localized: "send", comment: "Return key title for Send"),
                    String(localized: "Send", comment: "VoiceOver label of the return key for Send"))
        case .done:
            return (String(localized: "done", comment: "Return key title for Done"),
                    String(localized: "Done", comment: "VoiceOver label of the return key for Done"))
        case .emergencyCall:
            return (String(localized: "call", comment: "Return key title for Emergency Call"),
                    String(localized: "Call", comment: "VoiceOver label of the return key for Emergency Call"))
        case .continue:
            return (String(localized: "continue", comment: "Return key title for Continue"),
                    String(localized: "Continue", comment: "VoiceOver label of the return key for Continue"))
        default:
            return (String(localized: "return", comment: "Return key title (default)"),
                    String(localized: "Return", comment: "VoiceOver label of the return key (default)"))
        }
    }
}

/// Delete repeat: first repeat after 0.4 s, then every 0.08 s; after 1.5 s of holding, deletes whole words.
final class KeyRepeater {
    var onTick: ((_ wordMode: Bool) -> Void)?
    private var timer: Timer?
    private var startedAt: Date?

    func start() {
        stop()
        startedAt = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            self?.beginRepeating()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        startedAt = nil
    }

    private func beginRepeating() {
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 0.08, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func tick() {
        guard let startedAt else { return }
        onTick?(Date().timeIntervalSince(startedAt) >= 1.5)
    }
}

/// Latest text handed over by the app through the App Group (written by `AppDelegate.publishLatestText`).
/// Readable only with Full Access. The clipboard is never read: iOS paste privacy redacts it in extensions.
enum LatestTextStore {
    enum State {
        case none
        case new
        case inserted
    }

    struct Entry {
        let text: String
        let id: String
    }

    static let appGroup = ProfileGroup.appGroup
    private static let log = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "latest")

    private static var shared: UserDefaults? {
        ProfileGroup.defaults
    }

    static func latest() -> Entry? {
        guard
            let shared,
            let text = shared.string(forKey: "latestText"),
            !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            let id = shared.string(forKey: "latestId")
        else {
            return nil
        }
        return Entry(text: text, id: id)
    }

    static func lastInsertedId() -> String? {
        shared?.string(forKey: "lastInsertedId")
    }

    /// nil = not inserted (K5a Undo: the dictation is new again for the Insert key).
    static func markInserted(_ id: String?) {
        shared?.set(id, forKey: "lastInsertedId")
    }

    /// K5a: a dictation made inside the keyboard becomes the latest text (Insert key, app), like
    /// `AppDelegate.publishLatestText` (same keys; never logged, never on the pasteboard). Returns its id; pass `id`
    /// to replace the text of the same dictation (swap / review).
    @discardableResult
    static func publish(_ text: String, id: String = UUID().uuidString) -> String? {
        guard let shared, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        shared.set(text, forKey: "latestText")
        shared.set(id, forKey: "latestId")
        shared.set(Date(), forKey: "latestAt")
        log.notice("publish (keyboard): length=\(text.count)")
        return id
    }

    static func state(reason: String) -> State {
        let entry = latest()
        let state: State = entry == nil ? .none : (entry?.id == lastInsertedId() ? .inserted : .new)
        // Booleans only; never the text.
        log.notice("""
            state (\(reason, privacy: .public)): groupAvailable=\(shared != nil) hasLatest=\(entry != nil) \
            isNew=\(state == .new)
            """)
        return state
    }
}

/// K5a: the controller keeps one backend for its lifetime; the provider config and profile are read per Record tap,
/// so the view controller swaps the real backend in here at each tap (nil = no key / batch mode → app path, KB1).
final class KeyboardBackendSlot: KeyboardDictationBackend {
    var current: KeyboardDictationBackend?

    func startRecognition(onEvent: @escaping (KeyboardRecognitionEvent) -> Void) {
        guard let current else { return onEvent(.dropped) }
        current.startRecognition(onEvent: onEvent)
    }
    func sendAudio(_ pcm16k: Data) { current?.sendAudio(pcm16k) }
    func finishRecognition() { current?.finishRecognition() }
    func cancelRecognition() { current?.cancelRecognition() }
    func polish(_ text: String, completion: @escaping (Result<String, Error>) -> Void) {
        guard let current else { return completion(.failure(CancellationError())) }
        current.polish(text, completion: completion)
    }
}
