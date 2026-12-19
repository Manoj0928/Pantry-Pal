import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/local_store.dart';
import '../data/pantry_repository.dart';
import '../models/pantry_item.dart';
import '../services/pantry_sync_service.dart';

/// Holds the presentation state shared by PantryPal screens.
class PantryState extends ChangeNotifier {
  PantryState(this.repository, this.store, this.syncService);

  final PantryRepository repository;
  final LocalStore store;
  final PantrySyncService syncService;

  List<PantryItem> items = [];
  List<Map<String, dynamic>> shopping = [];
  bool loading = false;
  String search = '';
  String category = 'All';
  String syncMessage = '';
  double monthlyBudget = 0;
  bool budgetLoaded = false;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      items = await repository.getItems();
      shopping = await store.getShopping();
      if (!budgetLoaded) {
        monthlyBudget =
            double.tryParse(await store.getSetting('monthly_budget') ?? '') ??
            0;
        budgetLoaded = true;
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  List<PantryItem> get filteredItems {
    final query = search.trim().toLowerCase();
    final result = items.where((item) {
      final matchesCategory = category == 'All' || item.category == category;
      final matchesSearch =
          query.isEmpty || item.name.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
    result.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return result;
  }

  List<PantryItem> get expiringItems {
    final result = items
        .where((item) => item.isExpired || item.isExpiringSoon)
        .toList();
    result.sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return result;
  }

  double get pantrySpend => items.fold(0, (total, item) => total + item.cost);
  double get budgetRemaining => monthlyBudget - pantrySpend;
  double get budgetUsedRatio => monthlyBudget <= 0
      ? 0
      : (pantrySpend / monthlyBudget).clamp(0.0, 1.0).toDouble();

  Future<bool> updateMonthlyBudget(String value) async {
    final amount = double.tryParse(value.trim());
    if (amount == null || !amount.isFinite || amount < 0) return false;
    monthlyBudget = amount;
    await store.setSetting('monthly_budget', amount.toString());
    notifyListeners();
    return true;
  }

  int get expiredCount => items.where((item) => item.isExpired).length;
  int get expiringCount => items.where((item) => item.isExpiringSoon).length;

  void setSearch(String value) {
    search = value;
    notifyListeners();
  }

  void setCategory(String value) {
    category = value;
    notifyListeners();
  }

  Future<void> save(PantryItem item) async {
    await repository.save(item);
    await load();
    unawaited(syncWhenAuthenticated());
  }

  Future<void> delete(PantryItem item) async {
    await repository.delete(item.id);
    await load();
    unawaited(syncWhenAuthenticated());
  }

  Future<bool> addShopping(String name, String quantityText) async {
    final cleanName = name.trim();
    final quantity = double.tryParse(quantityText.trim());
    if (cleanName.isEmpty ||
        quantity == null ||
        !quantity.isFinite ||
        quantity <= 0) {
      return false;
    }

    await store.addShopping(cleanName, quantityText.trim());
    await load();
    return true;
  }

  Future<void> toggleShopping(Map<String, dynamic> row, bool isBought) async {
    await store.toggleShopping(row['id'].toString(), isBought);
    await load();
  }

  Future<void> deleteShopping(String id) async {
    await store.deleteShopping(id);
    await load();
  }

  /// Syncs and, when nothing is left unsynced, clears this device's data so the
  /// next account cannot see it. Returns true when local data was cleared.
  Future<bool> prepareSignOut() async {
    await sync();
    if ((await store.pending()).isNotEmpty) return false;
    await store.clearAccountData();
    budgetLoaded = false;
    await repository.seed();
    await load();
    return true;
  }

  Future<void> sync() async {
    syncMessage = await syncService.sync();
    await load();
  }

  Future<void> syncWhenAuthenticated() async {
    try {
      await sync();
    } catch (_) {
      syncMessage =
          'Cloud sync is currently unavailable. Local changes are preserved.';
      notifyListeners();
    }
  }
}
