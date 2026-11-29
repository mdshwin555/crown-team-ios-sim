# Crown Team

Flutter app for lectures, exams, review sheets, chat, and study tasks.

## Toolchain

- Flutter 3.47.7 / Dart 3.13.5 or a compatible newer stable release.
- Android compile SDK 37, Gradle 9.5.0, AGP 9.3.3, Kotlin 2.4.21. The target SDK remains Flutter's stable default.
- iOS deployment target: 15.5. Build and export iOS on macOS with Xcode and CocoaPods.
- Bundle ID: `com.crownteam.app`. Apple development team: `MD8PG3Y2GH`.
- Version: `1.2.1+145`. Xcode reads the version and build number from `pubspec.yaml`.

## iOS release

Use the existing App Store Connect app and signing credentials held by the release team.
The Xcode project, workspace, shared Runner scheme, CocoaPods configuration, and app icons are tracked.
Pods, generated Flutter files, provisioning profiles, and signing keys are generated or supplied on the Mac.

```sh
flutter clean
flutter pub get
cd ios
pod install --repo-update
cd ..
flutter build ipa --release
```

Open `ios/Runner.xcworkspace` when using Xcode. Verify the Archive in Organizer before uploading it to App Store Connect.
The current PDF viewer uses `pdfrx`; the previous PDFTron pods and license are not required by the build.

Build 145 adopts the UIScene lifecycle required by Xcode 27 / iPadOS 27. Build 144 crashed at launch in
`UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption` before Dart started. `Info.plist` now connects
the Main storyboard through `FlutterSceneDelegate`, and plugins register when the implicit Flutter engine initializes.
The local notification background registrant and launch-time notification delegate are retained.

Before resubmitting, run RunnerTests from the Runner scheme on an iPadOS 27 simulator, then test the signed release build
on an iPad: cold launch, background/resume, login, opening a free lecture, and a local notification.
Windows checks cannot validate native iOS launch. Upload build 145 or a higher unused build number; do not reuse 144.

For Firebase push notifications on iOS, supply the Firebase iOS app's `GoogleService-Info.plist` as a Runner resource,
and configure the release team's Push Notifications capability and APNs credentials. This configuration is not present
in this repository; without it, remote push notifications are disabled gracefully. Local task reminders work independently.

## Backend

Production API: `https://crownteamapp.com/api`. Override with `--dart-define=API_BASE_URL=...` for local development.
Access to lectures and subscriptions is decided by the server, including the App Store review account.
Account deletion calls authenticated `POST /profile/delete` with `{"confirm": true}` and clears local account data only after success.

## Validation

```sh
flutter analyze
flutter test
flutter build apk --release
```

Android release signing uses the existing `CM_KEYSTORE_PATH` (or `CM_KEYSTORE`), `CM_KEYSTORE_PASSWORD`,
`CM_KEY_ALIAS`, and `CM_KEY_PASSWORD` environment variables when `CI=true`.
Local Android release builds retain the debug-signing fallback for device testing.

## Store release configuration

- Google Play application ID: `com.crownteam.android`; iOS remains `com.crownteam.app`.
- Codemagic workflow: `Store Release 1.2.1` retains the Android signing configuration. Build and upload the current iOS release locally.
- Android signing material and the recovery ZIP are kept under the ignored `.release-secrets/` directory.
  The ZIP includes the keystore, alias, both passwords, certificate, and certificate fingerprints.
- Keep native symbol generation enabled for release bundles. Setting `debugSymbolLevel` to `none`
  causes Flutter's post-build bundle validation to fail.
- The Sport Spot L.L.C Play account is the production target. The older Estilla listing remains a separate closed test.

## iOS course access

iOS behaves like Android: paid lectures and quizzes are listed, and students activate subscriptions with a code or QR scan. To ship iOS with free content only (paid access and external activation disabled), set `_iosFreeContentOnly` to `true` in `lib/core/config/platform_features.dart`.

Build and upload iOS locally through Xcode; do not use Codemagic for this iOS submission. Review access uses the existing phone account and reusable OTP stored in App Store Connect.

The Arabic update prompt remains enabled on iOS and Android through `upgrader`. It checks the official store listing for the installed package at startup and on resume, and offers Update or Later when a newer version is published. Missing listings and offline checks do not block app use. It opens the App Store or Google Play; it does not download executable code or link to course purchases.

The UI uses Flutter's standalone `material_ui` and `cupertino_ui` packages, including their localization delegates. The official compatibility bridge supplies the older dialog widgets still used by `upgrader`. The root navigator mounts before the first update prompt can appear.

Direct Dart dependencies are current as of 17 October 2026. Keep `pubspec.lock` and `ios/Podfile.lock` tracked for repeatable release builds; SDK-constrained transitive packages remain at Flutter-compatible versions.
