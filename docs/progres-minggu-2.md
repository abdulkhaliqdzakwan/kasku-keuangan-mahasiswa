# Progres minggu 2

Firebase Authentication email dan kata sandi aktif. Database default menggunakan asia-southeast2. Aturan UID telah dipublikasikan. Pengujian REST memakai dua akun sementara. Pemilik berhasil menulis, membaca dan menghapus dokumen. Permintaan baca dan tulis tanpa login atau dari akun lain menghasilkan HTTP 403. Pengujian ini dilakukan langsung pada layanan, belum di Rules Playground.

Sebanyak 27 tes lulus, termasuk konfirmasi versi draf, antrean hapus dan penerapan data server tanpa unggah berulang. Pengujian pemulihan lewat kotak masuk email belum dilakukan. Pemulihan cadangan JSON dibatasi ke mode lokal. Akun baru dimulai tanpa mengimpor catatan perangkat.

## Pemeriksaan perangkat dan DevTools

APK debug berhasil dibangun dan dijalankan pada V2029, Android 12. Tombol izin notifikasi menampilkan status izin diberikan.

APK release ARM64 berhasil dibuat dan dipasang sebagai pembaruan pada V2029 tanpa menghapus data aplikasi. Beranda berhasil dibuka setelah peluncuran dari Android tanpa `flutter run`. Berkas berada di `build/app/outputs/flutter-apk/app-release.apk`.

| Panel | Temuan | Bukti |
|---|---|---|
| Inspector | HomePage dan _BalanceHero terlihat pada pohon widget. | [Inspector](devtools/inspector.jpg) |
| Performance | Grafik menampilkan waktu UI dan raster. Rata-rata yang terlihat 29 FPS dalam sesi debug ini. Angka debug tidak mewakili performa release. | [Performance](devtools/performance.jpg) |
| Memory | Profil menunjukkan sekitar 90,5 MB pada All Classes saat pengamatan. | [Memory](devtools/memory.jpg) |
| Network | Penyegaran kurs menghasilkan respons GET HTTP 200. | [Network](devtools/network.jpg) |

## Perintah pemeriksaan lokal

```powershell
flutter analyze
flutter test
```

## Hasil uji akun dan notifikasi di V2029

Login berhasil dari formulir Android. Sesi tetap aktif setelah proses aplikasi berakhir dan dibuka kembali. Anggaran uji Rp50.000 tampak di beranda dan hilang otomatis setelah dokumen server dihapus. Keluar mengembalikan pengguna ke formulir masuk. Data perangkat lama dipisahkan dari akun.

Tiga pesan dikirim melalui FCM HTTP v1 ke perangkat uji. Saat aplikasi aktif, pesan muncul di menu Pemberitahuan. Saat aplikasi di latar belakang, Android mencatat notifikasi FCM 70376808. Setelah proses aplikasi dihentikan dengan am kill dan PID tidak ditemukan, Android mencatat notifikasi baru 70393590. Skenario terakhir tidak menggunakan force-stop.

Uji antrean offline dilakukan pada SQLite otomatis. Uji putus dan sambung jaringan dari perangkat ke cloud masih perlu dilakukan. APK ARM64 memakai konfigurasi signing debug untuk latihan.
