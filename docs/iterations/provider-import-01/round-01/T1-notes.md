# provider-import-01 round 01 — T1 implementation notes

Branch `provider-import`, one PR. Plan: `docs/iterations/provider-import-01/PLAN.md` (scope 1–5, A1–A5), plus the
coordinator's scope add (default Soniox model `stt-rt-v6`).

## What changed
- **Endpoints (scope 1, A3).** `ProviderSettings.sonioxRealtimeUrl` (storage key `sonioxRealtimeUrl`, default
  `defaultSonioxRealtimeUrl`; the old const `sonioxRealtimeUrl` is renamed). `bailianRealtimeUrl` was already
  stored; its default is now the const `defaultBailianRealtimeUrl`. Same store path (S1–S4). The **keyboard** reads
  the same item (`KeyboardProviderConfig.sonioxRealtimeUrl`, used by `RealtimeSession`), otherwise an imported relay
  key would hit Soniox's own server from the keyboard. Shared fixture case `soniox_config/relay_url` (Dart + Swift
  ClientChecks).
- **Default model.** `stt-rt-v6` (Dart default, keyboard default, smoke test, fixtures). A stored value is kept
  (absent key only gets the new default). `api_key` still goes in the Soniox config frame.
- **Link (scope 2).** `lib/services/provider_link.dart`: parse/validate (`v`≤1, `wss://` for asr.url, `https://` for
  polish.base, host required, no userinfo, ≤ 8 KB, base64url with optional padding; `+`/`/` and a form-decoded space
  tolerated; strings without control characters; label one line ≤ 60). `applyTo` changes only named fields:
  recognition switches the active provider to the link's (also from On this iPhone); Bailian also switches to
  streaming mode (the URL is the realtime one); polish with a base → Custom preset + normalized base; the polish model
  is pinned (explicit or the current effective one). The post-processing switch is not touched (profiles turn it on).
  `toString`/exceptions never carry keys.
- **Import flow.** Shell `_handleDeepLink` gets the `setup` host (not awaited: openURL returns at once). The
  `_importProviderLink` method: refused link → snackbar (newer version / insecure / damaged), nothing changes. S4
  decision: **wait for the launch read, then read once more if needed; still unreadable → refused** with "Couldn't
  read your settings yet. Unlock your iPhone and open the link again." (no queued import: it could apply long after
  the person left the sheet). Then the confirm sheet (`features/settings/provider_import_sheet.dart`); Import → one
  write through the shell's `LatestWriter` (S1) with `allOrNothing: true`: if `save` throws, the last stored settings
  are written back (best effort) and "Couldn't import. Your settings are unchanged." shows. Success → snackbar and the
  Settings tab. The same link delivered again within 10 s of showing the sheet is ignored (openURL + retry +
  consumeInitialURL).
- **Settings.** Under the Soniox / Bailian key: "Server · <host>" with "Reset to default", only when the URL is not
  the default. Reset is a pick (stores at once). `SettingsView.initialScrollOffset` (visibleForTesting) for the scene.
- **Provider messages (scope 3, A4).** `lib/services/provider_message.dart`: for 402/403/429 a readable message
  (JSON `error.message` / `error` / `message`, or ≤ 300 chars of non-HTML text) becomes `ProviderMessageFailure`;
  plain one line, ≤ 160 chars. Sources: polish HTTP (`PolishFailure.status`), Qwen-ASR HTTP, Soniox error frames with
  `error_code` 402/403/429, and **WebSocket handshakes**: `connectIoLiveSocket` now does the client handshake itself
  (`connectWebSocket`: HttpClient upgrade, `Sec-WebSocket-Accept` checked, no compression offered) so a relay's
  429 body is readable; `WebSocket.connect` drops it. Other refusals still throw `WebSocketException` (same text
  pattern). `describeFailure` unwraps `WebSocketChannelException` and shows "Provider: {message}"; all other errors
  unchanged (500 → generic, bare 429 → quota line, bare 403 → key line). The channel's `ready` future is now
  ignored (a failed connect was an unhandled async error before; the stream still reports it).
- **Tool (scope 4).** `tool/provider_link.py config.json [--scheme shinsoku|shinsoku-dev]`; keys from `key` or
  `key_env`; same validation; the key is printed only inside the link.
- **Strings (scope 5).** 15 new keys in all ARBs (9 languages + zh/pt copies), glossary terms.

## Evidence (source a00547f + this commit)
- A1 `test/services/provider_link_test.dart` (14, incl. round trip through the tool and "refusal prints no key").
- A2 `test/app/provider_import_test.dart` (5: sheet rows + no key in Text/RichText/Semantics, Cancel stores nothing,
  Import stores exactly the named fields + Settings host row + Reset, store failure rolls back, refused links, S4).
- A3 `soniox_config/relay_url` (Dart `provider_fixtures_test`, Swift ClientChecks); other cases keep the default URL.
- A4 `test/services/provider_message_test.dart` (parse rules, 429 shown / 500 unchanged, Soniox error frame, real
  loopback handshake: echo works, 429 → message, 500 → generic, end to end through `SonioxLiveSession`).
- A5 `flutter analyze` clean; `python3 tool/review_lint.py` all ok; `check_arb` 0 problems; `tool/test_diff.sh` no new
  failures (0 known); ClientChecks all passed.
- Host renders: `build/ui-review/provider-import-01/round-01/` (+ `-pseudo`): `provider-import`,
  `provider-import-asr`, `settings-server`, all devices × light/dark; pseudo run passes (no overflow).

## Open / for the coordinator
- Tier B: the custom handshake replaces `WebSocket.connect` for every live session (default endpoints included):
  please run LiveSceneTests on a device/simulator; Soniox and Bailian handshakes were only tested against a local
  server here.
- The keyboard (Swift) does not show the readable 402/403/429 messages yet (it uses its own failure lines); follow-up
  if wanted.
- DESIGN.md bullet already in main (#143); no change needed for the "Server" row wording unless you want it named.

## Review round (coordinator, after tier B at dff1295)
- **401 is readable too** (`providerMessageStatuses = {401, 402, 403, 429}`): a relay's JSON message for an unknown
  or disabled token shows as "Provider: …"; a 401 without a readable body keeps the key line / generic
  `WebSocketException`. Tests: `provider_message_test.dart` (parse, polish 401 with/without message, handshake 401
  with a message, 403 without a body).
- **Scene `KeyboardSceneTests/ProviderLinkSceneTests`** (`mobile/ios/KeyboardSceneTests/ProviderLinkSceneTests.swift`):
  link built like `tool/provider_link.py` (example-relay.net, fake token, `shinsoku-dev` from the build's scheme),
  opened with `XCUIDevice.shared.system.open` + the open-in confirmation; PHASE shots of the sheet, Settings after
  Import and after Reset; asserts the rows, the snackbar, Server = example-relay.net, model stt-rt-v6, no token in any
  label/value, and the row gone after Reset. No Flutter scrolling (M07): after Import the app scrolls Settings to the
  recognition provider card (`SettingsView.revealRecognition`, also for users). New identifiers (M17):
  `import.changes`, `import.confirm`, `settings.server`, `settings.server-reset`.
  Left behind after the scene: provider Soniox, the fake Soniox token, the Custom post-processing preset.
- `--build-only` under Xcode 27.2: TEST BUILD SUCCEEDED, 0 warnings. No simulator booted.

## Fix round (tier B at 4521cd1: Keyboard / InlineDictation failed after ProviderLink)
- Cause: ProviderLinkSceneTests left provider = Soniox + the fake token + Custom polish. KeyboardSceneTests 7b and
  InlineDictationSceneTests expect the simulator's no-key state. `内存不足 · 录音将打开 Shinsoku` is **not a
  regression**: `KeyboardRecordGate.fallbackReason` checks the key before memory; with a (fake) key present it
  reached the memory check, and the simulator reports less than `KeyboardMemory.startMinimum` free (40 MB).
- Fix: Debug-only hook `-ShinsokuSceneProviderSettings snapshot|restore` (`AppDelegate.applySceneProviderSettings`,
  inside `#if DEBUG`, R10): snapshot copies every `provider_settings.*` keychain item of the shared group (with its
  accessibility) to `scene.snapshot.*` + a marker; restore deletes every `provider_settings.*` item and puts the
  copies back (a copy that fails stays with the marker for the next restore). Values are never logged, only counts.
  The scene snapshots on its first launch (before Dart reads the settings) and restores in its teardown block,
  which also runs after a failure.
- Order: from the code, no other suite writes keys. Keyboard 7b and InlineDictation rely on the no-key state of the
  simulator itself; PolishModel and ChineseOutput reset their own values (`-ShinsokuScenePolishModel reset`,
  `-ShinsokuSceneChineseOutput reset`) at the start; Live / ProfileKeyboard / Pro / Store use fixtures and reset
  only the selection/profiles. With the restore, ProviderLink leaves the settings as it found them, so order no
  longer matters.
- The iPhone 17 dev app still holds the fake token from the 4521cd1 run (no snapshot existed then): clear it once
  before the next run (e.g. uninstall the dev app), otherwise the snapshot preserves it.
- `--build-only` under Xcode 27.2: TEST BUILD SUCCEEDED, 0 warnings; review_lint all ok.
- Rerun at d2582c7: keychain items survive an uninstall, so the fake token stayed. Third mode
  `-ShinsokuSceneProviderSettings clear`: deletes every `provider_settings.*` item and every `scene.snapshot.*`
  copy + marker (counts only in the log). Launch the dev app once with it to get the no-key state back, e.g.
  `xcrun simctl launch <UDID> <dev bundle id> -ShinsokuSceneProviderSettings clear`.
