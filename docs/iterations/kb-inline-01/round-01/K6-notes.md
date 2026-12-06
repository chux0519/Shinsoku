# K6 notes — privacy / store / review text for recording inside the keyboard

Tested on Shinsoku commit 30b90b1 (code unchanged since; this notes file is added after). Site PR: chux0519/potafree.net#11 (not deployed).

## Done
- Store metadata, all 10 locales (`docs/store/metadata/*.yaml`): promo first sentence, keyboard bullet, "Private by design" Full Access bullet, what's new. `docs/store/review-zh.md` regenerated.
- Review notes (`tool/asc_submit.py` NOTES): new "THE KEYBOARD (Full Access)" section modelled on Hisoyaka's: why Full Access (mic via hidden web view under the app's permission, network to the user's providers only while dictating, App Group + keychain group), on-device option, recovery journal caps, kill switch, how to test. 2.7k chars (<4000; a length guard was added). Key handling untouched.
- App: `keyboardStep3` reworded and new `keyboardFullAccessWhy` paragraph (shown on the keyboard setup page) in all 12 ARBs; pseudo-locale regenerated; gen-l10n output updated.
- `ShinsokuKeyboard/PrivacyInfo.xcprivacy`: no declaration changes (the developer collects nothing, no tracking); comment explains why. K4's journal may add a file-timestamp API reason; that is K4's to declare.
- Site: privacy sections 3/4/6, keyboard FAQ in 10 languages; effective date "December 6, 2026" (set at release).

## Verify
`python3 tool/store_metadata.py check`, `python3 tool/check_arb.py`, `python3 tool/i18n_native.py --check`, `python3 tool/review_lint.py`, `flutter analyze`, `tool/test_diff.sh` (no new failures).

## Open
- The ARB text and the review notes name the setting "Record inside the keyboard" (Settings › Keyboard); K5 must use that exact row name in every language (ARB wording: de "In der Tastatur aufnehmen", es "Grabar en el teclado", fr "Enregistrer dans le clavier", it "Registra nella tastiera", ja "キーボード内で録音", ko "키보드에서 녹음", pt-BR "Gravar no teclado", zh-Hans "在键盘内录音", zh-Hant "在鍵盤內錄音").
- Native keyboard strings (`tool/i18n/native.json`) untouched: keyboard UI strings belong to K5.
- Statements to re-check against the build: iOS on-device recognition is also the automatic offline path (K8); journal caps 30 min / 200 MB / 72 h (K4).
- Translations are mine (Sonnet) following the existing glossary; worth a native read before release.
- Store text goes live only with the release that ships K1–K5; do not upload before.

## Round 2 (coordinator review)
- Recovered card actions are now Insert / Copy / Discard (review notes). Without Full Access: tapping Record opens the app to record (review notes, site FAQ in 10 languages).

## K8-dependent sentences (drop these if K8 is no-go)
On-device iOS recognition and the "automatic offline path" appear only in these places:
1. `tool/asc_submit.py` NOTES: the "Alternatively, iOS on-device recognition (no network) ... automatic offline path." sentence under "THE KEYBOARD (Full Access)", point 2.
2. `docs/store/metadata/*.yaml` (10 locales), description, "Private by design": the clause "or recognition runs on the iPhone with no network" in the Full Access bullet (ja/ko: the parenthesis about recognition on the iPhone).
3. `mobile/lib/l10n/app_*.arb` (12 files), `keyboardFullAccessWhy`: "or recognition runs on this iPhone with no network" (ja/ko/zh: the parenthesis).
4. potafree.net#11, `src/data/shinsoku/*.ts` privacy section 4, item 2: the sentence starting "If you choose iOS on-device recognition (also used automatically when you are offline) ...", and in section 6 the clause "or recognized on your iPhone" (10 languages).
After removal, regenerate with `python3 tool/store_metadata.py review-zh`, `python3 tool/pseudo_arb.py`, `flutter gen-l10n`.
