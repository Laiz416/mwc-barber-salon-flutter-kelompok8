-- TEMPLATE: BUAT 3 user terlebih dahulu di Authentication > Users > Add user.
-- Isi tiga UUID asli dari dashboard. Password dibuat di dashboard, BUKAN di skrip.
-- Boleh gunakan email demo yang dikuasai kelompok. Strategi username Auth tahap 5B
-- masih perlu disetujui; jangan pakai akun pribadi nyata.
begin;
insert into public.users(id_user,nama,username,no_hp,role,jenis_admin,foto_profil) values
 ('GANTI_UUID_SALSA'::uuid,'Salsa Nabila','salsanabila','000000000101','Pelanggan',null,'salsa'),
 ('GANTI_UUID_RIZKY'::uuid,'Rizky Aditya','rizkyaditya','000000000201','Admin','Manajerial','rizky'),
 ('GANTI_UUID_DIMAS'::uuid,'Dimas Pratama','dimaspratama','000000000202','Admin','Pemilik','dimas');
commit;
