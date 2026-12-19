/// Domain model for one item stored in the household pantry.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.location,
    required this.expiryDate,
    required this.updatedAt,
    this.notes = '',
    this.isOpened = false,
    this.cost = 0,
  });

  final String id;
  final String name;
  final String category;
  final double quantity;
  final String unit;
  final String location;
  final DateTime expiryDate;
  final DateTime updatedAt;
  final String notes;
  final bool isOpened;

  /// Total purchase cost for this pantry entry, in the user's local currency.
  final double cost;

  /// Uses calendar dates rather than elapsed hours, so food expiring today
  /// remains in the "use soon" group for the whole day.
  int get daysUntilExpiry {
    final expiryDay = DateTime(
      expiryDate.year,
      expiryDate.month,
      expiryDate.day,
    );
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return expiryDay.difference(today).inDays;
  }

  bool get isExpired => daysUntilExpiry < 0;
  bool get isExpiringSoon => daysUntilExpiry >= 0 && daysUntilExpiry <= 3;

  PantryItem copyWith({
    String? name,
    String? category,
    double? quantity,
    String? unit,
    String? location,
    DateTime? expiryDate,
    String? notes,
    bool? isOpened,
    double? cost,
  }) => PantryItem(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    location: location ?? this.location,
    expiryDate: expiryDate ?? this.expiryDate,
    updatedAt: DateTime.now().toUtc(),
    notes: notes ?? this.notes,
    isOpened: isOpened ?? this.isOpened,
    cost: cost ?? this.cost,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category,
    'quantity': quantity,
    'unit': unit,
    'location': location,
    'expiryDate': expiryDate.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'notes': notes,
    'isOpened': isOpened,
    'cost': cost,
  };

  factory PantryItem.fromMap(Map<String, dynamic> map) => PantryItem(
    id: map['id']?.toString() ?? '',
    name: (map['name'] ?? '').toString(),
    category: (map['category'] ?? 'Other').toString(),
    quantity: _readQuantity(map['quantity']),
    unit: (map['unit'] ?? 'pcs').toString(),
    location: (map['location'] ?? 'Pantry').toString(),
    expiryDate:
        DateTime.tryParse('${map['expiryDate']}')?.toLocal() ??
        DateTime.now().add(const Duration(days: 7)),
    updatedAt:
        DateTime.tryParse('${map['updatedAt']}')?.toUtc() ??
        DateTime.now().toUtc(),
    notes: (map['notes'] ?? '').toString(),
    isOpened: map['isOpened'] == true || map['isOpened'] == 1,
    cost: _readCost(map['cost']),
  );

  static double _readCost(dynamic value) {
    if (value is num && value.isFinite && value >= 0) return value.toDouble();
    final parsed = double.tryParse(value?.toString() ?? '');
    return parsed != null && parsed.isFinite && parsed >= 0 ? parsed : 0;
  }

  static double _readQuantity(dynamic value) {
    if (value is num && value.isFinite) return value.toDouble();
    final parsed = double.tryParse(value?.toString() ?? '');
    return parsed != null && parsed.isFinite ? parsed : 0;
  }
}
