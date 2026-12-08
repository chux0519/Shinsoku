# zh-hant-01 — Traditional Chinese output (Taiwan first)

Issue #117. Research: [docs/research/zh-hant-01/traditional-chinese.md](../../research/zh-hant-01/traditional-chinese.md) (#118).
Approval: the user pre-approved this cycle (2026-12-08): coordinator self-approves the plan unless P0/irreversible,
then ships 1.1.1 (this + #116 Duo globe) to TestFlight and App Review.

## Decisions
- User: one **global** setting "Chinese output": As recognized (default, today's behaviour) · Simplified ·
  Traditional (Taiwan) · Traditional (Hong Kong). Taiwan first: Taiwan vocabulary is the acceptance bar.
- Coordinator: **台** (not 臺); variant **tw_safe** = OpenCC 1.4.2 s2twp minus the research deny list + 台 policy;
  Hong Kong = OpenCC s2hk (no tuning this round); ICU Hans-Hant not used; conversion gated to Chinese text.
- Order: raw transcript → (t2s if the recognizer returned Traditional) → full convert → polish with a Taiwan/HK line
  in the prompt → guarded pass (only clauses that still contain Simplified-only chars). Same in app and keyboard.
- Additive setting (default = no change): no migration; revertible.

## Units
| # | Unit | Model | Tier |
|---|---|---|---|
| Z2 | Converter core: generated TSV data (+NOTICE, Apache-2.0), Dart + Swift converters (keyboard: mmap), Chinese gate, guarded pass, shared fixtures (tw_cases + a NEW held-out set ≥ 60 sentences written before any tuning), parity tests Dart = Swift = OpenCC | Opus | A |
| Z3 | Setting + pipeline: Settings row (all languages), shared via keychain group like provider settings, app + keyboard pipelines, on-device recognition picks zh-TW / zh-HK locale when chosen (M16), polish prompt line, renders | Opus | A |
| Z4 | Prompt eval: script that runs the Taiwan prompt over the fixtures through the user's Bailian key (coordinator runs; key read inside the script) → CER before/after guarded pass | Sonnet | A |
| Z5 | Coordinator tier B: iPhone 17 + Duo scenes incl. a keyboard dictation scene with Traditional (Taiwan) chosen; TestFlight 1.1.1; submit | — | B/C |

## Acceptance
- tw_safe CER ≤ 3.0 % on tw_cases and ≤ 4.0 % on the held-out set; guarded pass idempotent on all Traditional
  fixtures; Japanese/English fixtures unchanged.
- Dart and Swift give byte-identical output on every fixture; keyboard memory +≤ 2 MB, load ≤ 20 ms (host check).
- Setting off (As recognized) = byte-identical to 1.1.0 behaviour (regression fixtures).
- Tier A: analyze, lint, test_diff, Swift checks, Settings renders (light/dark, iPhone/Duo, 200 %, all languages).
- Tier B: keyboard scene inserts Taiwan Traditional; app record shows it.
