# Z2 — converter core (implementation notes)

Part of #117. Branch `zh-hant-01-z2`. No UI and no pipeline wiring (that is Z3); nothing calls the converter yet,
so the app's behaviour is unchanged.

## What
- **Held-out set first:** `mobile/test/fixtures/zh_hant/held_out.json`, 65 sentences (21 daily, 22 tech,
  22 email), committed alone (0ab5ad5) before anything was measured or tuned; it has not been used to tune.
- **Generator:** `tool/gen_zh_hant.py` (pinned OpenCC 1.4.2 from pip; `--check` fails when an output would
  change). Writes `mobile/assets/zh_hant/` and the fixtures `parity.json` (OpenCC's own output with our configs,
  2,136 cases: fixture sentences + 400 seeded random lines, variants tw/hk/hans) and `pipeline.json` (1,944 cases:
  full/guarded × tw/hk/hans incl. gate and edge cases, from the reference implementation in the generator).
- **Data:** `mobile/assets/zh_hant/*.tsv` (`key\tvalue`, first candidate, sorted by UTF-8 bytes), `st_only.txt` /
  `ts_only.txt` (guard characters), `LICENSE` (OpenCC Apache-2.0) + `NOTICE`. ~1.15 MB raw. Same folder is a Flutter
  asset (`pubspec.yaml`) and a folder reference in the keyboard target (`zh_hant` in Resources).
- **Variants:** tw = s2twp − 20 deny-list entries + 臺→台; hk = s2hk unchanged; hans = t2s without
  `TSCharactersExt` (it may output characters with no glyph).
- **Pipeline (both ports):** `full(text, target)`: Chinese gate on the whole text (Han present, no kana/hangul),
  then **clause by clause** (split at `，。！？；：、,.!?;:\n`): tw/hk: a clause with Traditional-only characters
  (on-device zh-TW output) → hans first; hans: converts only clauses with Traditional-only characters.
  `guarded(text, target)`: same split, converts only clauses with a wrong-script character. Clause-local by design
  so the live preview can convert finished clauses without ever rewriting them (L1; Z3 adds rule Z1); test
  "full() is clause-local".
- **Dart:** `mobile/lib/services/zh_script_converter.dart` (`ZhScriptConverter.load()` caches the resolved value,
  M13). **Swift:** `mobile/ios/ShinsokuKeyboard/ZhScriptConverter.swift` (`MappedDict`: memory-mapped file, offset
  index, binary search; `ZhScriptConverter.shared` lazy).

## Evidence (source = this branch at the commit that adds these notes)
| Check | Result |
|---|---|
| `flutter test test/services/zh_script_converter_test.dart` | 7/7: parity, pipeline, CER bars, guarded idempotent, gate, clause-local, issue words |
| `ZhScriptChecks/run.sh` (swiftc -O) | all 4,080 cases pass; **load 5.0 ms, footprint +0.88–0.94 MB** (bar ≤ 20 ms / +2 MB) |
| CER tw (Dart, gold with `accept`) | tw_cases 2.7 % (bar ≤ 3.0), **held-out 1.5 %** (bar ≤ 4.0; s2twp 1.9 %) |
| guarded pass on all 156 Taiwan golds | unchanged |
| `gen_zh_hant.py --check` | clean |
| `flutter analyze`, `review_lint.py` | clean |
| pbxproj | +8 lines by hand (the xcodeproj gem reordered whole sections; not used) |

Held-out misses (not tuned, recorded only): 幹洗 (乾洗), 出租車, 應用 (應用程式), 宕機, 文件 (檔案), 資訊 (訊息),
合同, 郵箱.

## Open
- The app has no acknowledgements screen; the licence ships in `zh_hant/LICENSE` in both bundles. A user-visible
  "Open-source licences" row would be a separate small unit.

## Checks at a15fe24
`flutter analyze` clean · `review_lint.py` clean · `tool/test_diff.sh`: no new failures · Swift checks all pass
(Client, DocumentId, Keychain, OnDevice, Recovery, Render [en], Resolver, Session, ZhScript) · scene
`--build-only` (Xcode 27.2) builds; `ShinsokuKeyboard.appex/zh_hant/` present in the built app.
