class ExchangeRates {
  const ExchangeRates({
    required this.baseCode,
    required this.rates,
    required this.lastUpdated,
    required this.nextUpdate,
    this.isStale = false,
  });

  final String baseCode;
  final Map<String, double> rates;
  final DateTime lastUpdated;
  final DateTime nextUpdate;
  final bool isStale;

  double rate(String from, String to) {
    final fromRate = rates[from.toUpperCase()];
    final toRate = rates[to.toUpperCase()];
    if (fromRate == null || toRate == null || fromRate <= 0 || toRate <= 0) {
      throw StateError('Kurs $from atau $to tidak tersedia.');
    }
    return toRate / fromRate;
  }

  ExchangeRates copyWith({bool? isStale}) => ExchangeRates(
    baseCode: baseCode,
    rates: rates,
    lastUpdated: lastUpdated,
    nextUpdate: nextUpdate,
    isStale: isStale ?? this.isStale,
  );

  Map<String, Object?> toJson() => {
    'result': 'success',
    'base_code': baseCode,
    'rates': rates,
    'time_last_update_unix': lastUpdated.millisecondsSinceEpoch ~/ 1000,
    'time_next_update_unix': nextUpdate.millisecondsSinceEpoch ~/ 1000,
  };

  factory ExchangeRates.fromJson(
    Map<String, Object?> json, {
    bool isStale = false,
  }) {
    if (json['result'] != 'success') {
      throw const FormatException('API kurs mengembalikan status error.');
    }
    final rawRates = json['rates'];
    if (rawRates is! Map) {
      throw const FormatException('Daftar kurs tidak valid.');
    }
    final rates = <String, double>{};
    for (final entry in rawRates.entries) {
      final value = entry.value;
      if (entry.key is String && value is num && value > 0 && value.isFinite) {
        rates[(entry.key as String).toUpperCase()] = value.toDouble();
      }
    }
    final baseCode = json['base_code'];
    final lastUpdate = json['time_last_update_unix'];
    final nextUpdate = json['time_next_update_unix'];
    if (baseCode is! String ||
        !rates.containsKey(baseCode.toUpperCase()) ||
        lastUpdate is! num ||
        nextUpdate is! num) {
      throw const FormatException('Metadata kurs tidak lengkap.');
    }
    return ExchangeRates(
      baseCode: baseCode.toUpperCase(),
      rates: rates,
      lastUpdated: DateTime.fromMillisecondsSinceEpoch(
        lastUpdate.toInt() * 1000,
        isUtc: true,
      ),
      nextUpdate: DateTime.fromMillisecondsSinceEpoch(
        nextUpdate.toInt() * 1000,
        isUtc: true,
      ),
      isStale: isStale,
    );
  }
}
