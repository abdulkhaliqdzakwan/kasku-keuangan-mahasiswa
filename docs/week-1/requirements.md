# KasKu - Keluaran Perancangan Minggu 1

## Ringkasan produk

KasKu membantu mahasiswa perantau mencatat uang masuk dan keluar, menyusun batas pengeluaran bulanan, dan memahami pemakaian uangnya. Data transaksi disimpan di SQLite agar tetap dapat dipakai saat offline. Ketika backend Firebase tersedia dan pengguna login, data lokal dapat disinkronkan ke Firestore.

## Aktor

- **Mahasiswa**: pengguna yang mencatat transaksi, melihat laporan, dan menetapkan anggaran.
- **Layanan kurs publik**: menyediakan nilai tukar mata uang untuk transaksi asing.
- **Firebase**: autentikasi dan penyimpanan sinkronisasi cloud yang direncanakan.

## User stories dan kriteria penerimaan

1. **Mencatat pemasukan** - Sebagai mahasiswa, saya ingin mencatat pemasukan beserta jumlah, kategori, tanggal, dan catatan agar saldo bulanan saya akurat. Nilai harus positif dan jenis transaksi tersimpan sebagai pemasukan.
2. **Mencatat pengeluaran** - Sebagai mahasiswa, saya ingin mencatat pengeluaran agar pemakaian uang dapat dilacak. Pengeluaran tampil di daftar dan dihitung pada ringkasan bulan tanggal transaksi.
3. **Mengubah atau menghapus transaksi** - Sebagai mahasiswa, saya ingin memperbaiki atau menghapus catatan yang salah. Perubahan harus langsung tercermin pada saldo, laporan, dan realisasi anggaran.
4. **Melihat saldo bulanan** - Sebagai mahasiswa, saya ingin melihat total pemasukan, pengeluaran, dan saldo bersih untuk bulan terpilih. Saldo bersih dihitung sebagai pemasukan dikurangi pengeluaran.
5. **Mengelompokkan transaksi** - Sebagai mahasiswa, saya ingin melihat pengeluaran per kategori agar tahu pos terbesar. Kategori disusun dari pengeluaran terbesar dan menunjukkan proporsi dari total.
6. **Membuat anggaran bulanan** - Sebagai mahasiswa, saya ingin menetapkan batas untuk kategori pengeluaran pada suatu bulan. Satu kategori hanya memiliki satu batas pada tiap bulan.
7. **Mendapat peringatan anggaran** - Sebagai mahasiswa, saya ingin melihat peringatan saat realisasi melampaui batas agar dapat mengendalikan belanja. Realisasi hanya menjumlah transaksi pengeluaran dalam kategori dan bulan yang sama.
8. **Memfilter bulan** - Sebagai mahasiswa, saya ingin berpindah bulan pada transaksi, anggaran, dan laporan agar dapat membandingkan periode dengan data yang benar.
9. **Tetap mencatat saat offline** - Sebagai mahasiswa, saya ingin transaksi tersimpan di perangkat tanpa internet. Catatan harus tetap tampil setelah halaman dibuka kembali dan diberi status menunggu sinkronisasi bila sinkronisasi aktif.
10. **Mencatat mata uang asing** - Sebagai mahasiswa, saya ingin memasukkan transaksi dalam mata uang asing dan melihat ekuivalen rupiahnya. Aplikasi memakai kurs publik, menyimpan kurs yang dipakai, dan memberi umpan balik jika jaringan/kurs tidak tersedia.
11. **Menyinkronkan data setelah online** - Sebagai mahasiswa yang login, saya ingin transaksi lokal tersinkron saat koneksi kembali agar data tersedia di akun saya. Sinkronisasi harus idempoten dan hanya mengakses dokumen milik pengguna tersebut.

## Struktur navigasi

Empat tujuan utama pada navigation bar: **Beranda**, **Transaksi**, **Anggaran**, dan **Laporan**. Form transaksi, halaman kurs, dan Pengaturan dibuka dari tombol tindakan/ikon dan bukan tujuan utama. Wireframe mencakup lima alur inti: Beranda, Daftar Transaksi, Form Transaksi, Anggaran, dan Laporan.

## Rancangan data lokal SQLite

Semua nominal dasar memakai integer rupiah agar tidak terkena galat floating point. Tanggal transaksi memakai format kalender `YYYY-MM-DD`.

### `categories`

| Kolom | Tipe | Aturan | Keterangan |
|---|---|---|---|
| `id` | INTEGER | PK, autoincrement | ID lokal |
| `name` | TEXT | NOT NULL | Nama kategori |
| `type` | TEXT | `income` / `expense` | Jenis kategori |
| `icon_key` | TEXT | NOT NULL | Kunci ikon UI |
| `is_default` | INTEGER | default 1 | Kategori bawaan atau buatan pengguna |

### `transactions`

| Kolom | Tipe | Aturan | Keterangan |
|---|---|---|---|
| `id` | INTEGER | PK, autoincrement | ID lokal |
| `amount_minor` | INTEGER | NOT NULL, > 0 | Nilai dalam mata uang asal, satuan minor |
| `category_id` | INTEGER | FK `categories.id` | Kategori transaksi |
| `type` | TEXT | `income` / `expense` | Jenis transaksi |
| `transaction_date` | TEXT | NOT NULL | Tanggal kalender `YYYY-MM-DD` |
| `note` | TEXT | NOT NULL, default kosong | Catatan |
| `currency_code` | TEXT | default `IDR` | Kode ISO mata uang asal |
| `base_amount_minor` | INTEGER | nullable | Ekuivalen IDR pada saat transaksi |
| `exchange_rate` | REAL | default 1 | Kurs asal ke IDR yang dipakai |
| `sync_status` | TEXT | default `pending` | `pending`, `synced`, atau status konflik kelak |

Indeks: `transaction_date` untuk filter bulan dan `sync_status` untuk antrean offline.

### `budgets`

| Kolom | Tipe | Aturan | Keterangan |
|---|---|---|---|
| `id` | INTEGER | PK, autoincrement | ID lokal |
| `month_key` | TEXT | NOT NULL | Bulan `YYYY-MM` |
| `category_id` | INTEGER | FK `categories.id` | Kategori pengeluaran |
| `limit_minor` | INTEGER | NOT NULL, > 0 | Batas dalam rupiah |

Kendala unik: `(month_key, category_id)`.

## Rancangan Firestore

Seluruh dokumen diletakkan di bawah UID pengguna: tidak ada data keuangan yang disimpan di koleksi global.

```text
users/{uid}
  displayName: string
  email: string
  createdAt: timestamp
  updatedAt: timestamp

users/{uid}/categories/{categoryId}
  name: string
  type: "income" | "expense"
  iconKey: string
  isDefault: boolean
  updatedAt: timestamp

users/{uid}/transactions/{transactionId}
  amountMinor: integer
  categoryId: string
  categoryNameSnapshot: string
  type: "income" | "expense"
  transactionDate: timestamp
  note: string
  currencyCode: string
  baseAmountMinor: integer
  exchangeRate: number
  updatedAt: timestamp
  deletedAt: timestamp | null

users/{uid}/budgets/{monthKey_categoryId}
  monthKey: "YYYY-MM"
  categoryId: string
  limitMinor: integer
  updatedAt: timestamp
```

ID transaksi cloud dibuat stabil di perangkat (UUID) sebelum upload, sehingga pengulangan sinkronisasi memakai dokumen yang sama. `deletedAt` mendukung tombstone untuk penghapusan offline. Dokumen pengguna hanya dapat dibaca/ditulis saat `request.auth.uid == uid`. Aturan validasi tipe/nominal dan ukuran teks perlu diterapkan sebelum integrasi Firestore; aturan keamanan belum aktif karena proyek Firebase belum dibuat.

## Status Minggu 1

- [x] Pilihan kasus KasKu dan user story (11 cerita).
- [x] Rancangan lima layar.
- [x] Struktur model/tabel SQLite yang sesuai dengan database dalam proyek.
- [x] Rancangan koleksi Firestore dan batas akses per pengguna.
- [x] Proyek Flutter, navigasi, dan kerangka Provider.
- [x] Membuat proyek Firebase (`kasku-cd0a0`, plan Spark).
- [ ] Mendaftarkan aplikasi Android dan menjalankan `flutterfire configure`; memerlukan login Firebase CLI dari terminal pemilik.
- [x] Proposal singkat dua halaman.
