# PantryPal REST API

Base path: `/api/pantry`. All endpoints require a valid Firebase ID token in `Authorization: Bearer <token>`. Each operation is scoped to the verified token UID.

| Method | Endpoint | Success | Description |
|---|---|---:|---|
| GET | `/` | 200 | List the signed-in user's pantry items |
| GET | `/:id` | 200 | Read one owned item |
| POST | `/` | 201 | Create a pantry item |
| PUT | `/:id` | 200 | Update an owned item |
| DELETE | `/:id` | 204 | Delete an owned item |

Example POST body:

```json
{
  "name": "Fresh milk",
  "category": "Dairy",
  "quantity": 1,
  "unit": "litre",
  "location": "Fridge",
  "expiryDate": "2026-12-22T00:00:00.000Z",
  "notes": "Keep refrigerated",
  "isOpened": false
}
```

Zod rejects invalid names, quantities, categories, units, locations and expiry timestamps. The server derives `ownerId` from the verified Firebase token; clients cannot assign ownership.
