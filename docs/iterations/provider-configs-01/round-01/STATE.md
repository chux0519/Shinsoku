# provider-configs-01 — round 01 STATE (2026-12-09)

## Done
- PR #150 merged (main f15b69e): service configurations (one set = recognition + polish), list page in
  Settings › Service configuration, switch is all-or-nothing, setup links add a configuration instead of
  overwriting, migration creates "My configuration", drafts caption "time · configuration · provider".
- Invariants C1–C4 in docs/design/state_invariants.md with tests.
- Tier A clean (analyze, review_lint, test_diff). Tier B on iPhone 17 at b0c315f: ProviderLinkSceneTests,
  LiveSceneTests, KeyboardSceneTests, InlineDictationSceneTests all PASS. Evidence:
  build/ui-review/provider-configs-01/.
- UI sketches tracked in issue #151.
- Shipped in TestFlight 1.1.3 (30).

## Next
- Keyboard: show provider messages; switch configuration from the keyboard (later).
- Tier C full matrix before submitting 1.1.3.

## How to verify
- `cd mobile && flutter test`; scene suites via `tool/ios_keyboard_scene.sh` (see AGENTS.md).
