# kb-inline-01 K8 spike — iOS on-device recognition as a provider

K8 step 1, 2026-12-05. Desk research plus Hisoyaka's prior work (read-only; Hisoyaka ships Apple speech inside
its keyboard). No device was touched in this step: claims that need tier B are marked **(tier B)**; claims with
no source are marked **(unverified)**.

## TL;DR
- **API:** `SpeechAnalyzer` + `SpeechTranscriber` on iOS 26+ (fallback module `DictationTranscriber` on devices
  where `SpeechTranscriber.isAvailable` is false). `SFSpeechRecognizer` with `requiresOnDeviceRecognition` only
  for iOS 15–25, **app only**.
- **Deployment target today: 15.0** for Runner and ShinsokuKeyboard (16.4 only for KeyboardSceneTests). So all
  new code is behind `if #available(iOS 26, *)` / `@available(iOS 26, *)`; no target change needed (K2 owns
  the project file anyway).
- **Authorization:** SpeechAnalyzer transcriber modules need **no** speech-recognition authorization (Apple:
  the permission process "only applies to speech recognition using SFSpeechRecognizer"). So the keyboard does not
  depend on inheriting anything from the app. Only the microphone matters, and the keyboard already captures
  through `WebAudioRecorder` under the app's microphone permission.
- **Memory:** the model runs in a system process; the extension holds only the analyzer, a converter and the
  result stream. Hisoyaka runs exactly this (streaming, volatile results) in its keyboard on a real iPhone
  17 Pro Max with a start gate of 80 MB free. Exact extension cost on our keyboard: **(tier B)**.
- **Streaming partials:** yes (`reportingOptions: [.volatileResults]`, plus `.fastResults` option). Measured in
  Hisoyaka on a Mac: first partial ≈ 1.05 s after speech onset, then bursts every ≈ 0.93 s; final 50–155 ms
  after Stop.
- **Go / no-go:** **App: go** (iOS 26+ SpeechTranscriber; iOS 15–25 SFSpeechRecognizer on-device as a
  lesser fallback — or hide the option there, see open question 1). **Keyboard: go on iOS 26+** with installed
  locales only and a memory gate; **no-go below iOS 26** (the option shows "needs iOS 26" and the keyboard uses the
  cloud provider / opens the app).

## 1. Which API

| | SpeechAnalyzer + SpeechTranscriber | SpeechAnalyzer + DictationTranscriber | SFSpeechRecognizer (on-device) |
|---|---|---|---|
| OS | iOS 26.0+ ([SpeechAnalyzer][sa], [SpeechTranscriber][st]) | iOS 26.0+ ([DictationTranscriber][dt]) | iOS 10+; `requiresOnDeviceRecognition` iOS 13+ ([doc][req]) |
| Devices | hardware-dependent: `SpeechTranscriber.isAvailable` ([doc][isavail]); Apple says to use DictationTranscriber where it isn't ([doc][st]) | "compatible with older devices", same models as system dictation ([doc][dt]) | only if `supportsOnDeviceRecognition` is true for the locale ([doc][sodr]) |
| Authorization | none for the transcriber modules ([doc][perm]) | none ([doc][perm]) | `requestAuthorization` + `NSSpeechRecognitionUsageDescription`, else crash ([doc][rauth], [doc][perm]) |
| Models | system assets via `AssetInventory`, shared between apps, downloaded once ([doc][ai]) | same | system dictation models; no app control over download **(unverified)** |
| Quality | best Apple ASR (Hisoyaka Mac spike: en WER 0–9 %, zh CER 2.5–11 %, ja 3.3 %, ko 2.2 %) | system-dictation quality | Apple: "on-device requests won't be as accurate" ([doc][req]) |
| Streaming | `AsyncSequence` of results, volatile + final | same | partial results via `shouldReportPartialResults` |

Recommendation: one Swift `OnDeviceRecognizer` with two module choices (SpeechTranscriber, else
DictationTranscriber) on iOS 26+. SFSpeechRecognizer only if the user wants the option below iOS 26 (open
question 1); it is a different engine with a permission prompt, so keep it out of the keyboard.

## 2. Inside the keyboard extension

**Authorization.** Apple's "Asking permission to use speech recognition" ([doc][perm]) has the note: "This process
only applies to speech recognition using SFSpeechRecognizer. SpeechAnalyzer transcriber modules don't send audio
data of the user's voice to Apple's servers." So with SpeechAnalyzer there is nothing to inherit. Precedent: Hex
removed its Speech Recognition prompt (Hex #2109, via Hisoyaka `docs/iterations/proto-07/keyboard-research.md`),
and Hisoyaka's app and keyboard never call `requestAuthorization` (its `HisoyakaEnginePlugin.swift` only checks
`AVCaptureDevice` audio). Whether an extension inherits the containing app's **SFSpeechRecognizer** authorization
is undocumented **(unverified)** — another reason to keep SFSpeechRecognizer app-only.

**Microphone.** Unchanged: `WebAudioRecorder` (hidden WKWebView `getUserMedia`, 16 kHz mono PCM16 chunks of
≈ 85 ms) is the only capture path in the keyboard; direct `AVAudioEngine` fails in a keyboard (Hisoyaka
`proto-07/keyboard-research.md`, developer.apple.com/forums/thread/775077). The recognizer is fed those chunks:
PCM16 16 kHz → `AVAudioConverter` → `SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith:)` → `AnalyzerInput`
on an `AsyncStream` (the exact shape of Hisoyaka `KeyboardLivePreview`). This fits
`KeyboardDictationBackend` (`startRecognition` / `sendAudio` / `finishRecognition` → `finalizeAndFinishThroughEndOfInput`
/ `cancelRecognition` → `cancelAndFinishNow`).

**Asset downloads.** Language assets are downloaded by `AssetInventory` (9–14 s per locale on the Hisoyaka Mac
spike; preinstalled for en / zh on that Mac). The keyboard has no network without Full Access and must not wait on
a download: **the keyboard uses only locales whose status is `.installed`**; the app downloads them (Settings ›
Recognition, with progress). If the locale is not installed, the keyboard falls back to the cloud provider or
says "Download <language> in Shinsoku".

**Locale cap.** At most `AssetInventory.maximumReservedLocales` reservations per app; 5 on the Hisoyaka Mac, and
"may vary between devices according to storage space" ([doc][maxres]). Releasing one lets the OS delete it
(Hisoyaka finding 3). Do the reservation from the app; whether the keyboard (a different bundle id) counts against
the same reservations is **(unverified)** — the keyboard only reads status, it never reserves.

## 3. Memory

- Keyboard budget: undocumented; reports 48–90 MB per device (dictus-ios#555 via Hisoyaka), Hisoyaka measured
  161 MB free with its keyboard up on an iPhone 17 Pro Max (proto-10). Shinsoku gates today: start 40 MB, keep 20
  MB (`KeyboardMemory.swift`).
- The recognizer runs in a system process: in the Hisoyaka Mac spike the app stayed < 200 MB (mostly Flutter)
  and the model's memory was not attributable to the app (finding 6). Hex and Hisoyaka both run SpeechTranscriber
  inside their keyboards.
- What lives in our process: the analyzer object, the converter, an `AsyncStream` buffer (bounded:
  `.bufferingNewest(64)` ≈ 5 s of chunks in Hisoyaka) and the result strings. Expected a few MB **(tier B)**.
- Plan for step 2: log `mem ondevice_start / ondevice_stop / ondevice_final` with the existing `KeyboardMemory.mark`;
  start on-device only above a gate (proposal: 60 MB free at start, provisional, between our 40 MB capture gate
  and Hisoyaka's 80 MB preview gate) and stop with what was heard below the existing 20 MB keep gate (KB3). Tier B
  numbers then move the gate.

## 4. Languages

- Runtime list: `SpeechTranscriber.supportedLocales` (includes downloadable, empty if the device doesn't support
  the transcriber) and `installedLocales` ([doc][suploc]); map our locale with
  `supportedLocale(equivalentTo:)`.
- Checked in Hisoyaka on the Mac: en-US, zh-CN, zh-TW, ja-JP, ko-KR, de-DE all work. The full iOS list is not in
  the docs **(tier B: print `supportedLocales` on the iPhone 17 simulator/device)**. Cantonese / mixed zh-en are
  not known to be supported **(unverified)**.
- Known quirks from Hisoyaka: dropped fillers (good for dictation), "百分之十二" → "12%", a stray space before
  full-width punctuation in zh (trim it).
- One language per session (no auto-detect, unlike Soniox): the provider needs a language choice; default from the
  Shinsoku language setting / system locale.

## 5. Streaming partials

`SpeechTranscriber(locale:transcriptionOptions:reportingOptions: [.volatileResults], attributeOptions:)`;
results are `isFinal` or volatile (replaced by the next). Hisoyaka Mac timings: first partial ≈ 1.05 s, bursts
every ≈ 0.93 s, final 50–155 ms after Stop; prepare 5–90 ms. This maps to `.partial` (volatile) and `.final`
events; `.done` after `finalizeAndFinishThroughEndOfInput` returns and the results sequence ends. Compared with
Soniox the live text moves in bursts, not word by word — acceptable for the live-text pane.

## 6. Go / no-go

| Surface | iOS 26+ | iOS 15–25 |
|---|---|---|
| **App** (Settings › Recognition "On this iPhone") | **Go**: SpeechTranscriber (DictationTranscriber where unavailable); download languages here; no permission prompt beyond the microphone | **Go with caveat**: SFSpeechRecognizer `requiresOnDeviceRecognition` if `supportsOnDeviceRecognition`; needs the speech permission prompt + Info.plist string; lower accuracy. Or hide the option (open question 1) |
| **Keyboard** | **Go**: same recognizer fed by WebAudioRecorder; installed locales only; memory gate + `mem` logs; tier B confirms memory | **No-go**: option disabled with "needs iOS 26"; keyboard uses the cloud provider or opens the app |

Polishing stays optional and needs a key (unchanged).

## Open questions (for the coordinator / user)
1. Below iOS 26: offer "On this iPhone" in the app via SFSpeechRecognizer (extra permission prompt, weaker), or
   show it disabled with "needs iOS 26"? Recommendation: disabled — one engine, no extra prompt, and iOS 26
   adoption is high by now **(unverified)**.
2. Offline fallback (research #58 open question 2): switch to on-device automatically when offline, or only when
   the user turns on "Use on-device recognition when offline"? Needs an installed locale either way.
3. Memory gate for on-device in the keyboard: 60 MB provisional (above) until tier B numbers.
4. Language choice: on-device needs a single locale; reuse the existing language setting, or a per-provider
   language list (up to the reservation cap)?

## Sources
- Apple: [SpeechAnalyzer][sa], [SpeechTranscriber][st], [DictationTranscriber][dt], [AssetInventory][ai],
  [maximumReservedLocales][maxres], [SpeechTranscriber.isAvailable][isavail], [supportedLocales][suploc],
  [Asking permission to use speech recognition][perm], [SFSpeechRecognizer.requestAuthorization][rauth],
  [requiresOnDeviceRecognition][req], [supportsOnDeviceRecognition][sodr]; WWDC25 "Bring advanced speech-to-text
  to your app with SpeechAnalyzer" (https://developer.apple.com/videos/play/wwdc2025/277/).
- Hisoyaka (read-only): `docs/iterations/proto-01/spike-results.md` (Mac numbers, locale cap),
  `docs/iterations/proto-07/keyboard-research.md` (Hex precedent, keyboard memory),
  `docs/iterations/proto-10/round-01/W1-implementation.md` (161 MB free, gates),
  `app/ios/HisoyakaKeyboard/KeyboardEngine.swift` (`KeyboardSpeech`, `KeyboardLivePreview`).
- Shinsoku: `mobile/ios/Runner.xcodeproj/project.pbxproj` (deployment targets),
  `mobile/ios/ShinsokuKeyboard/KeyboardMemory.swift`, `WebAudioRecorder.swift`, `KeyboardDictationController.swift`;
  `docs/research/kb-inline-01/errors-offline.md` (offline path).

[sa]: https://developer.apple.com/documentation/speech/speechanalyzer
[st]: https://developer.apple.com/documentation/speech/speechtranscriber
[dt]: https://developer.apple.com/documentation/speech/dictationtranscriber
[ai]: https://developer.apple.com/documentation/speech/assetinventory
[maxres]: https://developer.apple.com/documentation/speech/assetinventory/maximumreservedlocales
[isavail]: https://developer.apple.com/documentation/speech/speechtranscriber/isavailable
[suploc]: https://developer.apple.com/documentation/speech/speechtranscriber/supportedlocales
[perm]: https://developer.apple.com/documentation/speech/asking-permission-to-use-speech-recognition
[rauth]: https://developer.apple.com/documentation/speech/sfspeechrecognizer/requestauthorization(_:)
[req]: https://developer.apple.com/documentation/speech/sfspeechrecognitionrequest/requiresondevicerecognition
[sodr]: https://developer.apple.com/documentation/speech/sfspeechrecognizer/supportsondevicerecognition

## Addendum — step 2 findings (2026-12-06, host Mac, macOS 27.2)
- **Asset status is per process.** `SpeechTranscriber.installedLocales` listed en-US, zh-CN, zh-TW, ja-JP, ko-KR
  and more, but `AssetInventory.status(forModules:)` for en-US returned `.supported` in a process that never
  reserved it — and recognition **worked anyway**. So the keyboard (another bundle, no reservations) must not gate
  on `status` alone; `OnDeviceRecognizer.ready` also accepts the system-wide installed list (rule M16). On a device,
  whether an extension may use a model only the app reserved is still **(tier B)**.
- **End-to-end through the keyboard's own path** (`OnDeviceDictationBackend`, 16 kHz PCM16 in 85 ms chunks at real
  time, like `WebAudioRecorder`; `OnDeviceChecks/run.sh`, TTS clips):

  | Locale | Text | Partials | First partial | Final after Stop |
  |---|---|---|---|---|
  | en-US | "Please send a quarterly report to the design team before Friday afternoon." (said: "the quarterly") | 15 | ≈ 1.1 s | 100–215 ms |
  | zh-CN | "我们明天下午 3:00在会议室讨论新的设计方案" (said: 三点) | 22 | ≈ 1.15 s | ≈ 110 ms |
- Decisions applied (coordinator, 2026-12-06): below iOS 26 the option is disabled ("Needs iOS 26", no
  SFSpeechRecognizer path); offline with a cloud provider → on-device automatically when the locale is installed,
  never polished; 60 MB start gate (provisional); locale = first language hint of the active provider, else the
  device language.
