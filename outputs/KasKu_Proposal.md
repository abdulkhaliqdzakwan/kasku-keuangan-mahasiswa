# Proposal Aplikasi KasKu
## Keuangan Mahasiswa dengan pencatatan offline dan sinkronisasi cloud

**Platform:** Android
**Teknologi:** Flutter, Dart, Provider, SQLite, Firebase, REST API kurs mata uang

KasKu membantu mahasiswa perantau mencatat pemasukan dan pengeluaran, memahami penggunaan uang, dan menjaga pengeluaran tetap dalam batas anggaran. Transaksi tetap dapat dicatat tanpa koneksi. Aplikasi menyimpan perubahan di SQLite dan menyinkronkannya ke Firestore saat koneksi pulih.

## 1. Masalah dan tujuan

Pengeluaran kecil yang tersebar sepanjang bulan sering membuat mahasiswa sulit mengetahui sisa uang dan kategori yang paling banyak menyerap dana. KasKu menyediakan pencatatan cepat, ringkasan bulanan, anggaran kategori, dan tampilan transaksi yang tetap tersedia secara offline.

**Tujuan:**
- Menyimpan transaksi pemasukan dan pengeluaran beserta tanggal, kategori, mata uang, dan catatan.
- Menampilkan saldo bersih dan pengeluaran per kategori untuk bulan terpilih.
- Memberi peringatan saat realisasi pengeluaran melewati anggaran.
- Mengonversi transaksi bermata uang asing ke mata uang dasar dengan kurs publik.
- Mendukung mode offline-first dan sinkronisasi lintas perangkat melalui Firestore.

**Ruang lingkup:** aplikasi pribadi per pengguna. Mata uang dasar awal adalah IDR. Laporan dan saldo dihitung berdasarkan transaksi pada rentang bulan yang dipilih. Kurs konversi bersifat informatif dan disimpan bersama transaksi agar nilai historis tidak berubah saat kurs API diperbarui.

## 2. Pengguna dan user story

1. Sebagai mahasiswa, saya ingin menambahkan transaksi dalam beberapa langkah agar pengeluaran harian cepat tercatat.
2. Saya ingin mengelompokkan transaksi berdasarkan kategori agar tahu ke mana uang digunakan.
3. Saya ingin melihat pemasukan, pengeluaran, dan saldo bersih untuk bulan tertentu.
4. Saya ingin menetapkan anggaran per kategori dan menerima peringatan ketika pengeluaran melewatinya.
5. Saya ingin memasukkan transaksi saat offline dan melihatnya tetap tersimpan.
6. Saya ingin transaksi draf terkirim saat internet kembali tanpa membuat transaksi ganda.
7. Saya ingin memasukkan nominal asing dan melihat perkiraan konversinya ke IDR.
8. Saya ingin data akun saya tidak dapat dibaca atau diubah pengguna lain.

## 3. Navigasi dan rancangan halaman

Navigasi utama memakai `BottomNavigationBar` dengan Beranda, Transaksi, Anggaran, dan Laporan. Aksi tambah transaksi dapat diakses dari tombol `FloatingActionButton`. Halaman Kurs dan Pengaturan dibuka melalui menu Beranda/Profil. Ini menyediakan minimal enam halaman yang berbeda.

| Halaman | Isi dan tindakan | Data yang dikirim |
|---|---|---|
| Beranda | Pemilih bulan, saldo bersih, total pemasukan/pengeluaran, ringkasan kategori, status sinkronisasi, peringatan anggaran | Bulan terpilih ke halaman laporan/transaksi |
| Transaksi | Daftar transaksi bulan terpilih, pencarian/filter jenis dan kategori, status draf/sinkron | Objek `Transaction` ke detail/edit |
| Tambah/Edit Transaksi | Nominal, jenis, kategori, tanggal, mata uang, catatan; pratinjau konversi | Hasil validasi disimpan melalui repository |
| Detail Transaksi | Rincian nilai asli dan nilai dasar, kurs yang digunakan, waktu, status sinkronisasi | ID transaksi ke edit/hapus |
| Anggaran | Daftar anggaran bulanan per kategori, progress, sisa, status terlampaui; tambah/edit | `Budget` dan bulan ke form |
| Laporan | Ringkasan bulan, diagram pengeluaran per kategori, perbandingan pemasukan-pengeluaran | Filter bulan/kategori |
| Kurs Mata Uang | Pilih mata uang sumber/tujuan, kurs dan waktu pembaruan, tombol coba lagi | Kode mata uang kembali ke form transaksi |
| Pengaturan | Mata uang dasar, tema, pengingat, akun, keluar, status sinkronisasi | Preferensi aplikasi |

**Wireframe ringkas Beranda**

```text
┌─────────────────────────────────┐
│ KasKu                  Desember⌄│
│ Saldo bersih                    │
│ Rp 1.250.000                    │
│ Pemasukan       Pengeluaran     │
│ Rp 3.000.000    Rp 1.750.000    │
│                                 │
│ Anggaran bulan ini      78%     │
│ ███████████████░░░░  Rp 250rb   │
│                                 │
│ Pengeluaran per kategori        │
│ Makan       Rp 800rb   46%      │
│ Transport   Rp 350rb   20%      │
│ Kos         Rp 300rb   17%      │
│                      [+ Catat]  │
│ Beranda  Transaksi Anggaran Laporan│
└─────────────────────────────────┘
```

## 4. Alur transaksi dan sinkronisasi

```text
Input transaksi
      │
Validasi jumlah, kategori, jenis, tanggal
      │
Ambil kurs jika mata uang asing (cache kurs bila offline)
      │
Simpan langsung ke SQLite dengan syncStatus = pending
      │
Tampilkan pada daftar lokal
      │
Koneksi tersedia? ── tidak ──> tetap sebagai draf, coba lagi nanti
      │ ya
Upsert ke Firestore memakai document ID yang sama
      │
Tandai SQLite sebagai synced dan simpan serverUpdatedAt
```

Gunakan UUID yang dibuat di perangkat sebagai ID transaksi untuk operasi upsert yang idempoten. `Connectivity` hanya menjadi pemicu percobaan; kegagalan jaringan tetap ditangani di service. Sinkronkan operasi tertunda saat aplikasi mulai, setelah status koneksi berubah, dan setelah transaksi baru. Penghapusan disinkronkan sebagai tombstone agar tidak muncul kembali dari perangkat lain. Saat konflik edit, gunakan `updatedAt` dan kebijakan last-write-wins yang terdokumentasi; untuk lingkup tugas ini, transaksi hanya diedit oleh pemilik akun.

## 5. Model data

### SQLite

| Tabel | Kolom inti | Keterangan |
|---|---|---|
| `transactions` | `id TEXT PRIMARY KEY`, `amountMinor INTEGER`, `currencyCode TEXT`, `baseAmountMinor INTEGER`, `baseCurrencyCode TEXT`, `exchangeRate REAL`, `categoryId TEXT`, `type TEXT`, `transactionDate TEXT`, `note TEXT`, `syncStatus TEXT`, `createdAt TEXT`, `updatedAt TEXT`, `deletedAt TEXT` | Simpan nominal sebagai integer satuan terkecil (misalnya rupiah) untuk menghindari error floating point. `type`: income/expense. `syncStatus`: pending/synced/error. |
| `categories` | `id TEXT PRIMARY KEY`, `name TEXT`, `iconKey TEXT`, `colorHex TEXT`, `type TEXT`, `isDefault INTEGER`, `updatedAt TEXT` | Kategori bawaan dan kategori pengguna. Seed kategori awal saat DB dibuat. |
| `budgets` | `id TEXT PRIMARY KEY`, `monthKey TEXT`, `categoryId TEXT`, `limitMinor INTEGER`, `currencyCode TEXT`, `updatedAt TEXT`, `syncStatus TEXT` | Beri unique index pada pasangan `monthKey, categoryId`. |

Sediakan migrasi versi database, foreign key, indeks pada `transactionDate`, `categoryId`, dan `syncStatus`, serta CRUD dengan parameter binding. Query dashboard menjumlahkan pemasukan dan pengeluaran pada interval awal bulan sampai awal bulan berikutnya. Persentase anggaran memakai `baseAmountMinor` agar dibandingkan dalam mata uang dasar.

### Firestore

```text
users/{uid}
  preferences/{documentId}
  categories/{categoryId}
  transactions/{transactionId}
  budgets/{budgetId}
  deviceTokens/{tokenId}
```

Dokumen transaksi menyimpan field sepadan dengan SQLite ditambah `serverUpdatedAt` dan versi skema. Nilai uang dikirim sebagai integer, tanggal sebagai timestamp atau string ISO 8601 konsisten. Gunakan security rules yang memverifikasi `request.auth.uid == uid` untuk baca/tulis seluruh subkoleksi; tolak akses tanpa autentikasi. Uji rules dengan Firebase Emulator/Rules Playground, bukan mengandalkan UI sebagai kontrol akses.

## 6. Arsitektur Flutter

```text
UI (pages/widgets)
      ↓ watch/read/select
ChangeNotifier providers
      ↓
Repositories (aturan bisnis dan sumber data)
  ├── SQLite local data source (utama untuk baca/tulis)
  ├── Firestore data source (sinkronisasi)
  └── REST exchange-rate service
```

Provider yang disarankan: `TransactionProvider` untuk daftar, filter, CRUD, dan status sinkronisasi; `BudgetProvider` untuk anggaran dan peringatan. Tambahkan `AuthProvider` dan `SettingsProvider` bila diperlukan. Halaman membaca state memakai `watch`, membaca aksi memakai `read`, dan gunakan `select` untuk widget yang hanya butuh sebagian state. Repository menyatukan sumber data dan mencegah widget memuat Firestore/SQLite langsung.

## 7. API kurs dan penanganan kondisi

Endpoint contoh: `https://open.er-api.com/v6/latest/USD` (API publik tanpa API key; verifikasi ketersediaan endpoint ketika implementasi). Parse `base_code`, `time_last_update_utc`, dan `rates`. Kurs dasar USD dapat dipakai untuk menghitung silang: `rate(A→B) = rate(USD→B) / rate(USD→A)`. Tampilkan waktu pembaruan dan jangan menyebut hasil sebagai nilai pembayaran resmi.

Service REST dipisah dari model `ExchangeRateResponse.fromJson/toJson`. Beri timeout eksplisit, validasi kode mata uang dan nilai rate, tangani status HTTP non-2xx, JSON invalid, respons kosong, dan cache kurs terakhir yang berhasil. Saat offline, izinkan transaksi mata uang asing hanya bila kurs cache tersedia; jika tidak, minta pengguna mencoba lagi atau mencatat dalam mata uang dasar. Nilai kurs dan hasil konversi yang dipakai disimpan pada transaksi.

## 8. Preferensi, notifikasi, dan autentikasi

Gunakan `shared_preferences` minimal untuk `themeMode` dan `baseCurrencyCode`; dapat ditambah `onboardingSeen`. Firebase Authentication memakai email dan kata sandi dengan sesi persisten. FCM digunakan untuk notifikasi pengingat anggaran/pengingat bulanan, dengan izin yang diminta pada konteks yang jelas, token disimpan per pengguna, dan pengujian foreground, background, dan terminated. Peringatan anggaran juga harus tampil lokal di Beranda sehingga fungsinya tidak bergantung pada push.

## 9. Validasi dan aturan bisnis

- Jumlah harus lebih besar dari nol; mata uang dan kategori wajib; jenis hanya income atau expense.
- Tanggal transaksi memakai tanggal lokal perangkat dan disimpan dalam format konsisten.
- Saldo bersih bulan = total pemasukan bulan - total pengeluaran bulan, dalam mata uang dasar.
- Pengeluaran kategori dihitung per kategori pada bulan yang dipilih.
- Anggaran terlampaui jika realisasi kategori > batas. Tampilkan peringatan ketika pertama kali melewati batas dan hindari mengirim notifikasi berulang untuk status yang sama.
- Kurs yang belum tersedia tidak boleh diam-diam diganti dengan 1.0.
- Hapus/edit lokal harus tetap tercatat untuk sinkronisasi berikutnya.

## 10. Rencana pengerjaan empat pertemuan

| Pertemuan | Fokus | Keluaran untuk check-off |
|---|---|---|
| 1 | User story, wireframe minimal lima layar, struktur folder/model, navigasi, Provider, setup Firebase, fitur transaksi dasar, SQLite dan preferensi | Proposal singkat, repo, navigasi berjalan, transaksi lokal dan alur offline didemokan |
| 2 | Firestore/Auth/Security Rules/FCM, integrasi kurs, sinkronisasi, UI laporan dan anggaran | Akun dan data per pengguna, rules diuji, kurs/API punya status loading/error/timeout, sinkronisasi berjalan |
| 3 | Feature freeze, perbaikan bug, unit/widget/integration test, flutter analyze, DevTools | Tes memenuhi rubrik, temuan DevTools ditangani, demo alur lengkap |
| 4 | Rilis Android, signing, README/laporan, video demo dan presentasi | APK dan AAB release, dokumentasi, video demo 3-5 menit, presentasi |

## 11. Pengujian dan kriteria penerimaan

Target tugas: minimal 8 unit test (model, state, atau service dengan fake), 4 widget test, dan 1 integration test. Contoh kasus:

- Parsing kurs valid, respons invalid, timeout, dan fallback cache.
- Saldo serta agregasi kategori untuk bulan terpilih, termasuk batas rentang tanggal.
- Validasi transaksi jumlah nol dan kategori kosong.
- Ambang anggaran tepat sama dengan limit dan kondisi terlampaui.
- Transaksi offline tersimpan lokal, tetap muncul setelah aplikasi dibuka kembali, lalu tersinkron sekali setelah online.
- Kegagalan Firestore membuat status error/pending dan dapat dicoba ulang.
- Pengguna A tidak dapat membaca transaksi pengguna B (uji Security Rules).
- Widget menampilkan loading, error, empty state, dan data.
- Integration test menambah transaksi, memeriksa ringkasan, lalu mengubah status online/offline dengan fake repository.

Kriteria penerimaan: data tampil tanpa internet setelah pernah dibuat/di-cache; transaksi baru offline tidak hilang; setelah koneksi pulih, transaksi muncul di Firestore sekali; filter bulan mengubah semua ringkasan; peringatan menyebut kategori dan nilai yang melampaui; data tiap akun terisolasi.

## 12. Struktur repositori yang disarankan

```text
kasku/
  lib/
    main.dart
    app.dart
    models/
    state/                 # ChangeNotifier providers
    services/              # API kurs, Firebase, konektivitas
    repositories/
    storage/               # SQLite helper, DAO, migrasi
    pages/
    widgets/
  test/
    unit/
    widget/
  integration_test/
  tool/                    # fake JSON/API lokal bila diperlukan
  README.md
```

## 13. Checklist keluaran tugas

- [ ] Repository Git dengan commit bermakna dan kontribusi setiap anggota terlihat.
- [ ] README: deskripsi, anggota/pembagian tugas, daftar fitur, cara menjalankan, perintah tes, endpoint API, dan skema SQLite/Firestore.
- [ ] `flutter analyze` bersih dan tes lulus.
- [ ] Screenshot DevTools (Inspector, Performance, Memory, Network) beserta temuan/perbaikan.
- [ ] Firebase Security Rules diuji; tidak ada credential, `.keystore`, `key.properties`, atau kunci rahasia di Git.
- [ ] APK dan AAB release dibangun dan diuji pada perangkat.
- [ ] Laporan PDF mengikuti format tugas, video demo 3-5 menit, dan slide presentasi.
- [ ] Setiap anggota mampu menjelaskan bagian kode dan keputusan implementasinya.

## 14. Risiko dan keputusan yang perlu disepakati tim

| Isu | Keputusan awal |
|---|---|
| Kurs tidak tersedia saat offline | Pakai kurs cache terakhir dan tampilkan timestamp; jangan mengarang kurs |
| Duplikasi saat retry sinkronisasi | UUID lokal yang sama dipakai sebagai ID dokumen Firestore (upsert) |
| Perubahan kurs mengubah laporan lama | Simpan `exchangeRate` dan `baseAmountMinor` saat transaksi dibuat |
| Zona waktu menggeser bulan | Simpan tanggal transaksi sebagai tanggal lokal `YYYY-MM-DD`; query berdasarkan tanggal kalender, bukan UTC mentah |
| Anggaran lintas mata uang | Semua limit disimpan/ditampilkan dalam mata uang dasar pengguna |
| Notifikasi berulang | Catat status sudah diperingatkan per anggaran-bulan dan reset saat periode baru |

## Rujukan

- Dokumen proyek akhir praktikum pemrograman mobile, bagian 14.1-14.10 dan pilihan Soal B KasKu.
- ExchangeRate-API, endpoint publik open.er-api.com; endpoint dan format respons harus diverifikasi saat integrasi.
