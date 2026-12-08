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
///
/// K5b: the profile control opens the profile tray (#56; "Redo with" right after an insert, #57); the Record key shows
/// its path before the tap (KB1, #58); a dictation that fails after the start is held in the pane with the words
/// (Insert · Retry, or Open app · Dismiss); offline with a cloud provider records on device (K8) or into the journal.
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
        /// polish-01: the provider no longer has the chosen model (the raw text was inserted).
        case insertedModelUnavailable
        /// polish-01: post-processing uses a local-network server, which the keyboard cannot reach.
        case insertedPolishNotHere
        case insertedInterrupted
        case undone
        case swappedToSpoken
        case swappedToPolished(profile: String)
        case cancelledKept
        case keptForInsert
        case nothingHeard
        // K5b
        case needsKey
        case micDenied
        case lowMemoryHere
        case offlineOnDevice
        case offlineSaves
        case listeningNote(seconds: Int, note: String)
        case redoing(profile: String)
        case replaced(profile: String)
        case redoFailed(profile: String)
        case redoNotReplaced
        case held(KeyboardProviderFailure)
        case retrying
        case stillOffline
        case recordingGone
        /// The status row under a held dictation; the pane's title says what happened.
        case stopped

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
            case .insertedPolishFailed, .insertedInterrupted, .insertedModelUnavailable, .insertedPolishNotHere:
                return "exclamationmark.triangle"
            case .nothingHeard: return "mic.slash"
            case .needsKey: return "key"
            case .micDenied: return "mic.slash"
            case .lowMemoryHere: return "memorychip"
            case .offlineOnDevice, .offlineSaves, .stillOffline: return "icloud.slash"
            case .listeningNote: return "record.circle"
            case .redoing, .retrying: return "ellipsis"
            case .replaced: return "checkmark.circle"
            case .redoFailed, .redoNotReplaced, .recordingGone: return "exclamationmark.triangle"
            case .stopped: return "mic"
            case .held(let failure):
                switch failure {
                case .connection: return "wifi.exclamationmark"
                case .keyRejected: return "key"
                case .quota: return "exclamationmark.triangle"
                case .offline: return "icloud.slash"
                }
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
            case .review: return String(localized: "Check, then insert", comment: "Keyboard status: review step before inserting (profile without auto insert)")
            case .insertedPolishFailed: return String(localized: "Not polished · as said", comment: "Keyboard status: polishing failed, the spoken words were inserted")
            case .insertedModelUnavailable: return String(localized: "Model unavailable · change in Shinsoku", comment: "Keyboard status: the post-processing model no longer exists at the provider; the spoken words were inserted")
            case .insertedPolishNotHere: return String(localized: "Local server: app only · as said", comment: "Keyboard status: post-processing uses a server on the local network, which the keyboard cannot reach; the spoken words were inserted")
            case .insertedInterrupted: return String(localized: "Connection lost — inserted what was heard", comment: "Keyboard status: recognition dropped, the words heard so far were inserted")
            case .undone: return String(localized: "Removed — Insert puts it back", comment: "Keyboard status after Undo")
            case .swappedToSpoken: return String(localized: "As said", comment: "Keyboard status after the What I said swap")
            case .swappedToPolished(let profile): return String(localized: "Back to \(profile)", comment: "Keyboard status after swapping back to the polished text; %@ is the profile name")
            case .cancelledKept: return String(localized: "Cancelled — Insert puts it back", comment: "Keyboard status: dictation cancelled, the words heard are kept for the Insert key")
            case .keptForInsert: return String(localized: "Not inserted — Insert puts it in", comment: "Keyboard status: the review was discarded, the text is kept for the Insert key")
            case .nothingHeard: return String(localized: "Nothing heard", comment: "Keyboard status: the dictation ended without words")
            case .needsKey: return String(localized: "Add a recognition key in Shinsoku", comment: "Keyboard status: no provider key, so Record opens the app")
            case .micDenied: return String(localized: "Allow the microphone in Shinsoku", comment: "Keyboard status: the app has no microphone permission, so Record opens the app")
            case .lowMemoryHere: return String(localized: "Not enough memory here · Record opens Shinsoku", comment: "Keyboard status: too little memory to record inside the keyboard")
            case .offlineOnDevice: return String(localized: "Offline · on this iPhone, no polish", comment: "Keyboard status: offline, recognition runs on the device and the text is not polished")
            case .offlineSaves: return String(localized: "Offline · saved for later", comment: "Keyboard status: offline without on-device recognition; Record saves the audio to transcribe when online")
            case .listeningNote(let seconds, let note):
                let time = String(format: "%d:%02d", seconds / 60, seconds % 60)
                return String(localized: "Listening · \(time) · \(note)", comment: "Keyboard status while recording; first %@ is the elapsed time like 0:07, second a short note like 'on this iPhone'")
            case .redoing(let profile): return String(localized: "Polishing with \(profile)…", comment: "Keyboard status: re-polishing the inserted words with another profile; %@ is the profile name")
            case .replaced(let profile): return String(localized: "Replaced with \(profile)", comment: "Keyboard status after Redo: the inserted text was replaced; %@ is the profile name")
            case .redoFailed(let profile): return String(localized: "Couldn't polish with \(profile) — text unchanged", comment: "Keyboard status: Redo failed, the inserted text was left as it was; %@ is the profile name")
            case .redoNotReplaced: return String(localized: "Not replaced — the text changed", comment: "Keyboard status: Redo finished but the field changed meanwhile, so nothing was replaced")
            case .held(let failure):
                switch failure {
                case .connection: return String(localized: "Connection lost", comment: "Keyboard: the recognition connection dropped; the words heard are kept")
                case .keyRejected: return String(localized: "Key not accepted", comment: "Keyboard: the recognition provider rejected the key; the recording is saved")
                case .quota: return String(localized: "No quota left", comment: "Keyboard: the recognition provider's quota or rate limit was hit; the recording is saved")
                case .offline: return String(localized: "Offline — recording saved", comment: "Keyboard: recorded while offline; Retry transcribes it once online")
                }
            case .retrying: return String(localized: "Sending the recording again…", comment: "Keyboard status: Retry re-sends the saved recording to the provider")
            case .stillOffline: return String(localized: "Still offline — try again when connected", comment: "Keyboard status: Retry tapped without a connection")
            case .recordingGone: return String(localized: "The recording is no longer here — open Shinsoku", comment: "Keyboard status: Retry found no saved recording")
            case .stopped: return String(localized: "Stopped", comment: "Keyboard status under a dictation that ended with a problem (the pane says which)")
            }
        }

        var tint: UIColor {
            switch self {
            case .needsFullAccess, .openFailed, .profileLocked, .insertedPolishFailed, .insertedInterrupted,
                 .insertedModelUnavailable, .insertedPolishNotHere,
                 .needsKey, .micDenied, .lowMemoryHere, .offlineOnDevice, .offlineSaves, .redoFailed, .redoNotReplaced,
                 .held, .stillOffline, .recordingGone:
                return KeyboardTheme.warning
            case .inserted, .insertedAgain, .swappedToSpoken, .swappedToPolished, .replaced: return KeyboardTheme.success
            case .listening, .listeningNote: return KeyboardTheme.danger
            default: return KeyboardTheme.textSecondary
            }
        }
    }

    private let statusIcon = UIImageView()
    private let statusLabel = UILabel()
    private let profileButton = KeyboardProfileButton()
    private let globeKey = KeyboardKey(style: .raised, symbol: "globe", title: nil)
    private let insertKey = KeyboardKey(style: .raised, symbol: "text.insert", title: String(localized: "Insert", comment: "Key title: inserts the latest dictated text"), axis: .vertical)
    private let recordKey = KeyboardKey(style: .accent, symbol: "mic.fill", title: String(localized: "Record", comment: "Key title: opens the app to record"), axis: .horizontal, spacing: 8)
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
    /// Views the tray covers (hidden from VoiceOver while it is open).
    private var trayCovered: [UIView] = []
    private var primaryRatios: [ObjectIdentifier: (tall: NSLayoutConstraint, wide: NSLayoutConstraint)] = [:]
    private var swapChipWidth: NSLayoutConstraint?
    private var renderedPhase = KeyboardDictationSession.Phase.idle
    private var listenStart: Date?
    private var listenTimer: Timer?
    private static let dictationLog = Logger(subsystem: "net.potafree.shinsoku.keyboard", category: "k5a")

    // K5b
    private let tray = KeyboardProfileTray()
    /// nil = closed.
    private var trayMode: KeyboardProfileTray.Mode?
    private let network = KeyboardNetworkMonitor()
    /// Where the next Record tap goes; the Record key and the idle status show it (KB1).
    private var recordPath = KeyboardRecordPath.here(.normal)
    /// How the running / last dictation recognizes (K8): nil = no backend (app path or offline journal).
    private var dictationRoute: BackendRoute?
    /// K8 seam: on-device availability in the keyboard (App Group locales, iOS 26, memory).
    private let onDevice: KeyboardOnDeviceAvailability = AppGroupOnDeviceAvailability(defaults: ProfileGroup.defaults)
    /// A dictation that failed after the start, held in the pane (#58).
    private var held: KeyboardHeldDictation?
    private var replay: KeyboardJournalReplay?
    /// A Redo / polish Retry in flight (#57): its token; any change of `record` drops its answer.
    private var redoToken: UUID?
    private var redoBackend: KeyboardDictationBackend?
    private enum ChipAction { case swap, retryPolish, dismissHeld }
    private var chipAction = ChipAction.swap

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
        network.onChange = { [weak self] _ in self?.refreshRecordPath() }
        network.start()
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
        updateGlobeKey()
        heightConstraint?.constant = Self.preferredHeight(for: view.bounds.size, traits: traitCollection)
    }

    /// duo-110 (#110, App Review 4.4.1): our globe shows when iOS asks for it or draws no switch key of its own
    /// (iPhone Duo reports false but draws none; see KeyboardGlobeRule). The inputs are logged when the outcome
    /// changes, for tier-B checks on a device.
    private var globeLogged: Bool?
    private func updateGlobeKey() {
        let needs = needsInputModeSwitchKey
        let screen = screenSize
        let shows = KeyboardGlobeRule.showsGlobe(needsInputModeSwitchKey: needs, screen: screen)
        globeKey.isHidden = !shows
        if globeLogged != shows {
            globeLogged = shows
            Self.dictationLog.info("globe: shown=\(shows) needsSwitchKey=\(needs) screen=\(Int(screen.width))x\(Int(screen.height))")
        }
    }

    /// The device screen in points (the extension's own window is only the keyboard area).
    private var screenSize: CGSize {
        #if SHINSOKU_HOST_RENDER
        if let sceneScreen { return sceneScreen }
        #endif
        return (view.window?.windowScene?.screen ?? UIScreen.main).bounds.size
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        fitStatusText()
    }

    /// K5b: with a chip in the status row (What I said / Back to / Retry / Dismiss) a long status (other languages)
    /// would truncate to a few letters; then the text yields to the chip — the icon stays, the text was announced and
    /// the chip says what the state is. Alpha, not isHidden, so the row's layout does not depend on the outcome.
    private func fitStatusText() {
        let text = statusLabel.text ?? ""
        let needed = (text as NSString).size(withAttributes: [.font: statusLabel.font as Any]).width
            * statusLabel.minimumScaleFactor
        statusLabel.alpha = !swapChip.isHidden && needed > statusLabel.bounds.width + 1 ? 0 : 1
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
            if held != nil { endHeld(status: nil) }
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
        // K5b: a held dictation stays the latest text and its journal stays for the app; a retry or redo is dropped.
        endHeld(status: nil)
        cancelRedo()
        closeTray()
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
        // K5b: long statuses (other languages) shrink a little before they truncate.
        statusLabel.adjustsFontSizeToFitWidth = true
        statusLabel.minimumScaleFactor = 0.85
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

        // kb-visual-01 A: Record is an accent capsule in the middle of the slot; Insert (→ Undo) and Delete are round
        // icon-only keys at the edges; the rest of the slot is frame colour.
        let mainRow = idleRow
        let leftGap = UIView(), rightGap = UIView()
        [insertKey, leftGap, recordKey, rightGap, deleteKey].forEach(mainRow.addArrangedSubview)
        mainRow.axis = .horizontal
        mainRow.spacing = 0
        mainRow.alignment = .center
        [insertKey, deleteKey].forEach { $0.isIconOnly = true }
        [insertKey, recordKey, deleteKey, stopKey, asSpokenKey, reviewInsertKey, cancelKey, swapChip, spaceKey, returnKey]
            .forEach { $0.isCapsule = true }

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

        // K5b: the tray covers the key rows (main + edit); the status row with the profile control stays.
        tray.translatesAutoresizingMaskIntoConstraints = false
        tray.isHidden = true
        view.addSubview(tray)
        NSLayoutConstraint.activate([
            tray.leadingAnchor.constraint(equalTo: column.leadingAnchor),
            tray.trailingAnchor.constraint(equalTo: column.trailingAnchor),
            tray.topAnchor.constraint(equalTo: mainSlot.topAnchor, constant: -2),
            tray.bottomAnchor.constraint(equalTo: column.bottomAnchor),
        ])
        trayCovered = [mainSlot, editRow]

        let margin = KeyboardTheme.margin
        let height = view.heightAnchor.constraint(equalToConstant: 216)
        height.priority = .defaultHigh + 1
        heightConstraint = height

        // Edit row prefers 44 pt like the system keyboard (never below 40); the main row takes the rest (never below 56).
        let editRowHeight = editRow.heightAnchor.constraint(equalToConstant: 44)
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

            // Record: 52 pt capsule, half the row; Insert and Delete: 48 pt circles; equal gaps between them.
            recordKey.heightAnchor.constraint(equalToConstant: KeyboardTheme.recordHeight),
            recordKey.widthAnchor.constraint(equalTo: mainRow.widthAnchor, multiplier: 0.5),
            insertKey.widthAnchor.constraint(equalToConstant: KeyboardTheme.roundKeySize),
            insertKey.heightAnchor.constraint(equalToConstant: KeyboardTheme.roundKeySize),
            deleteKey.widthAnchor.constraint(equalToConstant: KeyboardTheme.roundKeySize),
            deleteKey.heightAnchor.constraint(equalToConstant: KeyboardTheme.roundKeySize),
            leftGap.widthAnchor.constraint(equalTo: rightGap.widthAnchor),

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
        stopKey.setSymbol("stop.fill", pointSize: 18)
        deleteKey.accessibilityLabel = String(localized: "Delete", comment: "VoiceOver label of the Delete key")
        spaceKey.accessibilityLabel = String(localized: "Space", comment: "VoiceOver label of the space bar")
        returnKey.accessibilityLabel = ReturnKeyTitle.title(for: .default).label
        globeKey.accessibilityLabel = String(localized: "Next keyboard", comment: "VoiceOver label of the globe key")
        recordKey.setSymbol("mic.fill", pointSize: 17)
        deleteKey.setSymbol("delete.left", pointSize: 18)
        // K7s: stable ids for the tier-B scenes (labels change with the state and the language; ids never do).
        let ids: [(UIView, String)] = [
            (insertKey, "kb.insert"), (recordKey, "kb.record"), (deleteKey, "kb.delete"), (spaceKey, "kb.space"),
            (returnKey, "kb.return"), (globeKey, "kb.globe"), (stopKey, "kb.stop"), (asSpokenKey, "kb.asSpoken"),
            (reviewInsertKey, "kb.reviewInsert"), (cancelKey, "kb.cancel"), (swapChip, "kb.chip"),
            (profileButton, "kb.profile"), (statusLabel, "kb.status"), (livePane, "kb.pane"), (tray, "kb.tray"),
        ]
        for (view, id) in ids { view.accessibilityIdentifier = id }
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
        // K5b (#56): tap opens the tray (tap-to-cycle is gone); long-press does the same, so no habit breaks.
        profileButton.addTarget(self, action: #selector(profileTapped), for: .touchUpInside)
        profileButton.addGestureRecognizer(UILongPressGestureRecognizer(target: self, action: #selector(profileLongPressed(_:))))
        tray.onPick = { [weak self] id in self?.trayPicked(id) }
        tray.onClose = { [weak self] in self?.closeTray() }
        tray.onAllProfiles = { [weak self] in
            self?.closeTray()
            self?.openApp(KeyboardProfileResolver.appURL())
        }

        deleteKey.addTarget(self, action: #selector(deleteTouchDown), for: .touchDown)
        deleteKey.addTarget(self, action: #selector(deleteTouchUp), for: [.touchUpInside, .touchUpOutside, .touchCancel])
        deleteRepeater.onTick = { [weak self] wordMode in
            self?.deleteOnce(wordMode: wordMode)
        }
    }

    // MARK: State

    private func refreshState(reason: String) {
        #if SHINSOKU_SCENE_HOOKS
        KeyboardSceneFake.refresh()
        #endif
        updateReturnKey()
        refreshProfile(reason: reason)
        latest = hasFullAccess ? LatestTextStore.state(reason: reason) : .none
        updateInsertKey()
        refreshRecordPath(updateStatus: !dictationActive && redoToken == nil)
    }

    // MARK: K5b — Record path (KB1, shown before the tap)

    private struct RecordPlan {
        /// As the gate judges them (`KeyboardRecordPath.gateConditions`: on-device needs no key).
        var conditions: KeyboardRecordConditions
        var config: KeyboardProviderConfig
        var profile: KeyboardPolishProfile?
        var route: BackendRoute?
        var path: KeyboardRecordPath
    }

    /// Gate inputs, provider settings and the K8 route, read now (no key values leave the keychain reader; KB6).
    /// `makeBackend` (the tap): build the backend with the shown profile; otherwise only the route (the label).
    private func recordPlan(makeBackend: Bool) -> (RecordPlan, KeyboardDictationBackend?) {
        let fullAccess = hasFullAccess
        let config = fullAccess ? KeyboardProviderConfig.loadShared() : KeyboardProviderConfig()
        let conditions = KeyboardDictationController.conditions(
            fullAccess: fullAccess, provider: config.speechProvider, keys: SharedKeychainKeyPresence(),
            appGroup: ProfileGroup.defaults)
        #if SHINSOKU_SCENE_HOOKS
        if fullAccess, KeyboardSceneFake.active {
            return sceneFakePlan(conditions, config: config, makeBackend: makeBackend)
        }
        #endif
        let offline = network.offline
        let onDeviceProvider = config.speechProvider == OnDeviceSpeech.providerId
        var route: BackendRoute?
        var backend: KeyboardDictationBackend?
        var profile: KeyboardPolishProfile?
        if fullAccess {
            if makeBackend {
                profile = KeyboardPolishProfile.loadShared(id: shownProfile?.id)
                if let made = KeyboardBackendFactory.make(config: config, offline: offline, onDevice: onDevice,
                                                          profile: profile) {
                    backend = made.backend
                    route = made.route
                }
            } else {
                let status = offline || onDeviceProvider
                    ? onDevice.onDeviceStatus(locale: KeyboardBackendFactory.onDeviceLocale(config)) : .needsIOS26
                route = KeyboardBackendFactory.route(config: config, offline: offline, onDeviceStatus: status)
            }
        }
        let kind: KeyboardRecordPath.Route? = route.map {
            switch $0 {
            case .cloud: return .cloud
            case .onDevice: return .onDevice
            case .onDeviceOffline: return .onDeviceOffline
            }
        }
        let path = KeyboardRecordPath.decide(conditions, streams: config.streamsInKeyboard, offline: offline,
                                             route: kind, onDeviceProvider: onDeviceProvider)
        let judged = KeyboardRecordPath.gateConditions(conditions, route: kind, onDeviceProvider: onDeviceProvider)
        return (RecordPlan(conditions: judged, config: config, profile: profile, route: route, path: path), backend)
    }

    #if SHINSOKU_SCENE_HOOKS
    /// K7s scene fake (Debug only): the cloud route with the scripted backend; key and memory count as present (a
    /// simulator has neither), the kill switch, Full Access and mic-denied stay as read. A profile is always there,
    /// so the fake polishes (What I said, Undo).
    private func sceneFakePlan(_ read: KeyboardRecordConditions, config: KeyboardProviderConfig,
                               makeBackend: Bool) -> (RecordPlan, KeyboardDictationBackend?) {
        var conditions = read
        conditions.keyPresent = true
        conditions.freeMemoryBytes = max(conditions.freeMemoryBytes, KeyboardMemory.startMinimum)
        var profile: KeyboardPolishProfile?
        if makeBackend {
            profile = KeyboardPolishProfile.loadShared(id: shownProfile?.id)
                ?? KeyboardPolishProfile(id: shownProfile?.id ?? "dictation", intent: "scene", commitSuffix: .space)
        }
        let path = KeyboardRecordPath.decide(conditions, streams: true, offline: false, route: .cloud)
        Self.dictationLog.notice("scene fake: path=\(String(describing: path), privacy: .public)")
        let plan = RecordPlan(conditions: conditions, config: config, profile: profile, route: .cloud, path: path)
        // zh-hant-01 Z5: wrapped like the real backends (KeyboardBackendFactory), so the scene sees the conversion.
        let backend = makeBackend
            ? ZhScriptBackend.wrap(KeyboardSceneFakeBackend(script: KeyboardSceneFake.script),
                                   chineseOutput: config.chineseOutput)
            : nil
        return (plan, backend)
    }
    #endif

    private func refreshRecordPath(updateStatus: Bool = false) {
        let before = recordPath
        recordPath = recordPlan(makeBackend: false).0.path
        updateRecordKey()
        if updateStatus || (before != recordPath && !dictationActive && redoToken == nil) {
            setStatus(idleStatus, announce: false)
        }
    }

    /// The status row when nothing is going on: what the next Record tap needs, else the latest text's state.
    private var idleStatus: Status {
        switch recordPath {
        case .app(.gate(.noFullAccess)): return .needsFullAccess
        case .app(.gate(.noKey)): return .needsKey
        case .app(.gate(.micDenied)): return .micDenied
        case .app(.gate(.lowMemory)): return .lowMemoryHere
        case .here(.onDeviceOffline): return .offlineOnDevice
        case .here(.offlineSaves): return .offlineSaves
        default: return latest == .new ? .latestReady : .ready
        }
    }

    /// The Record key says where the tap goes (KB1 visible): "Record" (+ a note when offline) or "Open Shinsoku" +
    /// why. VoiceOver: label = the action, value = the note.
    private func updateRecordKey() {
        let detail: String?
        switch recordPath {
        case .here(let note):
            recordKey.setSymbol("mic.fill", pointSize: 17)
            recordKey.setTitle(String(localized: "Record", comment: "Key title: opens the app to record"))
            recordKey.accessibilityLabel = String(localized: "Record", comment: "VoiceOver label of the Record key")
            recordKey.accessibilityHint = String(localized: "Starts dictation", comment: "VoiceOver hint of the Record key")
            switch note {
            case .normal: detail = nil
            case .onDeviceOffline: detail = Self.onThisIPhone
            case .offlineSaves: detail = Self.savedForLater
            }
        case .app(let reason):
            recordKey.setSymbol("arrow.up.forward.app", pointSize: 17)
            let title = String(localized: "Open Shinsoku", comment: "Record key title when the tap opens the app to record")
            recordKey.setTitle(title)
            recordKey.accessibilityLabel = title
            recordKey.accessibilityHint = String(localized: "Records in Shinsoku", comment: "VoiceOver hint of the Record key when it opens the app")
            switch reason {
            case .gate(.noKey): detail = String(localized: "to add a key", comment: "Caption under 'Open Shinsoku' on the Record key: no provider key")
            case .gate(.noFullAccess): detail = String(localized: "Full Access is off", comment: "Caption under 'Open Shinsoku' on the Record key")
            case .gate(.killSwitchOff): detail = String(localized: "records there", comment: "Caption under 'Open Shinsoku' on the Record key: recording inside the keyboard is turned off")
            case .gate(.lowMemory): detail = String(localized: "low memory here", comment: "Caption under 'Open Shinsoku' on the Record key")
            case .gate(.micDenied): detail = String(localized: "to allow the mic", comment: "Caption under 'Open Shinsoku' on the Record key: the app has no microphone permission")
            case .recordsInApp: detail = String(localized: "records there", comment: "Caption under 'Open Shinsoku' on the Record key: recording inside the keyboard is turned off")
            case .gate: detail = nil
            }
        }
        recordKey.setDetail(detail)
        recordKey.accessibilityValue = detail
    }

    private static let onThisIPhone = String(localized: "on this iPhone", comment: "Short note: recognition runs on the device (offline)")
    private static let savedForLater = String(localized: "saved for later", comment: "Short note: offline recording is saved to transcribe later")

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
            profileButton.accessibilityHint = readOnly ? Status.profileLocked.text
                : String(localized: "Shows the profiles", comment: "VoiceOver hint of the profile button (opens the tray)")
            profileButton.accessibilityCustomActions = nil
            return
        }
        profileButton.menu = nil // K5b: the tray replaces the menu (#56)
        profileButton.accessibilityHint = String(localized: "Shows the profiles", comment: "VoiceOver hint of the profile button (opens the tray)")
        profileButton.accessibilityCustomActions = profiles.filter { $0.id != profile.id }.map { candidate in
            UIAccessibilityCustomAction(name: String(
                localized: "Use \(candidate.name)",
                comment: "VoiceOver action that switches to a profile; %@ is the profile name")) { [weak self] _ in
                self?.pickProfile(candidate)
                return true
            }
        }
    }

    // MARK: K5b — profile tray (#56) and Redo (#57)

    @objc private func profileTapped() { openTray() }

    @objc private func profileLongPressed(_ gesture: UILongPressGestureRecognizer) {
        if gesture.state == .began { openTray() }
    }

    /// Redo is offered right after an insert, while KB7 allows replacing it and polishing is set up.
    private var redoAvailable: Bool {
        guard redoToken == nil, let record, record.inField, !reviewing,
              KeyboardInsertRules.canTakeBack(record, hostSnapshot()) else { return false }
        #if SHINSOKU_HOST_RENDER
        return true
        #else
        return KeyboardProviderConfig.loadShared().polishes
        #endif
    }

    private func openTray() {
        guard !dictationActive else { return } // decision 9: locked while listening / polishing / held
        guard hasFullAccess else {
            setStatus(.profileLocked)
            return
        }
        guard !profiles.isEmpty else { return }
        let mode: KeyboardProfileTray.Mode = redoAvailable ? .redo : .pick
        let current = mode == .redo ? (dictationProfile?.id ?? shownProfile?.id) : shownProfile?.id
        let items = profiles.map { KeyboardProfileTray.Item(id: $0.id, name: $0.name, selected: $0.id == current) }
        var note: String?
        if mode == .pick, shownSource == "fieldRule", let name = shownProfile?.name {
            note = String(localized: "Field rule: \(name)",
                          comment: "Note in the keyboard's profile tray when a field rule chose the profile; %@ is the profile name")
        }
        tray.show(mode: mode, items: items, note: note)
        trayMode = mode
        tray.isHidden = false
        trayCovered.forEach { $0.accessibilityElementsHidden = true }
        UIAccessibility.post(notification: .screenChanged, argument: tray)
    }

    private func closeTray() {
        guard trayMode != nil else { return }
        trayMode = nil
        tray.isHidden = true
        trayCovered.forEach { $0.accessibilityElementsHidden = false }
        UIAccessibility.post(notification: .screenChanged, argument: profileButton)
    }

    private func trayPicked(_ id: String) {
        let mode = trayMode
        closeTray()
        guard let profile = profiles.first(where: { $0.id == id }) else { return }
        if mode == .redo {
            startRedo(profile)
        } else {
            pickProfile(profile)
        }
    }

    /// #57 Redo / #58 polish Retry: polish the same spoken words with `profile` and replace the inserted text under
    /// KB7 (checked when the answer arrives). No new recording; the profile selection is not changed.
    private func startRedo(_ profile: ProfileGroup.Profile) {
        guard let captured = record, captured.inField else { return }
        let config = KeyboardProviderConfig.loadShared()
        guard config.polishes, let polishProfile = KeyboardPolishProfile.loadShared(id: profile.id) else {
            setStatus(.redoFailed(profile: profile.name))
            return
        }
        let token = UUID()
        let backend = ProviderDictationBackend(config: config, profile: polishProfile)
        redoToken = token
        redoBackend = backend
        setStatus(.redoing(profile: profile.name))
        updateTakeBack()
        KeyboardMemory.mark("redo_start")
        backend.polish(captured.spoken) { [weak self] result in
            Task { @MainActor in self?.redoFinished(token, captured, profile, polishProfile, result) }
        }
    }

    private func redoFinished(_ token: UUID, _ captured: KeyboardInsertion, _ profile: ProfileGroup.Profile,
                              _ polishProfile: KeyboardPolishProfile, _ result: Result<String, Error>) {
        guard redoToken == token else { return } // cancelled (new dictation, hidden keyboard)
        redoToken = nil
        redoBackend = nil
        KeyboardMemory.mark("redo_end")
        guard case .success(let text) = result, !text.isEmpty else {
            setStatus(.redoFailed(profile: profile.name))
            updateTakeBack()
            return
        }
        // The record moved on (Undo, swap) or the field changed: never replace a guess (KB7).
        guard record == captured, let (next, edits) = KeyboardInsertRules.redo(captured, polished: text, hostSnapshot())
        else {
            setStatus(.redoNotReplaced)
            updateTakeBack()
            return
        }
        apply(edits)
        record = next
        dictationProfile = polishProfile
        dictationProfileName = profile.name
        if let id = recordLatestId { LatestTextStore.publish(next.inserted, id: id); LatestTextStore.markInserted(id) }
        insertFeedback.notificationOccurred(.success)
        setStatus(.replaced(profile: profile.name))
        updateTakeBack()
    }

    private func cancelRedo() {
        redoToken = nil
        redoBackend = nil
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
            insertKey.setSymbol("arrow.uturn.backward", pointSize: 18)
            insertKey.setTitle(String(localized: "Undo", comment: "Key title: removes the text the keyboard just inserted"))
            insertKey.isDimmed = false
            insertKey.accessibilityLabel = String(localized: "Undo", comment: "VoiceOver label of the Insert key while it is Undo")
            insertKey.accessibilityValue = nil
            insertKey.accessibilityHint = String(localized: "Removes the text just inserted", comment: "VoiceOver hint of the Undo key")
            return
        }
        insertKey.setSymbol("text.insert", pointSize: 18)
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
        view.setNeedsLayout()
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

    /// nil = the host reported no document id (unknown): no Undo / swap / Redo there (KB7), and a dictation started in
    /// a known document is dismissed when it turns unknown (KB4). `KeyboardDocumentId` explains the nil-safe read.
    private var currentDocument: String? { KeyboardDocumentId.read(textDocumentProxy as AnyObject) }

    private var dictationActive: Bool { dictation.session.phase != .idle || reviewing || held != nil || replay != nil }

    private func makeDictation() -> KeyboardDictationController {
        let controller = KeyboardDictationController(host: view, backend: dictationBackend)
        controller.onChange = { [weak self] _ in self?.updateDictationUI() }
        controller.openApp = { [weak self] _ in
            self?.updateDictationUI()
            self?.openDictationApp()
        }
        controller.insert = { [weak self] text, status in self?.finished(text, status) }
        controller.keepAsLatest = { [weak self] text, status in self?.kept(text, status) }
        controller.nothingHeard = { [weak self] in self?.nothingHeard() }
        return controller
    }

    @objc private func recordTapped() {
        guard dictation.session.phase == .idle, !reviewing, held == nil, replay == nil else { return }
        cancelRedo()
        closeTray()
        let (plan, backend) = recordPlan(makeBackend: true)
        recordPath = plan.path
        updateRecordKey()
        // Offline, cloud provider, no on-device: record into the journal only (decision 8).
        var current = backend
        if current == nil, plan.path == .here(.offlineSaves) { current = KeyboardOfflineJournalBackend() }
        dictationBackend.current = current
        // The session's gate takes exactly the shown path (KB1): `.here` passed the gate (on-device needs no key);
        // an app path hands it conditions that fall back with the logged reason.
        var conditions = plan.conditions
        if plan.path.recordsHere, current != nil {
            conditions.keyPresent = true
        } else {
            conditions = plan.path.fallbackConditions(conditions)
            if current == nil, KeyboardRecordGate.canRecordHere(conditions) { conditions.keyPresent = false }
        }
        dictationRoute = plan.route
        dictationProfile = plan.profile
        dictationProfileName = shownProfile?.name ?? ""
        dictationDocument = currentDocument
        record = nil
        recordLatestId = nil
        var polish = (plan.route?.polishes(plan.config) ?? false) && plan.profile != nil
        #if SHINSOKU_SCENE_HOOKS
        if KeyboardSceneFake.active { polish = plan.profile != nil }
        #endif
        let provider = plan.route?.providerName(plan.config) ?? plan.config.speechProvider
        dictation.recordTapped(conditions, polish: polish, provider: provider, profileId: shownProfile?.id)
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
        if let replay {
            // Cancel a Retry: back to the held words (the recording stays).
            replay.cancel()
            self.replay = nil
            updateDictationUI()
            if held != nil { setStatus(.stopped) }
        } else if let held {
            heldAction(held.actions.secondary)
        } else if reviewing {
            endReview(status: .keptForInsert)
        } else if dictation.session.phase != .idle {
            dictation.cancelTapped()
        }
    }

    /// A finished dictation for this field (KB4 insert): auto commit inserts now, otherwise review first. K5b: an
    /// interrupted one (connection lost, key rejected, quota, offline) is held in the pane instead (#58).
    private func finished(_ text: String, _ status: KeyboardDictationSession.TextStatus) {
        if status == .interrupted { return hold(text) }
        let polished = status == .polished ? text : nil
        let spoken = status == .polished ? dictation.session.rawText : text
        deliver(polished: polished, spoken: spoken, status: status)
    }

    private func deliver(polished: String?, spoken: String, status: KeyboardDictationSession.TextStatus,
                         latestId: String? = nil) {
        let autoCommit = dictationProfile?.autoCommit ?? true
        let profileSuffix = dictationProfile?.commitSuffix ?? .space
        let suffix = autoCommit
            ? KeyboardInsertRules.autoInsertSuffix(profileSuffix, returnKeyIsSend: textDocumentProxy.returnKeyType == .send)
            : profileSuffix
        var new = KeyboardInsertion(polished: polished, spoken: spoken, suffix: suffix,
                                    documentId: currentDocument, at: Date(), inField: false)
        if status == .polishFailed { new.polishFailure = Self.polishFailure(dictation.lastPolishError) }
        recordLatestId = latestId.flatMap { LatestTextStore.publish(new.inserted, id: $0) }
            ?? LatestTextStore.publish(new.inserted)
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
        case .polishFailed:
            setStatus(Self.polishFailedStatus(placed.polishFailure ?? .other))
        case .interrupted: setStatus(.insertedInterrupted)
        default: setStatus(dictationRoute == .onDeviceOffline ? .offlineOnDevice : .inserted)
        }
        updateDictationUI()
    }

    /// polish-01: the provider error → what the record keeps (a plain error, e.g. no profile, counts as `.other`).
    static func polishFailure(_ error: Error?) -> KeyboardPolishFailure {
        switch (error as? ProviderWire.ProviderError)?.kind {
        case .modelUnavailable?: return .modelUnavailable
        case .unavailableInKeyboard?: return .notInKeyboard
        case .endpointNotFound?: return .endpointNotFound
        default: return .other
        }
    }

    private static func polishFailedStatus(_ failure: KeyboardPolishFailure) -> Status {
        switch failure {
        case .modelUnavailable: return .insertedModelUnavailable
        case .notInKeyboard: return .insertedPolishNotHere
        case .endpointNotFound, .other: return .insertedPolishFailed
        }
    }

    // MARK: K5b — held dictation (#58 option B)

    private func nothingHeard() {
        // A failure without words but with a saved recording still gets the pane (Retry or Open app).
        if let failure = dictation.lastFailure, failure != .connection || dictation.deliveryJournalId != nil {
            return hold("")
        }
        setStatus(.nothingHeard)
    }

    /// The words stay in the pane with a warning outline; they are the latest text already (Insert key, app) and the
    /// journal stays for the app (KB3), so nothing is lost whatever the person picks.
    private func hold(_ text: String) {
        let failure = dictation.lastFailure ?? .connection
        held = KeyboardHeldDictation(failure: failure, text: text, journalId: dictation.deliveryJournalId)
        if !text.isEmpty {
            let new = KeyboardInsertion(polished: nil, spoken: text, suffix: dictationProfile?.commitSuffix ?? .space,
                                        documentId: dictationDocument, at: Date(), inField: false)
            recordLatestId = LatestTextStore.publish(new.inserted)
            record = new
            latest = .new
        }
        updateDictationUI()
        setStatus(.stopped, announce: false)
        UIAccessibility.post(notification: .announcement, argument: Status.held(failure).text)
        UIAccessibility.post(notification: .layoutChanged, argument: livePane)
    }

    private func endHeld(status: Status?) {
        replay?.cancel()
        replay = nil
        guard held != nil else { return }
        held = nil
        updateDictationUI()
        if let status { setStatus(status) }
    }

    private func heldAction(_ action: KeyboardHeldDictation.Action) {
        guard let current = held, replay == nil else { return }
        switch action {
        case .insert:
            guard let record else { return }
            let (placed, edits) = KeyboardInsertRules.insert(record, hostSnapshot())
            apply(edits)
            self.record = placed
            if let id = recordLatestId { LatestTextStore.markInserted(id) }
            latest = .inserted
            insertFeedback.notificationOccurred(.success)
            endHeld(status: .insertedInterrupted)
        case .retry:
            retryHeld(current)
        case .openApp:
            endHeld(status: nil)
            openApp(KeyboardProfileResolver.appURL())
        case .dismiss:
            endHeld(status: current.text.isEmpty ? idleStatus : .keptForInsert)
        }
    }

    /// Re-sends the kept recording (no new recording, KB3), then polishes and inserts like a finished dictation.
    private func retryHeld(_ current: KeyboardHeldDictation) {
        guard !network.offline else { return setStatus(.stillOffline) }
        guard let id = current.journalId, let store = dictation.store,
              let audio = KeyboardJournalReplay.audio(store, id: id) else { return setStatus(.recordingGone) }
        let config = KeyboardProviderConfig.loadShared()
        guard let made = KeyboardBackendFactory.make(config: config, offline: false, onDevice: onDevice,
                                                     profile: dictationProfile) else { return setStatus(.recordingGone) }
        let replay = KeyboardJournalReplay(backend: made.backend)
        self.replay = replay
        dictationRoute = made.route
        updateDictationUI()
        setStatus(.retrying)
        let polish = made.route.polishes(config) && dictationProfile != nil
        replay.start(audio: audio, polish: polish) { [weak self] outcome in
            self?.retryFinished(outcome, journalId: id)
        }
    }

    private func retryFinished(_ outcome: KeyboardJournalReplay.Outcome, journalId: String) {
        guard let current = held else { return }
        replay = nil
        switch outcome {
        case .done(let text, let spoken, let status):
            held = nil
            dictation.store?.remove(id: journalId) // delivered: the app no longer needs it (KB3)
            let polished = status == .polished ? text : nil
            if currentDocument == dictationDocument {
                deliver(polished: polished, spoken: spoken, status: status, latestId: recordLatestId)
            } else {
                kept(text, status) // KB4: never into another field
            }
            updateDictationUI()
        case .nothingHeard:
            endHeld(status: .nothingHeard)
        case .failed(let failure):
            held = KeyboardHeldDictation(failure: failure, text: current.text, journalId: current.journalId)
            updateDictationUI()
            setStatus(.stopped, announce: false)
            UIAccessibility.post(notification: .announcement, argument: Status.held(failure).text)
        }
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
        if let held {
            guard replay == nil else { return }
            return heldAction(held.actions.primary)
        }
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
        switch chipAction {
        case .dismissHeld:
            return heldAction(.dismiss)
        case .retryPolish:
            guard let id = dictationProfile?.id ?? shownProfile?.id,
                  let profile = profiles.first(where: { $0.id == id }) ?? shownProfile else { return }
            return startRedo(profile)
        case .swap:
            break
        }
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
        let title: String
        if let held, replay == nil, held.actions.chip == .dismiss {
            chipAction = .dismissHeld
            title = String(localized: "Dismiss", comment: "Key / chip title: close the failed dictation without inserting (it stays for the Insert key and the app)")
        } else if held == nil, redoToken == nil, let record, record.canSwap,
                  reviewing || KeyboardInsertRules.canTakeBack(record, hostSnapshot()) {
            chipAction = .swap
            title = record.variant == .polished
                ? String(localized: "What I said", comment: "Status chip: replace the polished text with the exact spoken words")
                : String(localized: "Back to \(dictationProfileName)", comment: "Status chip: back to the polished text; %@ is the profile name")
        } else if held == nil, redoToken == nil, let record, record.polishFailure?.retryable == true, !reviewing,
                  KeyboardInsertRules.canTakeBack(record, hostSnapshot()) {
            // #58 `58c`: polishing failed, the words went in; Retry polishes them again and replaces them (KB7). Not
            // for a removed model, a local server or a wrong base URL: a retry cannot succeed (polish-01).
            chipAction = .retryPolish
            title = String(localized: "Retry", comment: "Key / chip title: try again (polishing, or sending the saved recording)")
        } else {
            swapChip.isHidden = true; view.setNeedsLayout()
            return
        }
        swapChip.setTitle(title)
        // KeyboardKey has no intrinsic width: size the pill to its title (the status text truncates first).
        let titleWidth = (title as NSString).size(withAttributes: [.font: KeyboardTheme.keyFont]).width
        swapChipWidth?.constant = ceil(titleWidth) + 24
        swapChip.accessibilityLabel = title
        swapChip.accessibilityHint = chipAction == .swap
            ? String(localized: "Replaces the inserted text", comment: "VoiceOver hint of the What I said / Back to chip") : nil
        swapChip.isHidden = false
        view.setNeedsLayout()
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
        let active = phase != .idle || reviewing || held != nil || replay != nil
        idleRow.isHidden = active
        activeRow.isHidden = !active
        let compact = isCompactHeight
        livePane.compact = compact
        sideColumn.axis = compact ? .horizontal : .vertical
        // Landscape side-by-side keys are 72 pt tall: title only (the symbols don't fit above the title).
        stopKey.setSymbol(compact ? nil : "stop.fill", pointSize: 18)
        asSpokenKey.setSymbol(compact ? nil : "quote.bubble")
        stopKey.isHidden = !(phase == .starting || phase == .recording || phase == .finishing)
        stopKey.isDimmed = phase == .finishing
        asSpokenKey.isHidden = phase != .polishing
        reviewInsertKey.isHidden = !(reviewing || (held != nil && replay == nil))
        if let held, replay == nil {
            let (primary, secondary, _) = held.actions
            let (symbol, title) = Self.heldKey(primary)
            reviewInsertKey.setSymbol(compact ? nil : symbol)
            reviewInsertKey.setTitle(title)
            reviewInsertKey.accessibilityLabel = title
            cancelKey.setSymbol(compact ? nil : Self.heldKey(secondary).symbol, pointSize: 15)
        } else {
            reviewInsertKey.setSymbol(compact ? nil : "text.insert")
            reviewInsertKey.setTitle(String(localized: "Insert", comment: "Key title: inserts the latest dictated text"))
            reviewInsertKey.accessibilityLabel = nil
            cancelKey.setSymbol(nil)
        }
        for key in [stopKey, asSpokenKey, reviewInsertKey] {
            primaryRatios[ObjectIdentifier(key)]?.tall.isActive = !key.isHidden && !compact
            primaryRatios[ObjectIdentifier(key)]?.wide.isActive = !key.isHidden && compact
        }
        if let held, replay == nil {
            cancelKey.setTitle(Self.heldKey(held.actions.secondary).title)
        } else {
            cancelKey.setTitle(reviewing
                ? String(localized: "Discard", comment: "Key title in review: do not insert (the text stays for the Insert key)")
                : String(localized: "Cancel", comment: "Key title: cancels the dictation inside the keyboard"))
        }
        profileButton.isEnabled = !active
        profileButton.alpha = active ? 0.5 : 1

        switch phase {
        case .starting, .recording:
            livePane.show(committed: session.committed, pending: session.pending, look: .listening)
            if listenStart == nil {
                listenStart = Date()
                setStatus(listeningStatus(0))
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
            if let held {
                let title = replay != nil ? nil : Status.held(held.failure).text // retrying: the status row says it
                // No words: say where the recording is and what helps (tertiary, under the title).
                let note = held.text.isEmpty ? Self.heldNote(held.failure) : ""
                livePane.show(committed: held.text, pending: note, look: replay != nil ? .dimmed : .warning, title: title)
            } else if reviewing, let record {
                livePane.show(committed: record.text, pending: "", look: .review)
            }
        }
        updateTakeBack()
    }

    @objc private func listenTick() {
        guard let start = listenStart else { return }
        setStatus(listeningStatus(Int(Date().timeIntervalSince(start))), announce: false)
    }

    /// Offline recording says how it is recognized (K8 on device) or that it is only saved (decision 8).
    private func listeningStatus(_ seconds: Int) -> Status {
        if dictationRoute == .onDeviceOffline { return .listeningNote(seconds: seconds, note: Self.onThisIPhone) }
        if dictationRoute == nil, recordPath == .here(.offlineSaves) {
            return .listeningNote(seconds: seconds, note: Self.savedForLater)
        }
        return .listening(seconds: seconds)
    }

    private static func heldNote(_ failure: KeyboardProviderFailure) -> String {
        switch failure {
        case .keyRejected: return String(localized: "The recording is saved. Fix the key in Shinsoku and try it again there.", comment: "Keyboard pane under 'Key not accepted'")
        case .quota: return String(localized: "The recording is saved. Check your provider account, then try it again in Shinsoku.", comment: "Keyboard pane under 'No quota left'")
        case .offline: return String(localized: "Retry transcribes it once you're online. It is also waiting in Shinsoku.", comment: "Keyboard pane under 'Offline — recording saved'")
        case .connection: return String(localized: "The recording is saved. Retry sends it again.", comment: "Keyboard pane under 'Connection lost' when no words came through")
        }
    }

    private static func heldKey(_ action: KeyboardHeldDictation.Action) -> (symbol: String?, title: String) {
        switch action {
        case .insert: return ("text.insert", String(localized: "Insert", comment: "Key title: inserts the latest dictated text"))
        case .retry: return ("arrow.clockwise", String(localized: "Retry", comment: "Key / chip title: try again (polishing, or sending the saved recording)"))
        case .openApp: return ("arrow.up.forward.app", String(localized: "Open app", comment: "Key title: opens Shinsoku, where the failed dictation's recording waits"))
        case .dismiss: return (nil, String(localized: "Dismiss", comment: "Key / chip title: close the failed dictation without inserting (it stays for the Insert key and the app)"))
        }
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
    /// duo-110: the device the scene stands for — its screen (KeyboardGlobeRule) and what iOS reports for
    /// needsInputModeSwitchKey there. Store scenes (S1) are a Face ID iPhone: the system draws the globe, ours hidden.
    var sceneScreen: CGSize?
    var sceneNeedsSwitchKey: Bool?
    override var needsInputModeSwitchKey: Bool { sceneNeedsSwitchKey ?? super.needsInputModeSwitchKey }

    /// App Store screenshots (store-110 S1, RenderChecks SHINSOKU_RENDER_STORE): the keyboard in the store locale,
    /// with that locale's built-in profile names and dictated words. `listening` = live words in the pane;
    /// `tray` = the profile tray open (pick mode), the first profile selected.
    func renderStoreScene(_ name: String, profileNames: [String], committed: String, pending: String, seconds: Int) {
        loadViewIfNeeded()
        sceneScreen = CGSize(width: 440, height: 956)
        sceneNeedsSwitchKey = false
        profiles = profileNames.enumerated().map { ProfileGroup.Profile(id: "store-\($0.offset)", name: $0.element) }
        shownProfile = profiles.first
        shownSource = "manual"
        dictationProfileName = profileNames.first ?? ""
        sceneSnapshot = nil
        record = nil
        held = nil
        replay = nil
        recordPath = .here(.normal)
        updateRecordKey()
        updateProfileButton()
        switch name {
        case "listening":
            renderPanel(Panel(phase: .recording, committed: committed, pending: pending))
            setStatus(.listening(seconds: seconds), announce: false)
        case "tray":
            setStatus(.ready, announce: false)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            trayMode = nil
            openTray()
        default:
            break
        }
        updateTakeBack()
    }

    func renderScene(_ name: String) {
        loadViewIfNeeded()
        let now = Date()
        func inserted(_ polished: String?, _ spoken: String, variant spokenShown: Bool = false,
                      failure: KeyboardPolishFailure? = nil) {
            var r = KeyboardInsertion(polished: polished, spoken: spoken, suffix: .space, documentId: "render", at: now,
                                      inField: false)
            if spokenShown { r.toggleInReview() }
            r.polishFailure = failure
            sceneSnapshot = KeyboardHostSnapshot(contextBefore: "Sure. " + r.inserted, contextAfter: "",
                                                 selectedText: nil, documentId: "render", now: now)
            record = KeyboardInsertRules.insert(r, sceneSnapshot!).0
        }
        dictationProfileName = "Dictation"
        profiles = [ProfileGroup.Profile(id: "dictation", name: "Dictation"),
                    ProfileGroup.Profile(id: "chat", name: "Chat"),
                    ProfileGroup.Profile(id: "review", name: "Review")]
        if name.hasPrefix("tray") {
            profiles += [ProfileGroup.Profile(id: "zh-en", name: "ZH → EN"),
                         ProfileGroup.Profile(id: "email", name: "Email")]
        }
        if name == "tray-many" {
            profiles += ["Notes", "Translate JA", "Meeting"].map { ProfileGroup.Profile(id: $0, name: $0) }
        }
        shownProfile = name == "review" ? profiles[2] : (name == "tray-rule" ? profiles[1] : profiles[0])
        shownSource = name == "tray-rule" ? "fieldRule" : "manual"
        held = nil
        replay = nil
        recordPath = .here(.normal)
        updateRecordKey()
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
        case "polish-failed", "polish-model-unavailable", "polish-not-here", "polish-endpoint":
            // polish-01: each failure kind with the chip it really gets (Retry only for `.other`). R12 statuses:
            // .insertedPolishFailed, .insertedModelUnavailable, .insertedPolishNotHere.
            let failure: KeyboardPolishFailure = switch name {
            case "polish-model-unavailable": .modelUnavailable
            case "polish-not-here": .notInKeyboard
            case "polish-endpoint": .endpointNotFound
            default: .other
            }
            inserted(nil, "um let's meet on Thursday", failure: failure)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(Self.polishFailedStatus(failure), announce: false)
        // K5b scenes
        case "tray-pick", "tray-rule", "tray-many":
            setStatus(.ready, announce: false)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            trayMode = nil
            openTray()
        case "tray-redo":
            inserted("Let's meet on Thursday instead of Wednesday.", "um let's meet on Thursday instead of Wednesday")
            dictationProfile = KeyboardPolishProfile(id: "dictation", intent: "", commitSuffix: .space)
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.inserted, announce: false)
            trayMode = nil
            openTray()
        case "redoing":
            inserted("Let's meet on Thursday instead of Wednesday.", "um let's meet on Thursday instead of Wednesday")
            redoToken = UUID()
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.redoing(profile: "Chat"), announce: false)
        case "replaced":
            inserted("meet thursday instead of wed?", "um let's meet on Thursday instead of Wednesday")
            dictationProfileName = "Chat"
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.replaced(profile: "Chat"), announce: false)
        case "path-no-key":
            recordPath = .app(.gate(.noKey))
            updateRecordKey()
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(idleStatus, announce: false)
        case "path-kill-switch":
            recordPath = .app(.gate(.killSwitchOff))
            updateRecordKey()
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(idleStatus, announce: false)
        case "path-offline-ondevice":
            recordPath = .here(.onDeviceOffline)
            updateRecordKey()
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(idleStatus, announce: false)
        case "path-offline-saves":
            recordPath = .here(.offlineSaves)
            updateRecordKey()
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(idleStatus, announce: false)
        case "listening-ondevice":
            dictationRoute = .onDeviceOffline
            renderPanel(Panel(phase: .recording, committed: "Let's meet on Thursday ", pending: "instead of"))
            setStatus(listeningStatus(7), announce: false)
        case "held-connection":
            held = KeyboardHeldDictation(failure: .connection, text: "so um let us meet at three tomorrow at the usual",
                                         journalId: "example")
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.stopped, announce: false)
        case "held-key":
            held = KeyboardHeldDictation(failure: .keyRejected, text: "", journalId: "example")
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.stopped, announce: false)
        case "held-offline":
            held = KeyboardHeldDictation(failure: .offline, text: "", journalId: "example")
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.stopped, announce: false)
        case "retrying":
            held = KeyboardHeldDictation(failure: .connection, text: "so um let us meet at three tomorrow at the usual",
                                         journalId: "example")
            replay = KeyboardJournalReplay(backend: KeyboardOfflineJournalBackend())
            renderPanel(Panel(phase: .idle, committed: "", pending: ""))
            setStatus(.retrying, announce: false)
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
        openApp(KeyboardProfileResolver.dictationURL(profileId: shownProfile?.id))
    }

    /// K5b: opens Shinsoku itself (held failure → the recovered recording and settings; "All profiles").
    private func openApp(_ link: URL?) {
        guard let url = link else { return }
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
