# Catatan Bapak

Aplikasi Android pencatatan sederhana yang menyimpan data secara lokal dan dirancang agar mudah dipakai.

## Status

Fondasi aplikasi dan Poktan sudah tersedia: menu utama dengan tulisan besar, database SQLite lokal versi 1, pencatatan kelompok, arsip, laporan distribusi, serta salin/bagikan teks. Kas, Gaji Mingguan, Catatan Bebas, Sampah, dan Backup/Restore akan dibuat bertahap; menu yang belum aktif menjelaskan tahap pengerjaannya.

## Menjalankan

Pastikan Flutter 3.50.0 atau yang kompatibel sudah terpasang, lalu jalankan dari folder proyek:

```sh
flutter pub get
flutter run
```

Jalankan pemeriksaan dan test:

```sh
flutter analyze
flutter test
```

APK release dibuat oleh GitHub Actions saat perubahan dikirim ke branch `main`, atau saat workflow `Android APK` dijalankan manual. Unduh `catatan-bapak-release-apk` dari bagian **Artifacts** pada workflow run. Build tidak dijalankan pada laptop ini.

APK saat ini memakai signing debug bawaan Gradle untuk pemasangan langsung; belum dikonfigurasi untuk publikasi Play Store.

## Penyimpanan

Database SQLite bernama `catatan_bapak.db` menggunakan versi skema yang dikelola aplikasi. Data disimpan pada perangkat; aplikasi tidak menghubungi backend atau cloud.
