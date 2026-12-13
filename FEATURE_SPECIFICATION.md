# Spesifikasi Fitur Catatan Bapak

## Prinsip produk

- Aplikasi Android offline-first; SQLite lokal adalah sumber data utama.
- Antarmuka berbahasa Indonesia, terang, sederhana, teks cukup besar, kontrol mudah ditekan, dan tidak mengandalkan koneksi internet.
- Semua catatan baru masuk daftar aktif. Arsip hanya melalui tindakan pengguna; sampah dapat dipulihkan; penghapusan permanen memerlukan konfirmasi.
- Formatter setiap modul berdiri terpisah dari widget dan skema penyimpanan.
- Aksi **SALIN TEKS** membentuk teks dari data tersimpan, menggunakan Flutter Clipboard API, lalu memberi notifikasi berhasil. Arsip tetap dapat disalin. **BAGIKAN** membuka mekanisme berbagi perangkat jika tersedia.

## Bagian aplikasi

Navigasi utama: Beranda, Poktan, Kas, Gaji Mingguan, Catatan Bebas. Arsip, Sampah, Backup/Restore, dan Pengaturan tersedia dari menu tambahan. Beranda hanya menjadi pintasan sederhana dan ringkasan seperlunya, bukan dashboard padat.

### Poktan

- Tambah, lihat detail, edit, cari, arsipkan/pulihkan, dan hapus dengan konfirmasi.
- Simpan informasi kelompok, alamat administratif, penanggung jawab, kontak, lokasi pengiriman, dan keterangan.
- Buat beberapa laporan distribusi dari kelompok yang sama; tiap laporan mencatat tanggal, jumlah, satuan, lokasi, dan keterangan.
- Simpan snapshot informasi kelompok pada laporan agar histori tetap sesuai saat profil berubah.
- Riwayat laporan dapat dibuka dan disalin/dibagikan.
- Formatter menghasilkan bentuk laporan yang diminta, termasuk judul kelompok, alamat, kontak, lokasi pengiriman, tanggal dan jumlah distribusi.

### Kas

- Satu buku kas berisi saldo awal, tanggal mulai, pemasukan, dan pengeluaran manual.
- Transaksi memiliki tanggal, jenis, keterangan, serta nominal integer Rupiah. Banyak transaksi dan kedua jenis transaksi boleh terjadi pada tanggal yang sama.
- Tambah, edit, dan hapus transaksi dengan konfirmasi untuk hapus. Perubahan transaksi lama tercermin dalam perhitungan seluruh saldo setelahnya.
- Saldo saat ini dan laporan harian, bulanan, tahunan, atau rentang tanggal dihitung dari seluruh transaksi aktif yang relevan.
- Laporan memuat saldo awal periode, seluruh transaksi, total pemasukan, total pengeluaran, dan saldo akhir.
- Formatter menyediakan **SALIN TEKS**.

### Gaji Mingguan

- Buat, edit, dan tinjau rekap dengan tanggal mulai dan selesai.
- Nama petugas, hari kerja, jam kerja, serta nominal upah diinput manual; tidak ada tarif otomatis. Total adalah jumlah nominal tiap petugas.
- Saat memulai dari periode sebelumnya, salin nama saja; kolom hari, jam, dan upah harus kosong. Periode lama tidak berubah. Nama dapat diubah, petugas ditambah, atau dihapus.
- Periode dengan tanggal identik memerlukan konfirmasi sebelum disimpan sebagai periode terpisah; jangan menimpa data terdahulu.
- Formatter membuat daftar bernomor, periode, nilai per petugas, dan total dengan aturan tampilan nominal Rupiah yang konsisten.
- **SALIN TEKS** dan **BAGIKAN** tersedia pada laporan.

### Catatan Bebas

- Tambah, edit, cari, urutkan terbaru, arsipkan/pulihkan, dan pindahkan ke sampah dengan konfirmasi.
- Simpan judul, isi tanpa batas panjang buatan aplikasi, waktu dibuat, dan waktu diperbarui.
- Sediakan penyimpanan yang aman melalui tombol Simpan atau mekanisme autosave yang tidak kehilangan perubahan saat layar ditutup.
- Catatan aktif maupun arsip dapat disalin seluruh teks dan dibagikan.

### Arsip dan sampah

- State aktif, arsip, dan sampah dikelola eksplisit; tidak ada pengarsipan otomatis.
- Item arsip dapat dipulihkan ke aktif. Item sampah dapat dipulihkan. Penghapusan permanen meminta konfirmasi.
- Tombol salin tersedia pada catatan aktif dan arsip, dan pada jenis laporan yang ditentukan.

### Backup dan restore

- Ekspor backup SQLite lokal dengan timestamp pada nama file, pemilihan lokasi, dan opsi berbagi.
- Restore menerima file pilihan pengguna; validasi integritas SQLite dan versi skema dilakukan sebelum konfirmasi final.
- Backup kondisi aktif sebelum restore. Ganti database dengan strategi aman yang mencegah file aktif menjadi rusak bila restore gagal.
- Tutup transaksi/handle database dengan benar sebelum menyalin file. Uji pemulihan dari backup dan kegagalan validasi secara terpisah.

## Formatter teks

Pisahkan formatter untuk Poktan/laporan distribusi, Kas, Gaji Mingguan, dan Catatan. Formatter menerima model/data yang diperlukan, memformat tanggal serta nominal secara konsisten, dan tidak melakukan query atau mengakses widget. Teks laporan berasal dari rekaman tersimpan, bukan hanya nilai form yang belum disimpan.

## Perilaku dan aksesibilitas

- Gunakan label yang jelas, tombol aksi utama yang terlihat, konfirmasi untuk tindakan destruktif, serta pesan sukses/gagal yang dapat dipahami.
- Validasi input yang wajib dan nominal non-negatif; jangan diam-diam mengabaikan kegagalan penyimpanan atau penyalinan.
- Jangan meminta permission atau membuat service latar belakang jika tidak diperlukan oleh implementasi platform.

## Keputusan yang dikonfirmasi

- Pengguna memilih agar saldo awal dan tanggal mulai tetap dapat diedit setelah transaksi ada. Aplikasi harus meminta konfirmasi, mempertahankan semua baris transaksi, dan menghitung ulang saldo dari data tersimpan. Perubahan saldo tidak boleh menghapus atau menimpa riwayat transaksi.

Untuk rekap mingguan ganda, rancangan meminta konfirmasi lalu membuat periode independen, sesuai kebutuhan tanpa menimpa histori.
