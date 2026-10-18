# ReFind (Flutter UI, local demo data)

All screens from the design, running on in-memory data. No Firebase or backend yet.

## Run
1. Put this folder anywhere and open a terminal in it.
2. Generate the platform folders (android/ios) once:
   `flutter create . --project-name refind --platforms=android`
3. `flutter pub get`
4. `flutter run` (or `flutter build apk --release`)

## Where things are
- `lib/data.dart`   models + demo data (`AppStore`). Replace this with Firebase later.
- `lib/theme.dart`  colours and fonts (fonts are bundled, work offline).
- `lib/widgets.dart` shared widgets (cards, chips, buttons, fields).
- `lib/nav.dart`    navigation helpers and tab state.
- `lib/screens/`    one file per screen.
