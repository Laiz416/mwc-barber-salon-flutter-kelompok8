-- Tahap 5B: jalankan SETELAH 01–03 dan sebelum register dari Flutter.
-- Aman untuk akun demo yang sudah dibuat; tidak mengubah password atau role lama.
begin;
create function private.profil_signup_demo() returns trigger
language plpgsql security definer set search_path='' as $$
declare u text; n text; hp text;
begin
 if new.raw_user_meta_data->>'mwc_registration' is distinct from 'true' then return new; end if;
 u:=lower(trim(new.raw_user_meta_data->>'username'));
 n:=trim(new.raw_user_meta_data->>'nama');
 hp:=trim(new.raw_user_meta_data->>'no_hp');
 if u is null or u !~ '^[a-z0-9_]{1,50}$' or n is null or length(n)=0 or length(n)>100
 or hp is null or hp !~ '^0[0-9]{9,13}$'
 or lower(new.email) is distinct from u||'@mwc-barber.example.com' then
  raise exception 'Data registrasi tidak valid';
 end if;
 insert into public.users(id_user,nama,username,no_hp,role,jenis_admin)
 values(new.id,n,u,hp,'Pelanggan',null);
 return new;
end $$;
revoke all on function private.profil_signup_demo() from public,anon,authenticated;
create trigger mwc_signup_profile after insert on auth.users
 for each row execute function private.profil_signup_demo();
-- Gunakan signup atomik via trigger, bukan profil yang dibuat terpisah.
revoke all on function public.register_profile(text,text,text) from public,anon,authenticated;

-- Simpan tujuh jam operasional atomik. Trigger proteksi master 02 tetap bekerja.
create function public.simpan_jam_operasional(p_data jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare h jsonb; n integer;
begin
 perform private.izin('Pemilik'); perform private.kunci();
 if p_data is null or jsonb_typeof(p_data)<>'array' then raise exception 'Data jam tidak valid'; end if;
 if jsonb_array_length(p_data)<>7 or (select count(distinct e->>'hari') from jsonb_array_elements(p_data) e)<>7 then
  raise exception 'Isi tujuh hari berbeda';
 end if;
 for h in select value from jsonb_array_elements(p_data) loop
   update public.jam_operasional set jam_buka=(h->>'jam_buka')::time, jam_tutup=(h->>'jam_tutup')::time,
   status_buka=(h->>'status_buka')::boolean where hari=h->>'hari';
   get diagnostics n=row_count; if n<>1 then raise exception 'Hari tidak ditemukan'; end if;
 end loop;
end $$;
revoke all on function public.simpan_jam_operasional(jsonb) from public,anon,authenticated;
grant execute on function public.simpan_jam_operasional(jsonb) to authenticated;

-- K01: untuk Hair Coloring pilihan warna wajib (catatan snapshot).
create function private.cek_warna() returns trigger language plpgsql set search_path='' as $$
begin
 if new.nama_layanan_awal='Hair Coloring' and new.kategori_awal='Salon' and nullif(trim(new.catatan),'') is null then
  raise exception 'Pilih warna rambut';
 end if;
 return new;
end $$;
revoke all on function private.cek_warna() from public,anon,authenticated;
create trigger reservasi_warna before insert on public.reservasi for each row execute function private.cek_warna();
commit;
