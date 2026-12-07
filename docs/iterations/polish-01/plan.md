# Iteration polish-01 — post-processing with any OpenAI-compatible API and a model picker

Status: **confirmed by the user 2026-12-07.** Base: `kb-inline-01-int` (ships with 1.1.0; PRs go into
the integration branch). Issue #92; research #91.

## Problem (user, 2026-12-07)
Post-processing ("文本后处理") is tied to Bailian and the model looks fixed (an old default, `qwen3.5-flash`).
Providers retire models, so users must be able to pick the model, see what their key can use (the standard
OpenAI `GET {base}/models`), and use any OpenAI-compatible API for post-processing.

## Scope
1. **Post-processing provider, separate from recognition:** presets (Bailian/DashScope compatible mode, OpenAI,
   DeepSeek, OpenRouter, … final list from #91) + "Custom (OpenAI-compatible)": base URL, API key, model.
   Default stays Bailian with the user's existing Bailian key (no re-entry; migration of the current fields).
2. **Model picker:** fetch `GET {base}/models` with the key, list chat models (filtering per #91), search,
   refresh, manual entry when `/models` is missing or incomplete; remember the last list with its time.
3. **Removed model:** a 404 / `model_not_found` (or the model missing from a fresh list) shows a clear status in
   the app and the keyboard ("Model X is no longer available — choose another"), text is kept (KB5/L2: inserted
   as said in the keyboard, raw text in the app).
4. **Request quirks per provider** kept in one place (e.g. Bailian `enable_thinking: false`, `max_tokens` vs
   `max_completion_tokens`), shared fixtures for Dart + the keyboard's Swift client (K3 pattern).
5. **Keys:** in the shared keychain group (K2), never logged; the keyboard reads the chosen provider/model.
6. Profiles keep their prompts; the model is global for now (per-profile model = later, if wanted).

## Decisions (user, 2026-12-07)
1. Presets: Bailian CN, Bailian intl, DeepSeek, Moonshot/Kimi (CN, intl), SiliconFlow, OpenRouter, OpenAI, Groq,
   Custom (any OpenAI-compatible base). Ollama/LAN: app only (the keyboard can't get local-network permission);
   the keyboard shows "unavailable in the keyboard" for a LAN host.
2. Post-processing has its own API key slot. With a Bailian preset it defaults to the recognition Bailian key
   ("same as recognition") until the user enters another.
3. Model: Browse sheet from `GET {base}/models` (deny-list filter, search, manual entry always, refresh, cache) +
   Test button. A removed model keeps the text and says "Model unavailable — change it in Shinsoku"; never a silent
   fallback to another model.
4. One global post-processing model; per-profile model later.
5. Recognition (ASR) providers unchanged; only post-processing opens up.

## Probe with a real Bailian CN key (coordinator, 2026-12-07; key read inside the script, not printed)
- `GET /compatible-mode/v1/models` → 200, OpenAI shape plus `first_id`/`last_id`/`has_more` (false; 195 ids in one
  page). Items: `id`, `object`, `created`, `owned_by` only, no capability metadata → deny-list filter by id (the list
  mixes ASR/TTS/realtime, e.g. `fun-asr-flash-*`, `qwen-audio-*-realtime-*`, `MiniMax/speech-*`). Ids may contain `/`.
- Client must follow `has_more` (pass `after=last_id`) for other providers; stop at a sane cap.
- `qwen-flash` and `qwen3.5-flash` are both still listed: the user's issue is the fixed field, not a dead model.
- Unknown model on chat → **404** `{"error":{"code":"model_not_found","type":"invalid_request_error",…}}`.
- `max_completion_tokens` and unknown body fields are accepted (200).
- The CN key on the intl base → 401 `invalid_api_key` (region-bound keys): show "key rejected for this region".

## Work units (model by difficulty)
One worker runs P1 then P2 (machine limit: kb-visual-01 V2 is the other worker); P3 folds into P1/P2.

| # | Unit | Model | Tier |
|---|---|---|---|
| R1 | Research #91 (done, PR #94) | Sonnet | — |
| P1 | Settings model + storage + migration (Dart), `/models` client, picker UI, l10n | Opus | A |
| P2 | Generic OpenAI-compatible polish client in Dart + Swift (keyboard), quirks table, shared fixtures, removed-model handling | Opus | A |
| P3 | Keyboard/app status strings for model errors; review notes/privacy text mention "the post-processing provider you choose" | Sonnet | A |
| P4 | Coordinator: simulator scene for the picker (fake `/models` via `example-*` host fixture), TestFlight on request | — | B |

## Acceptance
- A user can switch post-processing to a custom OpenAI-compatible endpoint, load its model list, pick a model,
  and polishing uses it in the app and the keyboard.
- Existing users keep working without re-entering anything (Bailian key + their current model preserved).
- A retired model gives a clear message and never loses text; the picker can be refreshed.
- Tier A: analyze, lint, test_diff, Swift checks with shared fixtures; renders of Settings (light/dark, iPhone,
  Duo, text 200%, all languages without truncation). No key in logs/IPA (M06).

## Open questions
None (see Decisions).
