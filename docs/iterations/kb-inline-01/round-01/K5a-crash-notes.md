# K5a crash fix — nil `documentIdentifier`

Branch `kb-k5a-crash` from `kb-inline-01-int` 96e8173, PR into `kb-inline-01-int` (separate from K7s #86).
Implementer: Opus (K7s worker). Found by the K7s scene `ProfileKeyboardSceneTests` (coordinator run on 2f6a1cd).

## The crash
`ShinsokuKeyboard-2026-12-06-{203831,204525,204904}.ips`: EXC_BREAKPOINT in
`UUID._unconditionallyBridgeFromObjectiveC` ← `KeyboardViewController.currentDocument.getter`
(`textDocumentProxy.documentIdentifier.uuidString`) ← `textDidChange(_:)`. This happened in Safari's textarea right
after Full Access was turned off (PHASE-15). UIKit imports `documentIdentifier` as a non-optional `UUID`; the host
returned nil, and Swift's bridge traps on nil. `currentDocument` was the only read (grep: no other use in
`mobile/ios`).

## Fix
- `KeyboardDocumentId.read(_:)` (`KeyboardInsertFlow.swift`, Foundation only): sends the Objective-C getter
  (`responds(to:)`, then `perform`) and takes the result as an optional `NSUUID`. No Swift `UUID` bridge, so nil
  stays nil. Why this and not `value(forKey:)`: KVC raises `NSUnknownKeyException` on an object without the key,
  while `responds(to:)` + `perform` cannot raise, and `perform` returns nil for a nil object.
  `currentDocument` = `KeyboardDocumentId.read(textDocumentProxy as AnyObject)`.
- Unknown document (nil) semantics:
  - **KB7:** `canTakeBack` requires a known id (`r.documentId != nil`). So there is no Undo, swap, Redo or polish
    Retry in a field that reports no id, even when the text matches. Before, nil == nil counted as "same document".
  - **KB4:** unchanged code. `textDidChange` compares `currentDocument != dictationDocument`, so a dictation started
    in a known document is dismissed when the id turns nil (and the reverse). When both are nil (a host that never
    reports an id) the dictation still inserts, as before: there is nothing to compare, and refusing would make
    in-keyboard recording useless in such hosts. Proposal for state_invariants.md (coordinator): KB7 "same document
    = the same **known** id"; KB4 "an id that changes, including to or from unknown, ends the dictation".
- Host-render hook: the Undo / What I said scenes use the id "render" for the record and the snapshot (they used
  nil, which the stricter KB7 refuses). Re-rendered `inserted`, `as-said` (20 PNGs, 0 truncated):
  `build/ui-review/kb-inline-01/round-01/k5a-crash-host/` — Undo and the chip still show.

## Checks — exact source state: see the commit this file is in
- `SessionChecks` (seeds 1/7/42): OK, with new D1–D5. Fake NSObject proxies whose `documentIdentifier` getter
  returns nil, an id, or is missing: the read returns nil / uuidString / nil without trapping. Unknown document → no
  take-back / undo / redo; known document → allowed.
  Mutation: removing the `documentId != nil` guard → 3 failures (D4).
- `DocumentIdChecks/run.sh` (new, Mac Catalyst, UIKit's real `UITextDocumentProxy`): the safe read of a
  nil-returning proxy cast to `UITextDocumentProxy` returns nil, and the **old direct read of the same object traps
  (SIGTRAP, exit 133)**. This reproduces the crash on the host.
- `swiftc -typecheck` keyboard, iOS 15, Swift 5 and 6; RenderChecks configuration: no diagnostics in changed code.
- Lint **R11** (new): no `.documentIdentifier` in `mobile/ios/**/*.swift` (comments and DocumentIdChecks excepted).
  Mutation: adding a direct read → 1 problem. Reading rule **M18**. Numbered R11/M18 because K7s (#86, not merged
  yet) takes R10/M17.
- `tool/ios_keyboard_scene.sh --build-only` (Xcode 27.2): TEST BUILD SUCCEEDED, no new keyboard warnings. `xcodebuild -target ShinsokuKeyboard -sdk iphoneos -configuration Release CODE_SIGNING_ALLOWED=NO`: BUILD SUCCEEDED. `review_lint.py`: all ok. Code state: e9b79cf.
