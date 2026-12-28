# Panduan pertama Ahmad untuk menguji KasKu

Targetnya empat tes lulus dan tidak ada yang dilewati. Satu contoh sudah tersedia. Tiga latihan menguji cara KasKu menangani kode huruf kecil, mata uang yang sama dan kurs nol. Semua angka adalah data contoh.

## 1. Ambil salinan proyek di laptop Ahmad

Terima undangan collaborator GitHub dari pemilik repositori. Gunakan akun GitHub Ahmad sendiri. Siapkan Git, Flutter dan VS Code. Di VS Code klik Terminal > New Terminal. Jalankan satu baris, tekan Enter dan tunggu selesai sebelum melanjutkan.

```powershell
git --version
flutter --version
git clone --branch codex/qa-ahmad https://github.com/abdulkhaliqdzakwan/kasku-keuangan-mahasiswa.git kasku-ahmad
cd kasku-ahmad
git branch --show-current
```

Hasil terakhir harus codex/qa-ahmad. Clone cukup sekali. Untuk sesi berikutnya buka folder kasku-ahmad melalui File > Open Folder dan buka terminal baru. Jika memakai laptop bersama, gunakan folder salinan sendiri.

## 2. Pastikan nama pembuat commit benar

Di GitHub buka foto profil > Settings > Emails. Salin email terverifikasi atau alamat noreply yang tertera di akun Ahmad. Ganti EMAIL_AHMAD di bawah dengan alamat tersebut. Pengaturan ini hanya berlaku di salinan proyek ini.

```powershell
git config --local user.name "Ahmad Ali Aulia"
git config --local user.email "EMAIL_AHMAD"
git var GIT_AUTHOR_IDENT
flutter pub get
flutter test test/unit/exchange_rate_edge_cases_test.dart -r expanded
```

Periksa nama dan email sebelum melanjutkan. Pada awalnya satu tes berjalan dan tiga dilewati. Tulisan All tests passed saja belum berarti latihan selesai.

## 3. Kerjakan satu latihan dulu

Buka folder kasku-ahmad di VS Code. Tekan Ctrl+P, ketik exchange_rate_edge_cases_test.dart lalu Enter. Baca juga fungsi rate di lib/models/exchange_rates.dart.

- Cari TODO 1. Pada akhir blok itu ubah `}, skip: 'TODO 1');` menjadi `});`. Biarkan dua latihan lainnya dulu.
- Simpan dengan Ctrl+S, jalankan tes lagi. Pesan gagal dari fail(...) memang disengaja untuk membuktikan tes sudah aktif.
- Ganti seluruh baris fail(...) dengan expect(hasilAktual, nilaiHarapan). Ikuti contoh pertama. Hasil aktual berasal dari fungsi rate. Nilai harapan harus dihitung sendiri. Jangan gunakan fungsi yang diuji untuk menghasilkan nilai harapan.
- Simpan dan ulangi perintah tes. Setelah latihan pertama berhasil, dua tes lulus dan dua masih dilewati. Lanjutkan TODO 2 dan 3. Untuk latihan ketiga, bungkus pemanggilan fungsi dalam () => agar expect bisa menangkap kesalahan.
- Jangan menghapus tes, membiarkan skip atau mengubah kode aplikasi hanya agar hasilnya hijau. Bila ada perilaku yang tidak sesuai, catat input, hasil harapan dan hasil aktual untuk dibahas bersama.

## 4. Simpan hasil ke GitHub

Buka terminal di folder kasku-ahmad. Setelah semua latihan selesai, jalankan berurutan.

```powershell
dart format test/unit/exchange_rate_edge_cases_test.dart
flutter test test/unit/exchange_rate_edge_cases_test.dart -r expanded
flutter analyze
git status -sb
git diff -- test/unit/exchange_rate_edge_cases_test.dart
```

Pastikan empat tes lulus tanpa skip dan nama branch benar. Jika tampilan diff berhenti di END, tekan q. Pilih hanya file tes, buat catatan perubahan di laptop, lalu kirim ke GitHub.

```powershell
git add test/unit/exchange_rate_edge_cases_test.dart
git diff --cached --stat
git commit -m "test: cover lowercase currency codes, identity conversion and zero rates"
git push -u origin codex/qa-ahmad
```

Bila browser meminta login, pilih akun Ahmad. Jika muncul 403, periksa undangan collaborator dan akun yang masuk. Jika push ditolak karena branch berubah, jangan gunakan force push. Minta pemilik membantu memeriksa perubahan.

## 5. Ajukan untuk ditinjau

[Buka perbandingan di GitHub](https://github.com/abdulkhaliqdzakwan/kasku-keuangan-mahasiswa/compare/main...codex/qa-ahmad). Pilih base main dan compare codex/qa-ahmad. Klik Create pull request. Tulis judul “Pengujian konversi kurs KasKu”. Jelaskan tiga kasus, perhitungan dan hasil tes yang benar-benar dijalankan. Klik Create pull request lagi.

Abdul memeriksa Files changed dan Commits. Pastikan commit latihan terhubung ke profil Ahmad. Setelah disetujui, gunakan Create a merge commit bila tersedia untuk mempertahankan riwayat masing-masing commit. Jangan gabungkan kerangka yang masih memiliki skip.
