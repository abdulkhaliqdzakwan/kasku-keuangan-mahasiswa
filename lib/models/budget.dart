class BudgetRecord {
  const BudgetRecord({
    required this.id,
    required this.monthKey,
    required this.categoryId,
    required this.limitMinor,
  });

  final int? id;
  final String monthKey;
  final int categoryId;
  final int limitMinor;

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'month_key': monthKey,
    'category_id': categoryId,
    'limit_minor': limitMinor,
  };

  factory BudgetRecord.fromMap(Map<String, Object?> map) => BudgetRecord(
    id: map['id'] as int,
    monthKey: map['month_key'] as String,
    categoryId: map['category_id'] as int,
    limitMinor: map['limit_minor'] as int,
  );
}
