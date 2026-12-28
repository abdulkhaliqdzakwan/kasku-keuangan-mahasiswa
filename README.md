# KasKu

KasKu adalah aplikasi Flutter Android untuk membantu mahasiswa mencatat pemasukan dan pengeluaran, memantau anggaran, serta melihat ringkasan keuangan per bulan.

## Anggota kelompok

Abdul Khaliq Dzakwan, Aan Al Fadi dan Ahmad Ali Aulia.

## Kontribusi berdasarkan riwayat Git

- Abdul Khaliq Dzakwan mengerjakan fondasi proyek, integrasi Firebase, sinkronisasi, pengujian dan dokumentasi.
- Aan Al Fadi mengerjakan tema, navigasi, grafik, filter transaksi, kategori, cadangan dan perbandingan bulanan.
- Ahmad Ali Aulia menambahkan pengujian konversi mata uang untuk kode huruf kecil, mata uang yang sama, dan kurs bernilai nol.

## Status implementasi

- Fondasi Minggu 1: struktur Flutter, navigasi empat halaman, Provider, rancangan SQLite/Firestore, 11 user story, lima wireframe, dan proposal dua halaman ada di `docs/week-1/`.
- Navigasi: Beranda, Transaksi, Anggaran, dan Laporan.
- Penyimpanan lokal SQLite: tabel `transactions`, `categories`, dan `budgets`.
- Repository keuangan memisahkan FinanceProvider dari detail penyimpanan SQLite.
- CRUD transaksi lokal melalui repository dan database; form tambah transaksi dan daftar lokal sudah terhubung.
- Edit transaksi tersedia dari daftar: ketuk transaksi untuk membuka form edit.
- Provider: state transaksi/keuangan dan preferensi aplikasi.
- `shared_preferences`: pilihan tema gelap dan kategori transaksi terakhir.
- Data lokal tetap tersedia tanpa internet.
- Anggaran bulanan dapat dibuat, diedit, dan dihapus; realisasi serta laporan dihitung dari transaksi bulan terpilih.
- Kurs menggunakan Open Access ExchangeRate-API tanpa API key; kurs di-cache lokal sampai jadwal pembaruan berikutnya dan cache dipakai saat offline.
- Nominal asing disimpan bersama kurs dan nilai ekuivalen IDR yang digunakan untuk ringkasan.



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

Di menu Kurs mata uang, tombol **Kirim contoh** mengirim POST ke `https://jsonplaceholder.typicode.com/posts`. Permintaan hanya memuat data contoh tetap. JSONPlaceholder menyimulasikan penyimpanan. GET dan POST memakai FutureBuilder dengan batas waktu 10 detik.

Tes integrasi memakai Firebase asli dan membuat akun sementara. Jalankan pada emulator Android khusus pengujian tanpa sesi pengguna melalui `flutter test integration_test/offline_sync_test.dart -d emulator-5554`. Tes memutus koneksi SDK Firestore lalu menyambungkannya kembali dan memeriksa data server. ID emulator dapat dilihat lewat `flutter devices`.

## Struktur utama

```text
lib/
  main.dart
  models/       # model transaksi, kategori, dan anggaran
  state/        # ChangeNotifier Provider
  storage/      # SQLite dan skema database
  repositories/ # batas antara Provider dan penyimpanan
test/
```

Dokumen perancangan ada di `docs/week-1/`.

## Skema SQLite saat ini

- `categories`: nama, jenis, ikon; kategori awal dimasukkan ketika database pertama dibuat.
- `transactions`: jumlah integer, kategori, jenis, tanggal lokal, catatan, mata uang, dan status sinkronisasi.
- `budgets`: bulan, kategori, dan batas jumlah; pasangan bulan-kategori unik.

Jumlah disimpan sebagai integer rupiah untuk menghindari error floating point. Tanggal transaksi disimpan sebagai `YYYY-MM-DD` agar filter bulan memakai tanggal kalender lokal.

## Catatan keamanan

Jangan memasukkan kata sandi, file keystore, `key.properties`, atau access token/kredensial privat Firebase ke repository.

## Keluaran Minggu 1

- Proposal: `output/pdf/proposal-kasku-minggu-1.pdf` (dua halaman).
- User story, rancangan model SQLite/Firestore, serta status check-off: `docs/week-1/requirements.md`.
- Lima wireframe: `docs/week-1/wireframes.md`.



## Akun dan sinkronisasi

Gunakan **Belum punya akun? Daftar** dengan email dan kata sandi. Untuk pemulihan, masukkan email dan pilih **Lupa kata sandi?**. Ketuk email di menu samping untuk keluar saat online. Tombol **Buka data lokal perangkat** membuka data lama tanpa login. Data ini bisa diakses siapa pun yang dapat membuka aplikasi di perangkat tersebut.

Firebase Auth memulihkan sesi Android. SQLite menggunakan file terpisah per UID dan tabel outbox. Firestore menyimpan transaksi, kategori tambahan dan anggaran dalam `users/{uid}/records/{entity}_{id}`. Kategori awal tersedia lokal dengan ID tetap. Token FCM masuk ke `users/{uid}/devices/{device}`. Aturan di `firestore.rules` telah diterapkan pada proyek kasku-cd0a0. Lihat [hasil pengujian](docs/progres-minggu-2.md).

## Rilis Android 1.0.0+2

[Video demo 3 menit 33 detik](docs/release/Demo-KasKu.mp4) · [Hasil uji rilis](docs/release/README.md) · [Proposal](output/pdf/proposal-kasku-minggu-1.pdf)

Untuk pengembangan, gunakan `flutter run`. Untuk rilis, siapkan keystore privat dan berkas lokal `android/key.properties` berisi `storeFile` (jalur absolut dengan garis miring /), `storePassword`, `keyAlias` dan `keyPassword`. Gradle tidak memakai kunci debug sebagai cadangan. Simpan kunci asli untuk setiap pembaruan. Pemasangan di atas aplikasi dengan tanda tangan berbeda akan ditolak. Hindari mencopot aplikasi yang masih berisi catatan lokal.

```powershell
flutter pub get
flutter analyze
flutter test --coverage
flutter build apk --release
flutter build appbundle --release
```

Hasil berada di `build/app/outputs/flutter-apk/app-release.apk` dan `build/app/outputs/bundle/release/app-release.aab`. Berkas rilis dikumpulkan terpisah. Laporan dengan identitas mahasiswa disimpan di luar repositori publik.
