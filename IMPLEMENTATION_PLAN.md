# Rencana Implementasi Catatan Bapak

## Status audit awal

- Saat audit pertama, workspace hanya berisi tiga dokumen perencanaan. Fondasi Flutter Android kini sudah dibuat.
- Flutter 3.50.0 dan Dart 3.14.0 tersedia di `/home/gc-linux/flutter/bin`, tetapi tidak tercantum di `PATH`.
- Android SDK 36 tersedia. Java 11 menjadi default; JDK 17 dan 21 juga terpasang dan dapat dipilih hanya untuk proses build.
- Tidak ada perangkat Android/emulator terhubung saat audit. Status lisensi Android SDK belum diketahui/diterima.
- Direktori ini bukan Git repository.
- Tidak ada file aplikasi lama yang perlu dipertahankan. Toolchain dan dependency untuk Flutter 3.50.0 sudah diperiksa saat fondasi dibuat.

Audit ini hanya mencakup workspace dan tool yang tersedia pada environment saat ini. Tidak ada perubahan pada konfigurasi mesin.

## Arsitektur yang diusulkan

Gunakan satu aplikasi Flutter lokal dengan pemisahan sederhana per fitur:

- `lib/app/`: aplikasi, tema, navigasi, dan komposisi layar.
- `lib/core/database/`: pembukaan database, skema, migrasi, dan akses data SQLite.
- `lib/core/formatters/`: format tanggal, Rupiah, dan teks laporan yang dapat dipakai ulang.
- `lib/features/<fitur>/`: layar, model, dan operasi Poktan, Kas, Gaji Mingguan, Catatan, Arsip/Sampah, serta Pengaturan.

SQLite menjadi sumber data utama. UI memanggil fungsi data lokal; formatter laporan menerima data terstruktur dan mengembalikan teks, sehingga format tidak melekat pada widget atau skema database. Hindari framework state-management atau lapisan abstraksi tambahan sampai kebutuhan nyata muncul.

## Urutan tahap dan kriteria selesai

1. **Fondasi** — Setelah Flutter tersedia, buat proyek Android, tema terang dan navigasi sederhana, skema SQLite berversi, migrasi awal, serta pengujian database dasar. Tinjau dahulu tiga dokumen spesifikasi ini sebelum mulai mengimplementasikan fitur.
2. **Poktan** — CRUD kelompok, pencarian, arsip/pemulihan, laporan distribusi dan riwayat. Uji operasi CRUD, snapshot laporan, formatter, dan penyalinan teks.
3. **Kas** — saldo awal dan tanggal mulai, transaksi multi-arah, laporan harian/bulanan/tahunan/periode. Uji saldo dari transaksi, perubahan transaksi lama, penghapusan, dan formatter.
4. **Gaji Mingguan** — periode, rincian petugas manual, salin nama dari periode sebelumnya, total dan laporan. Uji independensi periode, input kosong hasil salinan, total, serta duplikasi periode yang memerlukan konfirmasi.
5. **Catatan Bebas, Arsip, dan Sampah** — catatan, pencarian, penyimpanan aman, arsip/pemulihan, soft delete/pemulihan, penghapusan permanen terkonfirmasi, dan salin teks.
6. **Backup dan Restore** — backup SQLite konsisten, pemilihan file/lokasi, validasi berkas dan versi, konfirmasi, backup sebelum restore, serta pemulihan atomik. Uji backup/restore pada database sementara dan verifikasi kegagalan restore tidak merusak data aktif.
7. **Verifikasi akhir** — jalankan test relevan, analisis statis, dan build Android release; laporkan hasil aktual, termasuk kegagalan atau keterbatasan yang tersisa.

Setiap tahap diuji sebelum tahap berikutnya. Jangan mengklaim hasil pengujian perangkat atau instalasi lain jika memang belum dijalankan.

## Dependency yang direncanakan

Konfirmasi versi dan kompatibilitas setelah SDK tersedia, sebelum menambah dependency:

- `sqflite`: penyimpanan SQLite yang diminta.
- `path`: menyusun path file database secara portabel.
- `path_provider`: lokasi database/berkas lokal aplikasi.
- `file_picker`: memilih berkas backup untuk restore dan lokasi ekspor bila mendukung platform sasaran.
- `share_plus` atau mekanisme berbagi native yang kompatibel: hanya jika diperlukan untuk fitur BAGIKAN dan berbagi file backup; verifikasi kebutuhan/kompatibilitas sebelum memilih.
- `intl`: opsional untuk tanggal dan format angka Indonesia; gunakan hanya bila API bawaan tidak cukup untuk hasil yang konsisten.

Flutter Clipboard API (`Clipboard.setData`) sudah memenuhi penyalinan teks dan tidak memerlukan package clipboard khusus. Tidak direncanakan backend, layanan cloud, login, sinkronisasi, atau service latar belakang.

## Kemajuan

- Tahap 1: proyek Android, tema, navigasi menu, startup database, dan skema SQLite v1 sudah dibuat. Analyzer dan test awal lulus.
- Tahap 2: CRUD Poktan, pencarian, arsip, sampah lunak, laporan distribusi dengan snapshot, formatter, salin teks, dan berbagi sudah dibuat. Test repository, formatter, dan menu lulus.
- Tahap 3–6: Kas, Gaji Mingguan, Catatan Bebas, Arsip/Sampah lengkap, dan Backup/Restore masih menunggu implementasi.
- Build APK tidak dijalankan di laptop. Workflow `.github/workflows/android.yml` menjalankan analyze, test, dan build release APK di GitHub Actions; hasil remote menunggu workflow dijalankan pada repository.
- Kebijakan perubahan saldo awal/tanggal mulai kas sudah dikonfirmasi pengguna: izinkan perubahan dengan konfirmasi, pertahankan semua transaksi, dan hitung ulang saldo.
