# polish-01 round 01 — STATE (2026-12-07)
- Done: research #91 (PR #94); plan + decisions confirmed; Bailian probe. P1 merged (#100). **P2** on
  `polish-01-p2` (PR into `kb-inline-01-int`): 404 split (endpointNotFound) from the #100 review, Settings
  post-processing card, Browse sheet, Test, l10n, renders — see P2-notes.md.
- P2 merged (#101). Cleanup PR: unused settingsPostProcessingModel* strings removed; P4 scene
  `KeyboardSceneTests/PolishModelSceneTests` + `settings/post-processing` link (P4-scene-notes.md), build-only OK.
- Tier B FAIL @ a125247 (Retry chip hid the model-unavailable status in zh-Hans) → fix PR `polish-01-fix`
  (fix-notes.md): no Retry for non-retryable failures, shorter strings, RenderChecks scenes + R12.
- In progress: none (worker waits for review).
- Tier B @ af91faa: product OK, test errored reading `.label` of the missing chip → `polish-01-fix2` (lazy check message, M19).
- Next: review of the fix → rerun tier B (keyboard flag write → app read; P4 simulator scene) → TestFlight on request.
- Open: DESIGN call on the sheet list surface (P2-notes); preset default model ids unverified.
- Verify: `cd mobile && flutter test test/services/polish_models_test.dart test/features/post_processing_section_test.dart
  test/services/provider_fixtures_test.dart`; `mobile/ios/ShinsokuKeyboard/ClientChecks/run.sh`;
  `tool/host_review.sh polish-01/round-01/p2 settings-polish,settings-polish-custom,settings-polish-lan,polish-models,polish-models-search,polish-models-error`.
