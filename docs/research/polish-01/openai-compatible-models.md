# polish-01 R1: model discovery on OpenAI-compatible APIs (issue #91)

Research only, no code changes. Date: 2026-12-07. Branch base: `kb-inline-01-int`.
Evidence labels: **[doc]** read in public docs, **[probe]** unauthenticated `curl` (status only, no key used),
**[unverified]** not confirmed from a source I could open. Where a source was unreachable it is said so.

## 1. Today in Shinsoku

- App: `transcription_service.dart` `_postProcess` POSTs `{base}/chat/completions` with `model: settings.bailianTextModel`,
  `enable_thinking: false`, `temperature: 0`, 20s-class timeout (`_postProcessTimeout`); non-2xx throws with
  `error.message`.
- Defaults (`provider_settings.dart`, mirrored in `KeyboardProviderConfig.swift`): base
  `https://dashscope.aliyuncs.com/compatible-mode/v1`, model `qwen-flash`. The key is stored once, shared with the
  keyboard through the K2 keychain group (`SharedKeychain` / `KeychainKeys.swift`, read-only on the keyboard side).
- Settings already shows post-processing model and base URL as free text fields (`settings_view.dart` ~354), but they
  sit inside the Bailian section: it reads as "Bailian only, fixed model". There is no list, no validation and no
  recovery when a model is withdrawn. Keyboard failure → "polishing failed" (KB4), the transcript is kept.
- The old `qwen3.5-flash` the user remembers is a stale persisted value: models are persisted verbatim, so a withdrawn
  id stays forever.

## 2. How SDKs and apps do discovery

| Client | Discovery | Model id typing / picker | Source |
|---|---|---|---|
| openai-python | `client.models.list()` → `GET {base}/models`, returns `SyncPage[Model]`, bearer auth required | none; `model` is a plain string per call | [models.py](https://raw.githubusercontent.com/openai/openai-python/main/src/openai/resources/models.py) [doc] |
| openai-node | same endpoint (`client.models.list()`), same shape | plain string | same API surface [unverified: source not opened] |
| Vercel AI SDK `@ai-sdk/openai-compatible` | **no listing method** | `provider('any-id')`; known ids are a hint only, union includes `(string & {})` | [docs](https://ai-sdk.dev/providers/openai-compatible-providers) [doc] |
| LiteLLM | routes by `openai/<id>` + `api_base`; docs page has no listing | free string; a 404 usually means base lacks `/v1` | [docs](https://docs.litellm.ai/docs/providers/openai_compatible) [doc] (its proxy `/models` and `check_provider_endpoint` not verified) |
| LangChain (`ChatOpenAI`) | no listing in the chat class | free string | [unverified] |
| Cherry Studio | "Manage/Sync models" button → `GET /v1/models`, user **adds** wanted ids with +, or types an id by hand; no list endpoint → manual only; no duplicate ids per provider; appends `/v1` unless a version segment exists, `#` suffix = use URL verbatim | selection lists contain only added models | [mobile docs](https://cherryai.com/docs/en/mobile/model-management/), [custom providers](https://docs.cherryai.com.cn/docs/en-us/pre-basic/providers/zi-ding-yi-fu-wu-shang) [doc]; source code not opened |
| LobeChat, ChatBox, Raycast AI BYOK | [unverified] (not researched in depth; same pattern expected: fetch list, allow manual id) | | |

Takeaways: (1) the standard is `GET {base}/models` → `{"object":"list","data":[{"id":…,"object":"model",…}]}`;
(2) SDKs never validate the id, they pass any string, so the picker is an app concern; (3) the one mature app pattern
(Cherry) is **fetch + search + manual entry fallback**, which is what we want; (4) base URL handling is the top
source of user error (`/v1`, trailing slash).

## 3. Provider table

| Provider | Base URL | `GET /models` | Response / chat-filter hints | Auth | Quirks |
|---|---|---|---|---|---|
| Bailian / DashScope (CN) | `https://dashscope.aliyuncs.com/compatible-mode/v1` (docs now push workspace domains `https://{WorkspaceId}.cn-beijing.maas.aliyuncs.com/compatible-mode/v1`; old domain still works) | **Not documented** on the compat page [doc]. Route exists and asks for a key (401, not 404) [probe]. Shape with a key: [unverified], assume OpenAI shape | If it returns OpenAI shape there is no capability metadata: filter by id (drop `embedding`, `asr`, `tts`, `image`, `vl-ocr`, `rerank`, `realtime`) | `Bearer`; keys are **region-bound**, cross-region → 401 `invalid_api_key` [doc] | `enable_thinking` is a Qwen3-family extension (not in the compat page); commercial qwen3 models default to non-thinking, open-source qwen3 default to thinking and error in non-streaming without `enable_thinking:false` [unverified, from memory of Model Studio docs]. Some models reject plain HTTP: 400 "current user api does not support http call" [doc]. `tools` not with `stream` |
| Bailian intl | `https://dashscope-intl.aliyuncs.com/compatible-mode/v1` | same as above (401 [probe]) | same | separate key | same |
| DeepSeek | `https://api.deepseek.com` (also `/v1`) | **Yes** [doc]. Fields `id`, `object`, `owned_by`, optional `context_window`, `max_output_tokens`, `input_modalities`, `output_modalities`, `effort` | all listed models are chat; use `output_modalities` contains `text` when present | `Bearer` (401 without key [probe]) | reasoning models return `reasoning_content`; thinking is chosen by model id/param; temperature ignored for reasoning |
| Moonshot / Kimi | `https://api.moonshot.cn/v1` (CN), `https://api.moonshot.ai/v1` (intl) | **Yes** [doc]. Extra fields `context_length`, `supports_image_in`, `supports_video_in`, `supports_reasoning` | all chat; docs say call it to confirm the model exists; 404 `resource_not_found_error` on chat = wrong id or no access [doc] | `Bearer` | reasoning/thinking models have fixed sampling params [unverified]; separate CN/intl keys |
| SiliconFlow | `https://api.siliconflow.cn/v1` | Yes (401 with `{"code":30014}` body, i.e. a non-OpenAI **error shape** [probe]); docs page unreachable; I recall `?type=text&sub_type=chat` filters [unverified] | filter with `sub_type=chat` if supported, else by id | `Bearer` | error body is `{code,message,data}` not `{error:{…}}` → error parser must fall back to top-level `message` |
| Groq | `https://api.groq.com/openai/v1` | **Yes** [doc]. Fields `id`, `created`, `owned_by`, `active`, `context_window`, `public_apps` | filter `active == true`; the list also contains whisper (audio) and guard models → filter by id (`whisper`, `guard`, `tts`) | `Bearer` | `max_completion_tokens` preferred over `max_tokens` [unverified] |
| OpenRouter | `https://openrouter.ai/api/v1` | **Yes, public** (200 without key [probe]) | `architecture.output_modalities`, `supported_parameters`, `context_length`, `pricing`; query filters `output_modalities` (default `text`), `supported_parameters`, `q`, `limit` ≤1000 [doc] | `Bearer` (optional for listing) | very large list (hundreds) → needs search; ids contain `/` and `:free` suffixes; optional `HTTP-Referer` / `X-Title` headers |
| OpenAI | `https://api.openai.com/v1` | **Yes** (401 without key [probe]) | **no capability metadata**; list mixes embedding, whisper, tts, dall-e, moderation, realtime → id-based filter; | `Bearer` | reasoning/new models need `max_completion_tokens`, reject `max_tokens` and non-default `temperature` [unverified] |
| Ollama | local `http://localhost:11434/v1/`, cloud `https://ollama.com/v1` | **Yes** `/v1/models`; `created` = last modified, `owned_by` = user or `library` [doc] | installed models only (a "removed" model is a pulled-not-present one) | local: key ignored, but clients need a non-empty placeholder; cloud: key from ollama.com [doc] | supports `max_tokens`, `temperature`, `reasoning_effort`; not `tool_choice`, `n`, `logit_bias`. Missing-model error not documented. **iOS: `localhost` is not reachable from the phone; needs a LAN host + ATS exception for plain HTTP** |

Generic id filter for providers without metadata (deny list, case-insensitive substring): `embed`, `rerank`, `whisper`,
`asr`, `tts`, `speech`, `audio`, `realtime`, `transcribe`, `moderation`, `guard`, `dall-e`, `image`, `imagen`, `sora`,
`vision-preview`. Deny-list not allow-list: unknown new chat models must stay visible, and the manual field covers
misses.

## 4. When a model disappears

What providers do: the chat call fails with 404 (`model_not_found` for OpenAI, `resource_not_found_error` for
Moonshot [doc]); other providers use 400 with a message (DashScope/SiliconFlow: [unverified]); Groq sets `active:false`
in `/models` [doc]. Never rely on one code: treat **404, or 400/422 whose `error.message` mentions "model"**, as
"model unavailable", but only after the request body was otherwise identical to one that worked.

Recommended behaviour:
1. **App:** on model-unavailable, keep the transcript (as today), show a precise error "Model `X` is no longer
   available at this provider" with a **Change model** action that opens Settings → post-processing and triggers a
   refresh of the list. No silent fallback to another model (cost, privacy, behaviour change).
2. **Settings open / key or base change:** refresh the list (see below); if the saved id is **absent from a
   successful list**, show an inline warning on the field, not an error dialog. If the list call itself failed or
   the provider has no `/models`, show nothing (absence proves nothing).
3. **Keyboard:** reads the saved model id from the shared keychain; it cannot show a picker. On 404 it keeps the raw
   transcript, shows the existing "polishing failed" state with a short text "Model unavailable, open Shinsoku to
   change", and writes a flag (`polishModelUnavailable=<id>`) to the shared store so the app shows the warning
   on next open. No retry loop, no model guessing.

## 5. Recommendation for Shinsoku

### Settings UX (post-processing section, own card, not nested under Bailian)
- **Provider preset** picker: Bailian CN, Bailian intl, DeepSeek, Moonshot (CN/intl), SiliconFlow, Groq, OpenRouter,
  OpenAI, Ollama/LAN, **Custom**. A preset sets base URL, default model and quirk set; every field stays editable.
  Default for new users: unchanged (Bailian CN, `qwen-flash`).
- **Base URL** (shown for every preset, prefilled): normalise on save: trim, drop trailing `/`, strip a pasted
  `/chat/completions` or `/models` suffix; warn if the path has no version segment (`/v1`, `/compatible-mode/v1`),
  since that is the top user error (LiteLLM and Cherry docs both call it out). Require `https` except private LAN /
  localhost hosts.
- **API key** (existing shared key slot; one key per post-processing provider, see storage).
- **Model**: a field with a **Browse** button opening a sheet: search box, list from `GET {base}/models`, filtered by
  the deny list (toggle "show all"), sorted by id, with context length / "reasoning" badges where the provider gives
  them. A **manual entry** row is always present (type any id) and is the only path when `/models` fails or does not
  exist. **Refresh** button; spinner and a one-line error under the field (401 "key rejected", 404 "this provider
  has no model list: type the model id", timeout).
- **Test** button: one tiny chat call with the chosen model (`max_tokens` small); this is the only reliable
  validation and covers providers whose `/models` lies or is missing. Save is allowed even if Test fails.
- Cache: in memory plus persisted list per (provider, base) with timestamp; use cached list instantly, refresh in
  background when the sheet opens and the cache is >24 h or key/base changed. Never block saving on it.

### Storage (K2 keychain group)
- Keep as is: base URL, key, model id, provider-preset id in the shared keychain group so the keyboard reads the same
  values. Add `polishProvider` (preset id) and `polishModelUnavailable` (written by the keyboard). Do **not** store
  the model list in the keychain; the cached list lives in app-only storage (the keyboard never needs it).
- Migration: existing `bailianTextModel`/`bailianApiBase` become the Bailian preset values; a persisted stale id like
  `qwen3.5-flash` is kept as typed (the user chose it) but flagged by rule 2 above once a list is available.
- The ASR/realtime Bailian fields stay Bailian-only; only text post-processing is opened to other providers.

### Keyboard side
- Read provider preset, base, key, model from the keychain; build the same request as the app through
  `ProviderWire.polishRequest` (single place for quirks, shared test vectors with Dart).
- On 404/model error: section 4.3. No `/models` call from the keyboard (memory and latency budget; no UI).

### Request quirks to keep per provider (a `quirks` table keyed by preset id, applied in both Dart and Swift)
| Preset | Body additions / differences |
|---|---|
| Bailian CN / intl | `enable_thinking:false`, `temperature:0` (as today) |
| DeepSeek | no `enable_thinking`; for reasoning ids read `content` only, ignore `reasoning_content`; no temperature |
| Moonshot | `temperature:0` only for non-reasoning ids [verify per model] |
| SiliconFlow | send `enable_thinking:false` only for models known to accept it [unverified]; error parser accepts `{code,message}` |
| Groq / OpenRouter / Ollama / Custom | `temperature:0`; **omit** `enable_thinking`; unknown extra fields can 400 on strict servers |
| OpenAI (and Custom ids starting `o1`/`o3`/`gpt-5`) | `max_completion_tokens` instead of `max_tokens`, omit `temperature` [unverified] |
Rules: send `max_tokens` only when needed (today we send none; keep it that way), never send unknown fields to
Custom, and on a 400 mentioning `enable_thinking`, `temperature` or `max_tokens` retry **once** without that field
(LiteLLM's `drop_params` idea) and remember the result per (provider, model).

### App Review / privacy
- The keyboard already declares "no developer collection; data goes to the provider the user configured with their
  own key" (`PrivacyInfo.xcprivacy`). Letting users pick other providers does not change that statement, but the
  privacy page and store text should say **"the provider you choose"** instead of naming Bailian only, and list that
  dictated text (and audio for ASR) is sent to it.
- Custom base URL: show the host in plain sight next to the key field, and a one-time notice when the host is not one
  of the presets ("your key and text go to this server"). Block plain `http` except RFC1918/`.local`/localhost
  (ATS; Review rejects blanket `NSAllowsArbitraryLoads`: use `NSAllowsLocalNetworking`).
- Local-network access (Ollama on LAN) needs `NSLocalNetworkUsageDescription`; the keyboard extension cannot show that
  prompt, so LAN presets should be app-only or documented as unsupported in the keyboard until verified.
- Review credentials: reviewers use the dedicated `REVIEW_*` keys only; the preset list must not ship any key.
- Do not claim model quality or availability per provider in store text; availability changes (this very issue).

### Suggested follow-up units
1. `polish-02`: provider presets + base normalisation + quirks table (Dart + Swift, shared vectors) + model-error
   handling and keyboard flag.
2. `polish-03`: model picker sheet (`/models` fetch, deny filter, search, manual entry, cache), Test button, l10n.
3. Before building: verify the **[unverified]** items with a real key (Bailian `/models` shape, SiliconFlow `type`
   filters, OpenAI `max_completion_tokens`, Moonshot reasoning params). One scripted pass by the coordinator.

## 6. Sources
- openai-python `models.list`: https://raw.githubusercontent.com/openai/openai-python/main/src/openai/resources/models.py
- Vercel AI SDK: https://ai-sdk.dev/providers/openai-compatible-providers
- LiteLLM: https://docs.litellm.ai/docs/providers/openai_compatible
- Cherry Studio: https://cherryai.com/docs/en/mobile/model-management/ , https://docs.cherryai.com.cn/docs/en-us/pre-basic/providers/zi-ding-yi-fu-wu-shang
- DeepSeek: https://api-docs.deepseek.com/api/list-models
- Moonshot/Kimi: https://platform.kimi.com/docs/api/list-models , https://platform.kimi.com/docs/api/chat
- OpenRouter: https://openrouter.ai/docs/api-reference/list-available-models
- Groq: https://console.groq.com/docs/api-reference#models-list
- Ollama: https://docs.ollama.com/api/openai-compatibility
- DashScope compat: https://help.aliyun.com/zh/model-studio/compatibility-of-openai-with-dashscope
- Probes (2026-12-07, no key): `GET /models` status on dashscope(+intl), deepseek, moonshot(.cn/.ai), siliconflow, groq,
  openai, openrouter.
