# Still Study

**Choose what can wait. Set a timer. Start studying.**

Still Study is an offline focus timer for Android and iPhone. Pick a task, choose distracting apps, and decide how long you want to focus. On Android, once you grant optional app-pause access, starting a Study session automatically applies your choices. You can leave Android’s Focus mode alone.

> **Project status** — Android 1.1.0 is a source preview for testing. This repository does not include a public Play Store release or a signed installer. The earlier Android 1.0.2 timer build has no automatic app pause. The iPhone project requires Apple signing and device testing.

## Your first session on Android

After installing the preview through a Google Play test invitation, try a short session first.

1. On **Today**, tap the profile card and select **Study**.
2. Tap **Choose apps to pause**. Select Instagram, WhatsApp, Telegram, or any other eligible apps. Tap **Save selection**.
3. Tap **Enable app pause**. Read the disclosure. If you agree, tap **Agree and open Settings**.
4. In Android’s **Accessibility** settings, find **Still Study • app pause** under downloaded or installed services. Turn it on and return to Still Study. Look for **App pause is connected** and tap **Done**.
5. Enter a task such as *Read chapter 4*, choose **25 min**, and tap **Start session**.
6. Try opening Instagram. If you selected it, you should see **This can wait.** Tap **Return home** to keep studying or **End session** to stop early.

For later sessions, just choose a duration and tap **Start session** while the service stays connected. When time runs out, the pause rule expires automatically. Prefer to skip Accessibility access? Choose **Timer only** and tap **Start timer**.

## Choose a profile

| Android profile | What you choose | What happens during a session |
| --- | --- | --- |
| **Study** | Apps to pause | Still Study shows a pause screen when you open a selected app. |
| **Calls & Essentials** | Apps to keep | Other eligible, non-system apps get a pause screen. System apps and some preinstalled apps remain available. |
| **Timer only** | A duration | The countdown runs with all apps available. |

**Need WhatsApp calls?** Leave WhatsApp off the Study pause list or add it to the apps you keep in Calls & Essentials. Android’s default dialer and essential system screens are excluded from pausing. Check normal incoming calls on your phone before relying on a long session. Sound settings and Do Not Disturb still apply.

## Plan your study time

- Start with a preset from 15 to 120 minutes, enter a custom duration, or choose **Rest of today** for a session ending at midnight. **24 hours** runs for a full day from now.
- Open **Schedule** to set up a one-time session or a weekly routine. Each schedule saves its own app choices. Edit existing schedules separately when your list changes.
- Extend an active session by 15 minutes when the schedule allows, or end it early. **Stop all restrictions** ends the current session and disables future plans.
- In **Settings**, turn on optional session-end alerts or review up to 50 recent sessions. The history measures timer duration. It cannot tell how much you studied.

## Privacy and control

The Android app works without a sign-in or internet permission. It contains no ads or analytics. Your preferences, selected apps, task titles, schedules and optional history stay in local app storage.

- **App selection** uses Android’s list of eligible launchable apps.
- **Optional Accessibility access** lets the service check the app identifier when windows change, even while Still Study is in the background. With consent, it keeps the latest identifier in memory between sessions so it can check a scheduled start. It does not read messages or screen contents, perform gestures, save a log of app openings, or send this information off the phone.
- **Notifications** are optional and used for session-end alerts. Android can notify the app after a reboot to restore schedule timing.
- **To stop app pause**, choose **Settings → Withdraw permission and stop**, then switch off the service in Android Accessibility settings. This also stops your plans. You can still use the timer.
- **To erase history**, choose **Settings → Clear history**. To remove all local settings and records, use **Android Settings → Apps → Still Study → Storage → Clear data**.

## What to expect

App pause is a voluntary reminder. Selected apps may briefly appear before the pause screen, keep running in the background, and deliver notifications. Websites, split screen, certain links and some system screens may remain accessible. Android power management can delay alerts or interrupt the service. You can always end your own session.

| Problem | What to check |
| --- | --- |
| Google Play Protect blocks installation | Keep protection on and cancel the installation. Ask the developer for a Google Play testing invitation when available. Report the warning if it persists. |
| No app-pause option appears | Check the version. Android 1.0.2 supports timers only. |
| An app still opens | Check for **App pause is connected**, confirm the active profile and saved selection, then try opening the app from its launcher icon. Check the schedule’s own selections too. |
| The timer works but alerts are missing | Enable **Session-end alerts** and allow notifications for Still Study in Android settings. |

## For developers

The full source package contains the following projects.

| Path | Contents |
| --- | --- |
| `Android/` | Android Studio project, Java services and a bundled local web interface. Android 8.0 or later. |
| `Android/checks/` | Standalone Java checks for schedules and app-pause decisions. |
| `iOS/` | SwiftUI iPhone project using Screen Time, Family Controls, Managed Settings and Device Activity. |
| `docs/` | Android publishing checklist, privacy draft, artwork and illustrative interface previews. |

**Android** — Open `Android/` in Android Studio with JDK 17 and Android SDK Platform 36 installed. Sync Gradle. From that directory run `./gradlew :app:bundleRelease` on macOS or Linux, or `.\gradlew.bat :app:bundleRelease` on Windows. The default release bundle is unsigned. Follow `docs/Google-Play.md` for signing, policy declarations and closed testing. An Android App Bundle is an upload format for Google Play.

**iPhone** — Open `iOS/StillStudy.xcodeproj` in Xcode on a Mac. Set your identifiers and development team in `iOS/Identity.xcconfig`. Configure Family Controls and the shared App Group for the app and its extensions. Test Screen Time authorization on a physical iPhone running iOS 17 or later. Apple approval for the Family Controls distribution entitlement is required for distribution.

## Report a problem

Open a GitHub issue with your device model, OS version, Still Study version, profile, steps to reproduce and what happened. For installation problems, include the installation source and exact warning. Remove private messages, names, phone numbers and account details from screenshots.
