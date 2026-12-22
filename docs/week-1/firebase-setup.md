# Setup Firebase KasKu

## Status

- Firebase project sudah dibuat pada akun pemilik.
- Nama proyek: `kasku`
- Project ID: `kasku-cd0a0`
- Paket Android: `id.ac.kasku.kasku`
- Plan: Spark (gratis).
- `firebase.json`, `.firebaserc`, dan aturan awal `firestore.rules` sudah disiapkan.
- Firebase Android app sudah terdaftar untuk package `id.ac.kasku.kasku`.
- `lib/firebase_options.dart` dan `android/app/google-services.json` sudah dihasilkan oleh FlutterFire CLI.
- `firebase_core` sudah ditambahkan dan Firebase diinisialisasi saat aplikasi berjalan. Authentication, sinkronisasi Firestore, dan aturan akses sudah aktif. Lihat [hasil verifikasi](../progres-minggu-2.md).
- Firebase CLI 16.0.0, FlutterFire CLI 1.5.0, dan Node.js portable 24.24.0 sudah tersedia di perangkat pada `AppData\Local\KasKuTools`.

## Mengulang FlutterFire configure

Gunakan PowerShell terminal VS Code pada direktori proyek ini. Alat yang diperlukan sudah terpasang secara lokal; jalankan perintah berikut untuk mengaktifkannya pada sesi terminal ini dan login:

```powershell
$env:Path = "$env:LOCALAPPDATA\KasKuTools\node-v24.24.0-win-x64;$env:LOCALAPPDATA\KasKuTools\FirebaseNpm;$env:LOCALAPPDATA\Pub\Cache\bin;$env:Path"
firebase.cmd login
```

Selesaikan autentikasi Google pada browser yang dibuka oleh Firebase CLI. Setelah login berhasil, jalankan:

```powershell
firebase.cmd projects:list
```

Pastikan daftar menampilkan `kasku` dengan Project ID `kasku-cd0a0`. Jika FlutterFire menawarkan membuat proyek baru, pilih `n` atau batalkan konfigurasi dan login dulu; jangan buat proyek duplikat.

Setelah proyek terlihat pada daftar, jalankan:

```powershell
dart pub global run flutterfire_cli:flutterfire configure --project=kasku-cd0a0 --platforms=android
```

Jika diminta mendaftarkan aplikasi, gunakan package Android `id.ac.kasku.kasku`.

Jika menambahkan platform atau produk Firebase, jalankan ulang `flutterfire configure` dan verifikasi dengan `flutter analyze` serta `flutter test`. Integrasi Authentication, Firestore sync, dan deployment rules dilakukan saat tahap layanan cloud.

Jangan menyalin access token CLI, credential service account, atau private key ke repository. `.firebaserc` hanya menyimpan Project ID. Konfigurasi FlutterFire berisi identifier Firebase aplikasi, bukan kredensial service account.
