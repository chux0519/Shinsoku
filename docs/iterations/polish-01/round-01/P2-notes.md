# polish-01 P2 — implementation notes (2026-12-07)

Branch `polish-01-p2`, rebased on `kb-inline-01-int` after #100 (P1) merged. Part of #92.

## Review fix from P1 (#100)
- A 404 is model-unavailable only when the code says `model_not_found` / `resource_not_found*` (code or type, so
  Moonshot's `resource_not_found_error` counts) or the message names "model" / the model id. Any other 404 (base
  without `/v1`, an HTML page, a JSON "Not Found") is the new kind `endpointNotFound`: app "The post-processing
  server did not find this address. Check the base URL in Settings." (9 languages), keyboard plain "Not polished ·
  as said", no flag. Dart + Swift + fixture cases `not_found_json_without_model`, `not_found_html_page`,
  `resource_not_found_type`, `not_found_message_names_model_id` (fixture field `body_text` = raw body). KB8 updated.

## Settings UI
- **Own card "Post-processing"** below the recognition provider card (the Bailian card no longer has the model
  field; its base URL stays there for Qwen-ASR). `post_processing_section.dart`:
  - Provider row → sheet with the presets (Bailian CN/intl, DeepSeek, Moonshot CN/intl, SiliconFlow, OpenRouter,
    OpenAI, Groq, Custom). Choosing a preset sets its base and default model (Custom keeps what is typed) and
    clears an own key (a key never travels to another provider).
  - Bailian presets: "Same key as recognition" toggle (on = no own key stored); off shows the key field.
  - Base URL with notes: invalid, plain http to a public host, no version segment (warnings); local network
    ("works in the app, the keyboard inserts as said") and, for Custom, "Your key and dictated text go to <host>".
  - Model field with a Browse icon + "Browse models" and "Test" buttons. Inline warning when the model was flagged
    unavailable (`polishModelUnavailable`) or is absent from a successful cached list for this preset + base.
  - Test: one tiny chat call through `runPolish` with the unsaved values; ok / failure with `describeFailure`.
- **Browse sheet** (`PolishModelSheet`): search field that doubles as manual entry ("Use “id”" row, or Return);
  list from `GET {base}/models` (`polish_models.dart`): follows `has_more` with `after=last_id` (≤ 10 pages,
  ≤ 3000 ids), skips Groq `active:false`, context / reasoning hints; deny-list filter with "Show all models
  (n hidden)"; refresh; errors: key rejected, no list (404/405, non-JSON), timeout, network, other — each says to
  type the id or retry. Cache: app-only JSON file in Application Support keyed by preset + normalised base, with
  its time ("List from <date>"); shown at once, refreshed when older than 24 h or absent.
- Strings: 31 new keys, every app language (ARB + zh/pt copies, pseudo regenerated); native unchanged in P2.

## Checks (source = HEAD of `polish-01-p2` at the PR)
- `flutter analyze` clean; `review_lint.py` all ok; `tool/test_diff.sh` no new failures.
- New tests: `polish_models_test.dart` (paging, cap, errors, deny list, cache), `post_processing_section_test.dart`
  (form rules, Browse pick / show all / manual entry / missing warning, error, Test ok + model-unavailable, base
  notes, Settings Save with migrated model); fixtures for the 404 split (Dart + Swift ClientChecks pass).
- Renders (tier A, host): 6 scenes (`settings-polish`, `-custom`, `-lan`, `polish-models`, `-search`, `-error`)
  × light/dark × iPhone, iPhone 200 %, Duo outer / inner portrait / inner landscape; pseudo locale (no overflow);
  all 9 languages at 200 % + Duo outer. Contact sheets in `img/` (all ≤ 65 KB). No truncated text seen; long ids
  and hosts wrap.

## For the coordinator
- Design: the sheet's list sits on the sheet's raised surface without a card edge (SkCard = same colour);
  the "selected" fill + check marks the current model. If a card edge is wanted, it's a DESIGN call.
- Old strings `settingsPostProcessingModel` / `…Helper` are unused now (left in place; remove in a cleanup).
- The flag read in Settings uses the real store; tier B (keyboard write → app read) is still open.
- Preset default models remain unverified (see P1 notes).
