# kb-inline-01 round 01 — STATE (2026-12-05)
- Done: plan drafted (`../plan.md`), iteration + research issues opened on GitHub.
- Plan confirmed 2026-12-05 (decisions in plan.md). KB1–KB6 written in state_invariants.md.
- Next: after OK → K0 invariants, spawn wave 1 (K1, K2+K3, research A, research B).
- Open decisions: see plan "Open decisions".
- Verify: read plan.md; `gh issue list --label iteration,research`.
- Wave 1 started 23:42: t2pf K1 (kb-k1-recorder), t2pg K2+K3 (kb-k23-clients, owns pbxproj/entitlements), t2ph research A (#53–55), t2pj research B (#56–59). Worktrees in /Volumes/ZT/repos/Shinsoku-wt/. Follow-up issue #62 (C++ core).
- 2026-12-06 00:0x: K1 PR #63 reviewed (stop flush on tap_stop requested; else approved). Research A PR #64 reviewed (2 mockup fixes requested). `recognition_done` added to the KB alphabet.
- 2026-12-06: merged #63 (K1, files not yet in the keyboard target), #64 (research A), #66 (DESIGN exception + KB7, user approved). `mic_stopped` added to the KB alphabet. RA and K1 workers ended.
- K4 recovery journal started (t2ps, kb-k4-journal). K8 waits for CPU load to drop (load ~7.7/10 cores at 23:52).
- 2026-12-06: research merged (#64, #67), issues #53–#59 closed. User decided redesign scope (plan decisions 7–10). K8 spike started (t2pt). Running: t2pg K2+K3, t2ps K4, t2pt K8.
- 2026-12-06 13:xx: K2 #72 / K3 #73 reviewed: blocker = dev flavor (separate bundle id, App Group, keychain group) before the device check; sent to t2pg. K4 #71 reviewed: Duo stacked card pushes Record off screen; sent to t2ps. DESIGN §7 Recovered card + KB3 interrupted wording added.
- **Pending user action (deferred by the user 2026-12-06):** tier B upgrade check of K2 (#72) on the user's
  iPhone, steps in `K2-notes.md` "Device check". Needs the dev flavor from K2 first. Until then #72 (data
  migration) is not merged to main; K3 (#73), K4 (#71) and the K5 UI work stack on an integration branch
  `kb-inline-01-int` (main + #72 + #73 + #71) and land on main together after the check.
- K6 (privacy/store/review text, Sonnet) started: t2pv, kb-k6-privacy. Running: t2pg K2 dev flavor, t2ps K4 fix, t2pt K8 spike, t2pv K6.
- 2026-12-06 13:2x: integration branch `kb-inline-01-int` created; merged into it: #77 (K6 text), #72 (K2 + dev flavor), #73 (K3). potafree.net#11 (privacy page) open, not deployed. K6 worker ended. Running: t2pg K2 follow-up (URL scheme per flavor), t2ps K4 rebase onto int, t2pt K8 spike, t2pz K5a (new keyboard UI part 1).
- 2026-12-06 13:50: #71 (K4), #80 (K5a) merged into kb-inline-01-int; KB7 now also pins the text after the caret (K5a U17). K8 step 2 running (t2pt). K5b next.
- 2026-12-06 14:1x: #70 (K8 on-device, app + keyboard) merged into kb-inline-01-int; K8 worker ended. Only K5b (t2q0) running. M16 (AssetInventory status per process) added by K8; tier B must confirm the keyboard uses a model the app downloaded.
- 2026-12-06 14:3x: #83 (K5b) merged into kb-inline-01-int — all code units K1–K6, K8 are on the integration branch; no workers running.
  - Next (coordinator): simulator scene run of the keyboard on `kb-inline-01-int` (iPhone 17 sim) once the
    simulator booted by Shinphony ("Shinphony comparison iPhone") is shut down; never boot while it runs.
  - Next (user, deferred): K7 tier B on a physical iPhone with the dev flavor (net.potafree.shinsoku.dev):
    K2 upgrade check (K2-notes.md), record in Notes/Messages, airplane mode → on-device / saved-for-later,
    keyboard killed mid-recording → Recovered card, mic denied → app path, kill switch off, keyboard memory
    numbers (mem marks), keyboard uses a model the app downloaded (M16), Duo hinge layout.
  - After K7: merge `kb-inline-01-int` into main (data migration → user OK), deploy potafree.net#11 (user OK),
    store text upload with the next release (user OK). Native read of new translations before release.
- 2026-12-06 19:3x: simulator scene run on int: run 1 drove the stale release-id keyboard (two 'Shinsoku' keyboards); after uninstalling it, all three scenes fail to find the dev keyboard. Sim shut down and handed back to Shinphony (t255). K7s worker (t2q2) updates the scene tests (flavor-safe install, new UI, fake recorder for the sim).
- 2026-12-06 21:xx: sim scenes on #86: Keyboard/InlineDictation/Live/ProfileIntent pass; ProfileKeyboard found a real crash (documentIdentifier nil → UUID bridge trap) fixed in #87 (merged into int); KB4/KB7 unknown-document wording added.
- 2026-12-06 21:4x: **Simulator tier B passed** on kb-inline-01-int + #86 (head 4bd5811, iPhone 17 iOS 27.2): KeyboardSceneTests,
  InlineDictationSceneTests (Debug-only scene fake recorder), LiveSceneTests, ProfileKeyboardSceneTests,
  ProfileIntentSceneTests — all light + dark, no keyboard crash reports. Evidence: build/ui-review/kb-inline-01/round-01/sim-final/.
  #86 merged into int. No workers, no extra worktrees, no simulator booted.
- Remaining: K7 on a physical iPhone (user, deferred; list above), then merge int → main with the user's OK.
- 2026-12-06 21:54: TestFlight 1.1.0 (24) uploaded from kb-tf-24 (= kb-inline-01-int + main, 0952a2e), M06 clean, delivery 2425aecd-0994-4b59-a527-af171fd7b3f3. Installing it over the App Store 1.0.0 runs the K2 key migration on the user's phone (= K2 upgrade check).
- 2026-12-07 14:56: TestFlight 1.1.0 (25) uploaded from kb-tf-25 (= kb-inline-01-int @ 709d6a8 + version bump), M06 clean, delivery 8c6cc498-8e3e-4beb-a3d8-cf1c71effa4c. Adds kb-visual-01 (direction A) and polish-01.
- 2026-12-08: user asked to submit 1.1.0 for review (and OK'd all translations as written). Tier C on int @ 9dfdeda:
  iPhone 17 iOS 27.2 — Keyboard, InlineDictation, Live, ProfileKeyboard, ProfileIntent, PolishModel scenes all pass
  (light + dark). iPhone Duo iOS 27.1 (unfolded) — Keyboard, InlineDictation, PolishModel pass after the Duo
  Settings-scroll fix (#109); Live / ProfileKeyboard / ProfileIntent fail in the harness or the simulator
  environment (no Shortcuts app), product correct in screenshots → #110. Duo folded = RenderChecks (tier A).
  Evidence: build/ui-review/kb-inline-01/round-02/tierc{,-r2}/ (main checkout). Release text #108, site #11 merged.
  Next: int → main, store metadata push, site deploy (user runs, tool refused), submit build 25.
- 2026-12-08 22:xx: **1.1.0 (25) submitted for App Review** (submission c8280406-9635-4c67-b77e-011f0767cc4b), release after approval (user). Store text + 7 new screenshots ×10 locales (#114) uploaded; potafree.net deployed (privacy effective Dec 8, /shinphony 301 OK). Open: #110 (Duo scene harness), remote branch cleanup (needs user OK).
