# Iteration kb-inline-01 — record inside the keyboard, then rethink the keyboard

Status: **confirmed by the user 2026-12-05.** Base: `main` 8142c83 (1.0.0 released).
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
| K5a | New keyboard UI, part 1: live-text pane while recording/polishing (#53), insert per the profile's Auto commit with Undo on the Insert key (#55, KB7), polished ↔ "What I said" chip (#54), wiring K1–K4 | Opus | A + B | |
| K5b | New keyboard UI, part 2: profile tray (#56), Redo with another profile + continue speaking = append (#57), error/offline/no-key states and Record key showing its path (#58), app writes `kb.micDenied` | Opus | A + B | |
| K6 | Privacy policy / store text / review notes: keyboard sends audio to the user's recognition provider and text to the polishing provider, only while dictating | Sonnet | A | |
| K8 | iOS on-device recognition (Speech) as a provider: app Settings + keyboard; spike in the keyboard first (memory, authorization from the app) | Opus | A + B | |
| K7 | Tier B on a physical iPhone: Notes + Messages, airplane mode, keyboard killed mid-recording, mic denied, low memory, kill switch off | coordinator | B | |

Order: K0 → K1 ∥ K2 ∥ K3 → K4 ∥ K8 → K5a → K5b → K6 → K7.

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
- AGENTS.md says max 2 workers; the user raised it to 4 for this iteration, adjusted to CPU load.

## Acceptance
- Tier A: `flutter analyze`, `python3 tool/review_lint.py`, `tool/test_diff.sh` no new failures; keyboard
  Swift unit checks (fixture parity, state model test for group KB); keyboard target builds.
- Tier B (physical iPhone, dev bundle id): in Notes and Messages, tap Record → speak → stop → polished text is
  inserted, app never opens; live text visible while speaking; airplane mode → clear error + nothing lost;
  keyboard killed mid-recording → audio recovered in the app; mic denied → fallback to app path; kill switch off
  → app path; peak keyboard memory logged and under the limit.
- No key value in logs, App Group, repo, or IPA (M06 check still passes).
- Research: 7 docs + mockups delivered; user picks the redesign scope (new confirmation).

## Decisions (user, 2026-12-05)
1. Migrate existing keys into a shared keychain access group (K2). Data migration → merged only after a tier B
   check on an upgraded install.
2. Providers in the keyboard: Soniox, Bailian realtime, **and iOS on-device recognition** (new: K8, app +
   keyboard; spike first on keyboard memory and Speech authorization).
3. Recovery journal (K4) in this iteration.
4. Kill switch "Record inside the keyboard" default on; any failure falls back to opening the app.
5. Up to 4 workers, adjusted to CPU load (check `uptime` / load before each spawn; fewer when the load is high).
6. Shared core: this iteration is a **Swift port** + shared JSON fixtures. A shared C++ protocol/workflow core
   (transport stays native) is evaluated as its own iteration later (issue linked from #60).

## Decisions on the research (user, 2026-12-06) — scope change confirmed
7. The keyboard redesign is built in this iteration (K5a + K5b replace the minimal K5).
8. Offline with a cloud provider: switch to on-device recognition automatically (no polish, status says so);
   if on-device is unavailable, record into the journal and offer Retry when online.
9. Profile switching: tray inside the keyboard (2/3 columns), no tap-to-cycle, locked while listening; Redo
   with another profile is picked from the same tray.
10. Long live text: last whole lines only, older text behind a leading "…", no scrolling.
Defaults from the research, adopted unless the user objects: insert follows the profile's Auto commit (on =
insert on Stop + Undo, off = review then insert); Redo replaces the inserted text under KB7; continue speaking
appends (merge later); the Record key shows before the tap whether it records here or opens the app (KB1).
Docs: `docs/research/kb-inline-01/*.md`.
