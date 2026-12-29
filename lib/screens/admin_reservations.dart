import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../services/demo_actions.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';

class AdminReservationsPage extends StatefulWidget {
  final DemoAccount account;
  final Widget? navigation;
  final int initialMode;
  final bool embedded;
  const AdminReservationsPage({super.key,required this.account,this.navigation,this.initialMode=0,this.embedded=false});
  @override State<AdminReservationsPage> createState()=>_AdminReservationsPageState();
}
class _AdminReservationsPageState extends State<AdminReservationsPage>{
  late int mode;
  String query='';
  @override void initState(){super.initState();mode=isStaff(widget.account)?widget.initialMode:0;}
  @override Widget build(BuildContext context){
    if(!isAdmin(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Hanya untuk Admin.')]);
    final q=query.trim().toLowerCase();
    final staff=isStaff(widget.account);
    final items=reservations.where((r)=>
      (mode==0 || (mode==1?r.status=='Dikonfirmasi':r.verificationOpen)) &&
      ('rsv-${r.id}'.contains(q)||r.account.phone.contains(q)||r.account.username.toLowerCase().contains(q.replaceFirst(RegExp(r'^@'),'')))).toList()..sort((a,b)=>mode==0?b.id.compareTo(a.id):a.start.compareTo(b.start));
    return FlowPage(title:mode==1?'Konfirmasi Hadir':mode==2?'Verifikasi Bayar':staff?'Reservasi Pelanggan':'Audit Reservasi',
      back:!widget.embedded&&widget.navigation==null,navigation:widget.navigation,embedded:widget.embedded,
      children:[
        if(staff)Row(children:[
          for(var i=0;i<3;i++)... [if(i>0)const SizedBox(width:6),Expanded(child:ChoiceChipUI(['Daftar','Kehadiran','Verifikasi'][i],selected:mode==i,onTap:()=>setState(()=>mode=i)))],
        ]),
        TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search_rounded),hintText:'Cari ID reservasi / username / HP')),
        SectionTitle(mode==1?'Reservasi Dikonfirmasi':mode==2?'Bukti Menunggu':'Daftar Reservasi'),
        TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.refresh),label:const Text('Refresh data')),
        if(items.isEmpty)Surface(child:emptyState('Tidak ada reservasi yang cocok.')),
        for(final r in items)ReservationCard(r,admin:true,onTap:()async {
          await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>mode==2?VerificationPage(account:widget.account,r:r):
            mode==1?AttendancePage(account:widget.account,r:r):AdminReservationDetail(account:widget.account,r:r)));
          if(mounted)setState((){});
        }),
      ]);
  }
}

class AdminReservationDetail extends StatefulWidget{
  final DemoAccount account;final DemoReservation r;
  const AdminReservationDetail({super.key,required this.account,required this.r});
  @override State<AdminReservationDetail> createState()=>_AdminReservationDetailState();
}
class _AdminReservationDetailState extends State<AdminReservationDetail>{
  @override Widget build(BuildContext context){
    if(!isAdmin(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Hanya untuk Admin.')]);
    final r=widget.r;final staff=isStaff(widget.account);
    return FlowPage(title:'Detail Reservasi',subtitle:'RSV-${r.id}',badge:statusPill(r.status),children:[
      reservationInfo(r,admin:true),paymentHistory(r),
      if(staff&&r.status=='Dipesan'&&r.proof!='Menunggu')const BannerUI('Belum dapat diverifikasi','Pemeriksaan hanya tersedia untuk bukti terbaru Menunggu.'),
      if(staff&&r.status=='Dikonfirmasi') BannerUI('Konfirmasi kehadiran','Cocokkan ID dan HP. Toleransi hingga ${dateTimeLabel(r.start.add(const Duration(minutes:15)))}.',icon:Icons.how_to_reg_rounded),
    ],footer:staff&&r.verificationOpen?PrimaryButton('Verifikasi Pembayaran',onTap:()async{
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>VerificationPage(account:widget.account,r:r)));if(mounted)setState((){});
    }):staff&&r.status=='Dikonfirmasi'?PrimaryButton('Konfirmasi Kehadiran / Batal',onTap:()async{
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>AttendancePage(account:widget.account,r:r)));if(mounted)setState((){});
    }):null);
  }
}

class VerificationPage extends StatefulWidget{
  final DemoAccount account;final DemoReservation r;
  const VerificationPage({super.key,required this.account,required this.r});
  @override State<VerificationPage> createState()=>_VerificationPageState();
}
class _VerificationPageState extends State<VerificationPage>{
  final reason=TextEditingController();
  bool reject=false;
  DemoReservation get r=>widget.r;
  @override void dispose(){reason.dispose();super.dispose();}
  Future<void> submit(bool accept)async{
    if(!await ask(context,accept?'Terima bukti pembayaran?':'Tolak bukti pembayaran?',accept?'Reservasi menjadi Dikonfirmasi.':'Alasan akan terlihat oleh pelanggan.'))return;
    if(!mounted)return;
    final err=await reviewProof(widget.account,r,accept,reason.text);if(!mounted)return;
    if(err!=null){message(context,err);return;}
    await Navigator.pushReplacement<void,void>(context,MaterialPageRoute(builder:(_)=>SuccessPage(
      title:accept?'Verifikasi Berhasil':'Bukti Ditolak',heading:accept?'Pembayaran Valid':'Penolakan Tercatat',
      description:accept?'Reservasi berhasil dikonfirmasi.':r.status=='Batal'?r.cancelReason:'Pelanggan mendapat kesempatan unggah ulang sekali dalam 30 menit.',r:r)));
  }
  @override Widget build(BuildContext context){
    final allowed=isStaff(widget.account)&&r.verificationOpen;
    if(!isStaff(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Verifikasi hanya untuk Admin Manajerial.')]);
    return FlowPage(title:'Verifikasi Bayar',subtitle:'RSV-${r.id}',children:[
      reservationInfo(r,admin:true),
      Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const SectionTitle('Bukti Transfer'),const SizedBox(height:12),
        Text(rupiah(r.item.price),style:const TextStyle(fontSize:22,fontWeight:FontWeight.w700)),
        DetailLine('Nama',r.account.name),DetailLine('Referensi',r.latest?.file??'Belum ada bukti'),
        if(r.latest!=null)...[const SizedBox(height:8), PrimaryButton('Lihat gambar bukti',secondary:true,onTap:()async{
          try{
            final url=await runWithLoading(context,()=>proofUrl(r.latest!.file),label:'Memuat gambar bukti...');
            if(!mounted)return;
            await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Bukti pembayaran'),content:Image.network(url,errorBuilder:(_,__,___)=>const Text('Gambar tidak dapat dibuka. Refresh dan coba lagi.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Tutup'))]));
          }catch(e){if(mounted)message(context,errorText(e));}
        })],
      ])),
      BannerUI(r.overdueVerification?'Verifikasi Terlambat':'Target Pemeriksaan','Awal: ${dateTimeLabel(r.verificationTarget)}\nAkhir: ${dateTimeLabel(r.verificationDeadline)}'),
      if(reject)Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const SectionTitle('Alasan penolakan (wajib)'),const SizedBox(height:8),TextField(controller:reason,maxLines:3,decoration:const InputDecoration(hintText:'Masukkan alasan')),
      ])),
      if(!allowed)emptyState('Bukti tidak dapat diperiksa pada kondisi ini.'),
    ],footer:Row(children:[
      Expanded(child:PrimaryButton(reject?'Simpan Penolakan':'Tolak',secondary:true,onTap:allowed?(){if(reject){submit(false);}else{setState(()=>reject=true);}}:null)),
      const SizedBox(width:10),Expanded(child:PrimaryButton('Terima Bukti',onTap:allowed&&!reject?()=>submit(true):null)),
      if(reject)IconButton(onPressed:()=>setState(()=>reject=false),icon:const Icon(Icons.close_rounded),tooltip:'Batalkan penolakan'),
    ]));
  }
}

class AttendancePage extends StatefulWidget{
  final DemoAccount account;final DemoReservation r;
  const AttendancePage({super.key,required this.account,required this.r});
  @override State<AttendancePage> createState()=>_AttendancePageState();
}
class _AttendancePageState extends State<AttendancePage>{
  final id=TextEditingController(),phone=TextEditingController(),reason=TextEditingController();
  bool present=false,absent=false;String cancelCode='Tidak datang';
  DateTime? actual;
  DemoReservation get r=>widget.r;
  @override void dispose(){id.dispose();phone.dispose();reason.dispose();super.dispose();}
  Future<void> pickActual()async{
    final t=await showTimePicker(context:context,initialTime:TimeOfDay.fromDateTime(actual??nowWib),helpText:'Jam hadir aktual pada tanggal jadwal');
    if(t!=null&&mounted)setState(()=>actual=DateTime(r.date.year,r.date.month,r.date.day,t.hour,t.minute));
  }
  Future<void> confirm()async{
    if(!await ask(context,'Tandai hadir?','Pastikan pelanggan benar-benar hadir dengan identitas sesuai.'))return;
    if(!mounted)return;
    final err=await markPresent(widget.account,r,id.text,phone.text,present,actual??nowWib);if(!mounted)return;
    if(err!=null){message(context,err);return;}
    await Navigator.pushReplacement<void,void>(context,MaterialPageRoute(builder:(_)=>SuccessPage(title:'Kehadiran Tercatat',heading:'Pelanggan Hadir',description:'Kehadiran berhasil dikonfirmasi.',r:r)));
  }
  Future<void> cancel()async{
    if(!await ask(context,'Batalkan reservasi?','Status Batal bersifat final. Bukti pembayaran tetap tercatat.'))return;
    if(!mounted)return;
    final err=await cancelAbsent(widget.account,r,reason.text,absent&&!present,cancelCode);if(!mounted)return;
    if(err!=null){message(context,err);return;}
    Navigator.pop(context);
  }
  @override Widget build(BuildContext context){
    if(!isStaff(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Kehadiran hanya dicatat Staff.')]);
    final allowed=r.attendanceOpen;
    final late=nowWib.isAfter(r.start.add(const Duration(minutes:15)));
    return FlowPage(title:'Konfirmasi Hadir',subtitle:'Cek ID reservasi & nomor HP',children:[
      Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const SectionTitle('Verifikasi identitas di kasir'),const SizedBox(height:12),
        FormFieldUI('ID reservasi (RSV-...)',id),FormFieldUI('Nomor HP pelanggan',phone,keyboard:TextInputType.phone),
        CheckboxListTile(contentPadding:EdgeInsets.zero,value:present,onChanged:allowed?(v)=>setState((){present=v??false;if(present)absent=false;}):null,title:const Text('Pelanggan benar-benar hadir')),
        if(present)TextButton.icon(onPressed:allowed?pickActual:null,icon:const Icon(Icons.schedule_rounded),label:Text(actual==null?'Jam hadir: waktu saat ini':'Jam hadir aktual: ${dateTimeLabel(actual!)}')),
      ])),
      reservationInfo(r,admin:true),
      if(!r.attendanceOpen&&r.status=='Dikonfirmasi')BannerUI('Konfirmasi belum tersedia','Mulai ${dateTimeLabel(r.start.subtract(const Duration(hours:2)))}.',icon:Icons.schedule_rounded),
      BannerUI('Catatan kehadiran','Dibuka H-2 jam. Toleransi hingga ${dateTimeLabel(r.start.add(const Duration(minutes:15)))}. Jika pencatatan terlambat, masukkan jam hadir aktual. Jangan membatalkan pelanggan yang hadir tepat waktu.'),
      BannerUI('Waktu WIB',dateTimeLabel(nowWib),icon:Icons.schedule_rounded),
      TextButton(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},child:const Text('Refresh data')),
      if(late&&r.status=='Dikonfirmasi')Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const SectionTitle('Pembatalan karena tidak hadir / terlambat'),
        const SizedBox(height:6),
        CheckboxListTile(contentPadding:EdgeInsets.zero,value:absent,onChanged:(v)=>setState((){absent=v??false;if(absent)present=false;}),title:const Text('Sudah dipastikan terlambat / tidak hadir')),
        const SizedBox(height:8),
        DropdownButtonFormField<String>(value:cancelCode,items:['Tidak datang','Terlambat'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),onChanged:(v)=>setState(()=>cancelCode=v!),decoration:const InputDecoration(labelText:'Jenis pembatalan')),
        const SizedBox(height:12),
        TextField(controller:reason,decoration:const InputDecoration(labelText:'Alasan pembatalan'),maxLines:2),
      ])),
    ],footer:Row(children:[
      Expanded(child:PrimaryButton('Batalkan',secondary:true,onTap:r.status=='Dikonfirmasi'&&late&&absent?cancel:null)),const SizedBox(width:12),
      Expanded(child:PrimaryButton('Tandai Hadir',onTap:allowed&&present?confirm:null)),
    ]));
  }
}
