# ReFind – Lost & Found (Flutter + Firebase + Gemini)

People post **lost** or **found** items. The app matches them with Gemini and lets the two
people chat. Course project, Android.

## Features
- Sign up / sign in (email + password, with confirm password) and **Google sign in**
- New report (lost / found) with photos, saved in Firestore, photos on Cloudinary
- **Matching**: Gemini scores same-category reports, scores of 60+ are saved as possible matches
- **Chat** in real time: text, photos, **voice messages**, **emoji reactions** (long-press a message)
- **Notifications**: a list (matches + unread chats) and phone notifications for new
  messages and matches while the app is open or in the background. Tapping one opens the chat
  or the matches screen
- Saved items, My reports (resolve / delete), Settings & Privacy

## First run on a new machine
1. Install Git, Flutter and Android Studio. Run `flutter doctor`. Enable USB debugging on the phone.
2. Clone the repo and open a terminal in it.
3. If there is no `android/` folder: `flutter create . --project-name refind --platforms=android`
   then do the **Android setup** below.
4. `flutter pub get`
5. **Firebase files** (if `lib/firebase_options.dart` or `android/app/google-services.json` are missing):
   - `google-services.json`: Firebase Console → Project settings → Your apps → Android → download,
     put it in `android/app/`
   - `firebase_options.dart`:
     `npm install -g firebase-tools`, `dart pub global activate flutterfire_cli`,
     `firebase login`, `flutterfire configure` (pick the team's project, Android).
     The project owner must add your Google account to the Firebase project first.
   - The Android package name must match the one registered in Firebase.
6. Copy `env.json.example` to `env.json` and put the Gemini key in it (ask the owner privately).
   **Never commit `env.json`.**
7. Fill `_cloudName` and `_preset` in `lib/services/image_service.dart` (Cloudinary cloud name and
   the name of an **unsigned** upload preset) if they are not already set.
8. Run:

       flutter run --dart-define-from-file=env.json

   Release APK:

       flutter build apk --release --dart-define-from-file=env.json

## Android setup (once)
1. `android/app/src/main/AndroidManifest.xml`, above `<application>`:

       <uses-permission android:name="android.permission.INTERNET"/>
       <uses-permission android:name="android.permission.RECORD_AUDIO"/>
       <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>

2. `android/app/build.gradle(.kts)` (needed by flutter_local_notifications):
   - inside `compileOptions { ... }` add `isCoreLibraryDesugaringEnabled = true`
     (Groovy: `coreLibraryDesugaringEnabled true`)
   - in `dependencies { ... }` add
     `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`
     (Groovy: `coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'`)
   - `minSdk` must be 23 or higher (voice recording)

## Firebase setup (project owner, once)
- Authentication → Sign-in method: enable **Email/Password** and **Google** (set a support email).
- Firestore Database: create it, then paste `firestore.rules` in Rules and **Publish**
  (publish again whenever the file changes, chat reactions need the latest version).
- **Google sign in needs the SHA-1 of every machine that builds the app**:
  `cd android` then `gradlew signingReport`, copy the SHA-1 of the `debug` key, add it in
  Project settings → your Android app → Add fingerprint. Then download `google-services.json` again.

## Firestore collections
- `users/{uid}`: name, email, createdAt, saved (report ids), settings (toggles)
- `reports/{id}`: userId, type (lost/found), title, category, color, brand, description, place,
  detail, date, photoUrls, status, reporter, reporterSince, createdAt
- `matches/{lostId_foundId}`: lostId, foundId, userIds, score, why, createdAt
- `chats/{sortedUids_reportId}`: userIds, names, reportId, reportTitle, lastAt, lastMessage,
  unread_<uid> → `messages/{id}`: senderId, text, photoUrl, audioUrl, audioSecs,
  reactions {uid: emoji}, createdAt

One chat per report: two people talking about two different items have two chats.

## Code map
- `lib/data.dart`: models and `AppStore` (live Firebase listeners, chat, notifications, saved, settings)
- `lib/nav.dart`: navigation helpers and tap-on-notification routing
- `lib/screens/`: one file per screen
- `lib/services/auth_service.dart`: email and Google sign in
- `lib/services/match_service.dart`: Gemini matching with an offline fallback
- `lib/services/image_service.dart`: Cloudinary upload (photos and voice)
- `lib/services/notification_service.dart`: phone notifications

## Team rules
- Work on your own branch (`feature/<name>`), open a Pull Request, do not push to `main` directly.
- `firestore.rules`, `pubspec.yaml` and `lib/data.dart`: ask the owner before changing them.
- Never commit secrets (`env.json`, keystores). Share the Gemini key privately.

## Limits
- Phone notifications work while the app is open or in the background. They do not arrive
  when the app is fully closed (that needs FCM plus a server, which needs a paid Firebase plan).
- Old `matches` documents made by older versions may use other field names; delete them in the
  Firebase Console if matches look wrong.

## App icon
`assets/icon/` holds the launcher icon. Generate it with `dart run flutter_launcher_icons`.