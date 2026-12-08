# zh-hant-01 — Traditional Chinese output (Taiwan first)

Part of #117. User decisions so far: one **global** setting first (per-profile later); Taiwan and Hong Kong are
**separate** options; **Taiwan first**, and Taiwan vocabulary is the bar (软件→軟體, 视频→影片, 信息→資訊,
网络→網路, 打印→列印), not a character-by-character swap.

Research only: no app code changed, no simulator, no API key. Everything below was measured on this Mac
(macOS 27.2) on 2026-12-08 unless it is marked "docs".

## Recommendation (short)

1. **Converter: our own small OpenCC-compatible converter in Dart (app) and Swift (keyboard)**, both reading
   the same generated TSV data built from OpenCC 1.4.2 dictionaries (Apache-2.0). The variant to ship is
   **`tw_safe`**: OpenCC `s2twp` minus 20 Taiwan-phrase entries that rewrite words Taiwanese people really say,
   plus a 臺→台 policy. On our test sets it beats every other option (table below).
2. **Don't use ICU `Hans-Hant`** (CFStringTransform / `applyingTransform`): it is character-level, gets the
   one-to-many characters wrong (里/裡, 面/麵, 干/幹, 台/檯) and does no Taiwan vocabulary.
3. **Order in the pipeline:** convert the **raw transcript** fully (it is known to be Simplified, or is made
   Simplified first with `t2s`); give the polish model a Taiwan instruction; after polish run only a
   **guarded** pass (convert only clauses that still contain Simplified-only characters). A full `s2twp` pass
   over text that is already Traditional is **not** safe: it rewrites 腳本→指令碼, 數據→資料, 文件→檔案,
   台北→臺北.
4. **Gate on Chinese.** Conversion only runs on Chinese text: it corrupts Japanese (会議→會議).
5. **Recognition:** none of the providers gives Taiwan Traditional directly. Soniox and Bailian take a plain
   `zh` hint (docs); iOS `zh-TW` gives Traditional characters but naive ones with mainland vocabulary
   (理發, 頭發, 餅幹, 家裏, 軟件, 視頻). So the converter is needed in every path.

## 1. Recognition

| Engine | What it gives for Chinese | Evidence |
|---|---|---|
| Soniox (`stt-rt-v4`) | One language code `zh`; no script or region option. The docs say nothing about Traditional output. Expect Simplified output (needs one check with the review key, below). | docs: [supported languages](https://docs.soniox.com/stt/concepts/supported-languages) (only `zh`), [language restrictions](https://soniox.com/docs/stt/concepts/language-restrictions); the Pipecat integration says region variants are ignored ([pipecat](https://docs.pipecat.ai/api-reference/server/services/stt/soniox)). |
| Bailian Fun-ASR realtime | `language_hints` takes `zh` (only the first value is read); there is no Traditional / zh-TW option. Output is Simplified. Taiwan is not listed among its Mandarin accents. | docs: [Fun-ASR client events](https://www.alibabacloud.com/help/zh/model-studio/fun-asr-client-events), [improve ASR accuracy](https://docs.bailian.console.aliyun.com/zh/model-studio/improve-asr-accuracy), [fun-asr model info](https://www.alibabacloud.com/help/zh/model-studio/fun-asr). |
| iOS / macOS SpeechAnalyzer | `SpeechTranscriber.supportedLocales` and `DictationTranscriber.supportedLocales` have `zh-CN`, `zh-TW`, `zh-HK`, `yue-CN`; `zh-Hant-TW` maps to `zh-TW`. `zh-TW` output is **Traditional characters with naive mapping and mainland words** (sample below). | `scripts/locales.swift`, `scripts/tr.swift` (run here). |

**On-device downloads (M16).** On this Mac `zh-TW` and `zh-CN` are in `SpeechTranscriber.installedLocales`
(system-wide), but `AssetInventory.status(forModules:)` in a fresh process says `.supported` for `zh-TW`,
`zh-HK`, `yue-CN` and `zh-CN` alike — exactly the per-process behaviour rule M16 describes. `.supported` means
the app can reserve and download it like any other locale, so the current on-device flow (download in the app,
check `installedLocales` in the keyboard) works for `zh-TW` unchanged. `zh-HK`/`yue-CN` were not downloaded
(disk is tight); they are in the supported list, so the same flow applies.

**`zh-TW` sample** (macOS TTS voice Meijia reading Simplified text):

```
zh-TW: 我明天下午去理發 ，順便把頭發染一下 ，這個週末我想在家裏看視頻。
zh-TW: 請先下載最新版本的軟件網絡不穩定視頻一直在緩沖打印機沒有連接到電腦。
zh-TW: 後來我們在麵館吃了一碗牛肉麵冰箱裏還有一些幹麵條和餅幹。
```

Errors a Taiwan reader would see at once: 理發/頭發 (髮), 家裏/冰箱裏 (Taiwan writes 裡), 幹麵條/餅幹 (乾),
緩沖 (衝), plus 軟件/網絡/視頻/打印機. `s2twp` cannot fix this text directly (發 is already Traditional, so it
stays): it has to go back to Simplified first (`t2s`), then forward.

**Taiwan Mandarin accuracy (proxy).** No real Taiwan recordings and no API keys were used, so this is a proxy:
the 91 Taiwan gold sentences (Taiwan words, e.g. 計程車, 軟體) were read by the macOS Taiwan voice (Meijia) and
transcribed on-device with `zh-TW` and `zh-CN` (`scripts/asr_score.py`). Punctuation and spaces are ignored.

| Pipeline (on-device, TTS proxy) | CER vs Taiwan gold | term errors (of 153) |
|---|---|---|
| recognition only, compared in Simplified (script-neutral): `zh-TW` | 3.9% | — |
| recognition only, compared in Simplified (script-neutral): `zh-CN` | 4.3% | — |
| `zh-TW` raw | 7.8% | 39 |
| `zh-TW` → `s2twp` | 7.6% | 31 |
| `zh-TW` → `t2s` → `s2twp` | 4.9% | 13 |
| `zh-TW` → `t2s` → **`tw_safe`** | **3.7%** | **10** |
| `zh-CN` raw (Simplified) | 37.8% | 120 |
| `zh-CN` → `s2tw` | 4.4% | 17 |
| `zh-CN` → `s2twp` | 5.1% | 15 |
| `zh-CN` → **`tw_safe`** | 4.0% | 12 |

Takeaways: both locales hear Taiwan words (a speaker who says 軟體 gets 軟體/软体, not 软件), so for real Taiwan
speakers most of the work is the one-to-many characters, and plain `s2twp` *loses* to `s2tw` because its
phrase table rewrites words they said. `tw_safe` fixes that. `zh-TW` is slightly better than `zh-CN` on this
voice; for a Taiwan user use `zh-TW` on-device and normalise with `t2s` → `tw_safe`.

**Open (needs the coordinator, review key):** Soniox and Bailian accuracy on real Taiwan Mandarin and the
script they return, e.g. 10 recorded sentences from this test set; TTS is not real speech.

## 2. Conversion quality

Test set: `mobile/test/fixtures/zh_hant/tw_cases.json`, 91 sentences written for this research (34 daily chat,
31 tech, 26 email/work). Input is Simplified as a recognizer gives it; the gold is everyday Taiwan Traditional.
It covers the issue's words (软件, 视频, 信息, 网络, 打印) and the one-to-many characters 发/髮, 后/後,
干/乾/幹, 里/裡, 面/麵, 台/臺/檯, 冲/沖 and context cases (信息 as "message" → 訊息; 视频通话 → 視訊通話;
数据 as figures stays 數據; paper 文件 stays 文件). `terms` are the words that must appear; `accept` lists
allowed alternatives (臺 for 台, 周末 for 週末, near-synonyms).

`scripts/score.py` (OpenCC 1.4.2 via pip `opencc`; ICU via `scripts/icu.swift`):

| Method | char errors (CER) | term errors | sentences exact | unchanged on Taiwan gold |
|---|---|---|---|---|
| ICU `Hans-Hant` | 118 (10.1%) | 77/153 (50%) | 39/91 | 90/91 |
| OpenCC `s2t` | 130 (11.1%) | 83/153 | 36/91 | 81/91 |
| OpenCC `s2tw` | 107 (9.2%) | 66/153 | 47/91 | 86/91 |
| OpenCC `s2twp` | 35 (3.0%) | 15/153 (10%) | 73/91 | 80/91 |
| OpenCC `s2hk` | 127 (10.9%) | 83/153 | 37/91 | 86/91 |
| `tw_safe` (s2twp − deny list) | 31 (2.7%) | 16/153 | 77/91 | 86/91 |
| **`tw_safe` + 臺→台** | **31 (2.7%)** | **16/153** | **77/91** | **89/91** |
| guarded `tw_safe` (post-polish pass) | — | — | — | **91/91** |

By category (char / term errors): ICU tech 83/52, `s2twp` tech 17/6; email `s2twp` 9/4, `tw_safe` 4/2.

**What ICU gets wrong** (character level): 面館/牛肉面 (麵), 櫃子里/冰箱里 (裡), 讓他自己乾 (幹), 台燈 (檯), 一百裡外
(里 the unit!), and no vocabulary at all (軟件, 視頻, 網絡, 打印機, 信息, 服務器, 數據庫…).

**What `s2twp` still gets wrong** (18 of 91 sentences):
- vocabulary it lacks: 酸奶/土豆 (優格/馬鈴薯), 网上 (網路上), 邮箱 (信箱), 返回值 (回傳值), 文本框 (文字方塊),
  合同 (合約), 简历 (履歷), 后台 (背景);
- context: 发了信息 → 資訊 (should be 訊息), 这个数据…增长 → 資料 (figures: 數據), 两份文件 → 檔案 (paper: 文件);
- one wrong character: 冲个澡 → 衝 (沖);
- over-localisation (rewrites ordinary Taiwan words): 连接→連線, 点击→點選, 打开→開啟, 脚本→指令碼, 审核→稽核.

**`tw_safe`** removes the over-localisation. Deny list (20 `TWPhrases` entries, `scripts/make_tw_safe.py`):
- rule: an entry with several candidates whose key is itself a Taiwan candidate but not the first —
  壁紙 社區 菜單 循環 消息 粘貼 低級 實例 數據 打開 進程 高級 信號 代碼 對象 (e.g. 菜單→選單 is wrong at a
  restaurant, 對象→物件 is wrong for a partner, 循環→迴圈 is programming-only);
- manual: 腳本 連接 點擊 文件 審覈.

Caveat: the 5 manual entries were found **on this test set**, so its `tw_safe` numbers are partly tuned; the
rule-based 15 are not. The TTS set (different input: Taiwan words, recognizer errors) confirms the direction
(4.0% vs 5.1%). Unit 1 should add a held-out set before tuning further.

**臺 or 台.** OpenCC writes 臺 (Ministry of Education standard: 臺灣, 臺北, 舞臺); everyday Taiwan text, signs
and most apps write 台. The test set accepts both, so the CER does not change; 臺→台 makes the converter
leave more Taiwan text alone (89/91). → **Open decision for the user**, recommendation 台.

**Speed.** OpenCC: config load 2–4 ms, the whole set (1,156 chars) in 0.1 ms.

## 3. Shipping in the app and the keyboard

**Licence.** OpenCC code and dictionaries are Apache-2.0 ([BYVoid/OpenCC](https://github.com/BYVoid/OpenCC),
v1.4.2, active). Fine for a paid app: ship the generated data with the licence text and a NOTICE line
("contains data derived from OpenCC") in the acknowledgements.

**Packages.** Swift: `SwiftyOpenCC` (MIT) compiles the C++ OpenCC + marisa trie — a native C++ dependency in
the keyboard extension and a different code path from Dart. Dart: `opencc-dart` / `flutter_opencc_plus`
(Apache-2.0, ~0–6 stars, FFI or plugins). None gives "app and keyboard convert identically" for free.
→ **Write our own**: the algorithm is small. Prototypes (`scripts/ZhConverter.swift`, `scripts/Mapped.swift`,
`scripts/zh_converter.dart`, about 60–80 lines each):

1. normalise (CJK compatibility ideographs);
2. segment by longest match on the phrase dictionary;
3. per segment, each stage is an ordered list of dictionaries: the first dictionary with any prefix match wins
   (longest match inside it), else copy the character. Stages: ST phrases → ST chars; TW phrases → TW variant
   phrases → TW variant chars; 臺→台.

**Parity, measured:** Swift (both variants) and Dart give output **identical to OpenCC** (`tw_safe_tai`
config) on 3,364 lines: the 91 inputs, 91 golds, 182 on-device transcripts and 3,000 random mixes of
dictionary phrases and characters (`port/corpus.txt` generated by the research; 0 differences).

**Data format (shared):** plain UTF-8 TSV, `key\tvalue`, first candidate only, one file per dictionary,
sorted by key bytes (`LC_ALL=C sort`). Generated by a script from pinned OpenCC dictionaries + the deny list +
the 臺 policy; app asset and keyboard resource are the same files.

| File | entries | bytes |
|---|---|---|
| `st_phrases.tsv` (STPhrases ∪ generated regional) | 49,792 | 1,020,654 |
| `st_chars.tsv` | 4,012 | 33,591 |
| `tw_phrases.tsv` (TWPhrases − deny list) | 798 | 18,751 |
| `twv_phrases.tsv`, `tw_chars.tsv`, `norm.tsv`, `tai.tsv` | 1,056 | ~9,500 |
| **total** | | **~1.08 MB raw, 0.47 MB gzip** (in the IPA, per target) |

**Keyboard memory and load time** (macOS, release build, `phys_footprint`):

| Swift variant | load | footprint added | convert 51k chars |
|---|---|---|---|
| `[String: String]` dictionaries | 52 ms | **+11.3 MB** | 231 ms |
| **memory-mapped sorted TSV + offset index + binary search** | **4 ms** | **+0.8 MB** | 225 ms |

The keyboard runs under a tight memory limit, so use the mapped variant there (mapped clean pages are not in
the footprint; the index is ~56k `Int32`, ~220 KB). Load lazily on the first Chinese conversion. A dictation is a few
hundred characters: well under 5 ms. Dart in the app can use plain maps (load 28 ms in the JIT; measure again
in a release build in Unit 1).

**Fixtures** (like `polish.json`): `zh_hant/tw_cases.json` (quality, with reference outputs `opencc_s2twp`
and `tw_safe` to catch drift) plus, in Unit 1, a parity file `zh_hant/parity.json` (input → expected output,
generated by OpenCC) that both `flutter test` and the Swift tests must pass exactly.

## 4. Polish prompt and order

Today the system prompt is `"$intent\nReturn only the final text."` (`polish_provider.dart:267`, same in
`ProviderWire.swift`). Proposal when the setting is Taiwan:

```
<intent>
Write Chinese in Traditional Chinese as used in Taiwan (台灣繁體中文與台灣用語), for example 軟體, 影片, 資訊, 網路, 列印, 檔案.
Leave other languages as they are.
Return only the final text.
```

- Examples matter: models know "Traditional" as a script but default to mainland words in it (軟件, 視頻).
- Give the model **already converted** input (step 1 below): it then mostly keeps the Taiwan text and only
  cleans it; this is also why the guarded pass after it rarely has work to do.
- Not tested here (no keys). Unit 3: run the 91 inputs through the review polish model, score with
  `score.py` before and after the guarded pass, on the default model and one OpenAI-compatible model.

**Order (Taiwan setting, Chinese text):**

1. Recognizer text → if it came from on-device `zh-TW` (or any Traditional source), `t2s` first →
   **`tw_safe` full conversion**. This is what the live preview shows and what "raw" inserts.
2. Polish with the Taiwan instruction (input is the converted text).
3. **Guarded `tw_safe`**: convert only the clauses (split at punctuation) that still contain a Simplified-only
   character (3,809 such characters: keys of `STCharacters` that do not map to themselves). Idempotent on all
   91 golds; catches a model that slipped into Simplified (`這個軟體的界面很简洁，我把视频上傳到網站了。` →
   `這個軟體的介面很簡潔，我把影片上傳到網站了。`). It does not touch 屏幕/信息 written with shared characters —
   that is the prompt's job.

Answers to the question in the task: prompt first, deterministic conversion last — but the last pass must be
the guarded one, because a full `s2twp` over Traditional text is not idempotent (80/91 unchanged; it rewrites
台北→臺北, 腳本→指令碼, 數據→資料, 文件→檔案, 游標→遊標).

**Gating.** Run conversion only when the text is Chinese: profile language `zh`, or a translation profile whose
target is Chinese; Soniox tokens carry a language tag when language identification is on; as a fallback skip
text with kana or hangul. Never on Japanese (会議 → 會議 measured).

## 5. Units (rough plan)

| Unit | Scope | Evidence | Model |
|---|---|---|---|
| **Z2 converter core** | `tool/gen_zh_hant.py` (pinned OpenCC 1.4.2 dicts → TSV, deny list, 臺 policy); Dart `ZhHantConverter` (app) + Swift mapped converter (keyboard); `zh_hant/parity.json` + `tw_cases.json` tests on both sides; licence/NOTICE; a held-out sentence set. No UI. | tier A: `flutter test`, Swift unit tests, memory/load numbers from a keyboard test. | Opus (keyboard memory) |
| **Z3 setting + pipeline** | Global setting "Chinese output: Simplified / Traditional (Taiwan)" (HK placeholder hidden); live preview, raw insert, polish prompt line, guarded pass; Chinese gating; on-device locale `zh-TW` for Taiwan; shared config to the keyboard. State invariant: one transcript segment is converted exactly once; preview and inserted text match. | tier A goldens; tier B once in the keyboard (live preview, insert). | Opus |
| **Z4 prompt eval** | Coordinator runs the test set through the review polish model and Soniox/Bailian on ~10 real recordings; tune prompt; store results. | numbers in the round STATE. | coordinator |
| later | Hong Kong (`s2hk` + HK phrases, its own deny list and test set); per-profile setting. | | |

**Open decisions for the user**
1. 台 or 臺 in output (recommend 台, everyday Taiwan usage).
2. Accept the deny-list approach (`tw_safe`) instead of plain OpenCC `s2twp`.
3. The setting's place: one global switch now, as decided; label wording for the setting.

## Reproduce

Scratch layout used: `/tmp/zh-hant-z1` with a venv (`pip install opencc` → 1.4.2), dictionaries dumped with
the bundled `opencc_dict -f ocd2 -t text`. Scripts in `scripts/`: `make_tw_safe.py` (configs + TSV),
`score.py` (text set), `icu.swift` (ICU outputs), `locales.swift` / `tr.swift` (SpeechAnalyzer locales and
transcription of `say -v Meijia` audio), `asr_score.py` (TTS proxy), `ZhConverter.swift` / `Mapped.swift` +
`main.swift` and `zh_converter.dart` (ports, parity and memory). Audio and corpora are not committed.
