# PackWise

PackWise is a Flutter app for planning trips and organizing reusable packing
gear. Login uses a name and valid email only; no account, password, or network
connection is required.

## Local profile and data

The name and email are saved on this device. The session remains active until
Logout is selected. Trips, checklist items, templates, categories, and Gear
Library items are also stored locally and kept separate by the entered email.
Nothing is synchronized to a server. Checklist sharing between accounts is
unavailable in local-only mode.

## Run

From this directory:

```powershell
flutter pub get
flutter run -d chrome --web-port=8080
flutter run
flutter build apk --release
```

The Android and iOS platform projects are included. The Android/iOS application
identifier is `com.example.packwise`.
