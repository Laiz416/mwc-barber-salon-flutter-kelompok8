# MWC BARBER — Aplikasi Reservasi Salon & Barbershop

Aplikasi mobile Android berbasis **Flutter/Dart** dan **Supabase (PostgreSQL, Auth, Storage, Edge Functions)** untuk manajemen reservasi Salon & Barbershop.

Proyek mata kuliah **Mobile Apps**, Kelompok 8 Kelas A, Semester 5, Program Studi Sistem Informasi, Universitas Muhammadiyah Surakarta.

## Anggota Kelompok 8
- **Laiz** (`@Laiz416`) — Fondasi Aplikasi, Autentikasi & Komponen UI Inti
- **Okta** (`@arsetaoktafioK`) — Model Data, Aturan Bisnis, Layanan Supabase & Pengingat Lokal
- **Ihsan** (`@IhsanRizkyS`) — Alur Pelanggan (Beranda, Booking, Pembayaran, Reschedule, Riwayat & Akun)
- **Fico** (`@Ficoo05`) — Modul Admin Manajerial, Dashboard Pemilik & Pengelolaan Master Data

## Fitur Utama
- **Autentikasi & Pemulihan Akun:** Login 3 peran (`Pelanggan`, `Admin Manajerial`, `Admin Pemilik`), registrasi pelanggan atomik, kode pemulihan sekali pakai, serta ubah/pulihkan password.
- **Pemesanan (Booking):** Alur dinamis Salon (pilihan layanan, paket, stylist, warna khusus Hair Coloring) dan Barbershop (paket, tanggal, barber), slot interval 15 menit, batas pemesanan H-2 jam, cek jam operasional, hari libur, dan pencegahan bentrok slot via RPC.
- **Pembayaran & Verifikasi:** Unggah bukti transfer (JPG/PNG maks. 5 MiB dari Galeri/File dengan izin media Android) ke bucket privat, countdown batas unggah 15 menit / unggah ulang 30 menit, serta verifikasi Valid/Ditolak oleh Admin Manajerial.
- **Reschedule & Kehadiran:** Ubah jadwal 1 kali (maks. H-1 jam, jadwal baru min. H+2 jam) tanpa mengubah harga/karyawan, serta pencatatan kehadiran di kasir mulai H-2 jam dengan toleransi keterlambatan 15 menit.
- **Dashboard & Master Data:** Total Transaksi berdasarkan pembayaran Valid (filter Harian/Bulanan/Tahunan), Jumlah Reservasi & Grafik Salon vs Barbershop (filter Harian/Mingguan/Bulanan), auto-refresh 30 detik, serta CRUD Layanan, Karyawan (termasuk libur rutin & khusus), Jam Operasional, dan Hari Libur Khusus oleh Admin Pemilik.
- **Pengingat Lokal Android:** Penjadwalan notifikasi lokal H-2 dan H-1 jam zona WIB untuk reservasi pelanggan berstatus `Dikonfirmasi`.

## Cara Menjalankan Proyek

### 1. Prasyarat
- Flutter SDK (stable) & Android SDK (API 36)
- Proyek Supabase yang sudah menjalankan skrip pada folder `supabase/`

### 2. Konfigurasi Lokal
Salin `config.example.json` menjadi `config.local.json` pada root proyek, lalu isi kredensial proyek Supabase Anda:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_KEY": "<publishable-or-anon-key>"
}
```

> Jangan masukkan `config.local.json`, `android/local.properties`, atau kunci signing ke dalam repository Git.

### 3. Perintah Build & Validasi
```powershell
flutter pub get
flutter analyze --no-fatal-infos
flutter build apk --release --dart-define-from-file=config.local.json
```

Hasil APK release tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

## Struktur Proyek
- `lib/main.dart` — Titik masuk aplikasi, tema, routing peran, dan transisi
- `lib/models/demo_data.dart` — Model data dan aturan bisnis jadwal/transaksi
- `lib/services/` — Integrasi Supabase (`demo_actions.dart`) dan notifikasi lokal (`reminder_service.dart`)
- `lib/widgets/` — Komponen UI bersama (`ui.dart`, `flow_ui.dart`)
- `lib/screens/` — Layar autentikasi, pelanggan, admin manajerial, master data, dan dashboard pemilik
- `supabase/` — Skrip migrasi SQL `01`–`13` dan Edge Function `pemulihan-password`
