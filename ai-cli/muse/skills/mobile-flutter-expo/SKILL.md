---
name: mobile-flutter-expo
description: Build, test, and release the Kube Flutter app and Dana Expo app.
---

# Mobile Flutter Expo

Use for `kube-app-flutter` (Flutter, `kube_ai`) and `karbar` (Expo) work.

## Flutter

- Run from `kube-app-flutter/`.
- Install: `flutter pub get`.
- Analyze: `dart analyze`.
- Test: `flutter test`.
- Generate code when models change: `dart run build_runner build --delete-conflicting-outputs` (freezed, json_serializable, envied, injectable).
- Secrets: use `decrypt_secrets.sh` / `encrypt_secrets.sh`; never commit `keystore/` or `google-services.json`.
- Localization: check `l10n.yaml` after string changes.
- Firebase: keep `firebase.json` and `lib/firebase_options.dart` in sync for project `kubemoney-ai`.
- Build: `flutter build apk` or `flutter build ipa`.

## Expo

- Run from `karbar/`.
- Install: `npm install` or `yarn install`.
- Start: `npx expo start`.
- Builds use `eas.json` profiles: `development`, `preview`, `production` with `APP_VARIANT`.
- Build: `eas build --profile preview` then `eas build --profile production`.
- Submit: `eas submit -p ios` / `eas submit -p android`.
