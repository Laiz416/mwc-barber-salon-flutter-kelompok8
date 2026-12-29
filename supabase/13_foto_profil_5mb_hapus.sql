-- Pembaruan foto profil: naikkan batas ukuran bucket foto-profil menjadi 5 MiB
-- dan izinkan pelanggan mengosongkan foto_profil (NULL) untuk kembali ke avatar default.
begin;
update storage.buckets
set file_size_limit = 5242880
where id = 'foto-profil';

drop policy if exists profil_foto_ubah on public.users;
create policy profil_foto_ubah on public.users for update to authenticated
using (private.hak() = 'Pelanggan' and id_user = (select auth.uid()))
with check (
  private.hak() = 'Pelanggan'
  and id_user = (select auth.uid())
  and (
    foto_profil is null
    or foto_profil ~ ('^profil/' || (select auth.uid())::text || '/[0-9]+[.](jpg|jpeg|png)$')
  )
);
commit;
