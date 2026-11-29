# Done.: where we stopped

**2026-11-29 ~13:20 Jordan, Claude. Phase 1 done; waiting for the first install on the iPhone.**

- Repo: https://github.com/hamootax-ai/done-app (public, code only; SPEC and mockups are kept local via .gitignore).
- CI: green on macos-26 / Xcode 26.6. Unit tests run on the iPhone 17 Pro Max simulator, then the unsigned .ipa is
  uploaded as an artifact and a release asset.
- Stable link: https://github.com/hamootax-ai/done-app/releases/latest/download/Done.ipa
- The git credential now has the `workflow` scope (GCM re-login on Nov 29).
- Tooling:
  - `python tools/gh.py runs | wait <id> | log <id> | release`
  - Note: a foreground wait longer than 3 minutes gets backgrounded, so run waits with `run_in_background`.

## Phase 1 contents
- Docs: research + verdict (docs/RESEARCH_FREE_SIGNING.md), architecture (docs/ARCHITECTURE.md),
  install guide (docs/INSTALL.md, English, tiny steps).
- App:
  - SwiftData Reminder/Occurrence + state machine, and Engine (2-day rolling horizon, reconcile ≤60 notifications, fixed IDs, undo).
  - AlarmKit: a fixed alarm per occurrence, Stop = acknowledged, Done = completed.
  - Check-in notifications with 4 actions.
  - Today screen, Add sheet with templates, Settings (permissions, Test alarm, Test check-in, Full test).
  - FollowUpPlanner with 6 tests.

## Waiting for Ahmad
- Install with docs/INSTALL.md, then Test alarm with the phone locked and Silent on.
  If it rings, AlarmKit + free signing is proven on the device.

## Next (Phase 2, after the install report)
See the ARCHITECTURE.md backlog:
- Tabs, edit/pause/delete, repeat rules, More options, loud follow-ups.
- Export/import, signature-expiry warning.
- Engine tests, UI tests, CI simulator screenshots for design review.
- Physical-device checklist.
