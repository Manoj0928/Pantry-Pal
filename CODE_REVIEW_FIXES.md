# PantryPal code review and fixes

## Fixes applied

1. **Meal Ideas shortcut navigation** — the dashboard shortcut previously selected tab index 4 (the More tab) instead of opening the Meal Ideas screen. It now navigates directly to `MealIdeasScreen`.
2. **Dark mode consistency** — the dashboard item icon surfaces, pantry item icon surfaces, and Meal Ideas cards/banner used fixed light colours. They now use the active theme's colour scheme.
3. **REST API budget data** — the backend pantry-item Zod schema did not include `cost`, although the Flutter model and budget tracker use it. The API schema now accepts a finite, non-negative purchase cost and defaults it to `0`.
4. **Backend regression tests** — added tests for default cost, valid cost preservation, and invalid negative/non-finite costs.

## Verification limitation

The supplied environment did not provide a runnable Flutter/Dart SDK (`flutter` and `dart` commands returned permission errors). Backend dependency installation did not complete within the available execution window. Therefore no successful `flutter analyze`, `flutter test`, TypeScript build, or backend test run is claimed.

After extracting the project, run:

```bash
# From PantryPal/
flutter pub get
dart format lib test
flutter analyze
flutter test

# From PantryPal/backend/
npm install
npm run build
npm test
```

Firebase platform configuration and authentication providers are still required for sign-in and API synchronisation. The Flutter client has now been updated to call the Express REST API through `PantryApiClient`; local changes remain queued when API requests fail. This new integration still needs to be built and tested on the developer machine and a real Android device.

## Second review pass (logic and compile fixes)

- **Compile error**: `MealIdeasScreen` used `const Row` containing `Theme.of(context)`; fixed. Also removed hard-coded white cards (dark mode) and made ingredient matching tolerant ("Milk" matches "Fresh milk").
- **Shopping list crash on Android/iOS**: SQLite cannot store a bool; `isBought` is now stored as 0/1.
- **No sync after login**: the sign-in screen was disposed before its sync ran. `PantryShell` now syncs on start.
- **Sync stuck forever**: Firestore rules denied deleting a document that never reached the cloud, and one failed operation aborted the whole outbox. Rules allow it now; failures are per-operation and retried.
- **Deleted items came back**: remote deletions were never applied locally. Sync now removes local records missing from the cloud (unless pending).
- **Cloud documents broke SQLite**: extra/Timestamp fields (e.g. from the REST API) are filtered/converted. The API now writes ISO-string timestamps.
- **Dates**: expiry stored as UTC ISO (required by the API's `datetime()` schema) and read back as local time so the calendar day never shifts.
- **Demo data returning**: seeding runs once only; on sign-out, once synced, device data is cleared so the next account never sees it.
- **Expiry calendar** labelled every future item "Use soon"; now Fresh / Use soon / Expired. Date picker no longer crashes on old expiry dates.

Earlier verification notes refer to a prior source revision and should not be treated as evidence for the REST API client integration added later. Re-run `npm run build`, `npm test`, `flutter pub get`, `flutter analyze` and `flutter test` against this exact archive before claiming success.
