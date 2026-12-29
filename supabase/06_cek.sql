-- Jalankan setelah 01-05. Query ini hanya membaca, tidak mengubah data.
select relname as tabel,relrowsecurity as rls_aktif
 from pg_class where relnamespace='public'::regnamespace
 and relname in ('users','layanan','karyawan','jam_operasional','reservasi','pembayaran') order by relname;
select kategori,count(*) filter(where aktif) as paket_aktif,count(*) filter(where not aktif) as paket_nonaktif
 from public.layanan group by kategori order by kategori;
select id_layanan,nama,kategori,paket,harga,durasi_menit,aktif from public.layanan order by id_layanan;
select count(*) as karyawan from public.karyawan;
select count(*) as hari_operasional from public.jam_operasional;
select username,role,jenis_admin,aktif from public.users order by username;
select id,public,file_size_limit,allowed_mime_types from storage.buckets where id='bukti-pembayaran';
select schemaname,tablename,policyname,cmd,roles from pg_policies
 where (schemaname='public' and tablename in ('users','layanan','karyawan','jam_operasional','reservasi','pembayaran'))
 or (schemaname='storage' and policyname like 'mwc_bukti_%') order by schemaname,tablename,policyname;
select grantee,table_name,privilege_type from information_schema.role_table_grants
 where table_schema='public' and table_name in ('users','layanan','karyawan','jam_operasional','reservasi','pembayaran')
 and grantee in ('anon','authenticated') order by table_name,grantee,privilege_type;
-- Jika Cron sudah aktif, cek secara terpisah:
-- select jobid,status,return_message,start_time from cron.job_run_details where jobid in
-- (select jobid from cron.job where jobname='mwc-expire-reservasi') order by start_time desc limit 5;
