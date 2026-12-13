# Rancangan Database Catatan

Rancangan ini adalah skema awal untuk SQLite lokal, bukan migrasi yang sudah dijalankan. Gunakan primary key integer, foreign key yang aktif pada setiap koneksi, nominal Rupiah sebagai integer, dan waktu/tanggal dalam teks ISO 8601 (`YYYY-MM-DD` untuk tanggal kalender; timestamp UTC ISO 8601 untuk waktu perubahan).

## Tabel

### `poktan`

- `id INTEGER PRIMARY KEY`
- `name TEXT NOT NULL`
- `hamlet`, `village`, `district`, `regency TEXT`
- `contact_name`, `phone`, `delivery_location`, `description TEXT`
- `record_state TEXT NOT NULL DEFAULT 'active'` — `active`, `archived`, atau `trash`
- `created_at`, `updated_at TEXT NOT NULL`

### `poktan_reports`

- `id INTEGER PRIMARY KEY`
- `poktan_id INTEGER REFERENCES poktan(id) ON DELETE SET NULL`
- `report_date TEXT NOT NULL`
- `quantity INTEGER NOT NULL`
- `unit TEXT NOT NULL`
- `delivery_location`, `additional_note TEXT`
- Snapshot nama kelompok, dusun, desa, kecamatan, kabupaten, kontak, dan nomor HP saat laporan dibuat.
- `record_state TEXT NOT NULL DEFAULT 'active'`
- `created_at`, `updated_at TEXT NOT NULL`

Snapshot menjaga laporan historis tetap konsisten saat data kelompok diperbarui atau dipindahkan ke sampah. Perubahan data kelompok tidak boleh menulis ulang laporan lama.

Tabel ini dipertahankan agar data lama tidak hilang. Alur Poktan saat ini tidak membuat atau menampilkan riwayat distribusi baru; laporan disalin dari data kelompok dengan jumlah distribusi kosong untuk diisi manual.

### `kas_accounts`

Satu buku kas untuk versi awal:

- `id INTEGER PRIMARY KEY`
- `opening_balance INTEGER NOT NULL`
- `start_date TEXT NOT NULL`
- `created_at`, `updated_at TEXT NOT NULL`

Batasi satu akun menggunakan aturan aplikasi dan constraint/schema yang sesuai.

### `kas_transactions`

- `id INTEGER PRIMARY KEY`
- `account_id INTEGER NOT NULL REFERENCES kas_accounts(id)`
- `transaction_date TEXT NOT NULL`
- `type TEXT NOT NULL` — `income` atau `expense`
- `description TEXT NOT NULL`
- `amount INTEGER NOT NULL CHECK (amount >= 0)`
- `record_state TEXT NOT NULL DEFAULT 'active'` — transaksi di sampah tidak ikut saldo/laporan aktif, namun tetap tersimpan sampai dihapus permanen.
- `created_at`, `updated_at TEXT NOT NULL`

Saldo berjalan dihitung dari saldo awal ditambah pemasukan dikurangi pengeluaran seluruh transaksi aktif. Jangan menyimpan saldo turunan sebagai sumber kebenaran. Mengedit transaksi cukup mengubah transaksinya; semua saldo/laporan berikutnya dihitung ulang dari data. Jika saldo awal atau tanggal mulai diubah setelah transaksi tersimpan, minta konfirmasi lalu hitung ulang tanpa menghapus atau menimpa baris transaksi. Tanggal transaksi digunakan untuk pengurutan dan batas laporan.

### `payroll_periods`

- `id INTEGER PRIMARY KEY`
- `start_date`, `end_date TEXT NOT NULL`
- `record_state TEXT NOT NULL DEFAULT 'active'`
- `created_at`, `updated_at TEXT NOT NULL`
- `CHECK (end_date >= start_date)`

Periode ganda dideteksi sebelum penyimpanan berdasarkan tanggal mulai dan selesai yang sama. Aplikasi harus meminta konfirmasi eksplisit sebelum membuat periode duplikat; jangan menggabungkan atau menimpa data periode lama.

### `payroll_details`

- `id INTEGER PRIMARY KEY`
- `period_id INTEGER NOT NULL REFERENCES payroll_periods(id) ON DELETE CASCADE`
- `worker_name TEXT NOT NULL`
- `work_days INTEGER` dan `work_hours INTEGER` (boleh kosong ketika nama disalin dari periode sebelumnya)
- `wage_amount INTEGER` (boleh kosong saat draft, Rupiah integer saat tersimpan lengkap)
- `position INTEGER NOT NULL`
- `created_at`, `updated_at TEXT NOT NULL`

Penyalinan periode hanya menyalin nama ke rincian baru; tidak mengubah periode sumber dan tidak menyalin jumlah hari, jam, atau upah. Total merupakan jumlah upah pada periode tersebut, bukan nilai tersimpan yang dapat menjadi usang.

### `notes`

- `id INTEGER PRIMARY KEY`
- `title TEXT NOT NULL DEFAULT ''`
- `body TEXT NOT NULL DEFAULT ''`
- `record_state TEXT NOT NULL DEFAULT 'active'` — `active`, `archived`, `trash`
- `created_at`, `updated_at TEXT NOT NULL`

### `app_settings`

- `key TEXT PRIMARY KEY`
- `value TEXT NOT NULL`
- `updated_at TEXT NOT NULL`

Simpan hanya preferensi aplikasi yang memang diperlukan; jangan menyimpan kredensial atau data sensitif yang tidak dibutuhkan.

## Indeks dan integritas

- Indeks state dan tanggal untuk `poktan`, `poktan_reports`, `kas_transactions`, `payroll_periods`, dan `notes` sesuai pola daftar/riwayat.
- Indeks `kas_transactions(account_id, transaction_date, id)` untuk perhitungan dan urutan transaksi.
- Indeks `payroll_details(period_id, position)` untuk rincian urut.
- Indeks `poktan_reports(poktan_id, report_date)` untuk riwayat kelompok.
- Mutasi multi-tabel (mis. menyimpan periode beserta rincian) dilakukan dalam transaksi SQLite.
- Gunakan `CHECK` untuk enum, nilai non-negatif, dan urutan tanggal jika kompatibel dengan versi SQLite minimum; validasi juga di lapisan aplikasi.

## Arsip, sampah, dan migrasi

Arsip dan sampah direpresentasikan terpisah dari penghapusan permanen menggunakan `record_state`; item baru selalu `active`. Pemulihan mengubah state kembali ke `active` atau `archived` melalui tindakan pengguna. Penghapusan permanen memerlukan konfirmasi dan kebijakan foreign key yang eksplisit; snapshot laporan tidak boleh hilang akibat penghapusan kelompok.

Tetapkan `user_version` SQLite sebagai versi skema. Semua perubahan skema berikutnya harus berupa migrasi berurutan yang transaksional dan diuji dari versi sebelumnya. Backup/restore wajib memvalidasi format dan versi database sebelum mengganti file aktif.

## Keputusan desain

1. **Dikonfirmasi pengguna:** perubahan saldo awal atau tanggal mulai setelah transaksi tercatat diperbolehkan dengan konfirmasi; seluruh transaksi tetap tersimpan dan perhitungan saldo dibuat ulang.
2. Penghapusan permanen grup Poktan tetap mempertahankan laporan distribusi historis tanpa tautan ke grup melalui `ON DELETE SET NULL` dan snapshot.
