# Still Study • Android testing and Google Play submission

**Goal** — Install a reviewed test build through Google Play and check automatic app pause on your phone. The 1.1.0 project is a development preview. No submission or approval has taken place.

Play Protect can block an app at installation before any code runs. A warning about sensitive access alone does not identify the exact cause. The optional Accessibility service is relevant because Android treats that access as sensitive. Signing a build, publishing source on GitHub or submitting to Google Play cannot guarantee acceptance or prevent a warning. Keep Play Protect turned on.

## 1. Prepare the project

1. Extract the source ZIP. Use the folder containing `README.md`, `Android`, `iOS` and `docs` as your GitHub repository root. Commit the extracted files so GitHub can display the README. Keep keys, passwords and personal configuration outside the repository.
2. Install [Android Studio](https://developer.android.com/studio). Open the **Android** folder, allow Gradle to sync and install Android SDK Platform 36 in SDK Manager. Use a compatible Gradle JDK such as JDK 17. The Gradle wrapper is included.
3. Check the application ID in `Android/app/build.gradle`. This preview uses `study.still.focus`, version 1.1.0, code 4. If this is an existing Play app, keep its registered application ID and use a version code higher than any previously uploaded. For a new app, choose a permanent unique ID you control before the first upload. If you change it, update the pause activity’s task affinity in `AndroidManifest.xml` to match the new ID plus `.pause`. Leave the Java namespace unchanged.
4. Run the tests in `Android/checks/README.md`. Use an Android Studio emulator for an initial development run and a real phone for final verification. A browser preview cannot test Android system access.

## 2. Sign your own Android App Bundle

1. In Android Studio choose **Build → Generate Signed Bundle / APK → Android App Bundle** and select the **app** module.
2. For a new app, choose **Create new** and store your upload keystore outside this repository. Save the alias and passwords privately and make a secure backup. For an existing app, use its registered upload key.
3. Choose **release**, finish the wizard and use **Locate** to find the signed `.aab` file. Upload it in Play Console. Users install from Google Play, which delivers the appropriate signed APKs for their phones.

## 3. Describe the feature honestly

Create or open the app in [Google Play Console](https://play.google.com/console/). Complete account verification, the store listing and required **App content** forms, including the privacy policy, Data safety, target audience, content rating and AccessibilityService declaration. Check the live Console for current requirements.

- Still Study is a productivity app. Keep `isAccessibilityTool=false`. Explain that a timer alone cannot identify an opened app and that the optional rule requires the user’s selections, active consent and session time. Evaluate any more narrowly scoped APIs available for your final feature set.
- Explain access to app identifiers and the installed-app picker accurately. Distinguish on-device processing from off-device collection when answering each form. Check every included dependency before submitting.
- Complete `docs/Privacy-draft.md` with a real publisher identity, date and contact. Review it against the release build. Publish the final policy at a public, working web address, enter that address in Play Console and make the policy available inside the app before submitting. The preview’s in-app privacy summary alone is not a published policy.
- Record a short video of the actual build. Show launch, the app picker, the entire disclosure, **Decline**, and use of **Timer only**. Return to **Study**, trigger the disclosure again, choose **Agree and open Settings**, enable the service, then show a selected app being paused during a session. End the session, reopen that app and demonstrate how to withdraw permission. Use a test account with no personal messages visible. Give reviewers a working video link.

**Suggested wording for the store listing**

> Still Study helps you focus with timers and scheduled sessions. If you enable optional app pause, Still Study uses Android AccessibilityService to check which app opens on window changes, including in the background. It keeps the latest app identifier in memory and shows a pause screen when your session rules match. App choices stay on your device. Still Study does not read screen contents, perform gestures or share app activity. You can turn access off at any time or use the timer alone.

Review the [AccessibilityService policy and video requirements](https://support.google.com/googleplay/android-developer/answer/10964491?hl=en). The policy distinguishes narrow, user-defined rules from autonomous actions. Google evaluates the actual implementation, disclosure and declaration.

## 4. Invite testers through Google Play

1. In **Testing → Closed testing**, create or select a track. Choose the countries you support and add a tester email list including the Google account used on your phone.
2. Create a release. Follow the Play App Signing prompts and upload the signed bundle. Enter release notes, resolve Console errors and submit the changes for any required review.
3. Once the track is available, copy its opt-in link. On the phone, open the link with the invited account, join the test and install from Google Play. A testing invitation only works for eligible accounts.
4. If Android reports a signature conflict with a previous local build, preserve any important session details before removing the old build. Uninstalling erases local data. A Play Protect warning is a separate issue.

See [Google’s testing guide](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en). For qualifying new personal developer accounts, Google requires at least 12 testers opted into a closed test continuously for 14 days before applying for production access. Check the [current account requirements](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en). Testing access does not guarantee production approval.

## 5. Verify on a phone with Play Protect enabled

- [ ] Decline access. Start a timer and confirm every app remains available.
- [ ] Enable app pause through the disclosure. Confirm **App pause is connected**. Select Instagram and WhatsApp in Study. Leave a third app unselected.
- [ ] Choose **Custom** and start a two-minute session without touching Android Focus mode. Open each selected app from Home and confirm the pause screen appears. Check the third app opens normally.
- [ ] Use **Return home** and reopen a selected app. Wait for expiry and check both apps open normally. Repeat with **End session**.
- [ ] Check an ordinary phone call, notification taps, screen lock, split screen and a scheduled start. Never place an emergency call as a test.
- [ ] Withdraw consent and turn off the service in Android settings. Confirm no pause screen appears and timers remain usable. Repeat on the phone model that showed the original warning.

## If a warning appears

Keep protection enabled and stop the installation. Record the exact warning, app ID, version code, install source, phone model and Android version. If the Play release is rejected, review the decision in Play Console and address the cited issue. If you believe Play Protect incorrectly flagged the app, use the developer appeal link in [Google’s Play Protect help](https://support.google.com/googleplay/answer/2812853?hl=en). Keep the timer-only version available for users who decline access or cannot use the service.
