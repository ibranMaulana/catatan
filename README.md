# Catatan Bapak

Aplikasi Android pencatatan sederhana yang menyimpan data secara lokal dan dirancang agar mudah dipakai.

## Status

Fitur utama sudah tersedia: Poktan, Kas, Gaji Mingguan, Catatan Bebas, Arsip/Sampah, dan Backup/Pemulihan. Data disimpan di SQLite lokal; laporan dapat disalin, dan beberapa laporan dapat dibagikan.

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

APK release dibuat oleh GitHub Actions saat perubahan dikirim ke branch `main`, atau saat workflow `Android APK` dijalankan manual. Unduh `catatan-bapak-release-apk` dari bagian **Artifacts** pada workflow run. Build APK tidak dijalankan di laptop.

APK saat ini memakai signing debug bawaan Gradle untuk pemasangan langsung; belum dikonfigurasi untuk publikasi Play Store.

## Penyimpanan

Database SQLite bernama `catatan_bapak.db` menggunakan versi skema yang dikelola aplikasi. Data disimpan pada perangkat; aplikasi tidak menghubungi backend atau cloud.

Gunakan **Arsip dan pengaturan** untuk membuka arsip/sampah atau backup/pemulihan. Simpan file backup di tempat terpisah dari ponsel. Pemulihan menerima database SQLite Catatan Bapak dengan versi skema yang didukung dan meminta konfirmasi sebelum mengganti data.

## Modul

- **Poktan** — simpan kelompok tani berulang kali dan buat laporan distribusi dengan snapshot data.
- **Kas** — catat pemasukan/pengeluaran; saldo dihitung dari transaksi aktif.
- **Gaji mingguan** — rekap manual dengan daftar petugas dan total upah.
- **Catatan bebas** — simpan catatan tanpa batas panjang buatan aplikasi, cari, arsipkan, atau pulihkan.
- **Arsip dan sampah** — pulihkan catatan dan salin teks; penghapusan permanen meminta konfirmasi.
- **Backup/pemulihan** — simpan atau bagikan salinan database lokal, lalu pulihkan dari file yang tervalidasi.

Test dan analisis lokal tidak menjalankan build APK. Pemulihan pada perangkat Android lain belum diuji secara fisik.
