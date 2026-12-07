# polish-01 P1 — implementation notes (2026-12-07)

Branch `polish-01-p1` from `kb-inline-01-int` (rebased on b4e86f3, V2 merged). Part of #92.

## What changed
- **Settings model (Dart, `provider_settings.dart`)**: `polishPreset`, `polishApiBase`, `polishApiKey`, `polishModel`
  stored as `provider_settings.*` in the shared keychain group (K2). Empty = not set yet → the pre-polish-01 values:
  preset from `bailianApiBase` (`dashscope-intl` → Bailian intl, else Bailian CN), base = `bailianApiBase`,
  model = `bailianTextModel`. With a Bailian preset and no own key the recognition key is used ("same as
  recognition"); other presets never get the recognition key. No write at upgrade: an upgraded install reads the
  same effective values in the app and the keyboard (fixture `polish_rules.json` → `migration`).
- **Rules + client (`polish_provider.dart`)**: preset table (Bailian CN/intl, DeepSeek, Moonshot CN/intl,
  SiliconFlow, OpenRouter, OpenAI, Groq, Custom) with quirks (Bailian `enable_thinking:false`; `temperature:0`
  except DeepSeek and reasoning ids); base normalisation (trim, trailing `/`, pasted `/chat/completions` or
  `/models`); base issues (`invalid`, `insecure` plain http to a public host, `no_version`, `local_network`);
  error parser for `{error:{message}}`, `{error:"…"}` and top-level `{code,message}`; kinds `modelUnavailable`
  (404 with a JSON body, `model_not_found`, 400/422 naming "model"), `keyRejected` (401/403), `other`;
  `runPolish` retries once without an optional field a 400/422 names. Unknown preset ids = Custom.
- **App**: `_postProcess` uses `runPolish`; failures throw `PolishFailure` (text kept by `_finishFailed`, L2);
  `describeFailure` → "Model “X” is no longer available. Choose another in Settings." (9 languages) or the
  key-invalid text. Model-unavailable writes the flag via `flagPolishModelUnavailable`. Saving a different model
  clears the flag. Settings' existing model field now edits `polishModel` (P2 replaces the UI).
- **Keyboard**: `PolishWire` (in `KeyboardProviderConfig.swift`, so every check target that compiles the config
  has it, no new Xcode file) mirrors presets/quirks/base rules; `ProviderWire.polishRequest/parse*` mirror the
  Dart parser; `PolishClient` retries once, refuses a LAN base without a request (`unavailableInKeyboard`);
  `ProviderDictationBackend` writes `provider_settings.polishModelUnavailable` through
  `KeychainKeys.writeModelUnavailable` (pinned group, never a key; accessible-when-unlocked like
  flutter_secure_storage). The controller keeps `lastPolishError`; the VC (separate last commit) shows
  "Model unavailable — change it in Shinsoku" / "Local server not available in the keyboard · as said".
- **Runner**: `NSAllowsLocalNetworking` (plain http only to LAN hosts, for Ollama etc.); the local-network prompt
  text now mentions the post-processing server (all languages).
- Invariant **KB8** added (state_invariants.md).

## Checks run (source = HEAD of this branch at the PR)
- `flutter analyze`: no issues. `python3 tool/review_lint.py`: all ok. `tool/test_diff.sh`: no new failures.
- Dart: `provider_fixtures_test.dart` (15 polish cases incl. retry, 404, top-level error), `polish_provider_test.dart`.
- Swift (host): ClientChecks, KeychainChecks, SessionChecks, Resolver, Recovery, OnDevice, DocumentId, Render: all pass.
- `xcodebuild -target ShinsokuKeyboard -sdk iphonesimulator` (no simulator booted): build succeeded;
  `check_xcstrings.py --stringsdata` on its output: 0 problems.

## Not verified / for the coordinator
- The keyboard writing the flag item and the app reading it back (real keychain; tier B). If flutter_secure_storage's
  read query needs attributes I did not set, the app would not see the flag (polishing itself is unaffected).
- Preset default models (`kimi-latest`, `Qwen/Qwen3-8B`, `openai/gpt-4o-mini`, `gpt-4o-mini`,
  `llama-3.1-8b-instant`, `deepseek-chat`) are from memory, unverified; the P2 Browse sheet makes them editable.
- Reasoning-id detection is a heuristic (o-series, gpt-5, reasoner, thinking, r1); the retry covers misses.
- The status shows only on auto insert; with review (auto insert off) the review status stays as before.
- Not done (decided out of P1): remembering a dropped field per (provider, model); region-specific 401 text.
