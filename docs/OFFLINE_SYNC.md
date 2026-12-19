# Offline storage and cloud synchronisation

```mermaid
flowchart TD
  A[User adds, edits or deletes item] --> B[PantryRepository validation]
  B --> C[LocalStore writes SQLite / SharedPreferences]
  C --> D[Pending outbox operation]
  D --> E{Firebase available?}
  E -- No --> F[Keep local data and queued operation]
  F --> G[Retry on next manual/startup sync]
  E -- Yes --> H[Upload pending operation]
  H --> I[Download records owned by Firebase UID]
  I --> J[Update local cache]
```

| Field | Description |
|---|---|
| id | Same stable document identifier locally and in Firestore |
| operation | `upsert` or `delete` |
| payload | JSON representation of the latest local change |
| createdAt | Time the pending operation was queued |
| ownerId | Firebase UID used to scope cloud records |

Local writes are completed before network synchronisation. If cloud synchronisation fails, local records are retained. The current code does not implement automatic connectivity-triggered retries or sophisticated conflict resolution; manual/startup sync is available. This limitation must be accurately described in the report.
