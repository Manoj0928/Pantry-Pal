# PantryPal Architecture

```mermaid
flowchart TD
  A[Dashboard / Pantry / Shopping / Meal Ideas / Account] --> B[Provider PantryState]
  B --> C[PantryRepository]
  C --> D[LocalStore]
  D --> E[(SQLite / SharedPreferences)]
  B --> F[PantrySyncService]
  F --> G[PantryApiClient: authenticated HTTP]
  G --> I[Express REST API: GET / POST / PUT / DELETE]
  I --> J[Firebase ID token middleware]
  J --> K[(Cloud Firestore: pantry_items)]
```

The application follows a layered architecture. Screens render state and forward user actions. `PantryState` owns screen state and notifies listeners. `PantryRepository` validates domain operations. `LocalStore` is the offline persistence boundary. `PantrySyncService` is responsible for cloud synchronisation. It sends the local pending-operation queue through `PantryApiClient`, which calls the authenticated Express REST API. The API verifies the Firebase ID token and reads/writes the user-owned Firestore records.

## Main model fields

| Field | Meaning |
|---|---|
| id | Unique pantry item identifier |
| name | Food item name |
| category | Fruits, Vegetables, Dairy, Grains, Meat or Other |
| quantity / unit | Amount stored and its unit |
| location | Fridge, Freezer, Pantry or Counter |
| expiryDate | Best-before/use-by date entered by the user |
| notes | Optional item notes |
| isOpened | Whether the package has been opened |
| updatedAt | Last local update timestamp |

## State management

Provider exposes one `PantryState` instance to the widget tree. The state object loads the repository snapshot, derives search/filter and expiry views, performs CRUD actions, and notifies the UI after changes.
