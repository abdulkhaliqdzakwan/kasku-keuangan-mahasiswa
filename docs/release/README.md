# Verifikasi KasKu 1.0.0+2

Pengujian pada emulator KasKuRelease x86_64, 22 Desember 2026. Versi ini menggunakan kunci upload latihan. APK sebelumnya di HP V2029 memakai kunci debug dan tidak ditimpa.

| Pemeriksaan | Hasil |
|---|---|
| Analisis dan pengujian | flutter analyze bersih, 32 tes lulus, 1.083 dari 1.692 baris LCOV tercakup |
| APK | 57.855.043 byte, apksigner lulus, instalasi dan pembukaan awal berhasil |
| AAB | 58.176.100 byte, jarsigner dan bundletool validate lulus |
| Pembaruan dari AAB | bundletool build-apks dan install-apks memasang split APK. Setelah mulai ulang, saldo Rp1.439.094 dan catatan USD masih tersedia. |
| Anggaran | [Rp62.500 melewati batas Rp50.000](warn.png). Setelah diedit menjadi Rp42.500, [sisa Rp7.500](fixed.png). |
| Kurs | GET USD tersedia, [POST simulasi menghasilkan ID 101](post.png). |
| Offline | Mode pesawat, 1 USD memakai kurs cache. Setelah proses ditutup dan dibuka, [pengeluaran Rp60.906](after.png) tetap ada. |
| Android | [Ikon dan nama](appinfo.png) dan [versi](version.png) di pengaturan perangkat. |

[Demo rilis](Demo-KasKu.mp4) memadukan tangkapan layar dan rekaman koreksi transaksi dengan penjelasan tertulis. [Hasil pengujian akun, Rules, FCM dan integrasi sinkronisasi sebelumnya](../progres-minggu-2.md) terpisah dari uji mode lokal pada rilis ini.

## SHA-256

- app-release.aab  18AFE6803B4542AE6D4382587A840E4866BE811DC5904784544E596439FDB62A
- app-release.apk  F5560EB08AD8E9F707D072068BC84887FB9AB64186041554D295FC951FD0B122
