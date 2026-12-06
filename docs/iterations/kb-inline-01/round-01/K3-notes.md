# K3 — Swift recognition + polish clients for the keyboard (notes)

Implementer notes, kb-inline-01 round 01. Stacked on K2 (#72: the config and keys come from the shared
keychain group). Invariants: L1, L2, KB4 (polish failure), KB5 (drop keeps text), KB6 (no key in logs).

## What was done
New files in `mobile/ios/ShinsokuKeyboard/` (all Foundation only, no dependencies; added to the keyboard
target):

| File | What |
|---|---|
| `KeyboardProviderConfig.swift` | `ProviderSettings` mirror read from the shared keychain (`provider_settings.*`, same names/defaults as Dart); `activeKeyPresent`, `streamsInKeyboard` (Bailian Qwen-ASR batch mode → app path), `polishes` (switch on + Bailian key, as `_completeResult`). `KeyboardPolishProfile` from `voice_profiles.v1` (prompt + commit suffix; missing id → first profile), `KeyboardCommitSuffix.apply` = `withCommitSuffix`. |
| `ProviderWire.swift` | Pure wire shapes: Soniox config / finish frame, Bailian headers / run-task / finish-task / events, polish request + response parsing; `SonioxTokenTracker`, `BailianSentenceTracker` ports (L1/L2). |
| `ProviderClients.swift` | `RealtimeSession` (Soniox / Bailian over a `ProviderSocket`), `PolishClient`, `ProviderDictationBackend` (K1's `KeyboardDictationBackend`), `SharedKeychainKeyPresence` (K1's `KeyboardKeyPresence` from K2), and the production `URLSessionProviderSocket` (`URLSessionWebSocketTask`), `URLSessionPolishTransport`, `DispatchProviderScheduler`. |
| `KeyboardDictationBackend.swift` | K1's `KeyboardDictationBackend` + `KeyboardRecognitionEvent`, **moved** out of `KeyboardDictationController.swift` (UIKit) unchanged, so the host checks can compile against it. |
| `ClientChecks/{main.swift,run.sh}` | Host checks (not in a target). |

Behaviour, same as the app unless noted:
- Same URLs, headers, frames, models, language hints, prompt (`<intent>\nReturn only the final text.`),
  `enable_thinking: false`, `temperature: 0`, 8 s polish timeout, start timeout 20 s (Bailian), finish timeouts
  45 s (Bailian) / 90 s (Soniox); finished text = (committed + pending).trimmed (L2).
- Mapping to K1 events: cumulative committed → `.final(delta)` (L1 makes the old committed a prefix),
  pending → `.partial`, then `.done` or `.dropped`. A drop/timeout keeps committed + pending (KB5).
- **Differences from the app (on purpose):**
  - Bailian audio sent before `task-started` is buffered (≤ 640 KB ≈ 20 s) and flushed in order; the app
    awaits the start before recording, K1 streams right away. `finish()` before the start sends finish after
    the flush.
  - Polish: HTTP error and timeout both → failure, so K1 inserts the raw text with "polishing failed" (KB4).
    The app keeps the transcript on a timeout and fails the whole result on an HTTP error.
  - Network errors are reduced to `Network error (<domain> <code>).` (no URL/request text in messages).
  - The commit suffix is **not** applied by the backend: K5 applies `profile.commitSuffix.apply(text)` when it
    inserts (K1's `insert` gets the plain text).

## K1 protocol (coordinator's request)
`ProviderDictationBackend` conforms to K1's `KeyboardDictationBackend` as is. Only reshape: the protocol and
event enum moved to `KeyboardDictationBackend.swift` (Foundation), declarations unchanged — the controller
imports UIKit and can't be compiled by a host check. `KeyboardDictationController.swift` keeps a pointer comment.

## Parity tests (tier A)
- Fixtures `mobile/test/fixtures/providers/`: `soniox_config.json` (2), `bailian_run_task.json` (2),
  `polish.json` (5: ok, trailing-slash base + custom model, empty answer, HTTP error with/without message).
  `settings` use `ProviderSettings` field names as stored strings.
- Dart: `mobile/test/services/provider_fixtures_test.dart` (9) drives the real `SonioxLiveSession`,
  `BailianRealtimeLiveSession` and `RealTranscriptionService.finishLiveSession` against them.
- Swift: `ClientChecks/run.sh` — the same fixtures, plus all 9 `test/fixtures/streaming/*.json` replays through
  `RealtimeSession` + the K1 mapping (L1, L2 final, KB5 kept text, one end event), Bailian buffering, start and
  finish timeouts, malformed JSON, cancel, polish rules, config defaults/hints/profile, key redaction.
- Mutation check by hand (not committed): changing `max_endpoint_delay_ms` in the fixture fails both sides.

## Keyboard target (pbxproj)
Added to ShinsokuKeyboard Sources: `KeyboardDictationBackend.swift`, `KeyboardProviderConfig.swift`,
`ProviderWire.swift`, `ProviderClients.swift`, and K1's six (`KeyboardDictationSession.swift`,
`KeyboardRecordGate.swift`, `KeyboardMemory.swift`, `PCMResampler.swift`, `WebAudioRecorder.swift`,
`KeyboardDictationController.swift`; #63 merged). `KeychainKeys.swift` came with K2. Not the `*Checks/` folders.

## Exact source tested
`eb14504` (code, rebased on K2 + flavors `04a4a30`); tier A below re-ran on it (incl. Debug dev-flavor scene build-for-testing): analyze no issues, test_diff no new failures (0 known), review_lint all ok.
- `ClientChecks`, `SessionChecks` (seeds 1/7/42), `KeychainChecks`, `ResolverChecks`: all passed.
- `xcodebuild -target ShinsokuKeyboard -sdk iphoneos -configuration Release`: BUILD SUCCEEDED, no warnings in
  the new files.
- `flutter analyze`, `tool/test_diff.sh`, `python3 tool/review_lint.py`: see the report.

## How to verify
```sh
mobile/ios/ShinsokuKeyboard/ClientChecks/run.sh
(cd mobile && flutter test test/services/provider_fixtures_test.dart test/services/live_transcript_replay_test.dart)
```
Tier B is K5/K7 (real sockets in the keyboard, memory).

## Open questions
- K5 wiring: `ProviderDictationBackend.shared(profileId:)` returns nil when no key / batch mode (→ app path);
  pass `SharedKeychainKeyPresence()` as K1's `keys`, and `config.polishes` as `polish:` to `recordTapped`.
- If the app is built with `--dart-define` overrides (BAILIAN_*, SONIOX_MODEL), never-saved settings differ:
  the keyboard uses the literal defaults. Release builds don't use them today.
- Keyboard memory with a live `URLSession` websocket is unmeasured (tier B, K7).
