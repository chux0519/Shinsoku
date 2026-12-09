# T1 notes — profile-templates-01 round 01

## What changed
- Add profile → chooser sheet (Blank / Translate to…) → target list (9 targets, own-language names) → new-profile
  editor prefilled; nothing stored until Save (`profile_chooser_sheet.dart`, `showProfileEditor(prefill:)`).
- Edit sheet: "Duplicate profile" next to Delete; returns `ProfileEditResult.duplicate`, the shell opens the prefilled
  editor ("<name> copy"). Without Pro it opens the Pro sheet.
- `voice_profiles.dart`: const `translationTargets` table, `translateToIntent`, `translateToProfile`;
  `profileListDescription` shows "Translate speech into <endonym>" while the prompt is unchanged (new string
  `profileTranslateToDescription`, per target, instead of the English-only generic one).
- Spec change (user, 2026-12-09): one Chinese entry, 中文 / "Simplified Chinese"; the global Chinese output setting picks
  the script. PLAN.md scope 2 updated.
- 8 new ARB keys in all 13 ARBs (en_XA via tool/pseudo_arb.py, gen-l10n run). Translations are my own; native review
  of the non-English strings is advisable.

## Checks
- flutter analyze clean; tool/check_arb.py, tool/review_lint.py ok; tool/test_diff.sh: no new failures.
- New tests: test/features/profile_templates_test.dart (10): table/prompt for every target, suffix, list description,
  chooser, prefill Save/Cancel, Duplicate (fields, fresh id, Pro gate).
- Tested source: base 789236c plus this PR's commits (see PR head).

## Renders
build/ui-review/profile-templates-01/round-01/{iphone,duo-outer}/ : profile-chooser, profile-chooser-targets,
profile-translate-prefill, profile-editor (Duplicate button) × light/dark.
Known: the host renderer has no CJK font, so 中文 / 日本語 / 한국어 draw as tofu boxes in the renders (not an app bug).
