import 'dart:async';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/demo_data.dart';
import '../services/demo_actions.dart';
import '../services/reminder_service.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';
import 'auth_screens.dart';

class PaymentPage extends StatefulWidget {
  final DemoAccount account;
  final DemoReservation r;
  const PaymentPage({super.key,required this.account,required this.r});
  @override State<PaymentPage> createState()=>_PaymentPageState();
}
class _PaymentPageState extends State<PaymentPage>{
  PlatformFile? selected;
  bool busy=false;
  Timer? timer;
  @override void initState(){super.initState();timer=Timer.periodic(const Duration(seconds:1),(t)async{if(t.tick%30==0&&!busy){try{await reloadData();}catch(_){} }if(mounted)setState((){});});}
  @override void dispose(){timer?.cancel();super.dispose();}
  Future<void> pickFile()async{
    try{
      final file=await pickImageWithPermission(context,maxBytes:5*1024*1024,maxLabel:'5 MiB',title:'Unggah Bukti Pembayaran');
      if(file==null||!mounted)return;
      setState(()=>selected=file);
    }catch(e){if(mounted)message(context,errorText(e));}
  }
  DemoReservation get r=>widget.r;
  String get remaining {
    final d=r.uploadDeadline.isBefore(r.start)?r.uploadDeadline:r.start;
    final sec=d.difference(nowWib).inSeconds.clamp(0,1800);
    return '${(sec~/60).toString().padLeft(2,'0')}:${(sec%60).toString().padLeft(2,'0')}';
  }
  Future<void> send() async{
    if(busy||selected?.bytes==null)return;
    setState(()=>busy=true);
    final error=await submitProof(widget.account,r,selected!.bytes!,fileExtension(selected!));
    if(!mounted)return;
    setState(()=>busy=false);
    if(error!=null){setState((){});message(context,error);return;}
    setState(()=>selected=null);
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>SuccessPage(
      title:'Bukti Terkirim',heading:'Bukti Berhasil Dikirim',description:'Menunggu pemeriksaan Admin Manajerial.',r:r,button:'Lihat status pembayaran')));
    if(mounted)setState((){});
  }
  @override Widget build(BuildContext context){
    if(!owns(widget.account,r))return FlowPage(title:'Akses Terbatas',children:[emptyState('Reservasi bukan milik akun ini.')]);
    final retry=r.proof=='Ditolak' && r.status=='Dipesan';
    return FlowPage(title:retry?'Unggah Ulang Bukti':'Pembayaran',subtitle:'RSV-${r.id}',
      badge:statusPill(r.status),children:[
      Surface(dark:true,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${r.item.name} ${r.item.package}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:16)),
        const SizedBox(height:6),Text(dateTimeLabel(r.start),style:const TextStyle(color:Colors.white70,fontSize:12)),
        const SizedBox(height:10),Text(rupiah(r.item.price),style:const TextStyle(color:lime,fontWeight:FontWeight.w700,fontSize:24)),
      ])),
      if(r.status=='Batal') BannerUI('Reservasi Batal',r.cancelReason,icon:Icons.cancel_rounded)
      else if(r.status!='Dipesan') const BannerUI('Pembayaran Valid','Pembayaran telah diperiksa oleh Admin Manajerial.',icon:Icons.check_circle_rounded)
      else if(r.proof=='Menunggu') BannerUI(r.overdueVerification?'Verifikasi Terlambat':'Menunggu Pemeriksaan','Bukti terkirim. Target awal H-1 jam, target akhir 30 menit sebelum jadwal. Reservasi tetap Dipesan sampai diperiksa.',icon:Icons.hourglass_top_rounded)
      else ...[
        if(retry) BannerUI('Bukti pertama ditolak',r.latest!.reason,icon:Icons.warning_rounded),
        Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const SectionTitle('Informasi Pembayaran'),
          const DetailLine('Metode','Unggah bukti transfer'),
          const DetailLine('Penerima','MWC BARBER'),
          DetailLine('Nominal',rupiah(r.item.price)),
          const SizedBox(height:6),
          const Text('Tidak perlu melakukan transfer dana. Unggah gambar bukti dari perangkat.',style:TextStyle(color:muted,fontSize:12)),
        ])),
        Surface(dark:true,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(retry?'Batas unggah ulang (30 menit)':'Batas unggah (15 menit)',style:const TextStyle(color:Colors.white70)),
          const SizedBox(height:6),Text(remaining,style:const TextStyle(color:lime,fontSize:28,fontWeight:FontWeight.w700)),
          const SizedBox(height:4),
          Text('Batas: ${dateTimeLabel(r.uploadDeadline.isBefore(r.start)?r.uploadDeadline:r.start)}',style:const TextStyle(color:Colors.white70,fontSize:12)),
        ])),
        Surface(child:Column(children:[
          const Icon(Icons.cloud_upload_rounded,size:52,color:primary),const SizedBox(height:10),
          Text(retry?'Pilih Bukti Baru (2/2)':'Unggah Bukti Transfer',style:const TextStyle(fontWeight:FontWeight.w700)),
          const SizedBox(height:8),Text(selected?.name??'JPG/PNG • maks. 5 MiB',style:const TextStyle(color:muted,fontSize:12),textAlign:TextAlign.center),
          const SizedBox(height:12),
          PrimaryButton(selected==null?'Pilih Gambar Bukti':'Ganti Gambar Bukti',secondary:true,onTap:r.canUpload&&!busy?pickFile:null),
        ])),
      ],
      paymentHistory(r),
      TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.update_rounded),label:const Text('Refresh data')),
    ],footer: r.canUpload?PrimaryButton(retry?'Kirim Bukti Baru (2/2)':'Kirim Bukti Pembayaran',onTap:selected==null||busy?null:send):
      PrimaryButton('Kembali',onTap:()=>Navigator.pop(context)));
  }
}

class CustomerDetailPage extends StatefulWidget {
  final DemoAccount account;final DemoReservation r;
  const CustomerDetailPage({super.key,required this.account,required this.r});
  @override State<CustomerDetailPage> createState()=>_CustomerDetailPageState();
}
class _CustomerDetailPageState extends State<CustomerDetailPage>{
  @override Widget build(BuildContext context){
    final r=widget.r;
    if(!owns(widget.account,r))return FlowPage(title:'Akses Terbatas',children:[emptyState('Reservasi bukan milik akun ini.')]);
    return FlowPage(title:'Detail Reservasi',subtitle:'RSV-${r.id}',badge:statusPill(r.status),children:[
      Surface(dark:true,child:Row(children:[Avatar(r.worker.photo,size:48,highlighted:true),const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${r.item.name} ${r.item.package}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),
          Text(r.worker.name,style:const TextStyle(color:Colors.white70)),
          Text(dateTimeLabel(r.start),style:const TextStyle(color:lime,fontSize:12)),
        ]))])),
      reservationInfo(r),paymentHistory(r),
      TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.refresh),label:const Text('Refresh status')),
      if(r.status=='Dikonfirmasi')...[
        BannerUI('Pengingat jadwal',(reminderEnabled[widget.account.username]??true)?
          ReminderService.instance.status:'Pengingat dinonaktifkan.',icon:Icons.notifications_rounded),
        BannerUI('Saat tiba di kasir','Tunjukkan RSV-${r.id} dan nomor HP ${r.account.phone}. Toleransi hingga ${clock(r.minute+15)} WIB.',icon:Icons.how_to_reg_rounded),
        BannerUI('Ubah jadwal',r.canReschedule?'Tersedia 1 kali hingga ${dateTimeLabel(r.start.subtract(const Duration(hours:1)))}.':'Kesempatan sudah digunakan atau batas waktu terlewati.'),
      ],
    ],footer:r.status=='Dipesan'?PrimaryButton('Lihat Pembayaran',onTap:()async{
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PaymentPage(account:widget.account,r:r)));if(mounted)setState((){});
    }):r.status=='Dikonfirmasi'?PrimaryButton('Ubah Jadwal (1×)',onTap:r.canReschedule?()async{
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>ReschedulePage(account:widget.account,r:r)));if(mounted)setState((){});
    }:null):PrimaryButton('Kembali',onTap:()=>Navigator.pop(context)));
  }
}

class ReschedulePage extends StatefulWidget{
  final DemoAccount account; final DemoReservation r;
  const ReschedulePage({super.key,required this.account,required this.r});
  @override State<ReschedulePage> createState()=>_ReschedulePageState();
}
class _ReschedulePageState extends State<ReschedulePage>{
  DateTime? date;int? minute;bool loading=false;
  DemoReservation get r=>widget.r;
  List<int> get slots => date==null||loading?[]:List.generate(96,(i)=>i*15).where((m)=>
    !(sameDay(date!,r.date)&&m==r.minute) && slotAvailable(r.item,employees.firstWhere((e)=>e.id==r.employee,orElse:()=>r.worker),date!,m,excludeId:r.id,historical:true)).toList();
  Future<void> save()async{
    if(date==null||minute==null||loading)return;
    final newDate=date!; final newMinute=minute!;
    if(!await ask(context,'Simpan jadwal baru?','Dari ${dateTimeLabel(r.start)} ke ${fullDate(newDate)}, ${clock(newMinute)} WIB. Jatah ubah jadwal terpakai sekali.'))return;
    if(!mounted)return;
    if(loading)return;setState(()=>loading=true);
    final err=await moveReservation(widget.account,r,newDate,newMinute);if(!mounted)return;setState(()=>loading=false);
    if(err!=null){message(context,err);return;}
    if(!sameDay(r.date,newDate)||r.minute!=newMinute){message(context,'Jadwal di server: ${dateTimeLabel(r.start)}. Jangan ulangi sebelum memeriksa detail.');return;}
    await Navigator.pushReplacement<void,void>(context,MaterialPageRoute(builder:(_)=>SuccessPage(title:'Jadwal Diperbarui',heading:'Reschedule Berhasil',description:'Jadwal baru: ${dateTimeLabel(r.start)}. ID, pembayaran, harga dan karyawan tetap sama.',r:r,button:'Lihat Detail')));
  }
  @override Widget build(BuildContext context)=>FlowPage(title:'Ubah Jadwal',subtitle:'RSV-${r.id}',badge:const Pill('1× SISA',background:lime),children:[
    BannerUI('Jadwal saat ini',dateTimeLabel(r.start),dark:true,icon:Icons.calendar_today_rounded),
    Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const SectionTitle('Pilih tanggal baru'),const SizedBox(height:12),
      PrimaryButton(date==null?'Pilih tanggal':fullDate(date!),secondary:true,onTap:loading?null:()async{
        final today=DateTime(nowWib.year,nowWib.month,nowWib.day);
        final picked=await showDatePicker(context:context,initialDate:date??today,currentDate:today,
          firstDate:DateTime(nowWib.year,nowWib.month,nowWib.day),lastDate:nowWib.add(const Duration(days:365)));
        if(picked!=null&&mounted){
          final selectedDate=DateTime(picked.year,picked.month,picked.day);
          setState((){date=selectedDate;minute=null;loading=true;});
          try{occupiedSlots.remove(slotKey(r.employee,selectedDate));await loadHolidays();if(holidayOn(selectedDate)==null)await loadSlots(r.employee,selectedDate);}catch(e){if(mounted)message(context,errorText(e));}
          finally{if(mounted)setState(()=>loading=false);}
        }
      }),
      const SizedBox(height:16),const SectionTitle('Jam kosong karyawan'),const SizedBox(height:8),
      if(date==null)const Text('Pilih tanggal terlebih dahulu.',style:TextStyle(color:muted))
      else if(loading)const Center(child:CircularProgressIndicator())
      else if(holidayOn(date!)!=null)BannerUI('Jadwal tidak tersedia',holidayMessage(holidayOn(date!)!),icon:Icons.event_busy_rounded)
      else if(employeeDayOff(employees.firstWhere((e)=>e.id==r.employee,orElse:()=>r.worker),date!))emptyState('Karyawan tidak tersedia pada tanggal tersebut. Pilih tanggal lain; karyawan tetap sama saat reschedule.')
      else if(!slotLoaded(r.employee,date!))emptyState('Slot belum berhasil dimuat. Pilih tanggal kembali.')
      else if(slots.isEmpty)emptyState('Tidak ada slot tersedia dalam jam kerja atau batas minimal 2 jam.')
      else Wrap(spacing:8,runSpacing:8,children:[for(final m in slots)SizedBox(width:72,child:ChoiceChipUI(clock(m),selected:minute==m,onTap:()=>setState(()=>minute=m)))]),
    ])),
    if(date!=null&&minute!=null)BannerUI('Jadwal baru', '${fullDate(date!)}, ${clock(minute!)} WIB'),
    const BannerUI('Ketentuan ubah jadwal','Satu kali, paling lambat H-1 jam. Jadwal baru minimal 2 jam dari waktu saat ini. Layanan, harga, durasi dan karyawan tetap.'),
  ],footer:PrimaryButton('Simpan Jadwal Baru',onTap:!loading&&date!=null&&minute!=null&&slots.contains(minute)&&r.canReschedule&&owns(widget.account,r)?save:null));
}

class HistoryPage extends StatefulWidget{
  final DemoAccount account;final Widget? navigation;final bool embedded;
  const HistoryPage({super.key,required this.account,this.navigation,this.embedded=false});
  @override State<HistoryPage> createState()=>_HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage>{
  String status='Semua',period='Semua waktu';DateTime? picked;
  @override Widget build(BuildContext context){
    final all=reservations.where((r)=>owns(widget.account,r)).toList()..sort((a,b)=>b.created.compareTo(a.created));
    final items=all.where((r)=>(status=='Semua'||r.status==status) && (picked==null||period=='Semua waktu'||
      (period=='Tanggal'?sameDay(r.date,picked!):period=='Bulan'?r.date.year==picked!.year&&r.date.month==picked!.month:r.date.year==picked!.year))).toList();
    return FlowPage(title:'Riwayat Reservasi',subtitle:'Seluruh pesanan ${widget.account.name}',back:false,navigation:widget.navigation,embedded:widget.embedded,children:[
      Wrap(spacing:6,runSpacing:6,children:[for(final s in ['Semua','Dipesan','Dikonfirmasi','Selesai','Batal'])
        ChoiceChip(label:Text(s),selected:s==status,selectedColor:lime,onSelected:(_)=>setState(()=>status=s))]),
      Surface(child:Column(children:[
        DropdownButtonFormField<String>(value:period,decoration:const InputDecoration(labelText:'Filter jadwal'),items:['Semua waktu','Tanggal','Bulan','Tahun'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),
          onChanged:(s)=>setState((){period=s??'Semua waktu';picked=period=='Semua waktu'?null:nowWib;})),
        if(period!='Semua waktu')...[const SizedBox(height:8), TextButton.icon(onPressed:()async{
          final d=await showDatePicker(context:context,initialDate:picked??nowWib,currentDate:nowWib,firstDate:DateTime(2020),lastDate:DateTime(2040));
          if(d!=null&&mounted)setState(()=>picked=d);
        },icon:const Icon(Icons.calendar_today_rounded),label:Text(picked==null?'Pilih tanggal':period=='Tanggal'?fullDate(picked!):period=='Bulan'?'${months[picked!.month-1]} ${picked!.year}':'${picked!.year}'))],
      ])),
      if(items.isEmpty)Surface(child:Column(children:[emptyState('Tidak ada riwayat sesuai filter.'),TextButton(onPressed:()=>setState((){status='Semua';period='Semua waktu';picked=null;}),child:const Text('Reset filter'))])),
      TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.refresh),label:const Text('Refresh riwayat')),
      for(final r in items)ReservationCard(r,onTap:()async{
        await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>CustomerDetailPage(account:widget.account,r:r)));
        if(mounted)setState((){});
      }),
    ]);
  }
}

class AccountPage extends StatefulWidget{
  final DemoAccount account;final VoidCallback logout,history;final Widget? navigation;final bool embedded;
  const AccountPage({super.key,required this.account,required this.logout,required this.history,this.navigation,this.embedded=false});
  @override State<AccountPage> createState()=>_AccountPageState();
}
class _AccountPageState extends State<AccountPage>{
  bool photoBusy=false,recoveryBusy=false;
  Future<void> createCode()async{
    if(recoveryBusy)return;
    if(!await ask(context,'Buat kode pemulihan?','Simpan kode baru. Kode lama tidak akan berlaku lagi.'))return;
    if(!mounted||recoveryBusy)return;
    setState(()=>recoveryBusy=true);
    try{
      final code=await issueRecoveryCode();
      if(mounted)await showRecoveryCode(context,code);
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>recoveryBusy=false);}
  }
  Future<void> deletePhoto()async{
    if(!await ask(context,'Hapus foto profil?','Foto profil akan dikembalikan ke gambar default.'))return;
    if(!mounted)return;
    final err=await removeProfilePhoto(widget.account);
    if(mounted){
      message(context,err??'Foto profil dihapus.');
      setState((){});
    }
  }
  Future<void> replacePhoto()async{
    if(photoBusy)return;
    setState(()=>photoBusy=true);
    try{
      final hasCustom=accountPhoto(widget.account).startsWith('https://');
      final file=await pickImageWithPermission(
        context,
        maxBytes:5*1024*1024,
        maxLabel:'5 MiB',
        title:'Foto Profil',
        onRemove:hasCustom?deletePhoto:null,
      );
      if(file==null||!mounted)return;
      if(!await ask(context,'Ganti foto profil?','Simpan gambar ${file.name} sebagai foto profil akun ini?'))return;
      if(!mounted)return;
      final err=await changeProfilePhoto(widget.account,file.bytes!,fileExtension(file));
      if(mounted)message(context,err??(accountPhoto(widget.account).startsWith('https://')?'Foto profil diperbarui.':'Foto tersimpan. Jika belum tampil, tekan Refresh data.'));
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>photoBusy=false);}
  }
  @override Widget build(BuildContext context){
    final a=widget.account;final all=reservations.where((r)=>owns(a,r));
    return FlowPage(title:'Akun Pelanggan',back:false,navigation:widget.navigation,embedded:widget.embedded,children:[
      Surface(dark:true,child:Row(children:[Avatar(accountPhoto(a),size:58,highlighted:true),const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(a.name,style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:16)),
          Text('@${a.username}\n${a.phone}',style:const TextStyle(color:Colors.white70,fontSize:12)),
        ]))])),
      Surface(child:Column(children:[
        ListTile(leading:const Icon(Icons.camera_alt_outlined),title:Text(photoBusy?'Memproses foto...':'Ganti Foto Profil'),subtitle:const Text('JPG/PNG • maks. 5 MiB'),trailing:const Icon(Icons.chevron_right_rounded),onTap:photoBusy?null:replacePhoto),
        const Divider(),
        DetailLine('Reservasi',all.length.toString()),
        DetailLine('Mendatang',all.where((r)=>r.start.isAfter(nowWib)&&(r.status=='Dipesan'||r.status=='Dikonfirmasi')).length.toString()),
        const Divider(),ListTile(leading:const Icon(Icons.history_rounded),title:const Text('Riwayat Reservasi'),trailing:const Icon(Icons.chevron_right_rounded),onTap:widget.history),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Pengingat Jadwal'),subtitle:const Text('H-2 dan H-1 jam'),value:reminderEnabled[a.username]??true,onChanged:(v)async{await ReminderService.instance.setEnabled(a,v);if(mounted)setState((){});}),
        ListTile(leading:const Icon(Icons.password_rounded),title:const Text('Ubah Kata Sandi'),trailing:const Icon(Icons.chevron_right_rounded),onTap:()async{
          final changed=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>RecoveryPage(current:a)));
          if(changed==true&&mounted)message(context,'Password berhasil diperbarui.');
        }),
        ListTile(leading:const Icon(Icons.key_rounded),title:Text(recoveryBusy?'Memproses kode...':'Kode Pemulihan'),subtitle:const Text('Buat kode untuk berjaga-jaga saat lupa password'),trailing:const Icon(Icons.chevron_right_rounded),onTap:recoveryBusy?null:createCode),
      ])),
      PrimaryButton('Refresh data',secondary:true,onTap:()async{await refreshDataUI(context);if(mounted)setState((){});}),
      PrimaryButton('Keluar dari Akun',secondary:true,onTap:()async{if(await ask(context,'Keluar dari akun?','Kamu dapat masuk kembali menggunakan username dan password.')&&mounted)widget.logout();}),
    ]);
  }
}

class ReminderPage extends StatefulWidget{
  final DemoAccount account;
  const ReminderPage({super.key,required this.account});
  @override State<ReminderPage> createState()=>_ReminderPageState();
}
class _ReminderPageState extends State<ReminderPage>{
  DemoAccount get account=>widget.account;
  bool busy=false;
  Future<void> update({bool permissions=false})async{
    if(busy)return;
    setState(()=>busy=true);
    try{
      if(permissions)await ReminderService.instance.requestPermissions();
      await reloadData();
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context){
    final enabled=reminderEnabled[account.username]??true;
    final granted=ReminderService.instance.permissionGranted;
    final items=reservations.where((r)=>owns(account,r)&&r.status=='Dikonfirmasi'&&r.start.subtract(const Duration(hours:1)).isAfter(nowWib)).toList();
    return FlowPage(title:'Pengingat Jadwal',subtitle:'H-2 dan H-1 jam',children:[
      if(enabled&&!granted)...[
        BannerUI('Pengingat lokal',ReminderService.instance.status,icon:Icons.notifications_rounded),
        if(ReminderService.instance.supported)PrimaryButton('Aktifkan izin',onTap:busy?null:()=>update(permissions:true)),
      ],
      PrimaryButton('Refresh pengingat',secondary:true,onTap:busy?null:()=>update()),
      if(!enabled)emptyState('Pengingat dinonaktifkan di Akun.')
      else if(items.isEmpty)emptyState('Belum ada pengingat.')
      else for(final r in items)
        for(final h in [2,1])if(r.start.subtract(Duration(hours:h)).isAfter(nowWib))
          InkWell(onTap:()=>Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>CustomerDetailPage(account:account,r:r))),child:BannerUI('H-$h jam • RSV-${r.id}',dateTimeLabel(r.start.subtract(Duration(hours:h))),icon:Icons.notifications_rounded)),
    ]);
  }
}
