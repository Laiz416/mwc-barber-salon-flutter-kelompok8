-- Revisi 9: aturan booking dan reschedule. Tidak mengubah tabel atau data reservasi yang ada.
begin;
create or replace function private.cek_slot(k integer,d date,j time,dur integer,abaikan integer default null) returns time
language plpgsql set search_path='' as $$
declare akhir time; tutup text;
begin
 if k is null or d is null or j is null or dur is null or dur<=15 or
    d+j+dur*interval '1 minute'>=d+interval '1 day' then raise exception 'Jadwal/durasi tidak valid'; end if;
 if extract(minute from j)::integer % 15 <> 0 or extract(second from j) <> 0 then
  raise exception 'Jam mulai harus berinterval 15 menit (00, 15, 30, 45)'; end if;
 select l.alasan into tutup from public.libur_operasional l where d between l.tanggal_mulai and l.tanggal_selesai limit 1;
 if tutup is not null then raise exception 'MWC BARBER tutup: %',tutup; end if;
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

create or replace function public.buat_reservasi(p_layanan integer,p_karyawan integer,p_tanggal date,p_jam time,p_catatan text default null)
returns integer language plpgsql security definer set search_path='' as $$
declare l public.layanan%rowtype; k public.karyawan%rowtype; t timestamptz; akhir time; hasil integer;
begin
 perform private.izin('Pelanggan'); perform private.kunci(); perform private.expire_reservasi(); t:=clock_timestamp();
 select * into l from public.layanan where id_layanan=p_layanan and aktif;
 select * into k from public.karyawan where id_karyawan=p_karyawan and aktif;
 if l.id_layanan is null or k.id_karyawan is null or
    k.jenis<>(case when l.kategori='Salon' then 'Stylist' else 'Barber' end) then raise exception 'Layanan/karyawan tidak sesuai'; end if;
 if p_tanggal is null or p_jam is null or private.waktu_slot(p_tanggal,p_jam)<=t+interval '2 hours' then raise exception 'Pemesanan ditutup tepat 2 jam sebelum jadwal'; end if;
 akhir:=private.cek_slot(p_karyawan,p_tanggal,p_jam,l.durasi_menit);
 insert into public.reservasi(id_user,id_layanan,id_karyawan,tanggal,jam_mulai,jam_selesai,total_harga,durasi_slot_menit,
 nama_layanan_awal,kategori_awal,paket_awal,nama_karyawan_awal,catatan,dibuat_pada,batas_pembayaran,diperbarui_pada)
 values(auth.uid(),p_layanan,p_karyawan,p_tanggal,p_jam,akhir,l.harga,l.durasi_menit,l.nama,l.kategori,l.paket,k.nama,p_catatan,t,t+interval '15 minutes',t)
 returning id_reservasi into hasil; return hasil;
end $$;
commit;
