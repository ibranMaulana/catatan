# Rencana Implementasi Catatan

## Status audit awal

- Saat audit pertama, workspace hanya berisi tiga dokumen perencanaan. Proyek Flutter Android kemudian dibuat dan dihubungkan ke GitHub.
- Flutter 3.50.0 dan Dart 3.14.0 tersedia di `/home/gc-linux/flutter/bin`, tetapi tidak tercantum di `PATH`.
- Android SDK 36 tersedia. Java 11 menjadi default; JDK 17 dan 21 juga terpasang dan dapat dipilih hanya untuk proses build.
- Tidak ada perangkat Android/emulator terhubung saat audit. Status lisensi Android SDK belum diketahui/diterima.
- Proyek kini memiliki remote GitHub `ibranMaulana/catatan`; perubahan dikirim ke branch `main` untuk build jarak jauh.
- Tidak ada file aplikasi lama yang perlu dipertahankan. Toolchain dan dependency untuk Flutter 3.50.0 sudah diperiksa saat fondasi dibuat.

Audit ini hanya mencakup workspace dan tool yang tersedia pada environment saat ini. Tidak ada perubahan pada konfigurasi mesin.

## Arsitektur yang diusulkan

Gunakan satu aplikasi Flutter lokal dengan pemisahan sederhana per fitur:

- `lib/app/`: aplikasi, tema, navigasi, dan komposisi layar.
- `lib/core/database/`: pembukaan database, skema, migrasi, dan akses data SQLite.
- `lib/features/<fitur>/`: layar, model, repository, dan formatter untuk Poktan, Kas, Gaji Mingguan, Catatan, Arsip/Sampah, dan Backup/Pemulihan.
- `lib/core/database/`: pembukaan database, skema, dan akses SQLite.

SQLite menjadi sumber data utama. UI memanggil fungsi data lokal; formatter laporan menerima data terstruktur dan mengembalikan teks, sehingga format tidak melekat pada widget atau skema database. Hindari framework state-management atau lapisan abstraksi tambahan sampai kebutuhan nyata muncul.

## Urutan tahap dan kriteria selesai

1. **Fondasi** — Setelah Flutter tersedia, buat proyek Android, tema terang dan navigasi sederhana, skema SQLite berversi, migrasi awal, serta pengujian database dasar. Tinjau dahulu tiga dokumen spesifikasi ini sebelum mulai mengimplementasikan fitur.
2. **Poktan** — CRUD kelompok, pencarian, arsip/pemulihan, dan salin format laporan dengan jumlah distribusi kosong. Uji operasi CRUD, formatter, dan penyalinan teks.
3. **Kas** — saldo awal dan tanggal mulai, transaksi multi-arah, laporan harian/bulanan/tahunan/periode. Uji saldo dari transaksi, perubahan transaksi lama, penghapusan, dan formatter.
4. **Gaji Mingguan** — periode, rincian petugas manual, salin nama dari periode sebelumnya, total dan laporan. Uji independensi periode, input kosong hasil salinan, total, serta duplikasi periode yang memerlukan konfirmasi.
5. **Catatan Bebas, Arsip, dan Sampah** — catatan, pencarian, penyimpanan aman, arsip/pemulihan, soft delete/pemulihan, penghapusan permanen terkonfirmasi, dan salin teks.
6. **Backup dan Restore** — backup SQLite konsisten, pemilihan file/lokasi, validasi berkas dan versi, konfirmasi, backup sebelum restore, serta pemulihan atomik. Uji backup/restore pada database sementara dan verifikasi kegagalan restore tidak merusak data aktif.
7. **Verifikasi akhir** — jalankan test relevan dan analisis statis lokal; build Android release hanya melalui GitHub Actions. Laporkan hasil aktual, termasuk kegagalan atau keterbatasan yang tersisa.

Setiap tahap diuji sebelum tahap berikutnya. Jangan mengklaim hasil pengujian perangkat atau instalasi lain jika memang belum dijalankan.

## Dependency yang digunakan

- `sqflite`: penyimpanan SQLite.
- `path`: menyusun path file database dan backup lokal.
- `file_picker`: pemilihan file restore dan lokasi ekspor backup.
- `share_plus`: berbagi laporan dan file backup.
- `material_ui`: komponen Flutter yang kompatibel dengan SDK saat ini.
- `sqflite_common_ffi`: hanya untuk pengujian database lokal.

Flutter Clipboard API (`Clipboard.setData`) memenuhi penyalinan teks tanpa package clipboard khusus. `path_provider` dan `intl` tidak diperlukan untuk implementasi saat ini. Tidak ada backend, layanan cloud, login, sinkronisasi, atau service latar belakang.

## Kemajuan

- Tahap 1: proyek Android, tema, navigasi menu, startup database, dan skema SQLite v1 sudah dibuat.
- Tahap 2: CRUD Poktan, pencarian, arsip/sampah, formatter, salin teks, dan berbagi sudah dibuat. Alur input/riwayat distribusi kemudian disederhanakan: jumlah dikosongkan pada teks salinan agar dapat diisi manual setelah ditempel.
- Data lama pada tabel laporan distribusi tetap dipertahankan; UI baru tidak membuat riwayat distribusi.
- Tahap 3: saldo kas dan transaksi manual, saldo berjalan, laporan periode, formatter, salin teks, serta pengarsipan/pemulihan transaksi sudah dibuat.
- Tahap 4: rekap gaji mingguan dengan periode otomatis Senin–Sabtu, penyalinan nama petugas otomatis tanpa nilai hari/jam/upah, total otomatis, laporan, formatter, salin/bagikan, dan pengarsipan sudah dibuat.
- Tahap 5: Catatan Bebas dengan simpan eksplisit, pencarian, salin/bagikan, arsip, sampah, pemulihan, serta penghapusan permanen terkonfirmasi sudah dibuat.
- Tahap 6: backup SQLite bertimestamp, pemilihan lokasi/file, berbagi, validasi integritas/versi/struktur, salinan database sebelum restore, dan rollback bila restore gagal sudah dibuat.
- Verifikasi lokal terakhir: `flutter analyze` dan `flutter test` lulus. Test backup/restore memakai database sementara; pemulihan pada perangkat Android lain belum diuji.
- Build APK tidak dijalankan di laptop. Workflow `.github/workflows/android.yml` menjalankan analyze, test, dan build release APK di GitHub Actions; workflow untuk perubahan terbaru perlu diverifikasi setelah push.
- Kebijakan perubahan saldo awal/tanggal mulai kas sudah dikonfirmasi pengguna: izinkan perubahan dengan konfirmasi, pertahankan semua transaksi, dan hitung ulang saldo.
