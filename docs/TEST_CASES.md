# PantryPal manual test cases

Execute these on the target Android build and record actual results/screenshots before submitting the report.

| Test ID | Test scenario | Input | Expected result | Actual result | Status |
|---|---|---|---|---|---|
| PP-01 | Add pantry item | Milk, Dairy, 1 litre, Fridge, future expiry | Item saved and displayed in inventory | To be executed | Not run |
| PP-02 | Validate item name | Empty item name | Validation message; no save | To be executed | Not run |
| PP-03 | Validate quantity | Quantity `0` or non-numeric | Validation message; no save | To be executed | Not run |
| PP-04 | Update item | Change quantity from 1 to 2 | Updated quantity appears in list | To be executed | Not run |
| PP-05 | Delete item | Delete a saved item | Item is removed from local inventory | To be executed | Not run |
| PP-06 | Expiry indicator | Item expires within 3 days | Dashboard marks item as Use soon | To be executed | Not run |
| PP-07 | Shopping list | Add item and tick checkbox | Item persists with bought state | To be executed | Not run |
| PP-08 | Offline persistence | Disable network and restart app | Local pantry data remains available | To be executed | Not run |
| PP-09 | Cloud synchronisation | Reconnect with Firebase configured | Queued local changes upload | To be executed | Not run |
| PP-10 | Search and category filter | Search `milk`, select Dairy | Matching item(s) only are displayed | To be executed | Not run |
| PP-11 | Email account registration | Valid email and password | Firebase creates the account and opens the dashboard | To be executed | Not run |
| PP-12 | Google sign-in | Configured Google account | Firebase authenticates the account and opens the dashboard | To be executed | Not run |
| PP-13 | Expiry calendar | Select a date with an expiring item | Matching item appears for the selected date | To be executed | Not run |
| PP-14 | Recipe priority | Add an ingredient expiring within three days | Matching recipe is prioritised and ingredient is marked Use first | To be executed | Not run |
| PP-15 | Account isolation | Sign in with a different Firebase account on a device already bound to another account | App blocks uploading the existing local pantry to the second account | To be executed | Not run |
