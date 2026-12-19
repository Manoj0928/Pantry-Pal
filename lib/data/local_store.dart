import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Offline-first local database. SQLite is used on Android/iOS; web preview uses SharedPreferences.
class LocalStore {
  Database? _db;
  SharedPreferences? _prefs;
  Future<void> initialize() async {
    if (kIsWeb) {
      _prefs = await SharedPreferences.getInstance();
      return;
    }
    final path = p.join(await getDatabasesPath(), 'pantrypal.db');
    _db = await openDatabase(
      path,
      version: 3,
      onCreate: (db, _) async {
        await db.execute(
          '''CREATE TABLE pantry_items(id TEXT PRIMARY KEY, name TEXT NOT NULL, category TEXT NOT NULL, quantity REAL NOT NULL, unit TEXT NOT NULL, location TEXT NOT NULL, expiryDate TEXT NOT NULL, updatedAt TEXT NOT NULL, notes TEXT NOT NULL, isOpened INTEGER NOT NULL, cost REAL NOT NULL DEFAULT 0)''',
        );
        await db.execute(
          'CREATE TABLE pending(id TEXT PRIMARY KEY, operation TEXT NOT NULL, payload TEXT NOT NULL, createdAt TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE shopping(id TEXT PRIMARY KEY, name TEXT NOT NULL, quantity TEXT NOT NULL, isBought INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE app_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE app_meta(key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
        }
        if (oldVersion < 3) {
          await db.execute(
            'ALTER TABLE pantry_items ADD COLUMN cost REAL NOT NULL DEFAULT 0',
          );
        }
      },
    );
  }

  /// Keeps local inventory linked to one signed-in account to avoid uploading
  /// one person's device data into a different Firebase account.
  Future<String?> getBoundUserId() async {
    if (kIsWeb) return _prefs!.getString('pantrypal_owner_uid');
    final rows = await _db!.query(
      'app_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: ['owner_uid'],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> bindUserIfUnassigned(String userId) async {
    if (kIsWeb) {
      if (_prefs!.getString('pantrypal_owner_uid') == null) {
        await _prefs!.setString('pantrypal_owner_uid', userId);
      }
      return;
    }
    await _db!.insert('app_meta', {
      'key': 'owner_uid',
      'value': userId,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<String?> getSetting(String key) async {
    if (kIsWeb) return _prefs!.getString('pantrypal_$key');
    final rows = await _db!.query(
      'app_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    if (kIsWeb) {
      await _prefs!.setString('pantrypal_$key', value);
      return;
    }
    await _db!.insert('app_meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  List<Map<String, dynamic>> _webList(String key) =>
      (_prefs?.getStringList(key) ?? [])
          .map((s) => Map<String, dynamic>.from(jsonDecode(s) as Map))
          .toList();
  Future<void> _writeWeb(String key, List<Map<String, dynamic>> rows) async =>
      _prefs!.setStringList(key, rows.map(jsonEncode).toList());
  Future<List<Map<String, dynamic>>> getItems() async => kIsWeb
      ? _webList('pantrypal_items')
      : _db!.query('pantry_items', orderBy: 'expiryDate ASC');
  Future<void> saveItem(Map<String, dynamic> item) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_items')
        ..removeWhere((r) => r['id'] == item['id'])
        ..add(item);
      await _writeWeb('pantrypal_items', rows);
    } else {
      final dbItem = Map<String, dynamic>.from(item)
        ..['isOpened'] = item['isOpened'] == true ? 1 : 0;
      await _db!.insert(
        'pantry_items',
        dbItem,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await queue(item['id'].toString(), 'upsert', item);
  }

  Future<void> deleteItem(String id) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_items')
        ..removeWhere((r) => r['id'] == id);
      await _writeWeb('pantrypal_items', rows);
    } else {
      await _db!.delete('pantry_items', where: 'id=?', whereArgs: [id]);
    }
    await queue(id, 'delete', {'id': id});
  }

  Future<void> queue(
    String id,
    String operation,
    Map<String, dynamic> payload,
  ) async {
    final row = {
      'id': id,
      'operation': operation,
      'payload': jsonEncode(payload),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    if (kIsWeb) {
      final rows = _webList('pantrypal_queue')
        ..removeWhere((r) => r['id'] == id)
        ..add(row);
      await _writeWeb('pantrypal_queue', rows);
    } else {
      await _db!.insert(
        'pending',
        row,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  Future<List<Map<String, dynamic>>> pending() async => kIsWeb
      ? _webList('pantrypal_queue')
      : _db!.query('pending', orderBy: 'createdAt ASC');
  Future<void> clearPending(String id) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_queue')
        ..removeWhere((r) => r['id'] == id);
      await _writeWeb('pantrypal_queue', rows);
    } else {
      await _db!.delete('pending', where: 'id=?', whereArgs: [id]);
    }
  }

  Future<void> replaceFromCloud(Map<String, dynamic> item) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_items')
        ..removeWhere((r) => r['id'] == item['id'])
        ..add(item);
      await _writeWeb('pantrypal_items', rows);
    } else {
      final dbItem = Map<String, dynamic>.from(item)
        ..['isOpened'] = item['isOpened'] == true || item['isOpened'] == 1
            ? 1
            : 0;
      await _db!.insert(
        'pantry_items',
        dbItem,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  /// Removes a synced record locally without creating a cloud delete operation.
  Future<void> removeLocalOnly(String id) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_items')
        ..removeWhere((r) => r['id'] == id);
      await _writeWeb('pantrypal_items', rows);
    } else {
      await _db!.delete('pantry_items', where: 'id=?', whereArgs: [id]);
    }
  }

  /// Wipes this device's pantry data (used on sign-out once everything is synced).
  Future<void> clearAccountData() async {
    if (kIsWeb) {
      for (final key in [
        'pantrypal_items',
        'pantrypal_queue',
        'pantrypal_shopping',
        'pantrypal_owner_uid',
        'pantrypal_seeded',
      ]) {
        await _prefs!.remove(key);
      }
      return;
    }
    await _db!.delete('pantry_items');
    await _db!.delete('pending');
    await _db!.delete('shopping');
    await _db!.delete(
      'app_meta',
      where: 'key IN (?, ?)',
      whereArgs: ['owner_uid', 'seeded'],
    );
  }

  Future<void> addShopping(String name, String quantity) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    final row = {
      'id': id,
      'name': name,
      'quantity': quantity,
      'isBought': kIsWeb ? false : 0,
    };
    if (kIsWeb) {
      final rows = _webList('pantrypal_shopping')..add(row);
      await _writeWeb('pantrypal_shopping', rows);
    } else {
      await _db!.insert('shopping', row);
    }
  }

  Future<List<Map<String, dynamic>>> getShopping() async =>
      kIsWeb ? _webList('pantrypal_shopping') : _db!.query('shopping');
  Future<void> toggleShopping(String id, bool bought) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_shopping');
      for (final r in rows) {
        if (r['id'] == id) r['isBought'] = bought;
      }
      await _writeWeb('pantrypal_shopping', rows);
    } else {
      await _db!.update(
        'shopping',
        {'isBought': bought ? 1 : 0},
        where: 'id=?',
        whereArgs: [id],
      );
    }
  }

  Future<void> deleteShopping(String id) async {
    if (kIsWeb) {
      final rows = _webList('pantrypal_shopping')
        ..removeWhere((r) => r['id'] == id);
      await _writeWeb('pantrypal_shopping', rows);
    } else {
      await _db!.delete('shopping', where: 'id=?', whereArgs: [id]);
    }
  }
}
