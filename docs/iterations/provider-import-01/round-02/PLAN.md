# provider-import-01 round 02 — paste setup link, Soniox key on the handshake (plan, 2026-12-09)

User-approved 2026-12-09, for the 1.1.3 TestFlight build. Context: ShinsokuAPI relay-03 hands testers an https link
(`https://api.shinsoku.potafree.net/s/<id>#<key>`); its page opens `shinsoku://setup?c=…` or copies it. WeChat / LINE
in-app browsers block custom schemes, so the app needs a paste path. Worker model: default (Opus) — Dart + Swift
keyboard networking, secrets.

## Scope
1. **Paste setup link.** Settings › Recognition gets a row "Paste setup link". Tapping it reads the clipboard once
   (system paste prompt is fine). If it holds a `<this build's scheme>://setup?c=…` link (surrounding whitespace /
   text trimmed; the first such link in the text), the same confirm sheet as the deep link opens. Otherwise a short
   message: "No setup link on the clipboard". Never read the clipboard without a tap.
2. **Soniox key on the handshake.** App and keyboard send `Authorization: Bearer <key>` on the Soniox websocket
   handshake and drop `api_key` from the config message (Soniox deprecated it; the relay can then pre-connect
   upstream). Verify once against real Soniox (one-off, not committed, never print the key) that the header works.
   If it doesn't, keep `api_key` in the config as well and say so.
3. No socket is opened before the user starts a recording (Soniox bills open streams). Document that in the code
   where the session starts.

## Acceptance
- A1 Widget: paste row with a valid link → confirm sheet; junk → message; nothing stored either way until Import.
- A2 Unit: link extraction from clipboard text (link alone, link inside a sentence, wrong scheme, two links).
- A3 Soniox config frame no longer contains `api_key`; handshake carries the header (fake socket test, app + Swift
  keyboard test if one exists).
- A4 analyze, review_lint, test_diff; strings in all ARBs; host renders of the row.
- Tier B (coordinator): ProviderLinkSceneTests, LiveSceneTests, KeyboardSceneTests, InlineDictationSceneTests.
