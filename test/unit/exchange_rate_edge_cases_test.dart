import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/models/exchange_rates.dart';

void main() {
  // Data latihan tetap. Tidak perlu internet, Firebase, atau HP.
  final kurs = ExchangeRates(
    baseCode: 'USD',
    rates: const {'USD': 1, 'IDR': 16000, 'SGD': 1.25},
    lastUpdated: DateTime.utc(2026, 12, 1),
    nextUpdate: DateTime.utc(2026, 12, 2),
  );

  test('Contoh: satu dolar AS setara dengan 16000 rupiah', () {
    expect(kurs.rate('USD', 'IDR'), 16000);
  });

  test('Kode mata uang huruf kecil tetap dikenali', () {
    // 1 SGD = 16000 / 1.25 = 12800 IDR
    final hasil = kurs.rate('sgd', 'idr');
    expect(hasil, 12800);
  });

  test('Konversi ke mata uang yang sama mempertahankan nominal', () {
    final nominalAwal = 50000;
    final nilaiKurs = kurs.rate('IDR', 'IDR');
    final hasil = nominalAwal * nilaiKurs;

    expect(nilaiKurs, 1.0);
    expect(hasil, nominalAwal);
  });

  test('Kurs nol ditolak saat dipakai untuk konversi', () {
    // Data rusak dibuat terpisah agar tes lain tidak terpengaruh.
    final kursTidakValid = ExchangeRates(
      baseCode: 'USD',
      rates: const {'USD': 1, 'IDR': 0},
      lastUpdated: DateTime.utc(2026, 12, 1),
      nextUpdate: DateTime.utc(2026, 12, 2),
    );

    expect(() => kursTidakValid.rate('USD', 'IDR'), throwsStateError);
  });
}
