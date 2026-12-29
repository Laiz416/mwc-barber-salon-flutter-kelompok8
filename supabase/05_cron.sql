-- Jalankan setelah 02; aktifkan Cron di Dashboard > Integrations jika belum tersedia.
-- Job memproses expiry setiap menit, tanpa membatalkan hanya karena lewat target H-2.
-- Jalankan sebagai postgres/SQL Editor, bukan dari Flutter.
create extension if not exists pg_cron;
select cron.schedule('mwc-expire-reservasi','* * * * *','select private.expire_reservasi();');
-- Verifikasi job:
select jobid,jobname,schedule,active from cron.job where jobname='mwc-expire-reservasi';
