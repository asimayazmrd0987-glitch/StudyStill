# Still Study 1.2 · Android trial

This branch builds a separate test application, study.still.focus.trial, for Android 8 or later. It does not replace the previously installed version. Stop any older focus sessions before testing. Each new CI run may use a new debug signing key. Install only an APK from a build you trust. Keep Play Protect enabled.

1. Open Still Study 1.2, tap the profile card, select Study and choose the apps to pause.
2. Review the app-pause disclosure, enable **Still Study 1.2 • app pause** in Android Accessibility settings and look for the connected status.
3. First try **Custom** with a short duration and enable Strict focus. Check that a selected app shows its name and unlock time. Check an unselected app, then try the selected app after expiry.
4. Choose **University** for Monday–Friday, 08:00–16:00 in local time. Review apps, times and days. Save and confirm. The current weekday interval takes effect immediately if it has already started.
5. Open a blocked app to see the return-home screen. A strict session prevents ordinary in-app termination, editing the active plan or extending it. Outside that interval edit or delete the schedule in Schedule. Timer-only and Calls & Essentials are separate modes.

The app uses Android accessibility window changes and package names without reading screen contents. Selections stay on the phone. Normal phone calls, system settings and home stay available. If WhatsApp is selected, its calls can be affected. Notifications and websites are not filtered. Device power settings, split screen, permission withdrawal, clock changes and force-stop can affect coverage. This is a voluntary focus aid. You retain control of Android permissions and uninstall. A Play Protect warning means you should cancel the installation and use a reviewed distribution channel.

## Build

Use Android SDK 36, JDK 17 and Gradle 8.13. From Android run node checks/strict-ui.cjs followed by gradle :app:assembleDebug. The Actions job also checks strict time boundaries, validates package metadata, verifies APK signing and produces app.apk and a SHA-256 file.
