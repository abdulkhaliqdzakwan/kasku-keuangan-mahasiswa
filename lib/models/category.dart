class CategoryRecord {
  const CategoryRecord({
    required this.id,
    required this.name,
    required this.type,
    required this.iconKey,
  });

  final int id;
  final String name;
  final String type;
  final String iconKey;

  factory CategoryRecord.fromMap(Map<String, Object?> map) => CategoryRecord(
    id: map['id'] as int,
    name: map['name'] as String,
    type: map['type'] as String,
    iconKey: map['icon_key'] as String,
  );
}
