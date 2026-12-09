# profile-templates-01 — Duplicate a profile, new translation profile by target language (plan, 2026-12-09)

User, 2026-12-09: making a translation profile ("to English", "to Japanese") means pasting a whole prompt; add both
Duplicate and a "Translate to…" starting point. Ships in 1.1.3 (after 1.1.2). Worker model: sonnet (UI + l10n,
no concurrency or native code).

## Scope
1. **Add profile → chooser.** Settings › Profiles › Add profile (Pro, unchanged gate) opens a small sheet with two
   rows: **Blank** (today's editor, default prompt) and **Translate to…**.
2. **Translate to…** shows a target list, names in their own language: English, 中文, 日本語,
   한국어, Deutsch, Español, Français, Português, Italiano. Picking one opens the **New profile editor prefilled**
   (nothing is stored until Save):
   - name: `profileTranslateToName(<endonym>)`, e.g. zh "翻译→日本語", en "To 日本語"… (per locale, one ARB string);
   - prompt (English, like the built-in translation profile, because it goes to the model):
     "Translate the speech into natural {Target}, whatever language it is in. Preserve the meaning, keep it
     concise, and return only the {Target} text." where {Target} is the English name ("Japanese",
     "Simplified Chinese", …);
   - Only ONE Chinese entry (user, 2026-12-09): 中文, English name "Simplified Chinese". The profile never picks a
     script: the global Chinese output setting (zh-hant-01) converts the post-processed text to Taiwan / HK
     Traditional afterwards.
   - after text: Space for Latin-script targets, Nothing for zh / ja / ko; auto-commit on (as the built-in).
   - The list description of such a profile shows the localized "Translation" description while its prompt is
     unchanged (extend `profileListDescription`).
3. **Duplicate.** The edit sheet of an existing profile gets a "Duplicate" text button (next to Delete). It closes
   the sheet and opens the New profile editor prefilled with a copy: new id, name `profileCopyName(<name>)`
   ("<name> copy" / "<name> 副本"), same prompt, after text, auto-commit. Nothing is stored until Save; the
   original is unchanged. Without Pro the button opens the Pro sheet (creating needs Pro).
4. Strings in every ARB (13 incl. en_XA); no other screens change.

## Acceptance (tier A, worker; coordinator reviews renders)
- A1 Chooser: widget test + host renders (light/dark, iPhone + Duo widths) of the chooser and the target list.
- A2 Translate: picking 日本語 prefills name / prompt / Nothing / auto-commit on; Save stores exactly one new profile
  with a fresh id; Cancel stores nothing. Unit test of the prompt for every target (no `{`, target name present).
- A3 Duplicate: copy has a new id and the same fields, original untouched; Cancel stores nothing; not Pro →
  Pro sheet, nothing stored.
- A4 `flutter analyze` clean, `python3 tool/review_lint.py`, `tool/test_diff.sh` no new failures.
- Tier B (coordinator, before merge): one run of ProfileKeyboardSceneTests + ProfileIntentSceneTests on iPhone 17.
- Out of scope: editing the built-in prompts, more target languages, translating the source-language choice.
