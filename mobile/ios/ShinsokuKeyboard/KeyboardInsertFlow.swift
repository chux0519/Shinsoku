import Foundation

/// kb-inline-01 K5a: what the keyboard inserted (or holds for review) and the rules for taking it back — invariant
/// KB7 (docs/design/state_invariants.md): Undo, the polished ↔ "What I said" swap and Redo (K5b) delete exactly the
/// text + suffix the keyboard inserted, and only while the host's context before the caret ends with exactly that
/// text, nothing is selected and it is the same document. Pure (Foundation only) so `SessionChecks` drives it
/// against a simulated host; `KeyboardViewController` turns the returned edits into `deleteBackward` /
/// `insertText`. Kept in memory only: a dismissed or reloaded keyboard forgets it (no Undo rather than a guess).
/// polish-01: why a record holds the spoken words although polishing was asked for. Kept with the record, so the
/// status and the chip (`updateSwapChip`) follow it for as long as the record lives.
enum KeyboardPolishFailure: Equatable {
    /// Timeout, network, quota, a 5xx … : Retry may succeed.
    case other
    /// The provider no longer has the model (KB8): Retry would fail the same way.
    case modelUnavailable
    /// A local-network polish server, which the keyboard cannot reach.
    case notInKeyboard
    /// A 404 that does not name the model: the base URL is wrong.
    case endpointNotFound

    /// Whether a Retry chip makes sense.
    var retryable: Bool { self == .other }
}

struct KeyboardInsertion: Equatable {
    enum Variant: Equatable { case polished, spoken }

    /// The polishing answer; nil when the text was not polished (no polish, polish failed, interrupted, as spoken).
    let polished: String?
    /// What the person said (committed + pending).
    let spoken: String
    let suffix: KeyboardCommitSuffix
    /// Which text is (or will be) in the field.
    private(set) var variant: Variant
    /// True while the text is in the field; false in review (not inserted yet) and after Undo.
    private(set) var inField: Bool
    /// `UITextDocumentProxy.documentIdentifier` of the field it was inserted into.
    private(set) var documentId: String?
    private(set) var insertedAt: Date
    /// The host's context after the caret when the text was placed. A caret moved back to an earlier, identical
    /// copy has different text after it, so the check below refuses it (stricter than KB7's wording, never looser).
    private(set) var contextAfter: String?
    /// polish-01: set when polishing failed for this dictation (nil = polished, or no polishing asked for).
    var polishFailure: KeyboardPolishFailure?

    init(polished: String?, spoken: String, suffix: KeyboardCommitSuffix, documentId: String?, at: Date,
         inField: Bool)
    {
        self.polished = polished.flatMap { $0 == spoken ? nil : $0 }
        self.spoken = spoken
        self.suffix = suffix
        self.variant = self.polished == nil ? .spoken : .polished
        self.inField = inField
        self.documentId = documentId
        self.insertedAt = at
    }

    /// The words of the current variant, without the suffix.
    var text: String { variant == .polished ? (polished ?? spoken) : spoken }
    /// Exactly what goes into the field: trimmed text + the profile's suffix (`withCommitSuffix`).
    var inserted: String { suffix.apply(text) }
    /// A swap exists only when polishing changed the words.
    var canSwap: Bool { polished != nil }

    // Transitions; only `KeyboardInsertRules` calls them, after the KB7 check.
    fileprivate mutating func placed(_ h: KeyboardHostSnapshot) {
        inField = true
        documentId = h.documentId
        insertedAt = h.now
        contextAfter = h.contextAfter
    }
    fileprivate mutating func removed() { inField = false }
    fileprivate mutating func toggle() { variant = variant == .polished ? .spoken : .polished }
    /// Review: the shown variant changes before anything is inserted.
    mutating func toggleInReview() {
        guard !inField, canSwap else { return }
        toggle()
    }
}

/// What the host reports at the moment of a tap (or a redraw).
struct KeyboardHostSnapshot: Equatable {
    var contextBefore: String?
    /// `documentContextAfterInput` (text after the caret / selection).
    var contextAfter: String?
    var selectedText: String?
    var documentId: String?
    var now: Date
}

/// One host operation, in order.
enum KeyboardHostEdit: Equatable {
    /// `deleteBackward()` this many times (one per Character).
    case deleteBackward(Int)
    case insert(String)
}

/// The host field's `UITextDocumentProxy.documentIdentifier`, read nil-safely.
///
/// UIKit imports the property as a non-optional `UUID`, but hosts can return nil (seen on iOS 27.2 in Safari's textarea
/// right after Full Access was turned off: `UUID._unconditionallyBridgeFromObjectiveC` trapped in `textDidChange`).
/// Reading it through Swift always bridges and traps on nil. This sends the Objective-C getter instead (`perform`,
/// after `responds(to:)`) and takes the result as an optional `NSUUID`, so nil stays nil: "unknown document".
/// Never read `.documentIdentifier` directly (review_lint R11).
enum KeyboardDocumentId {
    static func read(_ proxy: AnyObject) -> String? {
        let getter = NSSelectorFromString("documentIdentifier")
        guard let object = proxy as? NSObject, object.responds(to: getter),
              let result = object.perform(getter) else { return nil }
        return (result.takeUnretainedValue() as? NSUUID)?.uuidString
    }
}

enum KeyboardInsertRules {
    /// Undo / swap expire after 10 min (Hisoyaka's cap), on top of the context check.
    static let lifetime: TimeInterval = 600

    /// KB7: the inserted text + suffix is exactly what ends the context before the caret, nothing is selected,
    /// same document, the text after the caret is what it was at the insert, within the lifetime. A host that reports less context than the text → false (never a blind
    /// delete count).
    static func canTakeBack(_ r: KeyboardInsertion, _ h: KeyboardHostSnapshot) -> Bool {
        // An unknown document (the host reported no identifier) is never "the same document" (K5a crash fix).
        guard r.inField, r.documentId != nil, r.documentId == h.documentId, h.now.timeIntervalSince(r.insertedAt) < lifetime,
              h.now >= r.insertedAt, h.contextAfter == r.contextAfter else { return false }
        guard (h.selectedText ?? "").isEmpty, let before = h.contextBefore else { return false }
        let inserted = r.inserted
        guard !inserted.isEmpty, before.count >= inserted.count else { return false }
        return before.hasSuffix(inserted)
    }

    /// The suffix an automatic insert uses (coordinator, 2026-12-06): a newline suffix is dropped when the host's
    /// return key is Send, so a send-on-return field (chat apps) never sends the message by itself; nothing is
    /// appended there instead.
    static func autoInsertSuffix(_ profile: KeyboardCommitSuffix, returnKeyIsSend: Bool) -> KeyboardCommitSuffix {
        profile == .newline && returnKeyIsSend ? .none : profile
    }

    /// First insert of a finished dictation (auto commit) or the review's Insert.
    static func insert(_ r: KeyboardInsertion, _ h: KeyboardHostSnapshot) -> (KeyboardInsertion, [KeyboardHostEdit]) {
        var next = r
        next.placed(h)
        return (next, [.insert(r.inserted)])
    }

    /// Undo: delete exactly the inserted text; the dictation stays (Insert puts it back).
    static func undo(_ r: KeyboardInsertion, _ h: KeyboardHostSnapshot) -> (KeyboardInsertion, [KeyboardHostEdit])? {
        guard canTakeBack(r, h) else { return nil }
        var next = r
        next.removed()
        return (next, [.deleteBackward(r.inserted.count)])
    }

    /// Polished ↔ "What I said": replace the inserted text with the other variant.
    static func swap(_ r: KeyboardInsertion, _ h: KeyboardHostSnapshot) -> (KeyboardInsertion, [KeyboardHostEdit])? {
        guard r.canSwap, canTakeBack(r, h) else { return nil }
        var next = r
        next.toggle()
        next.placed(h)
        return (next, [.deleteBackward(r.inserted.count), .insert(next.inserted)])
    }

    /// K5b Redo (#57): the same spoken words, polished again (another profile, or Retry after a failed polish),
    /// replace exactly the inserted text. Checked against the host at the moment the new text arrives, not at the
    /// tap (the person may have typed meanwhile). The suffix stays the one that was inserted. Nil = refused (KB7).
    static func redo(_ r: KeyboardInsertion, polished: String, _ h: KeyboardHostSnapshot)
        -> (KeyboardInsertion, [KeyboardHostEdit])?
    {
        guard canTakeBack(r, h), !polished.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        var next = KeyboardInsertion(polished: polished, spoken: r.spoken, suffix: r.suffix, documentId: h.documentId,
                                     at: h.now, inField: false)
        next.placed(h)
        return (next, [.deleteBackward(r.inserted.count), .insert(next.inserted)])
    }

    /// Insert after Undo: the same text again, Undo available again.
    static func reinsert(_ r: KeyboardInsertion, _ h: KeyboardHostSnapshot) -> (KeyboardInsertion, [KeyboardHostEdit])? {
        guard !r.inField else { return nil }
        return insert(r, h)
    }
}
