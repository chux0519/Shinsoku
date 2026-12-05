# K8 notes — iOS on-device recognition (round 01)

## Step 1 — spike (done, waiting for the coordinator's go)
- Wrote `docs/research/kb-inline-01/on-device-recognition.md`: API choice, keyboard authorization, memory,
  languages, streaming, go / no-go per surface, open questions. Desk research + Hisoyaka prior work; no device or
  simulator used (implementers don't touch them).
- Result: app go (iOS 26+ SpeechAnalyzer; iOS 15–25 open question), keyboard go on iOS 26+ only (installed
  locales, memory gate, tier B to confirm memory). No speech authorization needed for SpeechAnalyzer.
- Deployment target stays 15.0 (Runner + ShinsokuKeyboard); new code goes behind `@available(iOS 26, *)`.

## Step 2 — not started
Files expected to join targets (K2 owns `Runner.xcodeproj`): `ShinsokuKeyboard/OnDeviceRecognizer.swift`
(keyboard target, and Runner if shared) — to be confirmed in step 2.

## How to verify step 1
Read the doc; the Apple links resolve; Hisoyaka paths exist read-only.
