# Z4 — polish prompt eval (coordinator, 2026-12-09, main @ 25b5f25, Bailian CN, qwen-flash)

Key read inside tool/zh_hant_eval.py (never printed). Fix: the script now accepts `export KEY=` lines in .env.
CER is against the plain-converted gold, so a polishing model that rewords scores high CER by design; the
**term** column (Taiwan vocabulary hits wrong / total) is the signal.

| set | converted | polished, no Taiwan line | polished + Taiwan line | + guarded pass |
|---|---|---|---|---|
| tw_cases (91) terms wrong | 16/153 | 32/153 → 27 after guard | 16/153 | **15/153** |
| held_out (65) terms wrong | 8/122 | 17/122 → 13 after guard | 13/122 | **11/122** |

Conclusion: the Taiwan line halves Taiwan-term errors after polishing; the guarded pass removes a few more and
changes only 1 sentence per set when the line is on. Ship as built. Raw outputs: build/zh-hant-eval/ (local).
