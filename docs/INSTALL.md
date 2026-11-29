# Install Done. on your iPhone (free, from your Windows PC)

About 20 minutes, done once. Everything is free. Nothing here asks for a card or a payment.
If a screen looks a little different from what's written, look for the closest matching button.

You need:
- your Windows PC
- your iPhone 14 Pro Max (iOS 26 or newer)
- its charging cable
- your Apple ID email and password

---

## Part 1: prepare the PC (once)

1. Open https://www.apple.com/itunes/download/win64 and install **iTunes**.
   It also installs the Apple drivers that let the PC see your iPhone.
   - Already have iTunes from the **Microsoft Store**? Uninstall that one first. Sideloadly needs the website version.
2. Open https://www.apple.com/icloud/setup/pc.html and install **iCloud for Windows**, using the website download link
   (not the Microsoft Store). You don't need to sign in to it.
3. Open https://sideloadly.io and click **Download for Windows**. Install it.
4. Restart the PC.

## Part 2: connect the iPhone (once)

5. Plug the iPhone into the PC with the cable.
6. Unlock the iPhone. Tap **Trust**, then type your passcode.
7. On the PC, open **iTunes**. Click the small **iPhone icon** near the top left.
8. Click **Summary** on the left.
9. Scroll down to **Options** and tick **"Sync with this iPhone over Wi-Fi"**.
10. Click **Apply** (bottom right). You can close iTunes now.
    This is what lets the app refresh itself over Wi-Fi later.

## Part 3: install Done.

11. Download the app file: **https://github.com/hamootax-ai/done-app/releases/latest/download/Done.ipa**
    It goes to your Downloads folder.
12. Open **Sideloadly**.
13. Drag **Done.ipa** from Downloads onto the IPA icon at the top left of Sideloadly.
14. **iDevice**: choose your iPhone.
15. **Apple account**: type your Apple ID email.
16. Make sure the **automatic refresh** box is ticked. It may say "Automatic refresh via Sideloadly Daemon".
17. Don't change anything under **Advanced options**, especially not the Bundle ID.
18. Click **Start**.
19. Type your Apple ID password when asked. It goes only to Apple.
20. Your iPhone shows a 6-digit code. Type it into Sideloadly.
21. Wait until Sideloadly says **Done**.

## Part 4: let the iPhone open it (once)

22. On the iPhone, open **Settings → Privacy & Security**.
23. Scroll to the bottom and tap **Developer Mode**. Turn it **On** and tap **Restart**.
    (If you don't see Developer Mode, do steps 13-21 again, and it will appear.)
24. After the restart, tap **Turn On** and type your passcode.
25. Open **Settings → General → VPN & Device Management**.
26. Tap your Apple ID email, then tap **Trust**, and **Trust** again.

## Part 5: first open and the alarm test (2 minutes)

27. Open **Done.** from the Home Screen.
28. Tap **Allow** for notifications.
29. Tap **Allow** for alarms.
30. Tap the **gear** (top right), then **Test alarm (rings in 15 s)**.
31. Right away, lock the iPhone (side button) and flip the **Silent switch** on the left side,
    so you see orange.
32. Wait. It should **ring** within about 15 seconds, even in Silent. Tell Claude if it rang or not.
33. Flip the Silent switch back if you like.

**Optional extra tests** (gear screen):
- **Test check-in**: when it arrives, **press and hold** it. You should see 4 buttons.
- **Full test**: an alarm rings in about 2 minutes. Press **Stop**, not Done.
  About 2 minutes later a check-in asks if you did it. Try **Not yet**, then **Yes, completed**.
- **If you use Focus modes**: open **Settings → Focus → (your Focus) → Apps** and add **Done.**
  Then check-ins also come through during Focus. Alarms always come through.

---

## Keeping it working (automatic)

Free apps stop opening after **7 days** unless they are refreshed. Sideloadly refreshes Done. by itself when:
- your **PC is on** with Sideloadly running (its small icon sits near the clock), and
- the iPhone is on the **same Wi-Fi** with its screen on for a moment. Just using your phone at home is enough.

Keep Sideloadly allowed to **start with Windows** (in Sideloadly's settings).

If Done. ever won't open: plug in the cable and do steps 12-21 again, with the **same Done.ipa and the same Apple ID**.
**Your reminders and history stay.**

## Updating to a new version

Repeat steps 11-21 with the same Apple ID. Step 11's link always gives the newest version. Your data stays.

## Never do these (they erase your reminders)

- Don't **delete** the Done. app from the iPhone.
- Don't install it with a **different Apple ID**.
- Don't change the **Bundle ID** in Sideloadly.
