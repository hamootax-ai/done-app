# Install Done. on your iPhone (free, from your Windows PC)

About 20 minutes, done once. Everything is free. Nothing here asks for a card or a payment.
If a screen looks a little different from what's written, look for the closest matching button.

You need: your Windows PC, your iPhone, its cable, and your Apple ID email + password.

---

## Part 1: prepare the PC (once)

1. **iTunes.** Open https://www.apple.com/itunes/download/win64 and install it.
   - If you already have iTunes from the **Microsoft Store**, uninstall that one first. Sideloadly needs the website version.
2. **iCloud.** Install iCloud for Windows from Apple's website (again, not the Microsoft Store version). You don't need to sign in to it.
3. **Sideloadly.** Open https://sideloadly.io, click the Windows download, and install it.
4. Restart the PC.

## Part 2: connect the iPhone (once)

5. Plug the iPhone into the PC with the cable and unlock the iPhone.
6. On the iPhone, tap **Trust**, then type your passcode.
7. Open **iTunes** on the PC and click the small **iPhone icon** near the top left.
8. In **Summary**, scroll to **Options**, tick **"Sync with this iPhone over Wi-Fi"**, then click **Apply**.
   This is what lets the app refresh itself over Wi-Fi later.

## Part 3: install Done.

9. Download the app file: https://github.com/hamootax-ai/done-app/releases/latest/download/Done.ipa
10. Open **Sideloadly**.
11. Drag **Done.ipa** onto the IPA box at the top left of Sideloadly.
12. **iDevice**: pick your iPhone. **Apple account**: type your Apple ID email.
13. Make sure the **automatic refresh** option is ticked (it may say "Automatic refresh via Sideloadly Daemon").
    **Don't change the Bundle ID** or anything else under Advanced options.
14. Click **Start**. Type your Apple ID password when asked, then the 6-digit code that appears on your iPhone.
    The password goes only to Apple.
15. Wait until Sideloadly says **Done**.

## Part 4: let the iPhone open it (once)

16. On the iPhone, go to **Settings → Privacy & Security → Developer Mode** and turn it **On**.
    The iPhone restarts. After it restarts, tap **Turn On** and type your passcode.
    (If you don't see Developer Mode, do steps 11-15 again, and it will appear.)
17. Go to **Settings → General → VPN & Device Management**, tap your Apple ID email, then tap **Trust**.

## Part 5: first open and quick test (2 minutes)

18. Open **Done.** and tap **Allow** for notifications, then **Allow** for alarms.
19. Tap the **gear** (top right) and tap **Test alarm**. Lock the iPhone and flip the **Silent switch** on.
    It should ring in about 15 seconds. Tell me if it rings.
20. Tap **Test check-in**. When it arrives, **press and hold it**, and you should see 4 buttons.
21. Tap **Full test**. An alarm rings in about 2 minutes. Press **Stop**, not Done.
    About 2 minutes later a check-in asks if you did it. Try **Not yet**, then **Yes, completed**.
22. Optional, if you use Focus modes: **Settings → Focus → (your Focus) → Apps → Add "Done."**
    That way check-ins also come through during Focus. Alarms come through anyway.

---

## Keeping it working (automatic)

- Free apps stop opening after **7 days** unless refreshed. The **Sideloadly Daemon** refreshes Done. by itself when:
  - your **PC is on**, and
  - the iPhone is on the **same Wi-Fi** with its screen on for a moment (just using your phone near the PC is enough).
- Keep Sideloadly allowed to **start with Windows** (Sideloadly settings). Its small icon sits near the clock.
- If Done. ever won't open: plug in the cable, open Sideloadly, and do steps 11-15 again with the **same Done.ipa and the same Apple ID**.
  **Your reminders and history stay.**

## Updating to a new version

Download the new `Done.ipa` (same link as step 9), then repeat steps 11-15 with the same Apple ID. Your data stays.

## Never do these (they erase your reminders)

- Don't **delete** the Done. app from the iPhone.
- Don't install it with a **different Apple ID**.
- Don't change the **Bundle ID** in Sideloadly.
