# K1 notes — in-keyboard recorder, memory gate, kill switch, fallback

Unit K1 of kb-inline-01 (issue #60). Branch `kb-k1-recorder`. Tier A only; tier B (device) is the coordinator's.

## What was done
New files in `mobile/ios/ShinsokuKeyboard/` (none of them is in an Xcode target yet, see below):

| File | What | UIKit? |
|---|---|---|
| `KeyboardDictationSession.swift` | Pure state machine: idle → starting → recording → finishing → polishing → idle. Events = KB alphabet; returns effects (`startMic`, `stopMic`, `startRecognition`, `finishRecognition`, `cancelRecognition`, `openApp(reason)`, `polish`, `insert`, `keepAsLatest`, `nothingHeard`). | no |
| `KeyboardRecordGate.swift` | `canRecordHere` / `fallbackReason` (order: kill switch, Full Access, key, memory, mic), `KeyboardKeyPresence` protocol + `NoProviderKeys` stub (always false until K2), App Group flags `kb.recordInKeyboard` (default **true** when absent) and optional `kb.micDenied`. | no |
| `KeyboardMemory.swift` | `os_proc_available_memory`, `startMinimum` 40 MB, `keepMinimum` 20 MB, `mark(step)` → `mem <step> free=<n>MB` (os_log, numbers only). Adapted from Hisoyaka `KeyboardEngine.swift`. | no |
| `PCMResampler.swift` | Streaming PCM16 → 16 kHz mono (box-window mean; 48 k averages exactly 3). Chunking-invariant. | no |
| `WebAudioRecorder.swift` | Port of Hisoyaka `WebAudioRecorder.swift`: hidden 1×1 WKWebView, `getUserMedia`, local HTML only (initial load of `https://localhost/` allowed once; every other navigation, new window cancelled; mic granted only to the https://localhost origin), 4096-frame chunks (≈ 85 ms), output resampled to 16 kHz, dead-man both ways 3 s (native pings from `start()`, page stops itself; native stops after 3 s without audio), 5 s start timeout, `NotAllowedError`/`SecurityError` → mic denied. No recovery journal (K4 plugs in at `onAudio`). | yes |
| `KeyboardDictationController.swift` | Glue K5 wires: owns session + recorder + `KeyboardDictationBackend` (protocol for K3: recognition stream + polish), runs effects, drops stale provider/polish callbacks by `generation`, low-memory check per chunk, os_log decision line (flags + free MB, no keys/text). | yes |
| `SessionChecks/{main.swift,run.sh}` | Host-run checks: gate, kill switch default (temp `example-*` UserDefaults suite), 20 named regressions (R1–R20), seeded model test (seeds 1/7/42 × 20 000 events; `SHINSOKU_MODEL_SEEDS=…`), resampler. | — |

`KeyboardViewController.swift` is **not** touched: referencing the new types from it would break the keyboard
target build until the files join the target (K2 owns `Runner.xcodeproj` this wave).

### Invariants as checked (model test, after every event)
- **KB1**: an accepted Record tap emits exactly one of `startMic` / `openApp`; `openApp` iff the gate fails;
  `openApp` never after audio was heard. Start failures before audio (start timeout, mic denied, low memory,
  provider failure, page stopped) → `stopMic` + `cancelRecognition` + `openApp(reason)`.
- **KB2**: the mic as implied by the effects (and `micOn`) is live exactly in starting/recording; `noPing`
  (page dead-man), `noAudio`, `lowMemory`, `dismiss`, `drop` all stop it; a stray chunk outside a session emits
  `stopMic("stray_chunk")`; `kill`/`relaunch` reset.
- **KB4**: at most one delivery per dictation; never `insert` after `dismiss` (→ `keepAsLatest`); polished text
  = the polisher's answer, `polish_failed` = exactly the raw text sent to polishing.
- **KB5**: committed only grows within a dictation and equals the accepted finals; `drop` (recording or
  finishing) delivers committed + pending with status `interrupted`; words shown never end as "nothing heard".
- Mutation sanity check (run by hand, not committed): disabling the dismiss check, `micOn`, append-vs-replace of
  finals, or the mic-denied fallback each makes the checks fail.

## Exact commit tested
- Checks: `1042896` (state machine/gate/resampler) and `e541c48` (recorder/controller); notes commit follows.
- `mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh` → `SessionChecks OK (seeds 1/7/42)`.
- `xcrun -sdk iphoneos swiftc -typecheck -target arm64-apple-ios15.0` over `ShinsokuKeyboard/*.swift` +
  `Runner/ProfileGroup.swift`, with `-swift-version 5` and `-swift-version 6`: no errors, no warnings in the new
  files. (The Swift 6 pass caught that WebKit delegate methods need `@MainActor @Sendable` handler types or they
  silently stop matching the protocol — fixed.)
- `python3 tool/review_lint.py`: all ok. No Dart touched, so no `flutter analyze` / `test_diff.sh`.
- Not done (needs the project/device): building the keyboard target with these files, tier B.

## How to verify
```sh
mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh
SHINSOKU_MODEL_SEEDS=3,5,99 mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh
cd mobile/ios && xcrun -sdk iphoneos swiftc -typecheck -swift-version 5 -target arm64-apple-ios15.0 \
  ShinsokuKeyboard/*.swift Runner/ProfileGroup.swift
```

## Files that must join the ShinsokuKeyboard target (K2 / whoever owns Runner.xcodeproj)
- `KeyboardDictationSession.swift`, `KeyboardRecordGate.swift`, `KeyboardMemory.swift`, `PCMResampler.swift`,
  `WebAudioRecorder.swift`, `KeyboardDictationController.swift`.
- **Not** `SessionChecks/*` (host-only, like `ResolverChecks`).
- Frameworks: WebKit (auto-linked by `import WebKit`). No entitlement change for K1; Full Access
  (`RequestsOpenAccess`) is already on. `PrivacyInfo.xcprivacy` may need a microphone/audio note — K6.

## Open questions / for the coordinator
1. **Event alphabet addition:** the machine uses `recognitionDone` (provider closed the stream after
   `finishRecognition`) to know the last final arrived. It is not in the KB event list in
   `state_invariants.md`; please add it (coordinator owns that doc), or tell me the intended end signal.
2. **`KeyboardDictationBackend`** is a proposal for K3 (start/send/finish/cancel + polish with completion,
   events `partial/final/done/dropped`). K3 may reshape it; the controller is the only caller.
3. **Mic denied before the tap:** Shinsoku's app doesn't write a mic flag yet. The gate reads optional App Group
   bool `kb.micDenied`; without it, denial is detected at runtime (`NotAllowedError` → fallback to the app, within
   one tap). Should the app write it (K5/K8)?
4. **Stop flush:** the controller stops the page with `stopNow` (synchronous teardown, KB2 in < 1 s); the last
   partial chunk (≤ 85 ms) is not flushed. Hisoyaka's `stop` (0.5 s flush) is kept in the recorder if K5 wants it.
5. **Memory floors** (40 MB start / 20 MB keep) are Hisoyaka's; move them with the tier B `mem …` numbers.
6. `dismiss` is per dictation: if the keyboard comes back in the same host while finishing, the text is still
   kept rather than inserted (KB4 "never into a different field" wins over convenience). Confirm.
