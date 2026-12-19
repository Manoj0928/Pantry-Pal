import 'package:flutter_test/flutter_test.dart';
import 'package:pantry_pal/models/pantry_item.dart';

void main(){
  test('pantry item serialisation preserves all inventory fields',(){
    final item=PantryItem(id:'item-1',name:'Fresh milk',category:'Dairy',quantity:1,unit:'litre',location:'Fridge',expiryDate:DateTime.utc(2026,12,22),updatedAt:DateTime.utc(2026,12,19),notes:'Keep cold',isOpened:true);
    final restored=PantryItem.fromMap(item.toMap());
    expect(restored.name,'Fresh milk');expect(restored.quantity,1);expect(restored.unit,'litre');expect(restored.location,'Fridge');expect(restored.notes,'Keep cold');expect(restored.isOpened,isTrue);
  });
  test('expiry status distinguishes expired, expiring soon and fresh items',(){
    final now=DateTime.now();
    PantryItem make(DateTime date)=>PantryItem(id:'x',name:'Test',category:'Other',quantity:1,unit:'pcs',location:'Pantry',expiryDate:date,updatedAt:now);
    expect(make(now.subtract(const Duration(days:2))).isExpired,isTrue);
    expect(make(now.add(const Duration(days:2))).isExpiringSoon,isTrue);
    expect(make(now.add(const Duration(days:8))).isExpiringSoon,isFalse);
  });
  test('expiry today is not incorrectly marked expired because of the current time', () {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final item = PantryItem(
      id: 'today', name: 'Bread', category: 'Other', quantity: 1,
      unit: 'pcs', location: 'Counter', expiryDate: today,
      updatedAt: now,
    );
    expect(item.daysUntilExpiry, 0);
    expect(item.isExpired, isFalse);
    expect(item.isExpiringSoon, isTrue);
  });

  test('missing fields use safe defaults',(){
    final item=PantryItem.fromMap({'id':'x','name':'Rice'});
    expect(item.category,'Other');expect(item.unit,'pcs');expect(item.quantity,0);expect(item.notes,'');
  });

  test('purchase cost is preserved when an item is serialised', () {
    final item = PantryItem(
      id: 'cost-test',
      name: 'Rice',
      category: 'Grains',
      quantity: 2,
      unit: 'kg',
      location: 'Pantry',
      expiryDate: DateTime(2027, 1, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
      cost: 1250.50,
    );

    final restored = PantryItem.fromMap(item.toMap());
    expect(restored.cost, 1250.50);
  });

  test('expiry date round-trips through UTC storage without shifting the day', () {
    final local = DateTime(2026, 12, 22);
    final item = PantryItem(
      id: 'tz', name: 'Yogurt', category: 'Dairy', quantity: 1, unit: 'pack',
      location: 'Fridge', expiryDate: local, updatedAt: DateTime.utc(2026, 12, 1),
    );
    final map = item.toMap();
    expect((map['expiryDate'] as String).endsWith('Z'), isTrue);
    final restored = PantryItem.fromMap(map);
    expect(restored.expiryDate.year, 2026);
    expect(restored.expiryDate.month, 12);
    expect(restored.expiryDate.day, 22);
  });
}
