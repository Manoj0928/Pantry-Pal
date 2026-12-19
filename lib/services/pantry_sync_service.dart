import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../data/local_store.dart';
import 'pantry_api_client.dart';

/// Synchronises the local outbox with the authenticated PantryPal REST API.
/// SQLite/SharedPreferences remains the source used by the UI while offline.
class PantrySyncService {
  PantrySyncService(this.store, {PantryApiClient? apiClient})
    : apiClient = apiClient ?? PantryApiClient();

  final LocalStore store;
  final PantryApiClient apiClient;
  bool _running = false;

  static const _fields = [
    'name',
    'category',
    'quantity',
    'unit',
    'location',
    'expiryDate',
    'updatedAt',
    'notes',
    'isOpened',
    'cost',
  ];

  static Map<String, dynamic> _cleanRemoteItem(Map<String, dynamic> data) {
    final clean = <String, dynamic>{};
    for (final key in _fields) {
      final value = data[key];
      if (value != null) clean[key] = value;
    }
    clean['id'] = data['id'].toString();
    return clean;
  }

  Future<String> sync() async {
    if (Firebase.apps.isEmpty) {
      return 'Offline mode: items are safely stored on this device.';
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return 'Sign in to synchronise your pantry. Local data remains on this device.';
    }

    if (_running) return 'Sync already in progress.';
    _running = true;

    try {
      final userId = user.uid;
      final boundUserId = await store.getBoundUserId();
      if (boundUserId != null && boundUserId != userId) {
        return 'This device pantry is linked to another account. Sign in with that account before syncing.';
      }
      await store.bindUserIfUnassigned(userId);

      // Read the server first so queued upserts can choose POST or PUT.
      final initialRemoteItems = await apiClient.getPantryItems();
      final remoteIds = initialRemoteItems
          .map((item) => item['id'].toString())
          .toSet();

      final pendingOperations = await store.pending();
      var uploaded = 0;
      var failed = 0;

      for (final operation in pendingOperations) {
        final itemId = operation['id'].toString();
        final operationType = operation['operation'];
        try {
          if (operationType == 'delete') {
            // A missing remote item is already in the desired deleted state.
            if (remoteIds.contains(itemId)) {
              await apiClient.deletePantryItem(itemId);
              remoteIds.remove(itemId);
            }
          } else if (operationType == 'upsert') {
            final payload = Map<String, dynamic>.from(
              jsonDecode(operation['payload'] as String) as Map,
            )..remove('id');

            if (remoteIds.contains(itemId)) {
              await apiClient.updatePantryItem(itemId, payload);
            } else {
              await apiClient.createPantryItem(itemId, payload);
              remoteIds.add(itemId);
            }
          } else {
            // Keep unknown operations in the outbox for inspection/recovery.
            continue;
          }

          await store.clearPending(itemId);
          uploaded++;
        } catch (_) {
          // Preserve failed operations locally for the next manual sync.
          failed++;
        }
      }

      // Pull the server's final state after processing the outbox.
      final cloudItems = await apiClient.getPantryItems();
      final finalCloudIds = <String>{};
      final remainingPendingIds = (await store.pending())
          .map((row) => row['id'].toString())
          .toSet();

      for (final item in cloudItems) {
        final id = item['id'].toString();
        finalCloudIds.add(id);
        if (remainingPendingIds.contains(id)) continue;
        await store.replaceFromCloud(_cleanRemoteItem(item));
      }

      // Remove local records deleted remotely, but never remove unsynced items.
      for (final row in await store.getItems()) {
        final id = row['id'].toString();
        if (!finalCloudIds.contains(id) && !remainingPendingIds.contains(id)) {
          await store.removeLocalOnly(id);
        }
      }

      if (failed > 0) {
        return 'API sync completed with $failed change(s) still waiting. Your local changes are preserved.';
      }
      return 'REST API sync complete. $uploaded change(s) uploaded and cloud data refreshed.';
    } on PantryApiException catch (error) {
      return 'API sync unavailable (${error.statusCode}): ${error.message} Local changes are preserved.';
    } catch (_) {
      return 'Could not reach the PantryPal API. Check the server and network; local changes are preserved.';
    } finally {
      _running = false;
    }
  }
}
