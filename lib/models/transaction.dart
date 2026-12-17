class TransactionRecord {
  const TransactionRecord({
    required this.id,
    required this.amountMinor,
    required this.categoryId,
    required this.categoryName,
    required this.type,
    required this.transactionDate,
    this.note = '',
    this.currencyCode = 'IDR',
    this.baseAmountMinor,
    this.exchangeRate = 1,
    this.syncStatus = 'pending',
  });

  final int? id;
  final int amountMinor;
  final int categoryId;
  final String categoryName;
  final String type;
  final DateTime transactionDate;
  final String note;
  final String currencyCode;
  final int? baseAmountMinor;
  final double exchangeRate;
  final String syncStatus;

  bool get isIncome => type == 'income';

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'amount_minor': amountMinor,
    'category_id': categoryId,
    'type': type,
    'transaction_date': _dateOnly(transactionDate),
    'note': note,
    'currency_code': currencyCode,
    'base_amount_minor': baseAmountMinor ?? amountMinor,
    'exchange_rate': exchangeRate,
    'sync_status': syncStatus,
  };

  factory TransactionRecord.fromMap(Map<String, Object?> map) =>
      TransactionRecord(
        id: map['id'] as int,
        amountMinor: map['amount_minor'] as int,
        categoryId: map['category_id'] as int,
        categoryName: map['category_name'] as String,
        type: map['type'] as String,
        transactionDate: DateTime.parse(map['transaction_date'] as String),
        note: map['note'] as String? ?? '',
        currencyCode: map['currency_code'] as String? ?? 'IDR',
        baseAmountMinor: map['base_amount_minor'] as int?,
        exchangeRate: (map['exchange_rate'] as num?)?.toDouble() ?? 1,
        syncStatus: map['sync_status'] as String? ?? 'pending',
      );
}

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
