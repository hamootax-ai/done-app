# Done.: where we stopped

**2026-11-29 ~02:00 Jordan, Claude, Phase 1.**

Repo: https://github.com/hamootax-ai/done-app (public, code only; SPEC and mockups are kept local via .gitignore).

## Done
- Research: docs/RESEARCH_FREE_SIGNING.md.
  - Verdict: AlarmKit needs only the Info.plist key, no entitlement, so it should work with free signing.
  - Time Sensitive notifications are paid-only, so check-ins are normal notifications.
- Architecture: docs/ARCHITECTURE.md. Install guide (English): docs/INSTALL.md.
- First build code, pushed:
  - SwiftData models (Reminder, Occurrence + state machine) and Engine (rolling horizon, reconcile, actions, undo).
  - FollowUpPlanner + 6 unit tests.
  - AlarmKit service (fixed alarm per occurrence, Stop = acknowledged, Done = completed), and notifications with the 4 actions.
  - Today screen (mockup style), Add sheet with templates, Settings (permissions, Test alarm, Test check-in, Full test).
  - App icon.

## Blocked: CI workflow not on GitHub yet
- The git credential on this PC has only the `repo` scope. GitHub refuses workflow files without the `workflow` scope.
- The file is ready locally: `.github/workflows/build.yml` (untracked).
- Fix A (permanent): run `git credential-manager github login --username hamootax-ai --browser --force`;
  Ahmad clicks Authorize in the browser. Check with `python tools/gh.py` (`/user` X-OAuth-Scopes should include `workflow`),
  then commit + push the workflow.
- Fix B (one-off): Ahmad opens the link in `ADD_CI_LINK.txt` (local only), which has the workflow pre-filled, and
  clicks "Commit changes" twice. Then here: delete the local untracked copy and `git pull`.

## Next
1. When the workflow is in: `python tools/gh.py wait` and `python tools/gh.py log <id>`, fix compile errors until green.
   The code has **never been compiled yet**. Then `python tools/gh.py release` gives the IPA link
   (stable: releases/latest/download/Done.ipa).
2. Ahmad installs it (docs/INSTALL.md) and runs Test alarm in Silent mode. That is the AlarmKit + free signing proof.
3. Phase 2: see the ARCHITECTURE.md backlog (tabs, edit/pause/delete, repeat rules, More options, export/import,
   expiry warning, engine tests, screenshots for design review).
