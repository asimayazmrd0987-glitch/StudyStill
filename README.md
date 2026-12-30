<div align="center">
  <img src="https://raw.githubusercontent.com/asimayazmrd0987-glitch/StudyStill/fef3b0255525c153689b51a09709bb394d8a6b15/Android/app/src/main/res/drawable-nodpi/icon.png" alt="" width="78">
  <h1>App Block</h1>
  <p>Choose the apps that can wait. Set one timer. Get back to what matters.</p>
  <p><strong>Android 8.0+</strong> &nbsp; · &nbsp; Version 2.1 &nbsp; · &nbsp; Offline &nbsp; · &nbsp; No account required</p>
  <h3><a href="https://raw.githubusercontent.com/asimayazmrd0987-glitch/StudyStill/fef3b0255525c153689b51a09709bb394d8a6b15/downloads/AppBlock-2.1.apk">Download App Block 2.1 for Android ↓</a></h3>
  <p><a href="https://github.com/asimayazmrd0987-glitch/StudyStill/actions/runs/52779317701">Android test run</a> &nbsp; · &nbsp; <a href="https://github.com/asimayazmrd0987-glitch/StudyStill/issues">Report an issue</a></p>
</div>

App Block puts a countdown screen over the apps you select. For example, you can block social media for 25 minutes while keeping your notes, maps and phone available. All selected apps unlock together when the timer reaches zero.

**Once you start, there’s no in-app option to pause, shorten or cancel the timer.** You can leave App Block and use other apps normally.

<p align="center">
  <img src="assets/app-block-2.1/selected.png" alt="Two apps selected" width="23%">
  <img src="assets/app-block-2.1/entered.png" alt="45 seconds entered" width="23%">
  <img src="assets/app-block-2.1/running.png" alt="Active timer" width="23%">
  <img src="assets/app-block-2.1/blocked-alpha.png" alt="Selected app covered by the countdown" width="23%">
</p>
<p align="center"><sub>App selection · Duration · Active timer · Block screen<br>Android 14 emulator with test apps</sub></p>

## Try a 30-second block

1. **Install the APK.** Open the download above on your Android phone. Tap the file in Downloads and choose **Install**. The signed preview installs separately from version 2.0. Open **App Block 2.1**.
2. **Choose an app.** Tap **App Blocker**, search for a nonessential app, select it and tap **Done**. You can select several apps across different searches.
3. **Set the duration.** Enter `00` hours, `00` minutes and `30` seconds. The supported range is one second to 99 hours, 59 minutes and 59 seconds.
4. **Complete the one-time setup.** Review the two access requests below. For each one, choose **App Block 2.1** in Android Settings, enable access if you agree, then return to the app.
5. **Start the timer.** Tap **Done** again. Open the selected app to see the countdown. Tap **Go to Home screen** and try an unselected app. When the timer ends, reopen the selected app to confirm access has returned.

> [!IMPORTANT]
> This is a signed Android preview distributed through GitHub. Keep Google Play Protect enabled. If Android blocks the installation, stop and report the exact warning.

## Permissions and privacy

| Android setting | Why App Block uses it |
| --- | --- |
| **Usage Access** | Checks recent app activity during a session to identify which app is in front. |
| **Display over other apps** | Shows the countdown over a selected app and intercepts taps on the covered screen. |
| **Notifications** · optional on Android 13+ | Shows the active countdown in the notification area. |

The first two permissions are required for blocking. If you need to find them manually, search Android Settings for **Special app access**. Menu names vary by phone.

App Block 2.1 stores the selected app identifiers and timing information on your device. It requests no internet permission, reads no screen contents and uses no Accessibility service. A foreground service checks apps during the timer. After a restart, App Block tries to resume an unfinished session if Android allows it.

## What to expect

- **Essential apps stay available.** The picker excludes the Home screen, Android Settings, the phone dialer and other protected system components.
- **A blocked app may appear briefly.** Android can take a moment to report an app switch. Apps can still send notifications or play audio behind the block screen.
- **You retain control of your phone.** Android’s permission, force-stop and uninstall controls remain available. Use App Block for personal focus. It cannot guarantee device-wide enforcement.

<details>
<summary><strong>Troubleshooting</strong></summary>

| Symptom | What to check |
| --- | --- |
| **Done** is unavailable | Select at least one app, set a nonzero duration, keep minutes and seconds under 60, and complete both access requests. |
| An app is missing | Check that it has a launcher icon and belongs to your current Android profile. Cloned apps, work-profile apps and protected components may be unavailable. |
| The timer runs but the block screen is missing | Check both permissions for **App Block 2.1**, reopen it and try another app. Some apps reject overlays. Split screen and battery restrictions can also affect blocking. |
| The interface is blank | Update Android System WebView and Chrome through Google Play, then reopen App Block. |

When [reporting a problem](https://github.com/asimayazmrd0987-glitch/StudyStill/issues), include the phone model, Android version, app version and steps to reproduce it. Remove private information from screenshots.

</details>

## Android verification

The [automated test](https://github.com/asimayazmrd0987-glitch/StudyStill/blob/fef3b0255525c153689b51a09709bb394d8a6b15/verify21/device.py) ran the linked APK on two Android emulators. Each used a 45-second timer, two selected test apps and one unselected app. The test apps recorded taps before, during and after the block.

| Emulator | Taps received by blocked apps | Unselected app | Block screen removed |
| --- | ---: | --- | ---: |
| Android 9 · API 28 | 0 of 8 | 2 of 2 taps | 45.33 s |
| Android 14 · API 34 | 0 of 8 | 2 of 2 taps | 45.12 s |

Both selected apps received taps again after expiry. The test also checked leaving and reopening App Block and verified that the service stopped. The emulators had permissions set in advance. Results can vary on physical phones and during longer sessions.

<details>
<summary><strong>Verify the APK download</strong></summary>

The download links to the exact build used in the [successful test run](https://github.com/asimayazmrd0987-glitch/StudyStill/actions/runs/52779317701). Its Android package is `study.still.focus.home.preview`, version code `11`.

From the folder containing the APK, compute its SHA-256 digest. On Windows PowerShell, run

```powershell
Get-FileHash .\AppBlock-2.1.apk -Algorithm SHA256
```

On macOS or Linux, run

```sh
shasum -a 256 AppBlock-2.1.apk
```

Compare the result with the expected value below, ignoring letter case. If it differs, do not install the file.

```text
b3c7484b521f29d229dcbdf05a2186af3dd565187fb8bd49f226ff028565bd8b
```

</details>

## About this repository

This repository also contains the earlier **Still Study** projects. The [Android project](https://github.com/asimayazmrd0987-glitch/StudyStill/tree/main/Android) contains earlier app and launcher modules with different setup instructions. For the tested App Block 2.1 build, use the APK above. The [iPhone project](https://github.com/asimayazmrd0987-glitch/StudyStill/tree/main/iOS) requires Xcode, Apple signing and Screen Time configuration. The APK runs on Android only.
