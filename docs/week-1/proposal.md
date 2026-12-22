# Proposal Proyek Akhir - KasKu

**Nama:** Abdul Khaliq Dzakwan, Aan Al Fadi dan Ahmad Ali Aulia | **Mata kuliah:** Pemrograman Mobile | **Tahun akademik:** 2026/2027

## Latar belakang

Mahasiswa yang merantau mengelola pemasukan bulanan untuk kebutuhan yang beragam, seperti makan, transportasi, tempat tinggal, dan kuliah. Catatan yang tersebar atau hanya mengandalkan ingatan membuat pengeluaran sulit dievaluasi. Koneksi internet juga tidak selalu tersedia saat transaksi perlu dicatat. Karena itu dibutuhkan aplikasi sederhana yang mencatat transaksi secara lokal, mengelompokkan pengeluaran, dan menampilkan ringkasan yang mudah dipahami.

## Tujuan

KasKu dirancang untuk membantu mahasiswa mencatat pemasukan dan pengeluaran, memantau batas bulanan per kategori, serta melihat saldo dan distribusi pengeluaran. Aplikasi memprioritaskan penggunaan offline melalui SQLite dan menyiapkan sinkronisasi akun menggunakan Firebase pada tahap layanan cloud.

## Ruang lingkup

Fitur yang direncanakan mencakup CRUD transaksi dengan kategori, tanggal, catatan, dan mata uang; ringkasan saldo bulanan; laporan per kategori; filter bulan; anggaran bulanan dan peringatan saat terlampaui; kurs mata uang dari REST API publik; penyimpanan lokal SQLite; autentikasi dan sinkronisasi Firestore; serta notifikasi pengingat atau peringatan. Minggu pertama berfokus pada rancangan, fondasi Flutter, navigasi, Provider, struktur data, repository, dan proyek Firebase. Fitur cloud dan kualitas kode dikembangkan pada tahap berikutnya sesuai jadwal proyek.

## Pengguna dan kebutuhan

Pengguna utama adalah mahasiswa perantau yang ingin memahami ke mana uangnya digunakan. User story meliputi pencatatan dan koreksi transaksi, ringkasan pemasukan/pengeluaran/saldo, rincian kategori, pembuatan anggaran, peringatan ketika batas terlampaui, filter bulanan, pencatatan offline, konversi mata uang asing, dan sinkronisasi data setelah online. Kriteria penerimaan dan wireframe terperinci disertakan pada dokumen perancangan Minggu 1.

## Rancangan pengalaman

Navigasi utama terdiri atas Beranda, Transaksi, Anggaran, dan Laporan. Lima wireframe low-fidelity dibuat untuk Beranda, Daftar Transaksi, Form Transaksi, Anggaran, dan Laporan. Pola visual menggunakan ringkasan yang jelas, daftar transaksi yang dapat diketuk untuk diedit, pemilih bulan yang konsisten, serta indikator progres anggaran.

## Teknologi dan arsitektur

Aplikasi dibuat dengan Flutter dan Dart. Provider mengelola state keuangan, pengaturan, serta kurs. SQLite menyimpan transaksi, kategori, dan anggaran pada perangkat. SharedPreferences menyimpan preferensi sederhana dan cache kurs. REST API publik menjadi sumber kurs mata uang. Firebase Authentication dan Cloud Firestore direncanakan sebagai lapisan akun dan sinkronisasi. Seluruh data keuangan cloud diletakkan di bawah UID pengguna dengan aturan akses per pemilik.

## Model data

SQLite memuat tabel `categories`, `transactions`, dan `budgets`. Transaksi menyimpan nominal mata uang asal, kode mata uang, ekuivalen IDR, kurs yang digunakan, tanggal, kategori, catatan, dan status sinkronisasi. Anggaran mempunyai kunci unik bulan-kategori. Rancangan Firestore menggunakan `users/{uid}` beserta subkoleksi `categories`, `transactions`, dan `budgets`. Rincian kolom, tipe, kendala, dan kebijakan sinkronisasi tercantum dalam dokumen kebutuhan.

## Rencana pengerjaan

1. **Minggu 1 - Perancangan dan fondasi:** user story, lima wireframe, model data lokal dan cloud, proposal, struktur Flutter, navigasi, Provider, repository, serta pembuatan proyek Firebase dan FlutterFire configure.
2. **Minggu 2 - Layanan cloud dan kualitas kode:** Firebase Authentication, Firestore dengan Security Rules, sinkronisasi, FCM, unit/widget test, analisis statis, dan perbaikan aksesibilitas.
3. **Minggu 3 - Penyelesaian dan demonstrasi:** uji offline-online, perbaikan bug, build release, README, video demo, dan laporan.

## Kriteria keberhasilan

Pengguna dapat menambah, mengedit, dan menghapus transaksi; data bulan terpilih menghitung saldo serta pengeluaran kategori dengan benar; realisasi anggaran mengikuti transaksi dan menampilkan peringatan saat melebihi batas; transaksi lokal tersedia tanpa internet; kurs asing menampilkan nilai konversi; dan setelah tahap cloud, data tersinkron dengan aman hanya ke akun pemilik. Aplikasi lulus analisis statis dan tes otomatis yang relevan serta dapat didemonstrasikan pada perangkat Android.

## Batasan dan risiko

Kurs publik bergantung pada layanan dan jaringan; aplikasi harus menggunakan cache saat offline dan menampilkan statusnya. Sinkronisasi dapat menghadapi perubahan yang sama di beberapa perangkat, sehingga diperlukan ID stabil, waktu pembaruan, dan tombstone penghapusan. Konfigurasi Firebase bergantung pada akses ke akun Google pemilik dan ketersediaan Project ID yang unik. Proposal ini tidak mengklaim bahwa Firebase atau sinkronisasi cloud telah aktif.
