# Shinsoku hosted service: pricing, limits, cost (research 2026-12-09)

Builds on `docs/market/research-20261119.md`. Every number below was seen on **2026-12-09** unless marked.
**[V]** = read on the vendor's or Apple's own page. **[3P]** = third-party page only (often a competitor's blog).
**[U]** = unverified, or sources conflict.

## 0. Corrections to the Nov research
- **Fun-ASR realtime (international/Singapore) is $0.00009/s = $0.324/h**, not ~$0.17/h. The $0.17/h figure is the
  **Beijing** region price ($0.000047/s). Beijing is not an option for us. Hosted Chinese ASR therefore costs about
  2.7x Soniox. [V] https://www.alibabacloud.com/help/en/model-studio/model-pricing
- Wispr Flow's free tier on iPhone is **1,000 words/week**, not the desktop 2,000. Typeless cut its free tier from
  8,000 to **2,000 words/week** on 2026-09-22 (details in §1).

## 1. Competitors' hosted offers

| Product | Meter | Free tier | Paid (USD) | Trial | Account | iOS sales |
|---|---|---|---|---|---|---|
| Wispr Flow | words/week | iPhone **1,000 words/wk**, desktop 2,000 (5,000 hard cap), reset Sunday [3P, consistent across sources]. Official page only says "Limited" [V] | Pro $15/mo, $12/mo yearly ($144) [V]. App Store US: $15.00/mo, $143.99/yr, **weekly $4.49**, student $7.49/mo or $72/yr [3P, listing] | none listed [V]; free for students [V] | **Required**: the keyboard will not dictate when signed out; Google/Apple/Microsoft/email sign-in [3P quoting Wispr docs] | IAP auto-renew subscriptions + web |
| Typeless | words/week | **2,000 words/wk** since 2026-09-22 (was 8,000; 4,000 earlier in 2026) per an in-app notice [3P]. TW articles still say 8,000 [U] | Pro $30/mo, $12/mo yearly ($144); Ultra $200/mo [V]. IAP: $30.00, $143.99, $60.00 [3P] | 30-day Pro trial earlier in 2026, no longer listed [3P] | Effectively required (Google/Apple/email) [3P] [U] | IAP + web |
| Willow | words + "Scribe" uses | Basic: unlimited on the weaker "Frontier Mini" model, 20 Scribe uses/wk, word limit not stated [V] | Pro $15/mo, $12 yearly; Business $35/$28 [V] | "free, no card" [V] | Yes [U] | App Store app [V] |
| Aqua Voice | words (lifetime) | **2,000 words total** + 3 meetings [V] | Pro $12/mo, $10 yearly; Max $24/$19 [V]; student 70% off [V] | Free plan only [V] | Yes [U] | App Store app [V] |
| Superwhisper | words (trial) | Local Whisper unlimited; **3,000 words** of Pro features [V] | $8.49/mo, $84.99/yr, lifetime $249.99 [3P, consistent; vendor page garbled] | 3,000 words [V]; 14-day refund [V] | Yes for Pro [U] | IAP + web |
| Spokenly | none (BYOK free) | Free on-device + BYOK, no account [V] | Local+ $39 one-time; Pro (hosted, no key) $12/mo yearly = $144/yr [V] | — | Pro: same email on all devices [V] | Web + App Store (Apple refunds IAP) [V] |
| VoiceInk | — | iOS app free in beta, price later not stated [3P] | Mac $25/39/49 or $29/49/69 [3P, conflicting] | 7 days (Mac) | No | BYOK only, no hosted plan [3P] |

Regional App Store prices:
- Wispr Flow (JP store) [V]: Pro ¥1,200/mo, ¥11,500/yr, weekly ¥700, student ¥600/mo or ¥5,780/yr.
  https://apps.apple.com/jp/app/wispr-flow-ai-voice-keyboard/id6497229487
- Typeless Pro monthly [3P, no date]: US $30, JP ¥5,000, TW NT$990, KR ₩44,000, HK HK$228, DE/FR €35.
  https://aisubprice.com/apps/6749257650/

Local apps:
- Japan: Simeji (Baidu Japan; free keyboard with AI voice input, 75M downloads, AI quota not stated) [3P];
  ONIVO (Sigma Design, released 2026-09-30, on-device Whisper + Gemma 4, price not found) [3P]. Japanese comparison
  articles list only Typeless, Wispr, Aqua and Superwhisper; Wispr is the only one with a JPY web price
  (¥1,200/mo, ¥960/mo yearly) [3P].
- Taiwan: Typeless dominates reviews (TW store: 4.7 from 971 ratings, added a Zhuyin keyboard) [3P].
- Korea: no local AI voice keyboard with a clear market lead found. VoiceIt (60+ languages) exists, price unknown [U].

Pattern:
- Every leader is about **$144/yr** ($12/mo yearly). Monthly runs $12–30.
- Free tiers have shrunk to about **1,000–2,000 words/week**, metered in words. Everyone requires an account.
- iOS sales go through IAP auto-renewing subscriptions. Wispr also sells a weekly plan.

Sources:
- https://wisprflow.ai/pricing , https://www.typeless.com/pricing , https://willowvoice.com/pricing ,
  https://aquavoice.com/pricing , https://superwhisper.com/pricing , https://spokenly.app/pricing [V]
- https://www.getvoibe.com/resources/typeless-pricing/ (updated 2026-11-25) ,
  https://max-productive.ai/blog/wispr-flow-pricing/ , https://www.blipai.app/blog/wispr-flow-pricing ,
  https://usevoicy.com/blog/superwhisper-pricing/ , https://usevoicy.com/blog/voiceink-review/ ,
  https://catorce.jp/st/knowledge-voice-input-ai (updated 2026-12-06) ,
  https://www.sigmadesign.co.jp/blog/2026/09/30/ios-onivo/ , https://joelin.cc/p/8040 [3P]

## 2. Unit costs

### Soniox [V] https://soniox.com/pricing
- Realtime **$0.12/h**; async $0.10/h.
- Token pricing (realtime): audio in $2/1M, text in/out $4/1M. About 30k audio tokens and 15k output tokens per hour.
  Translation output is billed as output tokens.
- No free credits listed.

**Temporary keys: yes** [V] https://soniox.com/docs/guides/temporary-api-keys
- Our server calls `POST https://api.soniox.com/v1/auth/temporary-api-key` with the long-lived key as Bearer.
- Body: `usage_type: "transcribe_websocket"` and `expires_in_seconds` (1–3600).
- Optional fields:
  - `single_use`: one stream only.
  - `max_session_duration_seconds`: 1–18000.
  - `client_reference_id`: ≤256 chars, shown in usage logs. Use it for per-user metering.
- Returns `api_key` and `expires_at`. The TTL only limits *opening* new streams.
- So the phone can stream audio straight to Soniox. Our proxy mints a short-lived, single-use key per dictation and
  never relays audio.

**Limits (per organization)** [V] https://soniox.com/docs/stt/rt/limits-and-quotas , https://docs.soniox.com/console/limits
- Default: **10 concurrent streams**, 100 requests/min, 300 min per stream (fixed).
- Raise limits in the Console. Needs funds in the account.
- Per-project caps are available.

### Alibaba Model Studio, international (Singapore) [V]
https://www.alibabacloud.com/help/en/model-studio/model-pricing

| Model | Price | Per hour | Free quota (90 days, Singapore only) |
|---|---|---|---|
| fun-asr-realtime | $0.00009/s | **$0.324** | 10 h |
| qwen3-asr-flash-realtime | $0.00009/s | $0.324 | 10 h |
| fun-asr / qwen3-asr-flash (file) | $0.000035/s | $0.126 | 10 h |
| paraformer-realtime-v2 | Beijing only ($0.000035/s), no Singapore price | — | — |
| qwen-flash (≤256K in) | $0.05 in / $0.40 out per 1M tokens | | 1M tokens |
| qwen3.5-flash | $0.10 / $0.40 | | 1M |
| qwen3.7-flash (≤32K in) | **$0.03 / $0.13** | | none |
| qwen-plus (non-thinking) | $0.40 / $1.20 (thinking $4) | | none |
| qwen3.7-plus | $0.40 / $1.60 (20% promo shown in console) | | 1M |
| qwen-turbo, qwen-mt | not found on the intl page (probably retired) [U] | | |

**Rate limits (Singapore)** [V] https://www.alibabacloud.com/help/en/model-studio/rate-limit
- **Per account, across all API keys.**
- qwen-flash: 600 RPM / 5M TPM. qwen-plus: 600 RPM / 1M TPM.
- fun-asr-realtime and qwen3-asr-flash-realtime: 20 calls/s.
- There are no temporary keys like Soniox's. DashScope realtime ASR has to be relayed through our proxy, or we accept
  the risk of the key leaving our server [U: did not check for an STS-style token].

### Apple fee
- Small Business Program: 15%.
- Japan (MSCA, since iOS 26.2): 10% commission + 5% IAP fee = 15% total.
- https://developer.apple.com/support/app-distribution-in-japan/ [V via search summary]

## 3. Usage data
- Wispr CEO (early 2025): users averaged **~100 dictations/day**; ~20% paid conversion; ~80% 6-month retention [3P].
  https://okara.ai/blog/how-wispr-flow-grew , https://thegenaimagazine.com/wispr-flow-funding-revenue-growth-analysis
- Wispr totals: 60B+ words processed. UK users dictated 300M words in one month [3P].
- Public power-user dashboards: 2,700, 3,700, 6,200 and 9,000 words/day, at 120–184 wpm [3P, self-selected heavy
  users]. https://modulovalue.com/blog/voxtral-transcribe-and-wispr-flow/ , https://www.themarketingshow.com/lead-generation/wispr-flow
- No official average words/day exists. **Our assumptions** [U]:
  - light 300 words/day (≈ the free-tier level)
  - typical 1,000 words/day
  - heavy 4,000 words/day
  - extreme 9,000 words/day
- Speech is about 140 wpm. Audio sent ≈ 1.3× speech time (pauses, push-to-talk tails), so **1,000 English words ≈
  9.3 min of billed audio**. CJK is faster per character but bills the same per minute of audio.
- Tokens for Qwen 3.8 [3P] https://github.com/LynShen-Team/llm-token-ruler , https://docs.qwencloud.com/developer-guides/run-and-scale/token-counting
  - ~0.88 tokens per Chinese character, ~0.57 per Japanese character, ~1.3 per English word.
- One cleanup request ≈ 600-token system prompt/glossary + 50–150 input tokens + about the same output
  ⇒ **~700 in / ~100 out** per request. At ~20 requests per 1,000 words: ~14k in, ~1.5k out tokens.

Cost per 1,000 words dictated (≈ 9.3 audio-min, 20 requests):

| Pipeline | ASR | LLM | Total |
|---|---|---|---|
| Soniox RT + qwen-flash | $0.0186 | $0.0013 | **$0.020** |
| Soniox RT + qwen3.7-flash | $0.0186 | $0.0006 | $0.019 |
| Soniox RT + qwen-plus | $0.0186 | $0.0074 | $0.026 |
| Fun-ASR RT intl + qwen-plus (worst case) | $0.050 | $0.0074 | **$0.058** |

**ASR dominates.** The LLM adds 5–30%.
- Prompt caching or a shorter system prompt does not change the picture.
- Translation roughly doubles the output tokens. That is still cents.

## 4. Apple rules for selling hosted AI quota
Guidelines: https://developer.apple.com/app-store/review/guidelines/ [V]

**3.1.1 In-App Purchase**
- Credits and quota must be sold via IAP.
- *"Any credits ... purchased via in-app purchase may not expire"*, and restorable purchases need a restore mechanism.
- *"Apps may not use their own mechanisms to unlock content or functionality, such as license keys ... QR codes"*.
  So in the App Store build, an invite/promo code must not unlock hosted access. Use Apple offer codes instead.

**3.1.2(a) Subscriptions**
- Must give ongoing value. At least 7 days long. *"available across all of the user's devices"*.
- Free trials are allowed via App Store Connect.
- **No account is required** by the guidelines. StoreKit 2 entitlements follow the Apple ID across devices
  [Apple docs, not re-fetched]. 3.1.2(c) adds paywall disclosure rules and Restore [3P].

**Consumables vs subscription**
- Consumables have no restore. A server ledger keyed to the device loses the balance on reinstall or a new phone
  unless we add an account. Credits also may never expire, which is a liability on our books.
- **A subscription fits better.** The proxy verifies the StoreKit 2 signed transaction (JWS) and meters by
  `originalTransactionId`. Optionally set `appAccountToken`. No login needed [Apple docs, not re-fetched].

**5.1.1(v) Accounts**
- *"If your app doesn't include significant account-based features, let people use it without a login. If your app
  supports account creation, you must also offer account deletion within the app."*
- A login-free free tier is therefore allowed. Throttle abuse with App Attest + DeviceCheck (2 bits per device)
  instead of accounts [Apple docs, not re-fetched].

**4.8 Login Services**
- Applies only if we use third-party/social login (e.g. Google) for the primary account. Then we must also offer an
  equivalent privacy-preserving login (Sign in with Apple qualifies).
- No login, or only our own account system, means not required.

**Small Business Program**: 15%. Japan: 10% + 5%. See §2.

**TestFlight invite codes (2.2)**
- *"apps using TestFlight cannot be distributed to testers in exchange for compensation of any kind"*.
  Beta builds must comply with the guidelines.
- **Free** hosted access for invited testers is consistent with this, since nobody pays [interpretation, U].
- Safer than a code typed in the app: gate hosted mode server-side by **TestFlight receipt/environment + an allowlist
  token** we hand out. Ship that gate *only* in TestFlight builds, and remove it before App Store submission.
- External testers (non-technical users) need Beta App Review for the first build. Builds expire after 90 days
  [Apple docs, not re-fetched].
- IAP inside TestFlight runs in the sandbox, so it is free. We can test the paywall flow, but not real willingness
  to pay.

## 5. Synthesis

### Per-user monthly cost (30 days, before Apple's cut and fixed infra)

| User | Words/day | Audio h/mo | Soniox + flash | Fun-ASR intl + plus (worst) |
|---|---|---|---|---|
| Free tier (2,000 words/wk) | ~285 | 1.3 | **$0.17** | $0.50 |
| Light | 300 | 1.4 | $0.18 | $0.52 |
| Typical | 1,000 | 4.7 | **$0.60** | $1.74 |
| Heavy | 4,000 | 18.6 | $2.40 | $6.96 |
| Extreme | 9,000 | 42 | $5.40 | $15.70 |

- Fixed cost: proxy plus a small key/ledger store ≈ $5–20/mo [estimate]. Plus Soniox concurrency upgrades as we grow.
- Mixed fleet assumption: ~70% Soniox / 30% Fun-ASR minutes (Chinese users) ⇒ **typical ≈ $0.95/mo**.

### Model A (recommended): keep one-time Pro, add a "Cloud" auto-renewing subscription
- Pro ($4.99–6.99 one-time, BYOK) stays as it is.
- Cloud: **$3.99–4.99/mo or $29.99–39.99/yr**, about a third of the $144/yr leaders.
  - Fair-use cap: **20 h audio/month** (≈130k words). That holds the worst case at ≈ $7.5.
  - Optionally include Pro features.
- Net after 15%: $4.99 → $4.24/mo; $39.99/yr → $2.83/mo.
- Break-even for the yearly plan at the worst-case mix:
  - typical (≈ $1.0–1.7) is fine
  - heavy Fun-ASR users (≈ $7) lose money ⇒ the cap is needed
  - capacity check: ~2.8 typical users cover 1 heavy user
- Free tier without an account: **15 audio-min/week (≈1,600 English words)**, about Wispr iPhone level.
  Cost ≤ $0.17–0.50/user/mo. At 1,000 free MAU that is $170–500/mo.
  - Set the cap by budget: free cost ≤ 30% of cloud revenue.
- Meter in **audio minutes**, not words. Minutes match our cost and are fair for CJK, where "words" are ambiguous.
  Show a words estimate in the UI.

### Model B: Pro one-time includes a small hosted allowance
- Pro ($6.99 → $5.94 net) includes **60 min/month** hosted.
- Cost: $0.13 (Soniox) to $0.33 (Fun-ASR) per month for each Pro user, *forever* ⇒ break-even after 18–45 months of
  activity. Usage beyond that is BYOK or the Model A subscription.
- Simple to sell, but it is an open-ended liability. Revisit if Pro users stay active for years.

### Model C: consumable minute packs
- Example: 300 min for $2.99 (cost $0.6–1.6) or 1,000 min for $7.99.
- Good margin, and no subscription anxiety. Fits the "one-time" brand.
- But credits cannot expire (3.1.1), there is no restore without an account, and there is a server-side ledger
  liability.
- Use only as an add-on to A, or for users who refuse subscriptions.

### Defaults to start with
- Default hosted pipeline:
  - Soniox for non-Chinese.
  - Fun-ASR intl only when the user picks zh/yue, or Soniox for all if its Chinese quality is acceptable. Soniox for
    all cuts worst-case cost by 2.7×.
  - qwen3.7-flash or qwen-flash for cleanup. Keep plus for translation only.

### What to measure with 5–20 non-technical testers (TestFlight, 3–4 weeks)
1. **Usage distribution:**
   - audio-sec, requests, output chars per user per day; p50/p90/max
   - split by language and feature (cleanup / translate)
   - weekday vs weekend
2. **Real cost per user/day** by provider, from Soniox `client_reference_id` logs and DashScope usage.
   - Compare with the table above.
   - Check the audio-overhead factor (1.3×).
3. **Free-cap fit:** what share of users would hit 15 min/week, and on which day of the week.
4. **Retention:** D1/D7/D14/D28 active days. Dictations per active day (Wispr reports ~100).
5. **Onboarding:**
   - time from install to first successful dictation (hosted vs a BYOK control, if any)
   - keyboard Full Access drop-off
6. **Quality and latency:** time to first partial, time to final text, error/reconnect rate, cleanup edits users undo.
7. **Willingness to pay:**
   - end-of-test survey with a Van Westendorp or 3-price choice ($2.99 / $4.99 / $7.99 per month; yearly $29.99 /
     $39.99)
   - "would you pay if it stopped tomorrow?"
   - Sandbox IAP shows paywall clicks only, not real payment.
8. **Abuse/ops:** concurrency peaks against Soniox's 10-stream default; any DashScope 429s (limits are account-wide).

Decision rule (suggested):
- If p50 cost is ≤ $1/mo and p90 ≤ $4/mo, launch Model A at $4.99/mo or $39.99/yr with a 20 h cap and a
  15 min/week free tier.
- If p90 is above $6, lower the cap or price CJK Fun-ASR minutes higher (e.g. count them 2×).
