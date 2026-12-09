# provider-import-01 round 02 — T2 implementation notes

Branch `provider-paste`, one PR. Spec: `round-02/PLAN.md` (scope 1–3, A1–A4).

## What changed
- **Soniox key on the handshake (scope 2).** App (`SonioxLiveSession.start`), keyboard (`ProviderWire.sonioxHeaders`,
  `RealtimeSession` init) and the Soniox smoke test send `Authorization: Bearer <key>` on the websocket handshake.
  `api_key` is gone from every config frame (Soniox deprecated it; from 2027-01-15 a key sent only there is refused).
  Fixture `soniox_config` gains `expected_headers` (Dart `provider_fixtures_test` + Swift ClientChecks check them);
  `live_transcript_replay_test` now asserts header present, `api_key` absent.
- **Real Soniox check (one-off, not committed, deleted).** `flutter test` through `SonioxLiveSession.start` against
  `wss://stt-rt.soniox.com` with `REVIEW_SONIOX_API_KEY` (read from `.env` inside the process, never printed): 2 s of
  PCM silence → `finished` with no error. Same with a wrong key → refused (`ProviderMessageFailure`), so the header
  is what authenticates. No fallback `api_key` needed.
- **No socket before recording (scope 3).** Documented where the sessions open (Dart `SonioxLiveSession.start`,
  Swift `RealtimeSession.start`). No behaviour change: sockets were already opened only on record.
- **Paste setup link (scope 1).** `extractSetupLink(text, scheme:)` in `provider_link.dart`: first
  `<scheme>://setup?…c=…` in the text; the scheme must not continue a longer one (`x-shinsoku://`); the query stops
  at spaces, CJK punctuation, quotes, brackets. `scheme` null (tests / no host answer) accepts any scheme, as
  `DeepLinkBridge.isAppLink` does. Shell `_pasteSetupLink`: `Clipboard.getData` only on the tap → same
  `_importProviderLink` (with `pasted: true`, so a repeated tap isn't dropped by the 10 s repeat-delivery guard);
  no link → snackbar "No setup link on the clipboard." Settings › Recognition: last row "Paste setup link" (accent
  title, clipboard icon, subtitle "For a link from a chat app that can't open it"), Semantics identifier
  `settings.paste-setup`, key `settings-paste-setup`. Hidden when `onPasteSetupLink` is null.
- **Strings.** 3 keys (`settingsPasteSetupLink`, `settingsPasteSetupLinkSubtitle`, `providerPasteNone`) in all ARBs,
  pseudo regenerated.

## Evidence (source = this branch's head)
- A1 `test/app/provider_import_test.dart` group "r2: Paste setup link": link inside a chat message → sheet, keychain
  unchanged until Import, Import stores; second tap works; null / https link / wrong scheme → message, nothing
  stored; clipboard read count 0 before the tap, 1 after.
- A2 `test/services/provider_link_test.dart` group `extractSetupLink`: alone/whitespace, inside sentences (Latin, CJK
  punctuation, brackets), padding / `+` `/` / extra query fields, wrong scheme (`shinsoku-dev`, `x-shinsoku`,
  `otherapp`), empty `c`, https link, two links → first, null scheme, round trip through `parseProviderLink`.
- A3 fixtures `soniox_config/*` (headers + frame without `api_key`), Dart and Swift ClientChecks (all passed);
  `live_transcript_replay_test`.
- A4 `flutter analyze` clean; `review_lint.py` all ok; `check_arb` 0 problems; `tool/test_diff.sh` no new failures.
- Host renders `build/ui-review/provider-import-01/round-02/` (`settings-paste`, `settings-server`, `settings`, all
  devices × light/dark) and `round-02-pseudo/settings-paste` (passes, no overflow).

## Open / for the coordinator
- Tier B as planned (ProviderLink, Live, Keyboard, InlineDictation). The keyboard now sends the header through
  `URLRequest` — only exercised by ClientChecks (fake socket) here, not against real Soniox from the extension.
- The frozen Qt desktop app (`src/core/backend/streaming/soniox/…`) still sends `api_key` in the config: it will be
  refused after 2027-01-15. Not touched (Qt freeze); needs a user decision.
- A scene for the paste row (XCUITest with a pasteboard + the iOS paste prompt) was not added.
