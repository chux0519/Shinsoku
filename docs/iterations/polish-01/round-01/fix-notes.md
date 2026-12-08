# polish-01 fix — no Retry for a failure a retry cannot fix (tier-B FAIL @ a125247)

Tier B (iPhone 17, zh-Hans) of `PolishModelSceneTests`: the status row showed only ⚠ + "重试" + profile; the Retry
chip made `fitStatusText` hide "模型不可用 …".

## Change
- `KeyboardInsertion.polishFailure: KeyboardPolishFailure?` (`other`, `modelUnavailable`, `notInKeyboard`,
  `endpointNotFound`; `retryable` only for `other`). Set in `deliver` from `dictation.lastPolishError`; insert / undo /
  swap / reinsert copy the record, so it lives as long as the record; a successful Retry (redo) builds a fresh record
  (nil). Replaces the `recordPolishFailed` flag. The status comes from the same value (`polishFailedStatus`).
- Retry chip only when `record.polishFailure?.retryable == true`.
- Strings shortened so they fit next to the profile control at 402 pt: "Model unavailable · change in Shinsoku",
  "Local server: app only · as said" (all 9 languages); de "Unbearbeitet · wie gesagt" and fr "Non retouché" (the
  Retry chip hid them on iPhone).
- RenderChecks: scenes `polish-model-unavailable`, `polish-not-here`, `polish-endpoint` (+ `polish-failed` with Retry);
  a status hidden behind its chip now counts as a problem (except as-said / review / replaced, where the chip says the
  same). Result: en de ja zh-Hans zh-Hant ko es fr pt-BR it — 0 truncated/hidden on all 5 canvases.
- SessionChecks PF1–PF3 (retryable, kind survives insert/undo/reinsert, Retry clears it).
- Scene test: `status-model-unavailable` text updated, new `no-retry-chip` check.
- Rule R12 (docs/review_rules.md) + lint `keyboard_status_scenes`: a new `Status` case must be named in
  `renderScene`; 23 older statuses are grandfathered in `R12_NO_SCENE_YET`.

## Verify
`SHINSOKU_RENDER_LANGS="en de ja zh-Hans" mobile/ios/ShinsokuKeyboard/RenderChecks/run.sh /tmp/r` (0 lines TRUNCATED);
`mobile/ios/ShinsokuKeyboard/SessionChecks/run.sh`; `python3 tool/review_lint.py`; `python3 tool/check_xcstrings.py`;
`tool/ios_keyboard_scene.sh --build-only` (TEST BUILD SUCCEEDED). Evidence: build/ui-review/polish-01/round-01/fix-host/.
Tier B: rerun `KeyboardSceneTests/PolishModelSceneTests` (coordinator).
