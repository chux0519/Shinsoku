# Iteration kb-inline-01 — record inside the keyboard, then rethink the keyboard

Status: **draft, waiting for the user's confirmation.** Base: `main` 8142c83 (1.0.0 released).
Source: plan from the Hisoyaka coordinator (2026-12-05), refined here.

## Goal
The Shinsoku keyboard records, recognizes (Soniox / Bailian realtime, the user's own key), polishes (same LLM
client as the app) and inserts **without switching to the app**. Any failure falls back to today's
open-the-app path. In parallel, research the keyboard interaction (preview, polished vs raw, insert, modes,
redo, errors); the redesign itself is a later scope decision.

## How (facts checked in the repo)
- Mic: hidden 1×1 WKWebView + `getUserMedia` under the app's mic permission, Full Access required
  (`RequestsOpenAccess` is already true). Port of Hisoyaka `HisoyakaKeyboard/WebAudioRecorder.swift`
  (local HTML only, PCM chunks ≈ 85 ms, dead-man both ways, start timeout, `NotAllowedError`).
- Recognition/polish today live in Dart (`mobile/lib/services/transcription_service.dart`: Soniox
  `wss://stt-rt.soniox.com/...`, Bailian realtime, `/chat/completions` polish). Flutter can't run in a keyboard
  extension (memory), so the keyboard gets a **Swift port** of these clients; parity is kept by shared JSON
  fixtures (request/response shapes) tested on both sides, not by shared code.
- Keys are in `flutter_secure_storage` (default keychain, no access group). The keyboard needs a **shared
  keychain access group** (app + extension entitlement) and a one-time migration of the existing items. Keys
  never in App Group files / UserDefaults, never logged.
- Kill switch: setting "Record inside the keyboard" (default on); off, or any start failure, → open-the-app path
  (`KeyboardViewController.openDictationApp`).

## Work units
| # | Unit | Model | Tier | Issue |
|---|---|---|---|---|
| K0 | State invariants group **KB** (start/stop/fallback/dead-man/insert-once/kill switch) + model test, before code | coordinator | A | |
| K1 | `WebAudioRecorder` port + memory gate (`os_proc_available_memory`) + `canRecordHere` + kill switch + fallback | Opus | A + B | |
| K2 | Shared keychain access group + migration of existing keys (app side), read-only access from the keyboard | Opus | A + B | |
| K3 | Swift Soniox / Bailian realtime client + polish client in the keyboard; fixture parity with Dart | Opus | A | |
| K4 | Recovery journal (App Group WAV segments; app shows "Recovered … Copy · Insert · Try again") | Opus | A + B | |
| K5 | Wire K1–K4 into today's keyboard UI (minimal: Record → recording → polishing → inserted) | Opus | B | |
| K6 | Privacy policy / store text / review notes: keyboard sends audio to the user's recognition provider and text to the polishing provider, only while dictating | Sonnet | A | |
| K7 | Tier B on a physical iPhone: Notes + Messages, airplane mode, keyboard killed mid-recording, mic denied, low memory, kill switch off | coordinator | B | |

Order: K0 → K1 ∥ K2 ∥ K3 → K4 → K5 → K6 → K7.

## Research sub-issues (label `research`, no implementation until the user picks)
Each ends in `docs/research/kb-inline-01/<topic>.md` + host-rendered mockups (tier A) for the user.
1. Live preview while recording (Soniox partials): where, how big, scrolling.
2. Polished vs raw, before/after insert; one-tap swap.
3. Insert flow: auto-insert on stop vs review-then-insert; undo after insert.
4. Switching mode/profile from the keyboard: picker vs chips vs long-press.
5. Edit / redo: redo with another mode, append vs replace, "continue speaking".
6. Errors and offline / no-key / quota inside the keyboard, fallback to the app.
7. Competitor survey: Doubao 输入法, 微信输入法, Typeless, Wispr Flow, Hisoyaka keyboard.

## Workers (max 4 at a time, `tool/spawn_worker.sh`)
- Wave 1: K1, K2+K3 (one worker, both touch the keyboard target), research A (1–3), research B (4–7).
- Wave 2: K4, K5, K6 as slots free up. `ios/Runner.xcodeproj` and entitlements: one writer at a time (K2 first).
- Note: AGENTS.md says max 2 workers; the user raised it to 4 for this iteration.

## Acceptance
- Tier A: `flutter analyze`, `python3 tool/review_lint.py`, `tool/test_diff.sh` no new failures; keyboard
  Swift unit checks (fixture parity, state model test for group KB); keyboard target builds.
- Tier B (physical iPhone, dev bundle id): in Notes and Messages, tap Record → speak → stop → polished text is
  inserted, app never opens; live text visible while speaking; airplane mode → clear error + nothing lost;
  keyboard killed mid-recording → audio recovered in the app; mic denied → fallback to app path; kill switch off
  → app path; peak keyboard memory logged and under the limit.
- No key value in logs, App Group, repo, or IPA (M06 check still passes).
- Research: 7 docs + mockups delivered; user picks the redesign scope (new confirmation).

## Open decisions (user)
1. Keychain migration of existing keys into a shared access group: OK? (data migration → not a plain revert,
   so this PR is merged only after your OK and a tier B check on an upgraded install).
2. Bailian realtime in the keyboard too, or Soniox only first?
3. Recovery journal (K4) in this iteration, or later?
4. Kill switch default on?
5. 4 workers at once (AGENTS.md says 2): confirm for this iteration.
