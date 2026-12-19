# PantryPal update — appearance and budget

## Added
- Persistent light/dark appearance preference, available in More → Profile and settings.
- Monthly budget setting, stored locally on the device.
- Purchase-cost field on pantry item create/edit forms, denominated in LKR.
- Budget tracker screen with pantry purchase-cost total, remaining/over-budget estimate, and item cost breakdown.
- SQLite schema v3 migration adding a non-null `cost` column with a zero default for existing records.
- Purchase cost included in pantry item serialization, so existing Firebase item sync carries the field.
- Model serialization test covering purchase-cost persistence.

## Budget calculation note
The tracker compares the total cost entered for pantry items currently in inventory against the user-entered monthly budget. It is not a full transaction ledger and does not automatically subtract costs when food is consumed or deleted. The UI and documentation state this limitation.

## Verification
The editing environment does not contain the Flutter or Dart SDK. Run `dart format lib test`, `flutter analyze`, and `flutter test` in a configured Flutter environment before submission.
