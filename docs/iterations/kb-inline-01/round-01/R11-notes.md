# R11 notes — release text for 1.1.0

Source state: branch rel-11-text (from kb-inline-01-int); site PR chux0519/potafree.net#11 (not deployed).

## Done
- Site (`src/data/shinsoku/*.ts`, 10 languages): privacy section 2 item 2 (post-processing = the service you choose, any OpenAI-compatible API with your own key; the model-list request goes to the same service and carries the key, no text; a post-processing server on the local network works in the app only), section 6 (local network for Desktop or such a server), support "Text post-processing" FAQ (Settings > Post-processing: service, key, model; LAN server app only).
- Store metadata whats_new (10 locales): keyboard dictation + choose post-processing provider and model + lighter keyboard design. Description already said "Bailian or another OpenAI-compatible service": unchanged. `review-zh.md` regenerated.
- `tool/asc_submit.py` NOTES point 2: any OpenAI-compatible service set in Settings > Post-processing; local network only for Desktop or a server the user sets up in the app; the keyboard does not reach the local network.

## Uncertain / for a native read
- Translations are mine (Sonnet) following the existing glossary. The settings path uses the localized "Post-processing" section name from the ARBs.
- "A lighter keyboard design" wording (what's new) is my phrasing of kb-visual-01.
- Statement "the keyboard cannot reach a server on the local network" follows polish-01 Decision 1 (keyboard shows "unavailable in the keyboard"); not re-verified on device.
- Support FAQ names DeepSeek, OpenRouter, OpenAI as examples (presets in the plan); drop if the final preset list differs.
