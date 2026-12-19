# PantryPal REST API integration

## Implemented data flow

Flutter UI -> Provider (`PantryState`) -> `PantrySyncService` -> `PantryApiClient` -> Express API -> Firebase Admin SDK -> Cloud Firestore.

The user interface continues reading and writing local records first. The local store maintains a pending-operation outbox. When the user synchronises while signed in, the service obtains a Firebase ID token and sends authenticated HTTP requests to the Express API.

## CRUD mapping

| Operation | HTTP method | Endpoint |
|---|---|---|
| Read pantry | GET | `/api/pantry` |
| Create pantry item | POST | `/api/pantry` |
| Update pantry item | PUT | `/api/pantry/:id` |
| Delete pantry item | DELETE | `/api/pantry/:id` |

The client uses POST for an item not yet present in the server response and PUT for an existing item. A locally generated UUID is included in POST so an item created offline keeps the same ID after synchronisation.

## Authentication

Before a request, `PantryApiClient` obtains the current Firebase user's ID token and sends it in the HTTP `Authorization` header as a Bearer token. The Express `requireAuth` middleware verifies this token with Firebase Admin SDK. The API filters pantry records by the authenticated Firebase UID.

## Offline behaviour and error handling

Create, update and delete actions remain local-first. If the API is unavailable or returns an error, the outbox operation is not cleared, so the local change remains on the device and can be retried during a later sync. After successful outbox processing, the client downloads the server's pantry records and updates local storage.

## Configuration and verification

The API base URL can be supplied using `--dart-define=PANTRYPAL_API_URL=...`. Android emulator default is `http://10.0.2.2:4000`; physical devices require the development computer's LAN IP. Start the backend with `npm run dev` from the `backend` directory and verify `/health`. Configure `FIREBASE_PROJECT_ID` and `GOOGLE_APPLICATION_CREDENTIALS` in the backend `.env` file, and keep the service-account file outside source control.

Run these checks on the development machine before reporting success:

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
cd backend
npm run build
npm test
```

Then sign in on an Android device/emulator, create an item, synchronise, and verify that it appears in Firestore. Repeat with edit and delete. Turn off the network, create or edit an item, confirm it remains visible locally, reconnect, synchronise, and confirm that the server receives the pending change. Capture screenshots and actual terminal output as evidence. Do not state that these device/cloud tests passed until they have been performed.
