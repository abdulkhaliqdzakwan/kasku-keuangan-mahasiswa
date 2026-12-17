# KasKu

KasKu adalah aplikasi Flutter Android untuk membantu mahasiswa mencatat pemasukan dan pengeluaran, memantau anggaran, serta melihat ringkasan keuangan per bulan.

## Status implementasi

- Navigasi: Beranda, Transaksi, Anggaran, dan Laporan.
- Penyimpanan lokal SQLite: tabel `transactions`, `categories`, dan `budgets`.
- CRUD transaksi lokal melalui service database; form tambah transaksi dan daftar lokal sudah terhubung.
- Edit transaksi tersedia dari daftar: ketuk transaksi untuk membuka form edit.
- Provider: state transaksi/keuangan dan preferensi aplikasi.
- `shared_preferences`: pilihan tema gelap dan kategori transaksi terakhir.
- Data lokal tetap tersedia tanpa internet.
- Kurs menggunakan Open Access ExchangeRate-API tanpa API key; kurs di-cache lokal sampai jadwal pembaruan berikutnya dan cache dipakai saat offline.
- Nominal asing disimpan bersama kurs dan nilai ekuivalen IDR yang digunakan untuk ringkasan.
- Tahap berikut: CRUD anggaran pada UI, Firebase Authentication, Firestore sync dan Security Rules, FCM, perluasan tes UI/integration, dan build release.

## Teknologi

- Flutter stable dan Dart
- Provider untuk state management
- SQLite melalui `sqflite`
- `shared_preferences` untuk preferensi lokal
- `intl` untuk format tanggal dan nominal
- `http` untuk REST API kurs
- `sqflite_common_ffi` untuk tes alur SQLite offline

## Menjalankan

1. Pasang Flutter stable, Android Studio/Android SDK, dan ekstensi Flutter di VS Code.
2. Buka folder proyek ini di VS Code.
3. Jalankan `flutter pub get`.
4. Hubungkan perangkat Android dengan USB debugging atau jalankan emulator.
5. Jalankan `flutter devices`, lalu `flutter run -d <device-id>`.

Untuk pemeriksaan lokal jalankan `flutter analyze` dan `flutter test`.

API kurs: `https://open.er-api.com/v6/latest/USD`. Open Access tidak memerlukan API key, memperbarui data harian, mengizinkan cache, dan mensyaratkan atribusi ke ExchangeRate-API. Atribusi tersedia di halaman Kurs aplikasi.

## Struktur utama

```text
lib/
  main.dart
  models/       # model transaksi, kategori, dan anggaran
  state/        # ChangeNotifier Provider
  storage/      # SQLite dan skema database
  repositories/ # batas untuk integrasi service berikutnya
test/
```

## Skema SQLite saat ini

- `categories`: nama, jenis, ikon; kategori awal dimasukkan ketika database pertama dibuat.
- `transactions`: jumlah integer, kategori, jenis, tanggal lokal, catatan, mata uang, dan status sinkronisasi.
- `budgets`: bulan, kategori, dan batas jumlah; pasangan bulan-kategori unik.

Jumlah disimpan sebagai integer rupiah untuk menghindari error floating point. Tanggal transaksi disimpan sebagai `YYYY-MM-DD` agar filter bulan memakai tanggal kalender lokal.

## Catatan keamanan

Jangan memasukkan kata sandi, file keystore, `key.properties`, atau kredensial Firebase ke repository. Integrasi Firebase belum ditambahkan.
