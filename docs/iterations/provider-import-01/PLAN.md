# provider-import-01 — one-tap provider setup link (plan, 2026-12-09)

User, 2026-12-09: Shinsoku stays bring-your-own-key. A provider (anyone: the user's own relay, or a person with
their own Bailian / Soniox keys) can hand out a link that fills the recognition and post-processing settings in one
tap. No subscription or refresh: the config is in the link (base64). Worker model: default (Opus) — settings storage,
secrets, URL validation.

## Link format (v1)
`<scheme>://setup?c=<base64url(JSON)>` (scheme = the build's URL scheme; padding optional). JSON:
```json
{"v":1,
 "label":"Example relay",                       // optional, shown in the confirm sheet
 "asr":{"provider":"soniox|bailian","url":"wss://…","key":"…","model":"…"},   // all but provider optional
 "polish":{"base":"https://…/v1","key":"…","model":"…"}}                      // optional block
```
- Either block may be missing; only what the link names changes. Unknown fields are ignored; `v` > 1 is refused
  ("This link needs a newer Shinsoku").
- URLs must be `https://` / `wss://` with a host; anything else refuses the whole link. Size limit 8 KB.

## Scope
1. **Configurable recognition endpoints.** Soniox realtime URL (today the const `sonioxRealtimeUrl`) and the Bailian
   realtime URL become stored settings with today's values as defaults (same storage and autosave rules as the
   other provider settings, S1–S4). Settings shows the host under the provider only when it is not the default,
   with a "Reset to default" action.
2. **Import.** The deep link opens a confirm sheet: label, and one row per change ("Recognition → Soniox ·
   example-relay.net", "Post-processing → qwen-flash · example-relay.net", "API key: replaced"). Keys are never
   shown. Import / Cancel. Import writes everything in one store (no half-applied config); a failed store keeps
   the old settings and says so. Post-processing uses the Custom preset with the given base and model; recognition
   switches the active provider to the link's provider.
3. **Provider messages.** When the recognition or post-processing server answers 429 / 402 / 403 with a readable
   message (JSON `error.message` / `message`, or short text), the failure line shows that message (truncated, plain
   text) instead of the generic failure; other errors unchanged.
4. **Link tool.** `tool/provider_link.py` builds a link from a JSON file (reads keys from the file or env, never
   prints the key except inside the link it outputs to stdout).
5. Strings in all ARBs; DESIGN.md bullet (coordinator).

## Acceptance
- A1 Unit: parse / validate (good link, missing blocks, v2, http://, bad base64, oversize, junk JSON); round trip
  with tool/provider_link.py output.
- A2 Widget: confirm sheet renders (light/dark, iPhone + Duo widths); Import stores exactly the named fields; Cancel
  stores nothing; store failure keeps old values; a key never appears in any rendered text or Semantics.
- A3 Endpoint: recognition uses the stored Soniox / Bailian URL (fake socket test); default unchanged when unset.
- A4 Provider message: 429 with JSON message shows it; 500 unchanged.
- A5 `flutter analyze`, `python3 tool/review_lint.py`, `tool/test_diff.sh` no new failures.
- Tier B (coordinator): open a link on iPhone 17 via `simctl openurl` → confirm → Import → settings show the host;
  LiveSceneTests + KeyboardSceneTests still pass (default endpoints).

## Out of scope
The relay server (separate private project), subscription refresh, points / payments, a link generator UI in the app.
