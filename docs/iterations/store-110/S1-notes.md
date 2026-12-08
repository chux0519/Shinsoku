# store-110 S1 — App Store screenshots for 1.1.0 (implementer notes)

Branch `store-shots-110`, based on main 5eceaab. Contact sheets (one per locale, light): `img/<locale>.jpg`.
Framed PNGs (not in git): `build/store/screenshots/<locale>/NN-<scene>.png` (1320×2868 RGB) + `index.html`.

## Lineup (7, every locale)

| NN | scene | en-US caption |
|---|---|---|
| 01 | keyboard-live | Dictate right in the keyboard |
| 02 | keyboard-tray | Switch profiles right in the keyboard |
| 03 | record-live | See your words as you speak |
| 04 | record-done | Clean text, ready to edit and insert |
| 05 | post-processing | Your provider, your model |
| 06 | profiles (Pro) | Profiles for every way you write |
| 07 | desktop (Pro) | Your iPhone as a mic for Mac or PC |

- The lineup is one list: `CAPTION_SCENES` in `tool/store_metadata.py`. Reorder or swap scenes there. `drafts` and
  `field-rules` are spare scenes (`SPARE_SCENES`): they keep their captions and still render, but are not uploaded.
- I kept **desktop** for slot 7, not field-rules: it is a different feature, while field-rules repeats the profile
  story of slots 2 and 6. To swap, replace `desktop` with `field-rules` in the list.
- en-US keyboard-tray: the proposed "Switch profiles without leaving it" is unclear on its own, and "…without
  leaving the keyboard" fails the +40 % headroom check. So I used "Switch profiles right in the keyboard", which
  mirrors slot 1.
- New captions in all 10 locales follow the glossary (profile = 模式 / プロファイル / 프로필 / Profil …,
  post-processing = 后处理 / 後処理 / 후처리). All captions fit (`store_frames.py --check`).

## Keyboard frames in every locale (how)

1. `tool/store_shots.sh` builds RenderChecks once (`RenderChecks/run.sh --build build/store/render-bin`).
2. Per locale, the Flutter store harness (`store_test.dart`) renders a neutral message compose screen. It is our
   own drawing: Cancel / New Message / send, a "To: example-team" chip, and the message with a caret. Below it is
   the iOS 26 keyboard container: an 18 pt lip, a 226 pt slot filled with the keyboard frame colour, and a 75 pt
   bar with globe and mic. Geometry is measured from an iPhone 17 simulator frame (kb-visual-01). The harness
   writes `keyboard-spec.json` with the locale's built-in profile names (from l10n, plus the custom email profile)
   and the live words.
3. `render` (the real `KeyboardViewController`, Mac Catalyst, `SHINSOKU_RENDER_LANG=<lang>`,
   `SHINSOKU_RENDER_STORE=<spec>`) draws `renderStoreScene("listening" | "tray")` at **440 × 226 pt @3x**. It hides
   the globe key, as on Face ID iPhones. Any truncated label fails the run.
4. `tool/store_keyboard.py` pastes it into the slot (sizes must match exactly) → `NN-keyboard-*-light.png`,
   1320×2868 like the other raws.

Deviation: the task said "iPhone 17 size 402 pt". I render at 440 pt, the width of the 6.9" canvas that all other
raws use, so the keyboard is pixel-exact and not scaled 1.09×. The keyboard height rule is the same (226 pt for
widths ≥ 400).

Simulator path (optional): `StoreSceneTests` is unchanged, apart from its doc comment. A frame copied to
`build/store/keyboard/<locale>-keyboard-live.png` (or `-keyboard-tray`) overrides the host render in
`store_frames.py`, and its status bar is redrawn clean. `KEYBOARD_LOCALES` is gone.

post-processing: Settings › Post-processing (Bailian (International)) with the model browser sheet open. The
model list holds the provider's real `qwen-*` ids (what users see by default; "Qwen" is already in the app's UI
and is never translated in the glossary), plus 2 hidden non-chat models, so "Show all models" appears. No other
provider names are shown.

## Checks (source: this branch, HEAD at the time of the PR)

- `build/venv-store/bin/python tool/store_frames.py --check` → ok (10 locales + pseudo-length).
- `tool/store_shots.sh` (all 10, light) → 7 images each. RenderChecks store: 0 truncated labels in every locale.
  0 CLIPPED.
- `build/venv-store/bin/python tool/store_frames.py` → 70 screenshots.
- `python3 tool/review_lint.py` → all ok. `python3 tool/store_metadata.py check` → ok. `review-zh.md` regenerated.
- `cd mobile && flutter analyze` → no issues. `tool/test_diff.sh` → no new failures.
- `RenderChecks/run.sh` without arguments (K5a/K5b scenes) still renders.

## For the coordinator

- Nothing has been uploaded to App Store Connect. No simulator was booted.
- Look at: the empty white space in the compose screen above the keyboard (realistic, but the keyboard is only
  about a third of the frame); `1000K context` for qwen-flash (the app's own formatting); the CJK keyboard
  glyphs come from Catalyst's system font (zh-Hant looked right).
- To reproduce: `python3 -m venv build/venv-store && build/venv-store/bin/pip install pillow`, then
  `tool/store_shots.sh && build/venv-store/bin/python tool/store_frames.py`.
