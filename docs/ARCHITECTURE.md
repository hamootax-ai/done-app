# Done.: architecture

Native iOS 26+ app, built with SwiftUI, SwiftData, AlarmKit, UserNotifications and App Intents.
It is fully offline: no accounts, servers or analytics.

## Build pipeline (no Mac)

`project.yml` (XcodeGen) is turned into `Done.xcodeproj` on a GitHub Actions `macos-26` runner (Xcode 26.6). The runner:
1. Runs the unit tests on the iPhone 17 Pro Max simulator.
2. Builds an **unsigned** Release app (`CODE_SIGNING_ALLOWED=NO`).
3. Zips `Payload/Done.app` into `Done.ipa`.
4. Uploads it as a workflow artifact and as a release asset
   (`releases/latest/download/Done.ipa`).

Sideloadly signs it on Windows with the free Apple ID. The repo is public because macOS minutes on standard runners
are free only for public repos. It holds code only, never user data.

## Layers

```
Done/
  App/        DoneApp (scenes, foreground sync), AppDelegate (notification delegate, time-change observer)
  Model/      Reminder, Occurrence, OccurrenceState, RepeatRule, Defaults
  Services/   Engine (scheduling engine + state machine), FollowUpPlanner (pure),
              NotificationService (check-ins), AlarmService (AlarmKit)
  Intents/    AlarmStoppedIntent, CompleteFromAlarmIntent (LiveActivityIntent, run from the alarm UI)
  Design/     Theme tokens (colors light/dark, spacing, radii, spring), card modifier
  Views/      TodayView (+ rows, progress card), AddReminderView, SettingsView
DoneTests/    FollowUpPlannerTests
```

## Data model

- **Reminder** is the definition: name, quantity + unit, SF Symbol, `minutesOfDay: [Int]` (several times a day means
  several independent occurrences), repeat rule, alert type (alarm or notification), follow-up interval, max follow-ups,
  paused flag.
- **Occurrence** is one dated instance with its own state.
  - `key = reminderID|y-m-d|minute` is a **unique** attribute, so duplicate occurrences can't exist.
  - `id` (UUID) doubles as the AlarmKit alarm id and the notification-id prefix.
  - Name, amount and alert settings are **snapshotted**, so history survives edits and deletes.
- **State machine (`OccurrenceState`)**:
  - `upcoming`: alarm time reached, moves to `awaiting`.
  - `awaiting`: answered "Not yet" / "Remind me later" moves to `snoozed`.
  - Any open state can move to `completed` or `skipped`.
  - Still open after midnight moves to `missed`.
  - "Acknowledged" (alarm stopped) is a separate timestamp, **never** completion.

## Scheduling engine (`Engine.sync()`)

`sync()` is idempotent. It runs at launch, on every foreground, after every notification or alarm action, and on
`significantTimeChangeNotification` (midnight, time zone, clock and DST changes). Each run:
1. **Generates** occurrences for a rolling horizon of today plus tomorrow. Dates come from
   `Calendar.date(bySettingHour:…)`, which handles DST.
2. **Moves states**: past-due `upcoming` becomes `awaiting`; open occurrences from earlier days become `missed`. Doses
   are never carried into the next day.
3. **Reconciles notifications**: the desired check-ins for all open occurrences come from `FollowUpPlanner`.
   - They are sorted nearest-first and capped at **60**, below the 64 pending-request limit.
   - IDs are deterministic: `occ.<occurrenceID>.<fireEpoch>`.
   - Stale pending requests are removed and missing ones added, so re-running never duplicates.
4. **Reconciles alarms**: one `Alarm.Schedule.fixed(date)` per upcoming alarm-type occurrence, id = occurrence id. Any
   alarm no longer wanted is cancelled. That covers early completion, skip, delete and edit.

Follow-ups are **pre-scheduled** when the occurrence is planned, because iOS does not promise to wake the app after an
alarm or an ignored notification. Defaults: real alarm, then a check-in every 30 min, at most 6, never past midnight.

### Actions

| Where | Action | Effect |
|---|---|---|
| Notification | Yes, completed | Records `completedAt`, removes pending + delivered check-ins for **that occurrence only**. Tomorrow is untouched. |
| Notification | Remind me in 10 min | `snoozed`; the follow-up chain restarts from the snooze end. |
| Notification | Not yet | Same as Remind me later, but using the reminder's own follow-up interval. |
| Notification | Skip today | `skipped`; cancels that occurrence's check-ins and alarm. |
| Alarm | Stop | `acknowledgedAt` is set and the state becomes `awaiting`. The task is still open. |
| Alarm | Done | Completed (explicit). |
| Dashboard | Tap the circle | Completed, with a 5 s **Undo**. Undo restores the previous state; `sync()` re-creates the alarm and check-ins under the same IDs, so nothing is duplicated. |

## Persistence that survives re-signing

- The SwiftData default store lives in the app container, which stays as long as the bundle ID
  (`com.hamootax.done`) and Apple ID stay the same and the app is not deleted.
- Every model property has a default, so additive changes use automatic lightweight migration. Renames and removals
  must go through a `VersionedSchema` migration plan.
- If the store fails to open, the app stops rather than creating an empty store, so history is never wiped silently.
- Phase 2 adds Export / Import (JSON file in Files) as an off-device safety net.

## Known limits

- Check-ins are normal notifications, because Time Sensitive is paid-only.
- The 7-day free signature depends on the Sideloadly daemon refreshing in time.
- Alarm behaviour on a locked phone, in Silent mode and in Focus can only be verified on the real iPhone.
- See RESEARCH_FREE_SIGNING.md for the full list.

## Phase 2 backlog (after the first install)

- Tabs: Today / Reminders / History.
- Edit, duplicate, pause and delete reminders.
- More repeat rules (weekdays, weekends, every X days, weekly, monthly) and multiple times per day in the UI.
- More options: follow-up interval, max follow-ups, cutoff, loud follow-ups via AlarmKit.
- Settings defaults, export/import, signature-expiry warning.
- Engine tests (generation, missed, undo, duplicates, time zone).
- UI tests, CI simulator screenshots for design review, and a physical-device checklist.
