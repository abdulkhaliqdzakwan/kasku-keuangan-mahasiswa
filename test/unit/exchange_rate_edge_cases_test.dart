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
    // TODO 1: konversi satu SGD ke IDR. Ketik kedua kode dalam huruf kecil.
    // Hitung nilai harapan dari 16000 / 1.25 sebelum menjalankan tes.
    fail('Ganti baris ini dengan pemeriksaan hasil konversi');
  }, skip: 'TODO 1');

  test('Konversi ke mata uang yang sama mempertahankan nominal', () {
    // TODO 2: pilih nominal sendiri, kalikan dengan kurs IDR ke IDR,
    // lalu bandingkan hasilnya dengan nominal awal.
    fail('Ganti baris ini dengan perhitungan dan pemeriksaan nominal');
  }, skip: 'TODO 2');

  test('Kurs nol ditolak saat dipakai untuk konversi', () {
    // TODO 3: buat ExchangeRates baru berisi USD 1 dan IDR 0.
    // Uji rate dengan expect(() => ..., throwsStateError).
    fail('Ganti baris ini dengan pengujian kurs tidak valid');
  }, skip: 'TODO 3');
}
