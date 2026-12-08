# polish-01 round 01 — STATE (2026-12-07)
- Done: research #94; plan + decisions #93; P1 settings/clients/quirks #100; P2 Settings card + Browse/Test #101;
  P4 scene + string cleanup #102; tier-B fix (no Retry for unretryable polish failures, short strings, RenderChecks
  scenes, R12) #103; scene check helper (M19) #104. All merged into `kb-inline-01-int`.
- Tier B (coordinator, int @ dee4d00, iPhone 17 iOS 27.2, zh-Hans): PolishModelSceneTests light + dark, 7/7 PHASEs:
  keyboard inserts as said with "模型不可用 · 请在 Shinsoku 中更改" (no Retry chip) → real keychain flag → app Settings
  warning for the model → Browse sheet. Run 1 failed (status text hidden behind Retry: product bug, fixed #103);
  run 2 failed in the test helper (fixed #104). Evidence: `build/ui-review/polish-01/round-01/iphone17-r3/`.
- Probe with a real Bailian CN key: see plan.
- Next: TestFlight 1.1.0 (25) on user OK (with kb-visual-01); user tries Browse/Test with real providers.
- Open: preset default models are from research, not checked per provider (users can Browse).
