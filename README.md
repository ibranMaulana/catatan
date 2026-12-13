# Catatan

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

## Preview web lokal

Jalankan preview interaktif di browser:

```sh
flutter run -d chrome
```

Jika ingin membuka URL sendiri, gunakan server web:

```sh
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8765
```

Buka `http://localhost:8765`. Preview menampilkan semua bagian aplikasi dengan
data contoh sementara. Perubahan hilang saat halaman dimuat ulang dan tidak
terhubung ke database SQLite atau data Android.

APK release dibuat oleh GitHub Actions saat perubahan dikirim ke branch `main`, atau saat workflow `Android APK` dijalankan manual. Unduh `catatan-release-apk` dari bagian **Artifacts** pada workflow run. Build APK tidak dijalankan di laptop.

Versi aplikasi saat ini `0.2.1` dengan version code `3`. Keduanya diatur pada
baris `version` di `pubspec.yaml`; naikkan angka setelah tanda `+` setiap kali
menerbitkan APK baru. Agar APK dapat dipasang sebagai pembaruan, application ID
dan kunci penandatangan harus tetap sama. Application ID Catatan dipertahankan;
build rilis GitHub Actions memakai keystore tetap dari GitHub Secrets. Pull
request hanya menjalankan analisis dan test, bukan build APK.

Sebelum build rilis GitHub pertama, siapkan satu keystore dan simpan dengan aman.
Jangan unggah keystore atau password ke repository atau chat. Di Linux, jalankan
`bash scripts/create_android_signing_key.sh`. Skrip meminta password langsung
di terminal dan membuat keystore serta file Base64 di `~/catatan-signing/`,
di luar repository. Salin isi file Base64 ke secret GitHub yang sesuai.
Jangan kehilangan keystore atau password-nya.

- `ANDROID_KEYSTORE_BASE64` — isi keystore yang sudah diubah ke base64.
- `ANDROID_KEYSTORE_PASSWORD` — password keystore.
- `ANDROID_KEY_ALIAS` — alias kunci di dalam keystore.
- `ANDROID_KEY_PASSWORD` — password kunci.

Gunakan keystore yang sama untuk semua pembaruan. Jika sertifikat APK lama
berbeda, Android mungkin meminta pemasangan ulang. Cadangkan data aplikasi
terlebih dahulu; menghapus aplikasi dapat menghapus data lokal. APK belum
dikonfigurasi untuk publikasi Play Store.

## Penyimpanan

Database SQLite bernama `catatan_bapak.db` menggunakan versi skema yang dikelola aplikasi. Data disimpan pada perangkat; aplikasi tidak menghubungi backend atau cloud.

Gunakan **Arsip dan pengaturan** untuk membuka arsip/sampah atau backup/pemulihan. Simpan file backup di tempat terpisah dari ponsel. Pemulihan menerima database SQLite Catatan dengan versi skema yang didukung dan meminta konfirmasi sebelum mengganti data.

## Modul

- **Poktan** — simpan kelompok tani, impor data awal dari file JSON lokal, dan salin format laporan dengan kolom jumlah distribusi kosong untuk diisi manual. Impor awal hanya berjalan sekali saat daftar Poktan kosong; tautan lokasi dikosongkan dan data jumlah distribusi diabaikan.
- **Kas** — catat pemasukan/pengeluaran; saldo dihitung dari transaksi aktif.
- **Gaji mingguan** — periode otomatis Senin–Sabtu untuk pembayaran Sabtu, dengan rekap disiapkan paling lambat Jumat; nama petugas disalin dari rekap sebelumnya, sedangkan hari, jam, dan upah diisi ulang.
- **Catatan bebas** — simpan catatan tanpa batas panjang buatan aplikasi, cari, arsipkan, atau pulihkan.
- **Arsip dan sampah** — pulihkan catatan dan salin teks; penghapusan permanen meminta konfirmasi.
- **Backup/pemulihan** — simpan atau bagikan salinan database lokal, lalu pulihkan dari file yang tervalidasi.

Untuk memuat data Poktan awal, simpan daftar sebagai file `.json` atau `.txt`
yang isinya berupa array JSON. Buka Poktan saat daftar masih kosong, tekan
**Impor data JSON**, lalu pilih file dari perangkat. File data tidak disertakan
di aplikasi atau repository.

Test dan analisis lokal tidak menjalankan build APK. Pemulihan pada perangkat Android lain belum diuji secara fisik.
