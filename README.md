# PantryPal — Smart Kitchen & Food Waste Management

PantryPal is an offline-first Flutter mobile application for managing household food inventory, monitoring expiry dates, preparing shopping lists and suggesting simple meal ideas from available ingredients. It is designed for the CI6330 Mobile Application Development coursework (Food and Drink domain).

## Core features

- Dashboard with pantry totals, expired items and items expiring within three days.
- Pantry inventory: create, read, update, search, filter and delete food items.
- Item fields: name, category, quantity, unit, storage location, expiry date, notes and opened status.
- Shopping list with add, tick-off and delete operations.
- Meal ideas ranked to prioritise matching ingredients that are close to expiry.
- Expiry view ordered by date, plus current-stock freshness analytics and an account profile screen.
- Firebase Authentication with Google and email/password sign-in, registration and sign-out.
- Offline-first persistence using SQLite on Android/iOS and SharedPreferences in the web preview.
- Firebase Authentication (Google and email/password) and Cloud Firestore synchronisation when Firebase is configured.
- Express/TypeScript REST API with authenticated GET, POST, PUT and DELETE endpoints.
- Provider state management and reusable custom UI components.

## Architecture

```mermaid
flowchart TD
  UI[Flutter screens and custom widgets] --> State[Provider: PantryState]
  State --> Repo[PantryRepository]
  Repo --> Local[LocalStore: SQLite / SharedPreferences]
  State --> Sync[PantrySyncService]
  Sync --> APIClient[PantryApiClient: HTTP GET/POST/PUT/DELETE]
  APIClient --> API[Express REST API]
  API --> Auth[Firebase ID token middleware]
  Auth --> Cloud[Cloud Firestore]
  Sync --> Local[LocalStore: SQLite / SharedPreferences]
```

- **Presentation:** `lib/app.dart` contains the dashboard, inventory, item form, shopping, meal ideas and account screens.
- **State:** `lib/state/pantry_state.dart` exposes inventory, search/filter state, shopping-list actions and sync status through Provider.
- **Domain model:** `lib/models/pantry_item.dart` defines pantry item fields, expiry calculations and serialisation.
- **Data access:** `lib/data/pantry_repository.dart` validates user input and coordinates local CRUD.
- **Persistence:** `lib/data/local_store.dart` stores local records and an outbox of pending cloud operations.
- **API client:** `lib/services/pantry_api_client.dart` sends authenticated HTTP requests to the Express API using the current Firebase ID token.
- **Cloud service:** `lib/services/pantry_sync_service.dart` uploads queued changes through the REST API (POST for new items, PUT for existing items, DELETE for removals) and then pulls the signed-in user's records.
- **REST API:** `backend/src/routes/pantry.ts` implements authenticated pantry CRUD endpoints; Zod validates incoming data.

## Setup

1. Install Flutter stable (Dart 3.9 or later), Android Studio and an Android emulator/device.
2. Open this project folder and run:

   ```bash
   flutter pub get
   dart format lib test
   flutter analyze
   flutter test
   flutter run
   ```

3. Configure Firebase for Android using FlutterFire / the native Android Firebase configuration. Enable **Email/Password** and **Google** sign-in and create a Cloud Firestore database. Add Android SHA-1 and SHA-256 fingerprints for Google OAuth.
4. Deploy `firebase/firestore.rules`. The rules restrict pantry records to the signed-in Firebase UID that owns them.
5. If Firebase is not configured, the sign-in screen displays a setup message. Configure Firebase before using the authenticated app.

## Backend REST API setup

```bash
cd backend
npm install
cp .env.example .env
```

Configure `FIREBASE_PROJECT_ID` and `GOOGLE_APPLICATION_CREDENTIALS` in `.env`. Keep the service-account JSON outside source control. Then run:

```bash
npm run build
npm test
npm run dev
```

Endpoints (all `/api/pantry` endpoints require `Authorization: Bearer <Firebase ID token>`):

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/api/pantry` | List the signed-in user's pantry items |
| GET | `/api/pantry/:id` | Read one owned item |
| POST | `/api/pantry` | Create an item |
| PUT | `/api/pantry/:id` | Update an item |
| DELETE | `/api/pantry/:id` | Delete an item |

The Flutter application now uses `PantryApiClient` to call these Express endpoints for online pantry synchronisation. Each request includes the current Firebase ID token in the `Authorization: Bearer` header. New locally generated UUIDs are sent with POST so offline records retain their IDs; subsequent edits use PUT and removals use DELETE. SQLite/SharedPreferences remains the local-first store, and queued changes are retained when an API request fails.

### Configure the API URL in Flutter

- Android emulator (default): `http://10.0.2.2:4000`.
- iOS simulator / Flutter web (default): `http://localhost:4000`.
- Physical Android/iOS device: use the computer's LAN IP address, for example:

  ```bash
  flutter run --dart-define=PANTRYPAL_API_URL=http://192.168.1.10:4000
  ```

Replace the example IP with the development computer's actual LAN IP. The phone and computer must be on the same Wi-Fi network, and the computer firewall must allow inbound traffic on port 4000. The platform setup script enables cleartext HTTP only for Android debug builds; use HTTPS for a production/release deployment.

The backend must be running and configured with the same Firebase project as the Flutter app. The backend service-account JSON must remain outside the repository. Check `http://localhost:4000/health` to verify that the API process and Firebase Admin configuration are ready.

## Offline and synchronisation behaviour

- Every create/update/delete is applied to local storage first.
- A pending outbox record is stored alongside each changed item.
- When Firebase is configured and a Firebase identity is available, the sync service uploads pending operations and then downloads the signed-in user's cloud records.
- If the network or cloud is unavailable, the local data remains available and the outbox remains available for a later retry.
- Local inventory is bound to the first Firebase account that synchronises on a device; a different account is prevented from uploading that local data. The current implementation uses last local write / cloud pull behaviour and does not implement sophisticated multi-device conflict resolution. Test concurrent edits before claiming conflict-safe synchronisation.

## Test evidence to collect

Run `flutter analyze`, `flutter test`, `npm run build` and `npm test` on your own development machine. Capture the actual terminal output and include it in the technical report. Do not report tests as passed until they have run successfully.

Suggested manual test cases:

| ID | Scenario | Expected result |
|---|---|---|
| PP-01 | Add a valid pantry item | Item appears in inventory and dashboard |
| PP-02 | Submit an item with a blank name | Validation prevents saving |
| PP-03 | Edit an existing item | Updated values appear after returning to inventory |
| PP-04 | Delete an item | Item is removed from local inventory |
| PP-05 | Add and tick a shopping-list entry | Entry persists with bought status |
| PP-06 | Turn off internet and reopen app | Locally saved pantry data remains visible |
| PP-07 | Reconnect with Firebase configured | Pending local changes are uploaded |
| PP-08 | Search and filter inventory | Only matching items are displayed |

## Release APK

After configuring Firebase and testing on Android:

```bash
flutter build apk --release
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`.

## Submission reminders

The source archive is not the complete coursework submission. Prepare the required PDF technical report, release APK, public Git repository, 10-minute presentation and demonstration video links. Include architecture and offline-sync diagrams, screenshots, 5–10 executed test cases, Git history and Harvard references. Add the required GAI acknowledgement if generative AI was used, following the assessment brief.


### Dark mode and budget tracking

Open **More → Profile and settings** to switch between light and dark appearance. Open **More → Budget tracker** to set a monthly budget. When adding or editing a pantry item, enter its purchase cost in LKR; the budget screen totals the costs of items currently recorded in the pantry. This is a pantry-value estimate, not a complete monthly expense ledger.
