# Z3 — Chinese output setting, app + keyboard (implementation notes)

Part of #117. Branch `zh-hant-01-z3` (from Z2, now on main via #120).

## What
- **Setting:** `ProviderSettings.chineseOutput` ('' = As recognized (default), `hans`, `tw`, `hk`), stored with
  the provider settings (shared keychain group), read-only in the keyboard (`KeyboardProviderConfig.chineseOutput`).
  Additive: an install without the key behaves like 1.1.0 (state invariant Z2).
- **Settings UI:** Recognition › "Chinese output" row (after On this iPhone) → sheet with 4 choices + a note; saved
  with the Save button. `chinese_output_row.dart`. Strings in all 9 languages (+ zh / pt copies, pseudo).
- **App pipeline** (`transcription_service.dart`): live updates go through `ZhLiveMapper` (finished clauses
  only, committed only grows, Z1); the result is the mapper's final text; polish gets one prompt line
  (`prompt_lines.json`); after polish a guarded pass (Z3). On-device recognition uses zh-TW / zh-HK when chosen
  (`zhOnDeviceLocale`, fixture `ondevice_locale.json`).
- **Keyboard:** `ZhScriptBackend` decorator around both backends (same mapper, same fixtures, Z5); polish line in
  `PolishWire`; guarded pass on polish success; `OnDeviceSpeech.chineseOutputLocale`.
- **Docs:** state invariants group Z (Z1–Z5), review rule M22 (data only via the generator; never tune on held-out).
- **Z4 tool:** `tool/zh_hant_eval.py` (coordinator runs it; not run here). Python port of the converter, checked
  against `pipeline.json` before any request; reads BAILIAN_API_KEY / BAILIAN_API_BASE from .env inside the script,
  never prints them; model qwen-flash; `--no-line` baseline; reports CER / term errors for converted, polished,
  polished+guarded and how often the guarded pass changed something.

## Evidence (source = 0af7a56 + the notes commit)
| Check | Result |
|---|---|
| `flutter analyze`, `review_lint.py` | clean |
| `tool/test_diff.sh` | no new failures (0 known) |
| Swift checks | all pass: Client, DocumentId, Keychain, OnDevice, Recovery, Render [en], Resolver, Session, ZhScript (4,080 cases + 65 live sequences) |
| `gen_zh_hant.py --check` | clean |
| scene `--build-only` (Xcode 27.2) | TEST BUILD SUCCEEDED |
| Tier A renders | scene `chinese-output`: iphone / duo light+dark in en, pseudo, de, es, fr, it, ja, ko, pt-BR, zh-Hans, zh-Hant; iphone-text200 in en, pseudo, de, zh-Hant, ja — reviewed, no clipping (long German labels wrap) |

Renders: `build/ui-review/zh-hant-01/round-01/z3*/`.

## Open
- Gate flip: a clause shown converted stays converted if later text in the same recording turns out to be
  Japanese (kana); app and keyboard agree (both use the mapper's final text). Rare; documented, not handled.
- No acknowledgements screen in the app (OpenCC licence ships in `zh_hant/LICENSE`).
- Tier B (coordinator): keyboard live preview with Taiwan on a device / simulator.
