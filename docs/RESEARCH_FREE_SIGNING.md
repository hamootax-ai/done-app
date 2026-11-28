# Free signing research: can Done. keep real alarms on a free Apple ID?

Researched 2026-11-29 from Apple's documentation, Apple Developer Forums, Sideloadly's FAQ and changelog, and recent SideStore reports.

## Verdict

**AlarmKit should work with a free Apple ID through Sideloadly. This is not proven on this iPhone yet; the first install proves it.**

- AlarmKit needs **no entitlement and no capability**. The only requirement is a non-empty
  `NSAlarmKitUsageDescription` in Info.plist, plus the user tapping "Allow" (iOS 26.0+).
  Apple's sample: *"If the `NSAlarmKitUsageDescription` key is missing or its value is an empty string, apps can't
  schedule alarms with AlarmKit."* No other setup is listed.
- A `com.apple.developer.alarmkit` entitlement **does not exist**. A developer added one by mistake and it broke device
  builds. Removing it fixed them, and an Apple engineer confirmed the entitlement was made up.
- AlarmKit does not appear anywhere in Apple's capability table. So there is nothing that a free ("Apple Developer")
  account would be missing.
- A September 2026 forum post reports a native AlarmKit prototype working on a physical iPhone (system alarm, Lock Screen
  controls, Stop), installed "through a free Personal Team". This is a developer's report, not an Apple statement.
- Our .ipa declares **no entitlements at all**, so Sideloadly has nothing to strip when it re-signs it.

**Proof step:** after installing, open Settings (gear) and tap **Test alarm**. Lock the phone and turn on Silent mode.
If it rings, the verdict is confirmed on the real device.

## What free signing allows (Apple's capability table, "Apple Developer" = free column)

| Feature Done. uses | Free Apple ID? | Notes |
|---|---|---|
| AlarmKit alarms | **Yes** (no capability needed) | Rings through Silent mode and Focus. |
| Local notifications + action buttons (Yes / Remind later / Not yet / Skip) | **Yes** (no entitlement) | Actions run without opening the app. |
| App Intents (alarm's Stop / Done buttons) | **Yes** (no entitlement) | |
| SwiftData (on-device database) | **Yes** | Plain app storage. |
| App Groups / Background modes | Yes | Not needed for now. |
| **Time Sensitive notifications** | **No** (paid program only) | Check-ins are normal notifications (see below). |
| Critical Alerts | No (needs special Apple approval, even for paid accounts) | Not used. AlarmKit replaces it. |
| Push notifications | No | Not needed: the app is fully offline. |

### What is lost without Time Sensitive (honest list)

- The **first alarm is unaffected.** AlarmKit rings in Silent mode and through Focus.
- **Follow-up check-ins** are normal notifications:
  - In Silent mode they **vibrate only** (no sound).
  - A Focus mode can **hold them back** unless Done. is added to that Focus's *Allowed apps*.
    That works on a free account; the install guide shows how.
  - Scheduled Summary could delay them if Done. is put in the summary (it is not by default).
- **Mitigation (phase 2):** an optional "loud follow-up" setting that schedules the follow-ups as AlarmKit alarms
  instead of notifications. Those ring through Silent and Focus.

## Fallback if AlarmKit is ever refused on the free signature

Use UserNotifications only: one notification at the reminder time, then a dense series (every 1-2 minutes at first,
then at the follow-up interval), with a custom sound of up to 30 s bundled in the app.

What that loses compared with AlarmKit:
- **No sound in Silent mode** (vibrate only). This is the biggest loss.
- Focus can silence it unless Done. is an allowed app.
- No full-screen alarm UI and no continuous ringing until dismissed: each alert plays at most 30 s of sound.
- All of it still counts toward the 64-pending-notification limit.

Faking an alarm with background audio is not allowed: Apple rejects it, the spec forbids it, and iOS kills it anyway.

## Automatic refresh over Wi-Fi (free tools on Windows)

Free signatures expire after **7 days**. When that happens the app stops opening, but it is **not deleted**.

| Tool | How it refreshes | Real limits |
|---|---|---|
| **Sideloadly + Sideloadly Daemon** (chosen) | The daemon re-signs apps that are near expiry whenever it sees the iPhone over Wi-Fi (or USB). | PC must be on with the daemon running. iPhone on the **same Wi-Fi**, with iTunes "Sync with this iPhone over Wi-Fi" turned on once. The screen must be on for the phone to be detected (since v0.60 it pauses and resumes when the screen locks). Certificates are renewed before expiry (v0.70.1). |
| AltStore + AltServer | The AltStore app on the phone refreshes in the background through AltServer on the PC (same Wi-Fi). | AltStore itself uses 1 of the 3 app slots. Also needs the PC on. |
| SideStore | Refreshes on the phone itself through the LocalDevVPN app; no PC after setup. | Reports say iOS 26.4 broke refreshing (March to May 2026), with fixes only in nightly builds. Not reliable enough for an alarm app. Also uses an app slot. |

**Choice: Sideloadly with the daemon**, as Ahmad decided. Backup: plug in the cable and press refresh/reinstall in Sideloadly.

Free account limits, from the Sideloadly FAQ:
- **3** sideloaded apps active at once.
- **10** new App IDs per 7 days. Done. uses 1 and has no extensions, so each extension we skip saves an App ID.
- **7-day** signature.

Paid signing would last a year, but it is not used (100% free).

**Can't be guaranteed:** if the PC is off, or the phone is never seen on the Wi-Fi for 7 days, the app expires.
Whether alarms that were already scheduled still ring after expiry is unknown. Treat them as **not** reliable after
expiry. Phase 2 adds an in-app warning ("signature expires in N days") so it is never a surprise.

## Do refreshes and updates keep the data?

**Yes, if three things stay the same: the bundle ID (`com.hamootax.done`), the Apple ID used in Sideloadly, and the
app is never deleted.**

- A refresh or update installs over the existing app. iOS treats it as an app update and keeps the app's data
  container, which is where the SwiftData database lives (Application Support).
- Sideloadly's FAQ says progress carries over only when you overwrite the installed app with the **same bundle ID and
  same Apple ID**.
- Data **is lost** if the app is deleted, the bundle ID is changed (it becomes a different app), or a different Apple ID
  is used (iOS may require deleting the old one first).
- Safeguards in the project:
  - The bundle ID is fixed in `project.yml` with a "never change" comment.
  - Every SwiftData property has a default value, so additive schema changes migrate automatically.
  - The store is never recreated if it fails to open (the app stops instead of wiping it).
  - Phase 2 adds Export / Import backup to the Files app.

## Sources

- Apple, Scheduling an alarm with AlarmKit: https://developer.apple.com/documentation/alarmkit/scheduling-an-alarm-with-alarmkit
- Apple, AlarmKit framework (iOS 26.0+): https://developer.apple.com/documentation/alarmkit
- Apple, AlarmPresentation.Alert (iOS 26.1 init, stopButton deprecated): https://developer.apple.com/documentation/alarmkit/alarmpresentation/alert-swift.struct
- Apple, Supported capabilities (iOS), ADP vs free "Apple Developer" column: https://developer.apple.com/help/account/reference/supported-capabilities-ios
- Apple Developer Forums 797950, the fake `com.apple.developer.alarmkit` entitlement: https://developer.apple.com/forums/thread/797950
- Apple Developer Forums 848412, AlarmKit prototype on a free Personal Team: https://developer.apple.com/forums/thread/848412
- Apple Developer Forums 794648 / 803362, Personal Teams limited to the capability table: https://developer.apple.com/forums/thread/794648 , https://developer.apple.com/forums/thread/803362
- WWDC25 session 230, Wake up to the AlarmKit API: https://developer.apple.com/videos/play/wwdc2025/230/
- Sideloadly FAQ (daemon, Wi-Fi, 3 apps, 10 App IDs, 7 days, same bundle ID keeps data): https://sideloadly.io/faq
- Sideloadly changelog (v0.40 auto refresh, v0.60 Wi-Fi pause/resume, v0.70.1 certificate renewal): https://sideloadly.io/changelog
- SideStore on iOS 26.4, refresh breakage: https://github.com/SideStore/SideStore/issues/1237 , https://iphonesoft.fr/2026/03/11/guide-ios-26-installer-sidestore-livecontainer-sideloader-apps-jailbreak
- GitHub runner images (macos-26: Xcode 26.6 default, iOS 26.5 SDK): https://github.com/actions/runner-images/blob/main/images/macos/macos-26-arm64-Readme.md
