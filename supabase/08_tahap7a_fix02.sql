-- Academic demo: only non-sensitive catalogue/staff demo photos, never payment evidence.
begin;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('foto-master','foto-master',true,2097152,array['image/jpeg','image/png'])
on conflict (id) do nothing;
create policy mwc_master_foto_insert on storage.objects for insert to authenticated
with check (bucket_id='foto-master' and private.hak()='Pemilik'
  and (storage.foldername(name))[1] in ('layanan','karyawan')
  and array_length(storage.foldername(name),1)=1
  and storage.filename(name) ~* '^[a-z0-9_-]+\.(jpg|jpeg|png)$');

-- Only owner sees the names of managerial staff; never expose phone/profile to customers.
create function public.nama_admin_audit()
returns table(id_user uuid,nama varchar)
language plpgsql stable security definer set search_path='' as $$
begin
 perform private.izin('Pemilik');
 return query select u.id_user,u.nama from public.users u where u.role='Admin' and u.jenis_admin='Manajerial';
end $$;
revoke all on function public.nama_admin_audit() from public,anon,authenticated;
grant execute on function public.nama_admin_audit() to authenticated;

-- Confirmation opens H-2; keep actual-presence + late-recording rule.
create or replace function public.konfirmasi_kehadiran(p_reservasi integer,p_no_hp text,p_hadir timestamptz) returns void
language plpgsql security definer set search_path='' as $$
declare r public.reservasi%rowtype; t timestamptz; mulai timestamptz;
begin
 perform private.izin('Manajerial'); perform private.kunci(); t:=clock_timestamp();
 select res.* into r from public.reservasi res join public.users u on u.id_user=res.id_user
 where res.id_reservasi=p_reservasi and res.status='Dikonfirmasi' and u.no_hp=p_no_hp;
 if r.id_reservasi is null or p_hadir is null or
 (p_hadir at time zone 'Asia/Jakarta')::date<>r.tanggal or (t at time zone 'Asia/Jakarta')::date<>r.tanggal
 or p_hadir>t then raise exception 'ID, HP, tanggal atau waktu hadir tidak sesuai'; end if;
 mulai:=private.waktu_slot(r.tanggal,r.jam_mulai);
 if t<mulai-interval '2 hours' or p_hadir<mulai-interval '2 hours' then
 raise exception 'Konfirmasi hadir baru tersedia H-2 jam sebelum jadwal'; end if;
 if p_hadir>mulai+interval '15 minutes' then raise exception 'Waktu hadir melewati toleransi'; end if;
 update public.reservasi set status='Selesai',hadir_pada=p_hadir,selesai_pada=t,kehadiran_oleh=auth.uid(),diperbarui_pada=t
 where id_reservasi=p_reservasi;
end $$;
commit;
