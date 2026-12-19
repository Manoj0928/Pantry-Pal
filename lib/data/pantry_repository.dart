import 'package:uuid/uuid.dart';

import '../models/pantry_item.dart';
import 'local_store.dart';

/// Validates pantry records and coordinates persistence through LocalStore.
class PantryRepository {
  PantryRepository(this.store);

  final LocalStore store;
  final Uuid _uuid = const Uuid();

  Future<List<PantryItem>> getItems() async {
    final records = await store.getItems();
    return records.map(PantryItem.fromMap).toList();
  }

  Future<void> save(PantryItem item) async {
    if (item.name.trim().length < 2) {
      throw ArgumentError('Item name must contain at least 2 characters.');
    }
    if (!item.quantity.isFinite || item.quantity <= 0) {
      throw ArgumentError(
        'Quantity must be a finite number greater than zero.',
      );
    }
    if (!item.cost.isFinite || item.cost < 0) {
      throw ArgumentError(
        'Purchase cost must be a valid amount of zero or more.',
      );
    }
    if (item.unit.trim().isEmpty || item.location.trim().isEmpty) {
      throw ArgumentError('Unit and storage location are required.');
    }
    await store.saveItem(item.toMap());
  }

  Future<void> delete(String id) => store.deleteItem(id);

  PantryItem create({
    String? id,
    required String name,
    required String category,
    required double quantity,
    required String unit,
    required String location,
    required DateTime expiryDate,
    String notes = '',
    bool isOpened = false,
    double cost = 0,
  }) => PantryItem(
    id: id ?? _uuid.v4(),
    name: name.trim(),
    category: category,
    quantity: quantity,
    unit: unit,
    location: location,
    expiryDate: expiryDate,
    updatedAt: DateTime.now().toUtc(),
    notes: notes.trim(),
    isOpened: isOpened,
    cost: cost,
  );

  /// Adds a small demonstration dataset only when the pantry is empty.
  Future<void> seed() async {
    if (await store.getSetting('seeded') == '1') return;
    await store.setSetting('seeded', '1');
    if ((await store.getItems()).isNotEmpty) return;

    final today = DateTime.now();
    final sampleItems = [
      create(
        name: 'Fresh milk',
        category: 'Dairy',
        quantity: 1,
        unit: 'litre',
        location: 'Fridge',
        expiryDate: today.add(const Duration(days: 2)),
        notes: 'Keep refrigerated',
      ),
      create(
        name: 'Basmati rice',
        category: 'Grains',
        quantity: 2,
        unit: 'kg',
        location: 'Pantry',
        expiryDate: today.add(const Duration(days: 180)),
      ),
      create(
        name: 'Tomatoes',
        category: 'Vegetables',
        quantity: 6,
        unit: 'pcs',
        location: 'Fridge',
        expiryDate: today.add(const Duration(days: 4)),
      ),
      create(
        name: 'Eggs',
        category: 'Dairy',
        quantity: 10,
        unit: 'pcs',
        location: 'Fridge',
        expiryDate: today.add(const Duration(days: 12)),
      ),
      create(
        name: 'Bananas',
        category: 'Fruits',
        quantity: 5,
        unit: 'pcs',
        location: 'Counter',
        expiryDate: today.add(const Duration(days: 1)),
      ),
    ];

    for (final item in sampleItems) {
      // Seed locally without creating cloud outbox operations.
      await store.replaceFromCloud(item.toMap());
    }
  }
}
