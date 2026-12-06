# K8 notes — iOS on-device recognition (round 01)

PR #70 (into `kb-inline-01-int`). Model: Opus. Part of #60.

## Step 1 — spike
`docs/research/kb-inline-01/on-device-recognition.md` (+ step 2 addendum). Accepted by the coordinator
2026-12-06 with decisions (1) disabled below iOS 26, (2) offline → on-device automatically, no polish, (3) 60 MB
gate, (4) locale = first hint of the active provider, else the device.

## Step 2 — what was done
Shared (joins **Runner and ShinsokuKeyboard**, already in `Runner.xcodeproj`):
- `ShinsokuKeyboard/OnDeviceRecognizer.swift` — `OnDeviceSpeech` (pure rules: locale choice, installed-locale
  matching incl. zh-Hant ≠ zh-CN, keyboard availability, 60 MB gate, zh punctuation tidy), `OnDeviceStatus`
  (contract), `OnDeviceRecognizer` (iOS 26+: SpeechTranscriber, else DictationTranscriber; 16 kHz PCM16 →
  converter → `SpeechAnalyzer`; volatile → `.partial`, final → `.final`, then `.done`; one terminal event, none
  after cancel; status / install with progress / installed list).
Keyboard (ShinsokuKeyboard target):
- `KeyboardBackendFactory.swift` — the K5b ↔ K8 contract: `KeyboardOnDeviceAvailability`, `BackendRoute`,
  `KeyboardBackendFactory.make(config:offline:onDevice:profile:)` (extra defaulted `profile` so polishing works),
  pure `route(...)`, `AppGroupOnDeviceAvailability` (App Group list `kb.ondevice.locales` + OS + memory),
  `route.polishes(config)` / `route.providerName(config)` helpers.
- `OnDeviceDictationBackend.swift` — `KeyboardDictationBackend` over the recognizer; failure → `.dropped` (before
  any words K1 takes the app path; after, KB5 keeps what was heard); polish via the cloud polish client when the
  route polishes.
- **Not** touched: `KeyboardViewController.swift` — K5b wires `make(...)`, the NWPathMonitor and the status
  "Offline · on this iPhone, no polish".
App (Runner target):
- `Runner/OnDeviceSpeechChannel.swift` (`net.potafree.shinsoku/ondevice`: status, name, install + progress,
  start/audio/finish/cancel + events); registered in `AppDelegate.swift` (one line). Writes the installed locales to
  the App Group at launch, on status and after a download.
Dart:
- `lib/services/on_device_speech.dart` — `onDeviceLocaleId` (same rule as Swift), `OnDeviceSpeech` channel client,
  `OnDeviceLiveSession implements LiveAsrSession`.
- Provider `ondevice` (`speechProviderOnDevice`): no key needed (`activeProviderConfigured`), streams live,
  `startLiveSession` and the batch path (recovered WAVs, K4) go through it; polishing unchanged (Bailian key).
- Settings › Recognition: `OnDeviceRow` ("On this iPhone" toggle; disabled "Needs iOS 26" / "Not available";
  language by its iOS name; one-time Download with progress; "No Bailian key: … without polishing").
- 11 strings in all ARB languages (+ pseudo, gen-l10n); review rule M16.

## Exact source tested
Commit: see the last commit of PR #70 (notes written at the commit before; all checks below re-run on the pushed
head, listed in the report).

## How to verify
- `mobile/ios/ShinsokuKeyboard/OnDeviceChecks/run.sh` — rules + routes (39 checks) and two real recognitions on the
  Mac through `OnDeviceDictationBackend` (en-US, zh-CN TTS clips; skips if the Mac lacks the model).
- `cd mobile && flutter test test/services/on_device_speech_test.dart` (10 tests); `flutter analyze`;
  `tool/test_diff.sh`; `python3 tool/review_lint.py`; `python3 tool/check_arb.py`.
- Swift typecheck of the keyboard files for iOS 15 in Swift 5 and 6: no diagnostics in K8 files.
- `flutter build ios --simulator --debug` (Runner + keyboard).
- Renders: `tool/host_review.sh kb-inline-01/round-01/k8 settings-ondevice,settings` (iphone, text 200 %, Duo,
  dark/light, pseudo).
- Tier B (coordinator): on an iOS 26 device, Settings › On this iPhone → Download → record in the app; then in the
  keyboard with the cloud provider in Airplane Mode (offline route) and with "On this iPhone" chosen; read
  `mem route_* / ondevice_*` in Console (subsystem `net.potafree.shinsoku.keyboard`) for the 60 MB gate.

## Review of #70 — fixes (round 2)
1. Settings notes ("No Bailian key…", "Downloaded once…", download failed) are footnotes now: `SkType.secondary`,
   regular weight, text-secondary; status colour only on the icon (`_Note` in `on_device_row.dart`). Re-rendered:
   iphone / text 200 % / Duo landscape, dark + light, pseudo.
2. App-side offline route (decision 2, same rule as the keyboard): `liveRoute` / `OnDeviceSpeech.routeFor` (cloud
   provider + offline + language installed → on-device, never polished); `MicrophonePipeline.start` sets
   `RealTranscriptionService.offlineOnDevice`; the Record status shows "Offline · on this iPhone, no polish" while
   listening (new string in all languages). Offline = `NWPathMonitor` in `OnDeviceSpeechChannel` (`offline`; unknown
   counts as online). Named tests: group "K8 offline route in the app (decision 2)" in
   `test/services/on_device_speech_test.dart` (route table, platform-asked route, cloud provider offline → on-device
   session with zero polish calls).
3. Microphone usage string covers on-device in all languages ("…or recognizes it on this iPhone"):
   `Runner/Info.plist`, `InfoPlist.xcstrings` via `tool/i18n/native.json` + `tool/i18n_native.py`.
5. Decided (coordinator): the app matches the keyboard — the saved key matters only on the cloud route.
   `OnDeviceSpeech.canStart(settings)` (used by the shell's start check): key saved, or offline + language ready →
   start on the device. Tests in the same named group ("no saved key: blocked online, allowed offline…",
   "offline route without a saved key starts on the device").
4. M16 kept. Done with `Runner.xcodeproj` (told the coordinator).

## Open questions
1. Tier B: can the keyboard extension use a model only the app reserved (M16 says the system list is enough on the
   Mac; the device sandbox may differ)? If not: the keyboard falls back (`.dropped` → app path) — no data loss.
2. On-device chosen while the language isn't downloaded: the keyboard takes the app path (route nil); the app's
   Record then fails with "On-device recognition failed (not_installed)" mapped by `describeFailure` (generic). A
   dedicated "Download <language> in Settings" status could follow.
