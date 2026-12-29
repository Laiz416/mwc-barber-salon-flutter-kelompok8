# Checklist pengujian 5B — manual
Jangan tandai lulus sebelum benar-benar dieksekusi. Gunakan akun dan gambar dummy.

| No | Uji | Hasil yang diharapkan |
|---|---|---|
| 1 | Login 3 akun, password salah | Role sesuai profil; password salah ditolak |
| 2 | Register nama, username, HP, password | Auth dan profil Pelanggan dibuat atomik; duplikasi username/HP ditolak |
| 3 | Tutup & buka aplikasi; logout | Sesi bertahan; logout putus sesi |
| 4 | Recovery UC03 tanpa login | Kode pemulihan sekali pakai; password Auth berubah |
| 5 | Booking Salon dan Barbershop | Alur sesuai K01–K03, paket/harga/durasi dari DB |
| 6 | Slot bentrok 2 akun, jam kerja & libur, booking ditutup tepat H-2; interval 15 menit | RPC menolak slot tidak sah, tidak ada double booking |
| 7 | Upload gambar bukti | JPG/PNG max 5 MiB, bucket privat, proof Menunggu |
| 8 | Upload file tidak valid / koneksi mati | Tidak ada percobaan tercatat jika RPC gagal |
| 9 | Login berbeda mencoba baca bukti/riwayat | RLS menolak pelanggan lain; Admin membaca sesuai role |
| 10 | Staff verifikasi Valid | Dikonfirmasi; Owner tidak bisa melakukan tindakan |
| 11 | Staff tolak dan retry sekali | Alasan wajib, riwayat 2 bukti, retry 30 menit sebelum jadwal |
| 12 | Bukti kedua ditolak / expiry | Batal dengan alasan; Cron jalan walau aplikasi tutup |
| 13 | Bukti Menunggu lewat H-30 menit | Label terlambat; masih dapat diperiksa sebelum jadwal |
| 14 | Reschedule sekali | H-1 & min H+2, slot atomik, snapshot tidak berubah |
| 15 | Kehadiran & batal | Cek ID+HP, hari, aktual, toleransi H+15; alasan wajib |
| 16 | CRUD master Pemilik / Staff | Owner CRUD, Staff hanya baca; FK dan proteksi slot aktif |
| 17 | Dashboard Owner | Total Transaksi dari pembayaran Valid dan jumlah reservasi periode independen, grafik cocok |
| 18 | Pencarian & riwayat | ID/HP reservasi, nama/ID pelanggan, status/tanggal/bulan/tahun |
| 19 | Web viewport Android/HP | Tidak overflow, file picker berjalan dan preview muncul |
| 20 | Notifikasi Android nyata | Uji notifikasi lokal Tahap 6 pada HP Android |

## Tahap 6 — Pengingat lokal (uji HP Android nyata)
- [ ] Izin notifikasi ditolak: jadwal tidak dibuat, UI memberi status; fungsi lainnya tetap berjalan.
- [ ] Izin notifikasi + alarm tepat waktu: reservasi Dikonfirmasi milik pelanggan menghasilkan pengingat H-2/H-1 WIB yang masih akan datang.
- [ ] Tanpa izin alarm tepat waktu: gunakan jadwal perkiraan dan peringatan UI.
- [ ] Refresh berulang tidak menggandakan pengingat.
- [ ] Reschedule memindahkan jadwal pengingat, tidak mengubah hak reschedule.
- [ ] Sinkron status Selesai/Batal menghapus pengingat lama.
- [ ] Ketuk pengingat saat aplikasi aktif/tertutup: detail reservasi dibuka setelah autentikasi/status dicek; akun lain atau status tidak valid tidak terbuka.
- [ ] Logout membatalkan pengingat; pilihan aktif/nonaktif tersimpan per akun.
- [ ] Web tidak memanggil plugin notifikasi Android.
- [ ] Uji reboot perangkat, izin alarm, zona waktu WIB dan notifikasi saat layar terkunci.
- [ ] Supabase: buat akun demo dan uji alur reservasi yang kedaluwarsa saat aplikasi tertutup (Cron sudah aktif; transisi belum diuji dengan data).


## Tahap 8 — Revisi 9
- [ ] Booking 09.00: sebelum 07.00 diterima apabila slot tersedia; 07.00 dan setelahnya ditolak.
- [ ] Pilihan Jam Lain dan reschedule hanya menit 00, 15, 30, 45; durasi, buffer, libur dan bentrok diperiksa.
- [ ] Pembayaran: target awal H-1, target akhir H-30 menit; bukti Menunggu tidak langsung dibatalkan saat target akhir lewat.
- [ ] Beranda Staff: dua bagian; maksimal 2 kartu total. Kedua antrean terisi: 1 kartu masing-masing; jika satu kosong: maksimal 2 dari antrean lainnya.
- [ ] Verifikasi Valid/Ditolak: kartu keluar dari bagian pembayaran; bukti ulang Menunggu masuk kembali. Valid baru masuk antrean kehadiran setelah H-2 pada tanggal jadwal.
- [ ] Konfirmasi hadir atau batal: kartu tidak tampil lagi di antrean; riwayat tetap ada.
- [ ] Lihat Lebih Banyak membuka daftar yang sesuai; Verifikasi/Kehadiran urut jadwal terawal; Daftar urut ID terbaru.
- [ ] UC03: uji fitur pemulihan Revisi 11 melalui aplikasi (lihat bagian Revisi 11).

## Tahap 8 — Revisi 10 (R13–R16)
- [ ] Paket Barber Biasa ditampilkan sebelum Premium; isi, Rp55.000/45 menit dan Rp95.000/60 menit sesuai master.
- [ ] Simpan karyawan dengan nol, satu, atau beberapa libur rutin; muat ulang dan cek nilai tersimpan.
- [ ] Pemilik tambah libur khusus beberapa tanggal, edit, hapus; alasan wajib; tumpang tindih ditolak.
- [ ] Libur yang mengganggu reservasi aktif/slot selesai belum berakhir ditolak; tidak ada pembatalan otomatis.
- [ ] Manajerial dapat melihat libur dan alasan, tidak bisa mengubah; pelanggan tidak melihat alasan pribadi.
- [ ] Booking salon/barber dan reschedule pada tanggal libur karyawan ditolak; karyawan lain tetap dapat dipesan bila tersedia.
- [ ] Setelah libur dihapus, slot kembali bisa dipilih apabila semua aturan lain terpenuhi.

## Tahap 8 — Revisi 11
- [ ] Registrasi pelanggan baru menampilkan kode pemulihan satu kali.
- [ ] Akun lama login → Akun → Kode Pemulihan; salin kode baru.
- [ ] Logout → Lupa Password → username, HP dan kode yang benar → password baru → login.
- [ ] Password lama ditolak; password baru berhasil.
- [ ] Kode salah, kode lama setelah regenerasi, atau kode yang telah dipakai ditolak.
- [ ] Pengguna tanpa login tidak dapat membuat kode; Admin tidak boleh menggunakan pemulihan pelanggan.
- [ ] Akun pelanggan lain tidak dapat membaca hash.
- [ ] Pastikan tidak ada tulisan simulasi/demo/AI pada halaman yang terlihat.

## Tahap 8 — Revisi 12
- [ ] Bukti Menunggu atau Ditolak: Total Transaksi tidak bertambah.
- [ ] Bukti Valid: Total Transaksi bertambah sebesar snapshot harga tanpa menunggu kehadiran.
- [ ] Setelah Selesai atau Batal sesudah pembayaran Valid, nominal tidak berubah/tidak dihitung dua kali.
- [ ] Harian, Bulanan, Tahunan mengikuti tanggal verifikasi (WIB). Grafik dan jumlah reservasi tetap berdasarkan dibuat_pada.
- [ ] Dashboard di perangkat Pemilik diperbarui otomatis maksimal sekitar 30 detik jika koneksi tersedia, atau tekan Refresh dashboard.

## Tahap 8 — Revisi 13 (UI sebelum APK)
- [ ] Login dari sesi logout menampilkan input kosong; tidak ada akun cepat atau banner login sesuai role. Register dan Lupa Password tetap berfungsi; username setelah register/reset tetap terisi.
- [ ] Login tiga jenis akun secara manual dan cek hak akses.
- [ ] Daftar reservasi pelanggan, staff dan pemilik menampilkan tanggal lengkap beserta jam WIB. Preview daftar tanpa harga; detail dan total transaksi tetap menampilkan nominal.
- [ ] Durasi tampil tanpa keterangan jeda/buffer; angka durasi dan slot tetap sama.
- [ ] Dialog detail layanan/karyawan/pelanggan tanpa ikon bulat dekoratif, data dan tombol Tutup tetap tampil.
- [ ] Master staff tanpa label Hanya Lihat/gembok, tombol Edit/Hapus tidak muncul, sedangkan Pemilik tetap dapat CRUD.
- [ ] Pemilik melihat reservasi tanpa banner mode hanya lihat dan tanpa tombol verifikasi/kehadiran. Staff tetap tidak bisa membuka Dashboard.
- [ ] SOP pembayaran, pengingat, recovery, kehadiran, libur dan reschedule tetap tersedia; empty state dan pesan error tidak hilang.
- [ ] Cek layout daftar pada viewport HP 360px; tanggal lengkap tidak terpotong.
