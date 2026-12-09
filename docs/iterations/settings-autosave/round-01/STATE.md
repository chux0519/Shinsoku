# settings-autosave round 01 — STATE (2026-12-09)
- Done: #133 every Settings change stores (picks at once; text 1 s after typing + flush on focus loss / tab /
  background), Save Settings button removed (DESIGN.md Settings bullet); review fix S4 (never store before the
  stored settings were read). Store text #134. TestFlight 1.1.2 (28) uploaded 2026-12-09 (delivery 2493cf1b), #135.
- Tier C (source = PR head 48c9642): 7 scene suites × iPhone 17 + iPhone Duo, light + dark, green
  (`build/ui-review/release-112`; iPhone 17 rerun of 5 suites after another project shut the simulator down).
- Next: when 1.1.1 leaves review (user-approved): create ASC 1.1.2, `store_metadata.py push --apply`,
  `asc_submit.py --build 28 --apply`.
- Open: `VoiceProfileStore.load` throws unhandled when the keychain is unreadable at launch (found by T1; own task).
