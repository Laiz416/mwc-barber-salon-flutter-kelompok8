// Cache UI dan layanan Supabase.
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/demo_data.dart';
import 'reminder_service.dart';

const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_KEY');
const aliasDomain = 'mwc-barber.example.com';
String aliasEmail(String username)=>'${username.trim().toLowerCase()}@$aliasDomain';
SupabaseClient get db => Supabase.instance.client;
const dayNames=['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'];
String str(dynamic v)=>v?.toString()??'';
int number(dynamic v)=>v is num?v.toInt():int.parse(v.toString());
int minuteOf(dynamic time){final p=str(time).split(':');return int.parse(p[0])*60+int.parse(p[1]);}
DateTime parseDate(dynamic v)=>DateTime.parse('${str(v)}T00:00:00Z');
T? firstOrNone<T>(Iterable<T> values){for(final v in values){return v;}return null;}
String roleDetail(AccountRole r)=>r==AccountRole.customer?'Pelanggan':r==AccountRole.staff?'Operasional • Kasir':'Pemilik • Pengelolaan';
DemoAccount profile(Map<String,dynamic> row){
  final role=row['role']=='Pelanggan'?AccountRole.customer:row['jenis_admin']=='Manajerial'?AccountRole.staff:row['jenis_admin']=='Pemilik'?AccountRole.owner:throw StateError('Role tidak dikenal');
  return DemoAccount(str(row['nama']),str(row['username']),roleDetail(role),row['foto_profil'] as String? ?? 'person',str(row['no_hp']),role,uid:str(row['id_user']));
}
Service serviceRow(Map<String,dynamic> r)=>Service(number(r['id_layanan']),str(r['nama']),str(r['nama']),str(r['kategori']),str(r['paket']),number(r['harga']),number(r['durasi_menit']),str(r['deskripsi']),active:r['aktif']==true,photo:str(r['foto']));
Employee employeeRow(Map<String,dynamic> r){
  final off=(r['hari_libur'] as List? ?? []).map((v)=>dayNames.indexOf(str(v))+1).where((i)=>i>0).toList();
  return Employee(number(r['id_karyawan']),str(r['nama']),str(r['jenis']),str(r['jabatan']),r['foto'] as String? ?? 'person',minuteOf(r['jam_mulai']),minuteOf(r['jam_selesai']),off.isEmpty?0:off.first,active:r['aktif']==true,daysOff:off);
}
DemoAccount? activeAccount;
bool get configured=>supabaseUrl.isNotEmpty&&supabaseKey.isNotEmpty;
String errorText(Object e){
  if(e is AuthException){
    final msg=e.message.trim().toLowerCase();
    if(e.code=='invalid_credentials'||msg=='invalid login credentials'){
      return 'Username atau password salah. Silakan coba lagi.';
    }
    if(msg.contains('already registered')||msg.contains('already exists')){
      return 'Username atau akun sudah terdaftar.';
    }
    if(msg.contains('password')&&(msg.contains('least')||msg.contains('short')||msg.contains('weak'))){
      return 'Password terlalu pendek. Gunakan minimal 6 karakter.';
    }
    if(msg.contains('rate limit')||msg.contains('too many')){
      return 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.';
    }
    if(msg.contains('session')||msg.contains('jwt')||msg.contains('expired')){
      return 'Sesi berakhir. Silakan masuk kembali.';
    }
    if(msg.contains('network')||msg.contains('socket')||msg.contains('timeout')||msg.contains('host lookup')){
      return 'Koneksi internet bermasalah. Periksa jaringan dan coba lagi.';
    }
    return 'Gagal memproses akun. Silakan coba lagi.';
  }
  if(e is StorageException){
    final msg=e.message.trim().toLowerCase();
    if(msg.contains('maximum allowed size')||msg.contains('too large')||msg.contains('413')){
      return 'Ukuran gambar melebihi batas maksimal server.';
    }
    if(msg.contains('mime')||msg.contains('invalid type')||msg.contains('not supported')){
      return 'Format file tidak didukung. Gunakan gambar JPG atau PNG.';
    }
    if(msg.contains('row-level security')||msg.contains('unauthorized')||msg.contains('forbidden')||msg.contains('not allowed')){
      return 'Akses unggah file ditolak oleh aturan server.';
    }
    if(msg.contains('not found')||msg.contains('404')){
      return 'File gambar tidak ditemukan.';
    }
    return 'Gagal memproses gambar. Periksa ukuran file dan koneksi internet.';
  }
  if(e is PostgrestException){
    final raw=e.message.trim();
    final msg=raw.toLowerCase();
    if(msg.contains('row-level security')||msg.contains('permission denied')){
      return 'Aksi tidak diizinkan oleh aturan akses server.';
    }
    if(msg.contains('duplicate key')||msg.contains('unique constraint')){
      return 'Data sudah terdaftar dan tidak boleh duplikat.';
    }
    if(msg.contains('foreign key')){
      return 'Data masih digunakan pada data lain sehingga tidak dapat diubah atau dihapus.';
    }
    if(msg.contains('check constraint')){
      return 'Isian data tidak sesuai ketentuan.';
    }
    if(msg.contains('jwt')||msg.contains('expired')||msg.contains('invalid token')){
      return 'Sesi berakhir. Silakan masuk kembali.';
    }
    if(msg.contains('network')||msg.contains('timeout')||msg.contains('connection')||msg.contains('failed host')){
      return 'Koneksi ke server bermasalah. Periksa internet lalu coba lagi.';
    }
    return raw.isEmpty ? 'Operasi gagal. Silakan coba lagi.' : raw;
  }
  if(e is StateError)return e.message.toString();
  return 'Operasi gagal. Periksa koneksi dan coba lagi.';
}
void clearCache(){
  activeAccount=null; _signedProfileCache.clear(); specialHolidays.clear(); employeeHolidays.clear(); accounts.clear();services.clear();employees.clear();reservations.clear();occupiedSlots.clear();reminderEnabled.clear();
  for(var i=0;i<7;i++)openingHours[i]=OpeningHours(i+1,540,1200,false);
}
Future<DemoAccount> readProfile()async{
  final uid=db.auth.currentUser?.id;
  if(uid==null)throw StateError('Sesi tidak tersedia.');
  final row=await db.from('users').select().eq('id_user',uid).maybeSingle();
  if(row==null||row['aktif']!=true)throw StateError('Profil belum tersedia atau tidak aktif.');
  return profile(row);
}
Future<DemoAccount> signIn(String username,String password)async{
  await db.auth.signInWithPassword(email:aliasEmail(username),password:password);
  try{
    final a=await readProfile();
    activeAccount=a;
    await reloadData();
    return a;
  }catch(_){await db.auth.signOut();clearCache();await ReminderService.instance.clear();rethrow;}
}
Future<DemoAccount?> restoreSession()async{
  if(db.auth.currentSession==null)return null;
  final a=await readProfile();activeAccount=a;await reloadData();return a;
}
Future<void> signOut()async{await db.auth.signOut();clearCache();await ReminderService.instance.clear();}
Future<String?> registerAccount(String name,String username,String phone,String password)async{
  final u=username.trim().toLowerCase();
  final AuthResponse res;
  try{
    res=await db.auth.signUp(email:aliasEmail(u),password:password,data:{'mwc_registration':true,'nama':name.trim(),'username':u,'no_hp':phone.trim()});
  }on AuthException catch(e){
    if(e.code=='email_address_invalid')throw StateError('Pendaftaran tidak dapat diproses. Hubungi pengelola.');
    rethrow;
  }
  if(res.session==null)throw StateError('Akun belum dapat masuk. Hubungi pengelola.');
  try { await readProfile(); } catch (_) { await signOut(); rethrow; }
  String? code;
  try { code=await issueRecoveryCode(); } catch (_) { /* Pendaftaran tetap berhasil. */ }
  await signOut();
  return code;
}
Future<Map<String,dynamic>> recoveryRequest(Map<String,dynamic> body) async {
  try {
    final res=await db.functions.invoke('pemulihan-password',body:body);
    final data=res.data;
    if(data is Map) return Map<String,dynamic>.from(data);
    throw StateError('Respons pemulihan tidak tersedia.');
  } on FunctionException catch(e) {
    final details=e.details;
    if(details is Map && details['message'] is String) throw StateError(details['message'] as String);
    throw StateError('Pemulihan belum dapat diproses. Coba lagi nanti.');
  }
}
Future<String> issueRecoveryCode() async {
  final result=await recoveryRequest({'action':'issue'});
  final code=result['code'];
  if(code is! String || code.isEmpty)throw StateError('Kode tidak dapat dibuat.');
  return code;
}
Future<void> resetForgottenPassword(String username,String phone,String code,String password) async {
  final result=await recoveryRequest({'action':'reset','username':username.trim().toLowerCase(),'phone':phone.trim(),'code':code,'password':password});
  if(result['message']!='Password berhasil diperbarui. Silakan masuk dengan password baru.')throw StateError('Password belum dapat diperbarui.');
}
Future<void> changePassword(String password)async{await db.auth.updateUser(UserAttributes(password:password));}

Future<void>? _loading;
Future<void> reloadData(){
  if(activeAccount==null)return Future.value();
  return _loading ??= _reload().whenComplete(()=>_loading=null);
}
Future<List<SpecialHoliday>> fetchHolidays()async{
  final rows=await db.from('libur_operasional').select().order('tanggal_mulai');
  return rows.map((r)=>SpecialHoliday(number(r['id_libur']),parseDate(r['tanggal_mulai']),parseDate(r['tanggal_selesai']),str(r['alasan']))).toList();
}
Future<void> loadHolidays()async{
  final uid=activeAccount?.uid;
  final rows=await fetchHolidays();
  if(uid!=null&&activeAccount?.uid==uid){specialHolidays..clear()..addAll(rows);}
}
final Map<String, ({String url, DateTime expiresAt})> _signedProfileCache = {};

Future<DemoAccount> displayProfile(Map<String,dynamic> row)async{
  final a=profile(row);
  if(!a.photo.startsWith('profil/'))return a;
  final now=DateTime.now();
  final cached=_signedProfileCache[a.photo];
  if(cached!=null&&cached.expiresAt.isAfter(now)){
    return DemoAccount(a.name,a.username,a.detail,cached.url,a.phone,a.role,uid:a.uid);
  }
  String photo='person';
  try{
    photo=await db.storage.from('foto-profil').createSignedUrl(a.photo,3600);
    _signedProfileCache[a.photo]=(url:photo,expiresAt:now.add(const Duration(minutes:50)));
  }catch(_){}
  return DemoAccount(a.name,a.username,a.detail,photo,a.phone,a.role,uid:a.uid);
}
Future<void> _reload()async{
  final a=activeAccount!;
  final results=await Future.wait<dynamic>([
    db.from('users').select(),
    db.from('layanan').select().order('id_layanan'),
    db.from('karyawan').select().order('id_karyawan'),
    db.from('jam_operasional').select(),
    fetchHolidays(),
    isAdmin(a) ? fetchEmployeeHolidays() : Future.value(<EmployeeHoliday>[]),
    db.from('reservasi').select().order('id_reservasi'),
    db.from('pembayaran').select().order('percobaan',ascending:true),
    a.role==AccountRole.owner ? db.rpc('nama_admin_audit') : Future.value(<dynamic>[]),
  ]);
  final p=results[0] as List<Map<String,dynamic>>;
  final s=results[1] as List<Map<String,dynamic>>;
  final k=results[2] as List<Map<String,dynamic>>;
  final j=results[3] as List<Map<String,dynamic>>;
  final holidays=results[4] as List<SpecialHoliday>;
  final staffHolidays=results[5] as List<EmployeeHoliday>;
  final r=results[6] as List<Map<String,dynamic>>;
  final b=results[7] as List<Map<String,dynamic>>;
  final auditNames=<String,String>{};
  if(a.role==AccountRole.owner){
    final rows=results[8] as List;
    for(final row in rows){auditNames[str(row['id_user'])]=str(row['nama']);}
  }
  if(activeAccount?.uid!=a.uid)return;
  final nextAccounts=await Future.wait(p.map(displayProfile));
  if(activeAccount?.uid!=a.uid)return;
  final nextServices=s.map(serviceRow).toList();
  final nextEmployees=k.map(employeeRow).toList();
  final nextRes=<DemoReservation>[];
  String actor(dynamic id)=>id==null?'Sistem':a.role==AccountRole.customer?'Admin Manajerial':auditNames[str(id)]??firstOrNone(nextAccounts.where((v)=>v.uid==id).map((v)=>v.name))??'Admin Manajerial';
  for(final row in r){
    final uid=str(row['id_user']);
    final customer=nextAccounts.firstWhere((v)=>v.uid==uid,orElse:()=>DemoAccount('Pelanggan','','Pelanggan','person','',AccountRole.customer,uid:uid));
    final lid=number(row['id_layanan']), kid=number(row['id_karyawan']);
    final name=str(row['nama_layanan_awal']);
    final service=Service(lid,name,name,str(row['kategori_awal']),str(row['paket_awal']),number(row['total_harga']),number(row['durasi_slot_menit']),'');
    final master=firstOrNone(nextEmployees.where((e)=>e.id==kid));
    final worker=Employee(kid,str(row['nama_karyawan_awal']),service.category=='Salon'?'Stylist':'Barber',master?.job??'',master?.photo??'person',master?.start??0,master?.end??1439,master?.dayOff??0,active:master?.active??false,daysOff:master?.daysOff);
    final item=DemoReservation(number(row['id_reservasi']),customer,service,worker,parseDate(row['tanggal']),minuteOf(row['jam_mulai']),wibStamp(str(row['dibuat_pada'])),str(row['status']),row['catatan'] as String?);
    item.paymentDeadline=maybeWib(row['batas_pembayaran']);item.retryDeadline=maybeWib(row['batas_unggah_ulang']);
    item.completed=maybeWib(row['selesai_pada']);item.actualArrival=maybeWib(row['hadir_pada']);item.cancelled=maybeWib(row['batal_pada']);item.rescheduledAt=maybeWib(row['reschedule_pada']);
    if(row['tanggal_awal']!=null)item.originalStart=parseDate(row['tanggal_awal']).add(Duration(minutes:minuteOf(row['jam_mulai_awal'])));
    item.attendanceBy=actor(row['kehadiran_oleh']);item.cancelBy=actor(row['dibatalkan_oleh']);item.cancelReason=str(row['alasan_batal']);
    // Bukti harus urut percobaan 1, 2; latest menggunakan elemen terakhir.
    final orderedProofs=b.where((v)=>v['id_reservasi']==row['id_reservasi']).toList()
      ..sort((x,y)=>number(x['percobaan']).compareTo(number(y['percobaan'])));
    for(final proof in orderedProofs){
      item.proofs.add(DemoProof(str(proof['file_bukti']),wibStamp(str(proof['diunggah_pada'])),status:str(proof['status_pembayaran']),reviewed:maybeWib(proof['diperiksa_pada']),reviewer:actor(proof['diperiksa_oleh']),id:number(proof['id_pembayaran']))..reason=str(proof['alasan_penolakan']));
    }
    final prev=firstOrNone(reservations.where((v)=>v.id==item.id));
    if(prev!=null){prev.updateFrom(item);nextRes.add(prev);}else{nextRes.add(item);}
  }
  specialHolidays..clear()..addAll(holidays);
  employeeHolidays..clear()..addAll(staffHolidays);
  accounts..clear()..addAll(nextAccounts);services..clear()..addAll(nextServices);employees..clear()..addAll(nextEmployees);
  for(var i=0;i<7;i++){
    final h=firstOrNone(j.where((v)=>v['hari']==dayNames[i]));
    openingHours[i]=h==null?OpeningHours(i+1,540,1200,false):OpeningHours(i+1,minuteOf(h['jam_buka']),minuteOf(h['jam_tutup']),h['status_buka']==true);
  }
  reservations..clear()..addAll(nextRes);
  await ReminderService.instance.sync(a,reservations);
}
Future<void> loadSlots(int employee,DateTime date)async{
  occupiedSlots.remove(slotKey(employee,date));
  final result=await db.rpc('slot_terpakai',params:{'p_karyawan':employee,'p_tanggal':dateKey(date)}) as List;
  occupiedSlots[slotKey(employee,date)]=result.map<List<int>>((r)=>[minuteOf(r['jam_mulai']),minuteOf(r['jam_selesai'])]).toList();
}
Future<DemoReservation> createReservation(DemoAccount a,Service s,Employee e,DateTime date,int minute,String? color)async{
  if(a.role!=AccountRole.customer)throw StateError('Akses terbatas.');
  if(s.name=='Hair Coloring'&&(color==null||color.isEmpty))throw StateError('Pilih warna.');
  final id=await db.rpc('buat_reservasi',params:{'p_layanan':s.id,'p_karyawan':e.id,'p_tanggal':dateKey(date),'p_jam':clock(minute)+':00','p_catatan':s.name=='Hair Coloring'?color:null});
  await reloadData();return reservations.firstWhere((r)=>r.id==number(id));
}
Future<String?> mutate(Future<void> Function() action)async{
  try{await action();}catch(e){return errorText(e);}
  try{await reloadData();}catch(e){return 'Perubahan tersimpan, tetapi refresh gagal. Muat ulang data sebelum mengulang aksi.';}
  return null;
}
Future<String?> submitProof(DemoAccount a,DemoReservation r,Uint8List bytes,String ext) => mutate(()async{
  if(!owns(a,r)||!r.canUpload)throw StateError('Bukti tidak dapat dikirim.');
  if(bytes.isEmpty||bytes.length>5*1024*1024||!['jpg','jpeg','png'].contains(ext))throw StateError('Gunakan JPG/PNG maksimal 5 MiB.');
  final path='${a.uid}/${r.id}/bukti_${DateTime.now().microsecondsSinceEpoch}.$ext';
  await db.storage.from('bukti-pembayaran').uploadBinary(path,bytes,fileOptions:FileOptions(upsert:false,contentType:ext=='png'?'image/png':'image/jpeg'));
  await db.rpc('unggah_bukti',params:{'p_reservasi':r.id,'p_file':path});
});
Future<String> proofUrl(String path)=>db.storage.from('bukti-pembayaran').createSignedUrl(path,120);
Future<String?> reviewProof(DemoAccount a,DemoReservation r,bool accepted,String reason)=>mutate(()async{
  if(!isStaff(a)||r.latest==null)throw StateError('Akses terbatas atau bukti belum tersedia.');
  if(!accepted&&reason.trim().isEmpty)throw StateError('Alasan penolakan wajib diisi.');
  await db.rpc('verifikasi_pembayaran',params:{'p_reservasi':r.id,'p_bukti':r.latest!.id,'p_keputusan':accepted?'Valid':'Ditolak','p_alasan':accepted?null:reason.trim()});
});
Future<String?> moveReservation(DemoAccount a,DemoReservation r,DateTime date,int minute)=>mutate(()async{
  await db.rpc('reschedule',params:{'p_reservasi':r.id,'p_tanggal':dateKey(date),'p_jam':clock(minute)+':00'});
});
Future<String?> markPresent(DemoAccount a,DemoReservation r,String id,String phone,bool present,DateTime actual)=>mutate(()async{
  if(!present||id.trim().toUpperCase()!='RSV-${r.id}')throw StateError('Cocokkan ID dan kehadiran.');
  if(!r.attendanceOpen)throw StateError('Konfirmasi hadir tersedia mulai H-2 jam sebelum jadwal.');
  final utc=DateTime.utc(actual.year,actual.month,actual.day,actual.hour,actual.minute,actual.second).subtract(const Duration(hours:7));
  await db.rpc('konfirmasi_kehadiran',params:{'p_reservasi':r.id,'p_no_hp':phone.trim(),'p_hadir':utc.toIso8601String()});
});
Future<String?> cancelAbsent(DemoAccount a,DemoReservation r,String reason,bool verified,String code)=>mutate(()async{
  if(!verified||reason.trim().isEmpty)throw StateError('Pastikan tidak hadir dan isi alasan.');
  await db.rpc('batal_kehadiran',params:{'p_reservasi':r.id,'p_kode':code,'p_alasan':reason.trim()});
});
Future<String?> changeProfilePhoto(DemoAccount a,Uint8List bytes,String ext)=>mutate(()async{
  if(a.role!=AccountRole.customer||db.auth.currentUser?.id!=a.uid)throw StateError('Hanya pemilik akun yang dapat mengganti foto.');
  if(bytes.isEmpty||bytes.length>5*1024*1024||!['jpg','jpeg','png'].contains(ext))throw StateError('Gunakan JPG/PNG maksimal 5 MiB.');
  final path='profil/${a.uid}/${DateTime.now().microsecondsSinceEpoch}.$ext';
  await db.storage.from('foto-profil').uploadBinary(path,bytes,fileOptions:FileOptions(upsert:false,contentType:ext=='png'?'image/png':'image/jpeg'));
  final changed=await db.from('users').update({'foto_profil':path}).eq('id_user',a.uid).select('id_user');
  if(changed.isEmpty)throw StateError('Foto tidak dapat disimpan.');
});
Future<String?> removeProfilePhoto(DemoAccount a)=>mutate(()async{
  if(a.role!=AccountRole.customer||db.auth.currentUser?.id!=a.uid)throw StateError('Hanya pemilik akun yang dapat menghapus foto.');
  final changed=await db.from('users').update({'foto_profil':null}).eq('id_user',a.uid).select('id_user');
  if(changed.isEmpty)throw StateError('Foto profil tidak dapat dihapus.');
  _signedProfileCache.clear();
});
Future<String?> saveHoliday(DemoAccount a,SpecialHoliday h)=>mutate(()async{
  if(!isOwner(a))throw StateError('Hanya Pemilik dapat mengelola hari libur.');
  final values={'tanggal_mulai':dateKey(h.start),'tanggal_selesai':dateKey(h.end),'alasan':h.reason.trim()};
  if(h.id==0){await db.from('libur_operasional').insert(values);}
  else{
    final changed=await db.from('libur_operasional').update(values).eq('id_libur',h.id).select('id_libur');
    if(changed.isEmpty)throw StateError('Hari libur tidak ditemukan atau akses ditolak.');
  }
});
Future<String?> deleteHoliday(DemoAccount a,SpecialHoliday h)=>mutate(()async{
  if(!isOwner(a))throw StateError('Hanya Pemilik dapat mengelola hari libur.');
  final changed=await db.from('libur_operasional').delete().eq('id_libur',h.id).select('id_libur');
  if(changed.isEmpty)throw StateError('Hari libur tidak ditemukan atau akses ditolak.');
});
Future<List<EmployeeHoliday>> fetchEmployeeHolidays() async {
  final rows=await db.from('libur_karyawan').select().order('tanggal_mulai');
  return rows.map((r)=>EmployeeHoliday(number(r['id_libur']),number(r['id_karyawan']),parseDate(r['tanggal_mulai']),parseDate(r['tanggal_selesai']),str(r['alasan']))).toList();
}
Future<String?> saveEmployeeHoliday(DemoAccount a,int employeeId,SpecialHoliday h)=>mutate(()async{
  if(!isOwner(a))throw StateError('Hanya Pemilik dapat mengelola libur karyawan.');
  final values={'id_karyawan':employeeId,'tanggal_mulai':dateKey(h.start),'tanggal_selesai':dateKey(h.end),'alasan':h.reason.trim()};
  if(h.id==0){await db.from('libur_karyawan').insert(values);}
  else{final changed=await db.from('libur_karyawan').update(values).eq('id_libur',h.id).eq('id_karyawan',employeeId).select('id_libur');if(changed.isEmpty)throw StateError('Libur tidak ditemukan atau akses ditolak.');}
});
Future<String?> deleteEmployeeHoliday(DemoAccount a,EmployeeHoliday h)=>mutate(()async{
  if(!isOwner(a))throw StateError('Hanya Pemilik dapat mengelola libur karyawan.');
  final changed=await db.from('libur_karyawan').delete().eq('id_libur',h.id).eq('id_karyawan',h.employeeId).select('id_libur');
  if(changed.isEmpty)throw StateError('Libur tidak ditemukan atau akses ditolak.');
});
Future<String> uploadMasterPhoto(DemoAccount a,String category,Uint8List bytes,String ext)async{
  if(!isOwner(a)||!['layanan','karyawan'].contains(category))throw StateError('Hanya Pemilik yang dapat mengubah foto.');
  if(bytes.isEmpty||bytes.length>2*1024*1024||!['jpg','jpeg','png'].contains(ext))throw StateError('Gunakan JPG/PNG maksimal 2 MiB.');
  final path='$category/${a.uid}_${DateTime.now().microsecondsSinceEpoch}.$ext';
  final bucket=db.storage.from('foto-master');
  await bucket.uploadBinary(path,bytes,fileOptions:FileOptions(upsert:false,contentType:ext=='png'?'image/png':'image/jpeg'));
  return bucket.getPublicUrl(path);
}
Future<String?> saveService(DemoAccount a,Service next,Service? old)=>mutate(()async{
  final values={'nama':next.name,'kategori':next.category,'paket':next.package,'harga':next.price,'durasi_menit':next.duration,'deskripsi':next.description,'foto':next.photo,'aktif':next.active};
  if(old==null){await db.from('layanan').insert(values);}else{final changed=await db.from('layanan').update(values).eq('id_layanan',old.id).select('id_layanan');if(changed.isEmpty)throw StateError('Layanan tidak ditemukan atau akses ditolak.');}
});
Future<String?> deleteService(DemoAccount a,Service s)=>mutate(()async{final changed=await db.from('layanan').delete().eq('id_layanan',s.id).select('id_layanan');if(changed.isEmpty)throw StateError('Layanan tidak ditemukan atau akses ditolak.');});
Future<String?> saveEmployee(DemoAccount a,Employee next,Employee? old)=>mutate(()async{
  final values={'nama':next.name,'jenis':next.type,'jabatan':next.job,'foto':next.photo,'jam_mulai':clock(next.start)+':00','jam_selesai':clock(next.end)+':00','hari_libur':next.weeklyDaysOff.map((d)=>dayNames[d-1]).toList(),'aktif':next.active};
  if(old==null){await db.from('karyawan').insert(values);}else{final changed=await db.from('karyawan').update(values).eq('id_karyawan',old.id).select('id_karyawan');if(changed.isEmpty)throw StateError('Karyawan tidak ditemukan atau akses ditolak.');}
});
Future<String?> deleteEmployee(DemoAccount a,Employee e)=>mutate(()async{final changed=await db.from('karyawan').delete().eq('id_karyawan',e.id).select('id_karyawan');if(changed.isEmpty)throw StateError('Karyawan tidak ditemukan atau akses ditolak.');});
Future<String?> saveHours(DemoAccount a,List<OpeningHours> next)=>mutate(()async{
  await db.rpc('simpan_jam_operasional',params:{'p_data':next.map((h)=>{'hari':dayNames[h.day-1],'jam_buka':clock(h.open)+':00','jam_tutup':clock(h.close)+':00','status_buka':h.active}).toList()});
});
