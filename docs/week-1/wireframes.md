# KasKu - Wireframe Minggu 1

Wireframe berikut bersifat low-fidelity dan menunjukkan hierarki konten serta navigasi, bukan spesifikasi warna final. Lima layar inti: Beranda, Transaksi, Form Transaksi, Anggaran, dan Laporan.

## 1. Beranda

```text
+----------------------------------+
| KasKu                    Kurs ⚙  |
|----------------------------------|
| Desember 2026             <  >   |
|                                  |
| Saldo bersih                     |
| Rp 1.250.000                     |
|                                  |
| Pemasukan       Pengeluaran      |
| Rp 3.000.000    Rp 1.750.000     |
|----------------------------------|
| Transaksi terbaru          Semua |
| Uang bulanan       + Rp 1.500.000 |
| Makan siang        - Rp    35.000 |
|                                  |
|                         + Transaksi
|----------------------------------|
| Beranda | Transaksi | Anggaran | Laporan |
+----------------------------------+
```

## 2. Daftar Transaksi

```text
+----------------------------------+
| Transaksi                        |
|----------------------------------|
|             Desember 2026   < >  |
| [Semua] [Masuk] [Keluar]         |
| Cari catatan atau kategori       |
|----------------------------------|
| 18 Des  Makan siang       -35.000 |
|         Makan & minum             |
| 17 Des  Uang bulanan   +1.500.000 |
|         Pemasukan                 |
| 16 Des  Ongkos bus        -12.000 |
|         Transportasi              |
|                                  |
| Ketuk baris untuk mengedit        |
|----------------------------------|
| Beranda | Transaksi | Anggaran | Laporan |
+----------------------------------+
```

## 3. Form Transaksi

```text
+----------------------------------+
| ‹ Kembali       Tambah transaksi  |
|----------------------------------|
| [Pengeluaran] [Pemasukan]         |
|                                  |
| Jumlah                           |
| Rp [________________________]     |
| Mata uang [IDR              v]    |
| Kategori  [Makan & minum    v]    |
| Tanggal   [18 Desember 2026  v]   |
| Catatan   [___________________]   |
|                                  |
| [Simpan transaksi]                |
+----------------------------------+
```

## 4. Anggaran

```text
+----------------------------------+
| Anggaran                         |
|----------------------------------|
| Desember 2026               < >  |
| Realisasi dari transaksi bulan ini|
|                                  |
| Makan & minum        [Edit] [Hapus]|
| Rp 800.000 dari Rp 900.000       |
| [=================---] 89%        |
|                                  |
| Transportasi         [Edit] [Hapus]|
| Rp 350.000 dari Rp 400.000       |
| [=================---] 88%        |
|                                  |
|                         + Anggaran|
|----------------------------------|
| Beranda | Transaksi | Anggaran | Laporan |
+----------------------------------+
```

## 5. Laporan

```text
+----------------------------------+
| Laporan                          |
|----------------------------------|
|             Desember 2026   < >  |
|                                  |
| Pemasukan          Rp 3.000.000  |
| Pengeluaran        Rp 1.750.000  |
| Saldo bersih       Rp 1.250.000  |
|----------------------------------|
| Pengeluaran per kategori         |
| Makan & minum           46%      |
| [==================--------]      |
| Rp 805.000                       |
| Transportasi            20%      |
| [========------------------]      |
| Rp 350.000                       |
|----------------------------------|
| Beranda | Transaksi | Anggaran | Laporan |
+----------------------------------+
```
