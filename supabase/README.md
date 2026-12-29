# Skrip Database & Edge Function Supabase — MWC BARBER

Folder ini berisi skrip SQL berurutan dan Edge Function untuk backend Supabase proyek MWC BARBER (Kelompok 8 Kelas A SI UMS).

## Urutan Pemasangan Skrip SQL (untuk Proyek Supabase Baru)
Jalankan satu per satu secara berurutan melalui **Supabase Dashboard → SQL Editor**:

| Urutan | File | Ringkasan |
|---:|---|---|
| 1 | `01_schema_master_rls.sql` | Membuat 6 tabel utama, relasi, index, RLS, fungsi hak akses, dan data master awal |
| 2 | `02_transaksi_rpc.sql` | Fungsi RPC transaksi (`buat_reservasi`, `slot_terpakai`, `unggah_bukti`, `verifikasi_pembayaran`, `reschedule`, `konfirmasi_kehadiran`, `batal_kehadiran`) dan proteksi master |
| 3 | `03_storage.sql` | Bucket privat `bukti-pembayaran` (JPG/PNG maks. 5 MiB) dan policy RLS Storage |
| 4 | `04_akun_demo.sql` | Template profil 3 akun demo setelah membuat user di Authentication |
| 5 | `05_cron.sql` | Scheduler `pg_cron` per menit untuk pembatalan otomatis reservasi kedaluwarsa |
| 6 | `06_cek.sql` | Query pengecekan schema, master, role, bucket, dan policy |
| 7 | `07_integrasi_flutter.sql` | Trigger signup atomik Pelanggan, simpan 7 hari jam operasional, dan validasi warna Hair Coloring |
| 8 | `08_tahap7a_fix02.sql` | Bucket `foto-master` (foto layanan/karyawan maks. 2 MiB) dan penyesuaian policy |
| 9 | `09_tahap7a_fix03.sql` | Tabel `libur_operasional` dan bucket privat `foto-profil` |
| 10 | `10_revisi9_booking.sql` | Aturan batas booking H-2 jam, interval 15 menit, dan target verifikasi H-1 / H-30 menit |
| 11 | `11_revisi10_libur_karyawan.sql` | Tabel `libur_karyawan` beserta validasi periode dan blok slot booking/reschedule |
| 12 | `12_revisi11_pemulihan.sql` | Skema kode pemulihan password sekali pakai (hash 128-bit) |
| 13 | `13_foto_profil_5mb_hapus.sql` | Menaikkan batas bucket `foto-profil` menjadi 5 MiB dan mengizinkan reset `foto_profil` ke `NULL` |

## Edge Function
- `functions/pemulihan-password/index.ts` — Menangani pembuatan kode pemulihan (`issue`) dan reset password (`reset`) dengan verifikasi kepemilikan akun.
- `config.toml` — Konfigurasi fungsi (`verify_jwt = false` dengan otorisasi internal di fungsi).
