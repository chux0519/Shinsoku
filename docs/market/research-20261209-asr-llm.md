# Shinsoku hosted pipeline: streaming ASR + cleanup LLM prices (research 2026-12-09)

Follow-up to `docs/market/research-20261209-hosted.md`. All pages seen **2026-12-09**.
**[V]** vendor page, **[3P]** third-party only, **[U]** unverified or conflicting.
Most CJK accuracy data is published by vendors (often competitors). Treat it as a hint and test on our own audio.

## Q1. Realtime streaming ASR

### List prices per audio hour (pay-as-you-go, lowest self-serve tier)

| Provider / model | $/h streaming | Billing | Volume | zh / ja / ko streaming | Client temp token | Src |
|---|---|---|---|---|---|---|
| **Soniox** stt-rt | **$0.12** | token-based (≈30k audio tok/h at $2/1M + text $4/1M); granularity not stated | enterprise by contract only | 60+ langs, auto-detect, mid-sentence switching (vendor) | **yes**, single-use, TTL 1–3600 s, `client_reference_id` | [V] soniox.com/pricing |
| ElevenLabs Scribe v3 Live / v2 Realtime | **$0.22** (+$0.05 keyterms) | per hour; plan includes hours | included hours rise with plan | yes (Scribe 90+ langs) [U: list not re-read] | **yes**, single-use `sutkn_`, 15 min, one socket | [V] elevenlabs.io/pricing/api ; elevenlabs.io/docs/.../client-side-streaming |
| Deepgram Nova-3 mono | $0.288 (Growth $0.252) | **per second**, no rounding | Growth plan | zh/zh-TW/ja/ko mono since 2025-11 / 2026-03 | **yes**, `/v1/auth/grant` JWT, TTL ≤3600 s; open socket outlives the token | [V] deepgram.com/pricing ; [V] developers.deepgram.com/changelog/2026/3/31 |
| Deepgram Nova-3 multi | $0.348 (Growth $0.30) | per second | Growth | `multi` + `language_hint`: docs now list zh/ja/ko; Aug 2026 community said zh/ko not in multi [U] | yes | [V] deepgram.com/pricing ; [3P] community.livekit.io |
| Deepgram Flux multi | $0.468 | per second | Growth $0.408 | Flux = voice-agent model | yes | [V] |
| AssemblyAI STT-3.7-Realtime | $0.30 | **WebSocket session time** (idle counts) | contact sales | 32 langs incl. Mandarin, Cantonese, ja, ko; native code-switching | **yes**, temp token (multi-session until expiry) | [V] assemblyai.com/pricing ; [V] blog multilingual |
| (old) AssemblyAI Universal-Streaming | $0.15 | session time | — | marked "replaced" | — | [V] |
| Fun-ASR realtime (Alibaba intl, Singapore) | $0.324 | per second | 10 h free / 90 d | zh strong (vendor), ja/ko [U] | **no** STS-style key found; relay or expose key [U] | [V] alibabacloud.com/help/en/model-studio/model-pricing |
| qwen3-asr-flash-realtime (intl) | $0.324 | per second | 10 h free | multi | no [U] | [V] same |
| Speechmatics Melia 1 (multilingual) | $0.40 | credits | up to 25% off yearly; 33% off if model-training opt-in | 55+ langs; only Melia/Oak do code-switching | **yes**, `type=rt` JWT, `?jwt=` | [V] speechmatics.com/pricing ; docs.speechmatics.com/get-started/authentication |
| Speechmatics Standard / Enhanced | $0.45 / $0.80 | | | single-language | yes | [V] |
| Gladia Solaria-3 | €0.38 → €0.26 at 10k h/mo | per hour | automatic tiers | 100+ langs (vendor) [U] | **yes**, `POST /v2/live` returns a tokenised wss URL | [V] gladia.io/pricing ; docs.gladia.io/api-reference/v2/live/init |
| Mistral Voxtral Mini Transcribe Realtime 3 | $0.48 (older Realtime $0.36) | per minute | — | [U] | [U] | [3P] fourweekmba.com, eesel.ai (launched 2026-10-20) |
| Gemini 3.5 Transcribe Live | ≈$0.54 (≈$0.009/min blended) | tokens | — | yes [U] | Live API ephemeral tokens [U] | [V] aistudio.google.com/docs/pricing |
| OpenAI gpt-live-transcribe / gpt-realtime-whisper | $1.02 ($0.017/min) | per minute | — | `languages` hints | **yes**, `/v1/realtime/client_secrets` | [V] developers.openai.com/api/docs/pricing |
| OpenAI gpt-4o-mini-transcribe (in realtime session) | ≈$0.18 (est. $0.003/min, token-billed) | tokens | — | yes | yes | [V] same (estimate is OpenAI's) |
| Google Chirp 3 streaming (STT V2) | $0.96 ($0.016/min), $0.004/min only >2M min/mo | **15-s rounding** reported | tiers | yes | no native ephemeral key; service account / OAuth [U] | [3P] costbench.com, convertaudiototext.com (vendor page did not render) |
| Azure Speech real-time | $1.00 (commit 2k h → ≈$0.80) | per second | commitment tiers | yes | 10-min auth token via issueToken [U, not re-read] | [3P] apio.sh, transcribebee.com (vendor page shows "$-") |

**Answer:** Soniox is still the cheapest credible realtime option by a wide margin: about 1.8x below
ElevenLabs ($0.22), 2.4x below the cheapest Deepgram tier, 2.5x below AssemblyAI, and 2.7x below Fun-ASR intl.
The only lower number is OpenAI's gpt-4o-mini-transcribe *estimate* ($0.18/h, token-billed). Its realtime
partials are weaker than dedicated streaming models [U].

### Accuracy evidence (no truly independent CJK streaming benchmark found)

| Source (who publishes) | What | Soniox | Others |
|---|---|---|---|
| AssemblyAI benchmarks, realtime, data to 2026-11-20 [3P, competitor] | FLEURS multilingual mean (CER for ja/zh/ko) | 6.9 (ja 3.9, zh 5.6, ko 2.4) | Google 6.0, ElevenLabs 6.8, OpenAI 11.8, Deepgram 12.5 |
| Same page, second table (likely harder / diarization set) [3P] | mean | 8.4 (ja 15.1, zh 12.1, ko 6.5) | not extracted |
| AssemblyAI pooled streaming leaderboard 2026-08→11 [3P] | WER/CER pooled | Soniox RT v6 2.49% | AAI U3.6 Pro 1.36, Scribe v3 Live 2.07, Scribe v2 RT 2.45, Nova-3 4.15, Flux 4.84 |
| Speko code-switching benchmark (~Aug 2026) [3P] | Mandarin-English (ASCEND), mixed error / coverage | stt-rt-v5 11.8%, 88% coverage | AssemblyAI 9.8% full coverage; Scribe v2 RT 75% (fails) |
| CoSE-E paper (arXiv 2609.35645) [3P] | zh/en code-switch, CER | not tested | Scribe-v2 .031, AssemblyAI .046 |
| Artificial Analysis AA-WER Streaming, 2026-06-01 [3P, independent] | English sets | 11.9% (worst of list), cheapest $2/1k min | Scribe v2 RT 3.64%, Nova-3 ~6.7%, Flux 7.36% |
| Coval, 2026-09/10 [3P] | English | RT v5 4.8% | AAI 2.2, Scribe v2 RT 4.3, Nova-3 5.2 |
| Soniox self-reported [V] | en 6.5% WER, zh 6.6% | — | — |

URLs: assemblyai.com/benchmarks ; benchmarks.speko.ai/blog/code-switching-stt-benchmark/ ; arxiv.org/pdf/2609.35645 ;
artificialanalysis.ai/articles/new-streaming-speech-to-text-benchmark-aa-wer-streaming ; coval.ai/blog/best-speech-to-text-providers-in-2026-... ; soniox.com/docs/stt/models

Reading:
- For **zh/ja/ko** Soniox is in the top group: about level with ElevenLabs, slightly behind Google Chirp. It is
  clearly ahead of Deepgram and OpenAI.
- For **zh/en code-switching**, Soniox works (88% coverage). AssemblyAI is better, ElevenLabs realtime fails.
- **Taiwan Mandarin**: no benchmark found anywhere [U]. Only Deepgram lists zh-TW/zh-Hant explicitly. With the
  others, Traditional output may need OpenCC or an LLM step. This is our own test item.
- **English** is Soniox's weak spot in Artificial Analysis's independent test (11.9% vs 3.6–7%). Coval's result is
  milder (4.8% vs 2.2–5.2%).
- **Runner-up by price/quality:** ElevenLabs Scribe v3 Live ($0.22). It has single-use client tokens, but it is weak on
  code-switching.
- **Quality pick:** AssemblyAI STT-3.7 ($0.30). Note that it bills session time, so close sockets promptly.

## Q2. Post-processing LLM (700 in / 100 out per request, non-thinking)

Cost per 1,000 requests = 0.7 × input $/1M + 0.1 × output $/1M (no caching).

| Model (region) | In / out $/1M | Cached in | **$ / 1k req** | Notes | Src |
|---|---|---|---|---|---|
| qwen3.7-flash Global (US/EU/HK/JP) | 0.028 / 0.110 | 20% (implicit, ≥1024 tok) | **0.031** | **thinking ON by default**: set `enable_thinking:false`. One HK doc says `false` can fail on some models [U] | [V] model-pricing, context-cache |
| qwen3.7-flash Singapore / US | 0.03 / 0.13 | 20% | 0.034 | ≤32K input tier | [V] |
| qwen-flash Global (US Virginia, Frankfurt) | 0.022 / 0.216 | 20% | 0.037 | non-thinking by default (Qwen3 generation) [U] | [V] |
| Ministral 3B | 0.04 / 0.04 | — | 0.032 | weak at CJK [U]; old price | [3P] startuplaunchpage.com |
| **qwen-flash Singapore / US** (current default) | 0.05 / 0.40 | 20% | **0.075** | 600 RPM / 5M TPM per account | [V] |
| gpt-5-nano | 0.05 / 0.40 | 0.005 | 0.075 | reasoning model: use `reasoning_effort:minimal`, which adds latency [U] | [V] developers.openai.com/api/docs/pricing |
| Groq gpt-oss-20b | 0.075 / 0.30 | 50% | 0.083 | ~1,000 tok/s; reasoning model; llama-3.1-8b moved to enterprise-only 2026-08 | [3P] cloudzero.com, spheron.network |
| qwen3.5-flash SG / EU | 0.10 / 0.40 | explicit only | 0.110 | | [V] |
| Gemini 2.5 Flash-Lite | 0.10 / 0.40 | 0.01 | 0.110 | **closed to new projects since 2026-09-18**; retired on Vertex 2026-10-20 | [V] aistudio pricing ; [3P] layer3labs.io |
| qwen3.8-flash Global / Intl | 0.113 / 0.382 ; 0.15 / 0.47 | console | 0.117 / 0.152 | newest Qwen flash | [V] |
| qwen-mt-lite SG (Global) | 0.12 / 0.36 (0.086 / 0.229) | — | 0.120 (0.083) | translation-only, no free-form cleanup | [V] |
| qwen-mt-flash SG (Global) | 0.16 / 0.49 (0.101 / 0.28) | — | 0.161 (0.099) | | [V] |
| DeepSeek `deepseek-flash` | off-peak 0.15 / 0.60; peak 0.30 / 1.20 | 0.003–0.006 | 0.165 off / 0.33 peak | thinking default; China-hosted (data residency) | [V] api-docs.deepseek.com |
| gpt-4o-mini | 0.15 / 0.60 | 0.075 | 0.165 | non-reasoning, predictable latency | [V] |
| Mistral Small 4 | 0.15 / 0.60 | 10% | 0.165 | EU-hosted | [3P] startuplaunchpage.com ; [V] mistral.ai/pricing (caching 90% off) |
| gpt-5.4-nano | 0.20 / 1.25 | 0.02 | 0.265 | | [V] |
| Cerebras gpt-oss-120b | 0.35 / 0.75 | — | 0.320 | ~3,000 tok/s | [3P] activepieces.com, tickerr.ai |
| Gemini 3.1 Flash-Lite | 0.25 / 1.50 | 0.025 | 0.325 | AA TTFT ≈ 5.5–6 s (includes thinking) | [V] ; [3P] artificialanalysis.ai |
| Gemini 3.5 Flash-Lite | 0.30 / 2.50 | 0.03 | 0.460 | current Google default for new projects | [V] |
| OpenRouter | provider list price | provider | +5.5% on credit purchase | adds a hop; useful as a fallback | [3P] getcostiq.com and others |

**Context caching:**
- It is mostly moot for us. Our ~600-token system prompt is **below the 1,024-token minimum** for Qwen implicit
  cache [V], and OpenAI's minimum is also 1,024 [U, not re-read]. A cache would only start working if the glossary
  grows past ~1k tokens.
- Even then, the saving is ≤ $0.03 per 1k requests on qwen-flash. DeepSeek caches short prefixes [U] but stays
  more expensive.

**Latency:**
- No vendor or independent TTFT figure was found for qwen-flash or qwen3.7-flash [U].
- Artificial Analysis measures TTFT on long prompts, and its Gemini Flash-Lite 5–6 s includes thinking. It is not
  representative of 700-token non-thinking calls.
- Measure it ourselves: p50/p95 TTFT and total time from Tokyo, Taipei and US clients to Singapore vs Global
  endpoints.
- Groq and Cerebras are fastest on throughput, but at 100 output tokens network RTT dominates.

**Regions:**
- Alibaba intl offers Singapore, US Virginia, Frankfurt, Hong Kong and Tokyo. "Global" deployment prices are the
  lowest and exist in US/EU/HK/JP.
- qwen-flash Global is listed only under US and Frankfurt. In HK and Tokyo, only 3.6/3.7/3.8-flash are listed as
  Global.
- qwen-turbo is gone from the intl page. Use qwen-flash.

**Is qwen-flash still a good default?**
- **Yes on price.** Alternatives within 2x either have a reasoning-by-default catch (gpt-5-nano, gpt-oss-20b,
  DeepSeek, qwen3.7-flash) or are closed to new projects (Gemini 2.5 Flash-Lite).
- **Switching to the Global endpoint** (US/Frankfurt) halves the cost: $0.037 vs $0.075 per 1k requests.
- **qwen3.7-flash** is about 2.4x cheaper than SG qwen-flash, and its 2026-07 snapshot is newer and probably better
  at CJK [U]. That holds only if `enable_thinking:false` works reliably. Test it.
- **At 20 requests/1,000 words**, every option except Gemini 3.5 Flash-Lite costs ≤ $0.009 per 1,000 words, while
  Soniox ASR costs $0.019. The LLM choice should be made on **latency and CJK quality**, not price.
- **Translation:** qwen-mt-flash/lite are cheap, but they translate only. Keeping cleanup and translation in one
  qwen-flash/3.7-flash call saves a round trip.

## Recommendation
1. **ASR: keep Soniox realtime as the default for all languages**, using temp keys. It is cheapest and in the top
   tier for zh/ja/ko.
   - Replace the "Fun-ASR for Chinese" fallback with a tester A/B on Taiwan Mandarin and zh/en code-switching.
   - If Soniox loses, try **AssemblyAI STT-3.7 ($0.30)** first, not Fun-ASR ($0.324). AssemblyAI has client tokens
     and the better code-switching score; Fun-ASR has no client token.
   - Watch English accuracy (AA 11.9%). ElevenLabs ($0.22) is the English fallback.
2. **LLM:** use qwen-flash or **qwen3.7-flash on the cheapest region with good RTT**, with thinking off.
   - Benchmark TTFT from TW/JP/KR against gpt-4o-mini ($0.165/1k req, non-reasoning, stable latency) as the fallback.
   - Skip DeepSeek (thinking default, peak pricing, China hosting) and Gemini 2.5 Flash-Lite (closed to new
     projects).
3. Cost model unchanged: **≈ $0.020 per 1,000 words**, with ASR ≈ 93% of it.
