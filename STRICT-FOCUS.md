# Still Study Home 1.2.1

The trial download on this branch is now **Still Study Home** for Android 8+. This optional launcher uses no Android permissions or background service. It has its own storage and icon entry. You can keep your existing Still Study installation. Plans do not transfer automatically.

## Try a short session

1. Keep Google Play Protect on. If Android blocks installation, stop there. The app cannot override that decision.
2. Open Still Study Home. Tap **Choose apps to pause** and select a nonessential app you can test with. Pick **Custom** for a short session, enable **Strict focus**, start and confirm.
3. Tap **Open my apps**. Select your test app from that list and check the time in the pause dialog. Try an unselected app. After the session, try the first app again.
4. Optional — tap **Choose default home app** and select Still Study Home to reach the list with your Home button. Tap **Focus** to return to the planner. To switch back, use the same default home menu and select your original launcher.
5. For classes, choose **University**, tap **Pause · 0 apps** (or the current count), select your apps and confirm the days and times. Save and confirm. The default is Monday through Friday from 08:00 to 16:00. You can change inactive plans under Schedule.

## Limits

Only launches through this app list are checked. Apps already open keep running. Recents, notifications, other launchers, deep links and websites remain available. Phone, Settings and emergency functions remain accessible. During Strict focus the active session cannot be edited, ended early or extended inside the planner. Your device settings and app uninstall controls remain yours. Changes to the device clock affect the schedule. History can miss sessions while the app is closed.

## Developer notes

The home module uses application ID study.still.focus.home. It requests no Android permissions. Use JDK 17, SDK 36 and Gradle 8.13. From Android run `node checks/home-ui.cjs` and `gradle :home:assembleDebug`. The CI job also checks schedule rules, verifies signing and rejects permissions or services in the built launcher manifest. Debug keys can vary per run, so this trial is for fresh installs. Use a stable signing key for distributed updates.

The separate app module retains the original 1.2 Accessibility-based blocker. To test it through Google Play, use Android Studio to generate a signed bundle for the app module with your upload key. Use Play Console testing, complete all required disclosures and declarations including Accessibility use, privacy and Data safety, and invite testers via the opt-in link. Google decides eligibility and review. Never ask testers to disable Play Protect. The home module is a separate product and cannot upgrade the app module in place.
