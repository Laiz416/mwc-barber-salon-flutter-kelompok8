-- Bucket private. Jalankan setelah 01 dan 02; tidak perlu membuat bucket manual.
begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
 values('bukti-pembayaran','bukti-pembayaran',false,5242880,array['image/jpeg','image/png']);
create policy mwc_bukti_insert on storage.objects for insert to authenticated with check(
 bucket_id='bukti-pembayaran' and private.hak()='Pelanggan'
 and (storage.foldername(name))[1]=auth.uid()::text
 and array_length(storage.foldername(name),1)=2
 and storage.filename(name) ~* '^[a-z0-9_-]+\.(jpg|jpeg|png)$'
 and exists(select 1 from public.reservasi r where r.id_reservasi::text=(storage.foldername(name))[2]
   and r.id_user=auth.uid() and r.status='Dipesan'
   and clock_timestamp()<((r.tanggal+r.jam_mulai) at time zone 'Asia/Jakarta')
   and (
    (clock_timestamp()<=r.batas_pembayaran and not exists(select 1 from public.pembayaran p where p.id_reservasi=r.id_reservasi))
    or (clock_timestamp()<=r.batas_unggah_ulang
       and exists(select 1 from public.pembayaran p where p.id_reservasi=r.id_reservasi and p.percobaan=1 and p.status_pembayaran='Ditolak')
       and not exists(select 1 from public.pembayaran p where p.id_reservasi=r.id_reservasi and p.percobaan=2))
   )
 )
);
create policy mwc_bukti_select on storage.objects for select to authenticated using(
 bucket_id='bukti-pembayaran' and (
  (private.hak()='Pelanggan' and (storage.foldername(name))[1]=auth.uid()::text)
  or (private.hak() in ('Manajerial','Pemilik') and exists(select 1 from public.pembayaran p where p.file_bukti=storage.objects.name))
 )
);
-- Sengaja tanpa policy update/delete agar bukti terdaftar tidak ditimpa.
commit;
