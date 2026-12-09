# provider-import-01 round 01 — STATE (2026-12-09)
- Done: #144 merged (source af38449).
  - Setup link `setup?c=<base64url JSON>`: confirm sheet, all-or-nothing import, S4 wait/refuse.
  - Stored Soniox realtime URL (app + keyboard); Settings server row + Reset.
  - Readable 401/402/403/429 provider messages, including WebSocket handshake refusals (own client handshake).
  - Default Soniox model is now stt-rt-v6.
  - `tool/provider_link.py`.
  - Debug hook `-ShinsokuSceneProviderSettings snapshot|restore|clear`.
- Tier A by T1 (analyze, lint, check_arb, test_diff, renders).
- Tier B (coordinator, af38449, iPhone 17, after `clear`): Keyboard, ProviderLink, Live, Keyboard, InlineDictation
  all PASS (`build/ui-review/provider-import-01/round-01/tierB-iphone17`).
- Real network (host, one-off): connectWebSocket against Soniox (upgrade OK) and DashScope (401).
- ShinsokuAPI relay end to end (host): Soniox, Bailian realtime and qwen-flash through
  api.shinsoku.potafree.net match direct. Relay adds about 0.6 s to the first Soniox partial, about 0.85 s to the
  Bailian task start, and about 0.5 s to chat. A bad token gives a readable 401.
- Gotcha: simulator keychain items survive an app uninstall; use the `clear` hook, never reset the shared
  simulator keychain.
- Next: ships in 1.1.3 with profile-templates-01 (tier C before submission).
- Open:
  - The keyboard doesn't show provider messages yet (follow-up).
  - Dictation in the app through the relay links not yet tried on a device (needs a microphone).
