# polish-01 round 01 — STATE (2026-12-07)
- Done: research #91 (PR #94); plan + decisions confirmed; Bailian probe. **P1** (settings model + migration,
  Dart + Swift polish client with quirks, shared fixtures, model-unavailable handling, keyboard status) on
  `polish-01-p1`, PR into `kb-inline-01-int` — see P1-notes.md.
- In progress: P2 (Settings UI: own card, presets, base warnings, key, model Browse sheet, Test, l10n, renders) on
  `polish-01-p2` from P1.
- Next: coordinator review of P1 → P2 → P4 simulator scene → TestFlight on request.
- Open: flag write/read through the real keychain needs a tier-B check (P1-notes "Not verified").
- Verify: `cd mobile && flutter test test/services/provider_fixtures_test.dart test/services/polish_provider_test.dart`;
  `mobile/ios/ShinsokuKeyboard/ClientChecks/run.sh`; `KeychainChecks/run.sh`.
