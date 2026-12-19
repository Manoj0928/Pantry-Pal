# PantryPal feature and setup notes

## Main navigation

- **Home:** stock summary and priority items to use soon.
- **Pantry:** search, category filter, add, edit and delete inventory records.
- **Expiry:** items ordered by expiry date, with expired and near-expiry status.
- **Shopping:** add items, mark them purchased and delete them.
- **More:** meal suggestions, food insights and account settings.

## Authentication

The app uses Firebase Authentication. It supports email/password registration and sign-in, plus Google sign-in through `google_sign_in`. It no longer silently creates an anonymous account. The app requires Firebase platform configuration before authentication can be used.

### Firebase checklist

1. Create a Firebase project and register the Android application using the Android application ID in `android/app/build.gradle` (or `build.gradle.kts`).
2. Add the generated `google-services.json` file to `android/app/` and apply the Google Services Gradle plugin as required by the current FlutterFire setup.
3. Enable **Email/Password** and **Google** in Firebase Authentication → Sign-in method.
4. Add the Android SHA-1 and SHA-256 signing fingerprints to Firebase project settings.
5. Run `flutter pub get`, then `flutter run` on a configured device.

## Expiry alerts

The dashboard highlights expired and near-expiry items, and the expiry calendar lets users inspect a selected date. These are in-app alerts; scheduled operating-system push notifications are not implemented.

## Food insights limitation

The analytics screen reports the current inventory count, fresh count, near-expiry count, expired count and freshness rate. It does not claim a historical waste reduction or money-saved figure because the current data model does not record disposal events or purchase prices.

## Verification

Run `flutter analyze` and `flutter test` in an installed Flutter environment. Google sign-in must also be tested on an Android device with the correct OAuth configuration. Firebase credentials and device signing keys are intentionally not included in this source archive.


## Appearance and grocery budget

- Dark mode can be enabled from More → Profile and settings. The preference is saved locally and restored on the next launch.
- Each pantry item has an optional purchase cost recorded in Sri Lankan rupees (LKR).
- More → Budget tracker lets the user set a monthly grocery budget and reviews the purchase costs currently recorded against pantry items.
- The budget view is an estimate based on the pantry entries, not a bank feed or a complete transaction ledger. Add the actual purchase cost when creating or editing each item.
- Existing SQLite databases are upgraded to schema version 3; older pantry records receive a default cost of zero.
