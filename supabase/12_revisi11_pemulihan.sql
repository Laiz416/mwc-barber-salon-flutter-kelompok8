-- Pemulihan khusus pelanggan: hash kode saja, tidak ada password atau kode asli.
begin;
create table private.kode_pemulihan (
 id_user uuid primary key references public.users(id_user) on delete cascade,
 hash_kode text not null check (hash_kode ~ '^[a-f0-9]{64}$'),
 dibuat_pada timestamptz not null default now()
);
alter table private.kode_pemulihan enable row level security;
revoke all on private.kode_pemulihan from public,anon,authenticated;
grant usage on schema private to service_role;
grant select,insert,update,delete on private.kode_pemulihan to service_role;

-- Identifier berasal dari JWT yang diperiksa Edge Function, bukan input klien.
create function public.simpan_kode_pemulihan(p_uid uuid,p_hash text)
returns boolean language plpgsql security invoker set search_path='' as $$
begin
 if p_hash is null or p_hash !~ '^[a-f0-9]{64}$' then return false; end if;
 if not exists(select 1 from public.users u where u.id_user=p_uid and u.role='Pelanggan' and u.aktif)
 then return false; end if;
 insert into private.kode_pemulihan(id_user,hash_kode) values(p_uid,p_hash)
 on conflict(id_user) do update set hash_kode=excluded.hash_kode,dibuat_pada=now();
 return true;
end $$;

-- Pencocokan dan konsumsi kode atomik sehingga tidak dapat dipakai dua kali.
create function public.pakai_kode_pemulihan(p_username text,p_hp text,p_hash text)
returns uuid language plpgsql security invoker set search_path='' as $$
declare target uuid;
begin
 if p_hash is null or p_hash !~ '^[a-f0-9]{64}$' then return null; end if;
 delete from private.kode_pemulihan k using public.users u
 where k.id_user=u.id_user and u.role='Pelanggan' and u.aktif
 and u.username=p_username and u.no_hp=p_hp and k.hash_kode=p_hash
 returning k.id_user into target;
 return target;
end $$;
revoke all on function public.simpan_kode_pemulihan(uuid,text) from public,anon,authenticated;
revoke all on function public.pakai_kode_pemulihan(text,text,text) from public,anon,authenticated;
grant execute on function public.simpan_kode_pemulihan(uuid,text) to service_role;
grant execute on function public.pakai_kode_pemulihan(text,text,text) to service_role;
commit;
