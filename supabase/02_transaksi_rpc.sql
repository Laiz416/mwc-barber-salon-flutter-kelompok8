-- Jalankan setelah 01. Semua transaksi atomik; lock tunggal seperti MySQL R7.
begin;
create function private.kunci() returns void language sql set search_path='' as $$
 select pg_advisory_xact_lock(87202408::bigint)
$$;
create function private.waktu_slot(d date,j time) returns timestamptz language sql immutable set search_path='' as $$
 select (d+j) at time zone 'Asia/Jakarta'
$$;
create function private.hari(d date) returns text language sql immutable set search_path='' as $$
 select (array['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'])[extract(isodow from d)::integer]
$$;
create function private.izin(h text) returns void language plpgsql set search_path='' as $$
begin
 if private.hak() is distinct from h then raise exception 'Akses tidak diizinkan'; end if;
end $$;

-- Pembatalan otomatis hanya Dipesan, termasuk ketika aplikasi tertutup jika Cron aktif.
create function private.expire_reservasi() returns integer language plpgsql security definer set search_path='' as $$
declare n integer; t timestamptz;
begin
 perform private.kunci(); t:=clock_timestamp();
 with latest as (
   select distinct on (id_reservasi) id_reservasi,percobaan,status_pembayaran
   from public.pembayaran order by id_reservasi,percobaan desc
 ), expired as (
   select r.id_reservasi,case
    when p.id_reservasi is null and t>r.batas_pembayaran then 'Batas pembayaran habis'
    when p.percobaan=2 and p.status_pembayaran='Ditolak' then 'Bukti kedua ditolak'
    when p.percobaan=1 and p.status_pembayaran='Ditolak' and t>r.batas_unggah_ulang then 'Batas unggah ulang habis'
    when t>=private.waktu_slot(r.tanggal,r.jam_mulai) then 'Verifikasi belum selesai'
   end as alasan
   from public.reservasi r left join latest p using(id_reservasi) where r.status='Dipesan'
 )
 update public.reservasi r set status='Batal',batal_pada=t,kode_batal=e.alasan,alasan_batal=e.alasan,diperbarui_pada=t
 from expired e where r.id_reservasi=e.id_reservasi and e.alasan is not null;
 get diagnostics n=row_count; return n;
end $$;

create function private.cek_slot(k integer,d date,j time,dur integer,abaikan integer default null) returns time
language plpgsql set search_path='' as $$
declare akhir time;
begin
 if k is null or d is null or j is null or dur is null or dur<=15 or
    d+j+dur*interval '1 minute'>=d+interval '1 day' then raise exception 'Jadwal/durasi tidak valid'; end if;
 akhir:=j+dur*interval '1 minute';
 if not exists(select 1 from public.karyawan e join public.jam_operasional o on o.hari=private.hari(d)
   where e.id_karyawan=k and e.aktif and o.status_buka and not(private.hari(d)=any(e.hari_libur))
   and j>=greatest(e.jam_mulai,o.jam_buka) and akhir<=least(e.jam_selesai,o.jam_tutup))
 then raise exception 'Di luar jam kerja atau karyawan libur'; end if;
 if exists(select 1 from public.reservasi r where r.id_karyawan=k and r.tanggal=d and r.status<>'Batal'
   and (abaikan is null or r.id_reservasi<>abaikan) and r.jam_mulai<akhir and r.jam_selesai>j)
 then raise exception 'Jadwal bentrok'; end if;
 return akhir;
end $$;

-- Ketersediaan untuk pelanggan tanpa mengungkap data reservasi orang lain.
create function public.slot_terpakai(p_karyawan integer,p_tanggal date)
returns table(jam_mulai time,jam_selesai time) language plpgsql security definer set search_path='' as $$
begin
 if private.hak() is null then raise exception 'Akses tidak diizinkan'; end if;
 return query select r.jam_mulai,r.jam_selesai from public.reservasi r
 where r.id_karyawan=p_karyawan and r.tanggal=p_tanggal and r.status<>'Batal' order by r.jam_mulai;
end $$;

create function public.buat_reservasi(p_layanan integer,p_karyawan integer,p_tanggal date,p_jam time,p_catatan text default null)
returns integer language plpgsql security definer set search_path='' as $$
declare l public.layanan%rowtype; k public.karyawan%rowtype; t timestamptz; akhir time; hasil integer;
begin
 perform private.izin('Pelanggan'); perform private.kunci(); perform private.expire_reservasi(); t:=clock_timestamp();
 select * into l from public.layanan where id_layanan=p_layanan and aktif;
 select * into k from public.karyawan where id_karyawan=p_karyawan and aktif;
 if l.id_layanan is null or k.id_karyawan is null or
    k.jenis<>case when l.kategori='Salon' then 'Stylist' else 'Barber' end then raise exception 'Layanan/karyawan tidak sesuai'; end if;
 if p_tanggal is null or p_jam is null or private.waktu_slot(p_tanggal,p_jam)<t+interval '4 hours' then raise exception 'Jadwal minimal 4 jam dari sekarang'; end if;
 akhir:=private.cek_slot(p_karyawan,p_tanggal,p_jam,l.durasi_menit);
 insert into public.reservasi(id_user,id_layanan,id_karyawan,tanggal,jam_mulai,jam_selesai,total_harga,durasi_slot_menit,
 nama_layanan_awal,kategori_awal,paket_awal,nama_karyawan_awal,catatan,dibuat_pada,batas_pembayaran,diperbarui_pada)
 values(auth.uid(),p_layanan,p_karyawan,p_tanggal,p_jam,akhir,l.harga,l.durasi_menit,l.nama,l.kategori,l.paket,k.nama,p_catatan,t,t+interval '15 minutes',t)
 returning id_reservasi into hasil; return hasil;
end $$;

create function public.unggah_bukti(p_reservasi integer,p_file text) returns integer
language plpgsql security definer set search_path='' as $$
declare r public.reservasi%rowtype; p public.pembayaran%rowtype; t timestamptz; hasil integer;
begin
 perform private.izin('Pelanggan'); perform private.kunci(); t:=clock_timestamp();
 select * into r from public.reservasi where id_reservasi=p_reservasi and id_user=auth.uid() and status='Dipesan';
 if r.id_reservasi is null or t>=private.waktu_slot(r.tanggal,r.jam_mulai) then raise exception 'Reservasi tidak dapat menerima bukti'; end if;
 select * into p from public.pembayaran where id_reservasi=p_reservasi order by percobaan desc limit 1;
 if p.id_pembayaran is null then
   if t>r.batas_pembayaran then raise exception 'Batas pembayaran habis'; end if;
 elsif p.percobaan<>1 or p.status_pembayaran<>'Ditolak' or r.batas_unggah_ulang is null or t>r.batas_unggah_ulang then
   raise exception 'Unggah ulang tidak diizinkan';
 end if;
 if p_file is null or split_part(p_file,'/',1)<>auth.uid()::text or split_part(p_file,'/',2)<>p_reservasi::text
 or array_length(string_to_array(p_file,'/'),1)<>3 or split_part(p_file,'/',3)='' or
 not exists(select 1 from storage.objects o where o.bucket_id='bukti-pembayaran' and o.name=p_file)
 then raise exception 'File bukti belum tersedia atau tidak sah'; end if;
 insert into public.pembayaran(id_reservasi,percobaan,file_bukti,diunggah_pada)
 values(p_reservasi,coalesce(p.percobaan,0)+1,p_file,t) returning id_pembayaran into hasil;
 return hasil;
end $$;

create function public.verifikasi_pembayaran(p_reservasi integer,p_bukti integer,p_keputusan text,p_alasan text default null)
returns void language plpgsql security definer set search_path='' as $$
declare r public.reservasi%rowtype; p public.pembayaran%rowtype; t timestamptz;
begin
 perform private.izin('Manajerial'); perform private.kunci(); t:=clock_timestamp();
 select * into r from public.reservasi where id_reservasi=p_reservasi and status='Dipesan';
 if r.id_reservasi is null or t>=private.waktu_slot(r.tanggal,r.jam_mulai) then raise exception 'Verifikasi sudah ditutup'; end if;
 select * into p from public.pembayaran where id_reservasi=p_reservasi order by percobaan desc limit 1;
 if p.id_pembayaran is null or p.id_pembayaran is distinct from p_bukti or p.status_pembayaran<>'Menunggu' then raise exception 'Periksa bukti terbaru yang Menunggu'; end if;
 if p_keputusan is null or p_keputusan not in ('Valid','Ditolak') then raise exception 'Keputusan tidak valid'; end if;
 if p_keputusan='Ditolak' and nullif(trim(p_alasan),'') is null then raise exception 'Alasan wajib diisi'; end if;
 update public.pembayaran set status_pembayaran=p_keputusan,alasan_penolakan=case when p_keputusan='Ditolak' then trim(p_alasan) end,
 diperiksa_oleh=auth.uid(),diperiksa_pada=t where id_pembayaran=p_bukti;
 if p_keputusan='Valid' then
  update public.reservasi set status='Dikonfirmasi',dikonfirmasi_pada=t,diperbarui_pada=t where id_reservasi=p_reservasi;
 elsif p.percobaan=1 then
  update public.reservasi set batas_unggah_ulang=least(t+interval '30 minutes',private.waktu_slot(r.tanggal,r.jam_mulai)),diperbarui_pada=t where id_reservasi=p_reservasi;
 else
  update public.reservasi set status='Batal',kode_batal='Bukti kedua ditolak',alasan_batal=trim(p_alasan),batal_pada=t,dibatalkan_oleh=auth.uid(),diperbarui_pada=t where id_reservasi=p_reservasi;
 end if;
end $$;

create function public.reschedule(p_reservasi integer,p_tanggal date,p_jam time) returns void
language plpgsql security definer set search_path='' as $$
declare r public.reservasi%rowtype; t timestamptz; akhir time;
begin
 perform private.izin('Pelanggan'); perform private.kunci(); perform private.expire_reservasi(); t:=clock_timestamp();
 select * into r from public.reservasi where id_reservasi=p_reservasi and id_user=auth.uid() and status='Dikonfirmasi' and jumlah_reschedule=0;
 if r.id_reservasi is null or t>private.waktu_slot(r.tanggal,r.jam_mulai)-interval '1 hour' then raise exception 'Reschedule tidak memenuhi syarat'; end if;
 if p_tanggal is null or p_jam is null or private.waktu_slot(p_tanggal,p_jam)<t+interval '2 hours' then raise exception 'Jadwal baru minimal 2 jam'; end if;
 if p_tanggal=r.tanggal and p_jam=r.jam_mulai then raise exception 'Jadwal sama'; end if;
 akhir:=private.cek_slot(r.id_karyawan,p_tanggal,p_jam,r.durasi_slot_menit,p_reservasi);
 update public.reservasi set tanggal_awal=r.tanggal,jam_mulai_awal=r.jam_mulai,jam_selesai_awal=r.jam_selesai,
 tanggal=p_tanggal,jam_mulai=p_jam,jam_selesai=akhir,jumlah_reschedule=1,reschedule_pada=t,diperbarui_pada=t where id_reservasi=p_reservasi;
end $$;

create function public.konfirmasi_kehadiran(p_reservasi integer,p_no_hp text,p_hadir timestamptz) returns void
language plpgsql security definer set search_path='' as $$
declare r public.reservasi%rowtype; t timestamptz;
begin
 perform private.izin('Manajerial'); perform private.kunci(); t:=clock_timestamp();
 select res.* into r from public.reservasi res join public.users u on u.id_user=res.id_user
 where res.id_reservasi=p_reservasi and res.status='Dikonfirmasi' and u.no_hp=p_no_hp;
 if r.id_reservasi is null or p_hadir is null or
 (p_hadir at time zone 'Asia/Jakarta')::date<>r.tanggal or (t at time zone 'Asia/Jakarta')::date<>r.tanggal
 or p_hadir>t or p_hadir>private.waktu_slot(r.tanggal,r.jam_mulai)+interval '15 minutes' then raise exception 'ID, HP, tanggal atau waktu hadir tidak sesuai'; end if;
 update public.reservasi set status='Selesai',hadir_pada=p_hadir,selesai_pada=t,kehadiran_oleh=auth.uid(),diperbarui_pada=t
 where id_reservasi=p_reservasi;
end $$;

create function public.batal_kehadiran(p_reservasi integer,p_kode text,p_alasan text) returns void
language plpgsql security definer set search_path='' as $$
declare t timestamptz;
begin
 perform private.izin('Manajerial'); perform private.kunci(); t:=clock_timestamp();
 if p_kode is null or p_kode not in ('Terlambat','Tidak datang') or nullif(trim(p_alasan),'') is null then raise exception 'Kode dan alasan wajib diisi'; end if;
 update public.reservasi set status='Batal',kode_batal=p_kode,alasan_batal=trim(p_alasan),batal_pada=t,dibatalkan_oleh=auth.uid(),diperbarui_pada=t
 where id_reservasi=p_reservasi and status='Dikonfirmasi' and t>private.waktu_slot(tanggal,jam_mulai)+interval '15 minutes';
 if not found then raise exception 'Belum lewat toleransi atau status tidak sesuai'; end if;
end $$;

-- Proteksi master: master dan reservasi memakai lock transaksi yang sama.
create function private.master_lock() returns trigger language plpgsql security definer set search_path='' as $$
begin perform private.kunci(); perform private.expire_reservasi(); return null; end $$;
create function private.master_guard() returns trigger language plpgsql security definer set search_path='' as $$
declare t timestamptz:=clock_timestamp();
begin
 if tg_op='DELETE' then return old; end if; -- FK menolak penghapusan berelasi.
 if tg_table_name='layanan' then
  if old.id_layanan<>new.id_layanan then raise exception 'ID tidak dapat diubah'; end if;
  if exists(select 1 from public.reservasi r where r.id_layanan=old.id_layanan and r.status<>'Batal'
    and private.waktu_slot(r.tanggal,r.jam_selesai)>t
    and (not new.aktif or new.nama<>old.nama or new.kategori<>old.kategori or new.paket<>old.paket))
  then raise exception 'Perubahan mengganggu reservasi aktif'; end if;
 elsif tg_table_name='karyawan' then
  if old.id_karyawan<>new.id_karyawan then raise exception 'ID tidak dapat diubah'; end if;
  if exists(select 1 from public.reservasi r where r.id_karyawan=old.id_karyawan and r.status<>'Batal'
    and private.waktu_slot(r.tanggal,r.jam_selesai)>t
    and (not new.aktif or new.jenis<>old.jenis or new.jam_mulai>r.jam_mulai or new.jam_selesai<r.jam_selesai or private.hari(r.tanggal)=any(new.hari_libur)))
  then raise exception 'Perubahan mengganggu reservasi aktif'; end if;
 elsif tg_table_name='jam_operasional' then
  if new.hari<>old.hari or new.id_jam<>old.id_jam then raise exception 'ID/hari tidak dapat diubah'; end if;
  if exists(select 1 from public.reservasi r where private.hari(r.tanggal)=old.hari and r.status<>'Batal'
    and private.waktu_slot(r.tanggal,r.jam_selesai)>t
    and (not new.status_buka or new.jam_buka>r.jam_mulai or new.jam_tutup<r.jam_selesai))
  then raise exception 'Perubahan mengganggu reservasi aktif'; end if;
 end if;
 new.diperbarui_pada:=t;
 return new;
end $$;
create trigger layanan_lock before insert or update or delete on public.layanan for each statement execute function private.master_lock();
create trigger karyawan_lock before insert or update or delete on public.karyawan for each statement execute function private.master_lock();
create trigger jam_lock before update on public.jam_operasional for each statement execute function private.master_lock();
create trigger layanan_guard before update on public.layanan for each row execute function private.master_guard();
create trigger karyawan_guard before update on public.karyawan for each row execute function private.master_guard();
create trigger jam_guard before update on public.jam_operasional for each row execute function private.master_guard();

-- Jangan ekspose helper internal atau fungsi mutasi ke anon.
revoke execute on all functions in schema private from public,anon,authenticated;
grant execute on function private.hak() to authenticated;
revoke all on function public.slot_terpakai(integer,date),public.buat_reservasi(integer,integer,date,time,text),
 public.unggah_bukti(integer,text),public.verifikasi_pembayaran(integer,integer,text,text),
 public.reschedule(integer,date,time),public.konfirmasi_kehadiran(integer,text,timestamptz),
 public.batal_kehadiran(integer,text,text) from public,anon,authenticated;
grant execute on function public.slot_terpakai(integer,date),public.buat_reservasi(integer,integer,date,time,text),
 public.unggah_bukti(integer,text),public.verifikasi_pembayaran(integer,integer,text,text),
 public.reschedule(integer,date,time),public.konfirmasi_kehadiran(integer,text,timestamptz),
 public.batal_kehadiran(integer,text,text) to authenticated;
commit;
