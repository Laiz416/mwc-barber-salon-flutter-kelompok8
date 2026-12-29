import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import '../models/demo_data.dart';
import '../services/demo_actions.dart';
import 'ui.dart';

class FlowPage extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge, footer, navigation;
  final bool back, embedded;
  final List<Widget> children;
  const FlowPage({super.key,required this.title,this.subtitle,this.badge,this.footer,this.navigation,this.back=true,this.embedded=false,required this.children});
  Widget _content() => Column(children:[
    Header(title,subtitle:subtitle,back:back,trailing:badge),
    Expanded(child:SafeArea(top:false,bottom:!embedded&&navigation==null&&footer==null,child:ListView(
      keyboardDismissBehavior:ScrollViewKeyboardDismissBehavior.onDrag,padding:const EdgeInsets.all(16),children:[
      for(var i=0;i<children.length;i++)...[if(i>0) const SizedBox(height:12),children[i]],
    ]))),
  ]);
  @override
  Widget build(BuildContext context)=>embedded ? _content() : Scaffold(
    body: ScreenBackground(child: _content()),
    bottomNavigationBar: navigation ?? (footer == null ? null : ActionFooter(child:footer!)),
  );
}

const _permissionChannel = MethodChannel('com.mwc.mwc_barber/permissions');

Future<bool> requestMediaAccess() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
  try {
    return await _permissionChannel.invokeMethod<bool>('requestMediaPermission') ?? false;
  } on PlatformException {
    return false;
  }
}

String fileExtension(PlatformFile file) {
  final ext = file.extension?.trim().toLowerCase();
  if (ext != null && ext.isNotEmpty) return ext;
  final dot = file.name.lastIndexOf('.');
  return dot >= 0 && dot + 1 < file.name.length ? file.name.substring(dot + 1).toLowerCase() : '';
}

Future<PlatformFile?> pickImageWithPermission(
  BuildContext context, {
  required int maxBytes,
  required String maxLabel,
  String title = 'Pilih Sumber Gambar',
  Future<void> Function()? onRemove,
}) async {
  final source = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: soft,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink), textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text('Format JPG/PNG • maks. $maxLabel', style: const TextStyle(fontSize: 12, color: muted), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          TapScale(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.pop(ctx, 'gallery'),
              child: Surface(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: const [
                  IconTile(Icons.photo_library_rounded, size: 38),
                  SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Galeri', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: ink)),
                    SizedBox(height: 2),
                    Text('Pilih foto langsung dari galeri perangkat', style: TextStyle(fontSize: 12, color: muted)),
                  ])),
                  Icon(Icons.chevron_right_rounded, color: primary),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TapScale(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.pop(ctx, 'file'),
              child: Surface(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(children: const [
                  IconTile(Icons.folder_open_rounded, colors: [limeLight, lime], iconColor: deep, size: 38),
                  SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('File', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: ink)),
                    SizedBox(height: 2),
                    Text('Pilih gambar JPG/PNG dari manajer file', style: TextStyle(fontSize: 12, color: muted)),
                  ])),
                  Icon(Icons.chevron_right_rounded, color: primary),
                ]),
              ),
            ),
          ),
          if (onRemove != null) ...[
            const SizedBox(height: 10),
            TapScale(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.pop(ctx, 'remove'),
                child: Surface(
                  color: const Color(0xFFFFF5F5),
                  outline: const Color(0xFFF0C8C8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: const [
                    IconTile(Icons.delete_outline_rounded, colors: [Color(0xFFFDE0E0), Color(0xFFF8C6C6)], iconColor: danger, size: 38),
                    SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Hapus Foto Profil', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: danger)),
                      SizedBox(height: 2),
                      Text('Kembalikan ke foto profil default', style: TextStyle(fontSize: 12, color: muted)),
                    ])),
                    Icon(Icons.chevron_right_rounded, color: danger),
                  ]),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          PrimaryButton('Batal', secondary: true, onTap: () => Navigator.pop(ctx)),
        ]),
      ),
    ),
  );
  if (source == null || !context.mounted) return null;
  if (source == 'remove') {
    await onRemove?.call();
    return null;
  }
  final granted = await requestMediaAccess();
  if (!context.mounted) return null;
  if (!granted) {
    message(context, 'Izin akses galeri/penyimpanan diperlukan untuk memilih gambar.');
    return null;
  }
  final result = source == 'gallery'
      ? await FilePicker.platform.pickFiles(type: FileType.image, allowCompression: false, compressionQuality: 0, withData: true)
      : await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['jpg', 'jpeg', 'png'], withData: true);
  if (result == null || !context.mounted) return null;
  final file = result.files.single;
  final ext = fileExtension(file);
  if (file.bytes == null || file.size <= 0 || file.size > maxBytes || !const ['jpg', 'jpeg', 'png'].contains(ext)) {
    message(context, 'Gunakan gambar JPG/PNG maksimal $maxLabel.');
    return null;
  }
  return file;
}

void message(BuildContext context,String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
Future<bool> ask(BuildContext context,String title,String description) =>
  confirmDialog(context,title,description);

Future<T> runWithLoading<T>(
  BuildContext context,
  Future<T> Function() action, {
  String label = 'Memuat data...',
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black38,
    builder: (_) => PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: soft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border, width: 1.5),
              boxShadow: [BoxShadow(color: deep.withOpacity(.18), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, valueColor: AlwaysStoppedAnimation<Color>(primary))),
              const SizedBox(height: 12),
              Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ink)),
            ]),
          ),
        ),
      ),
    ),
  );
  try {
    return await action();
  } finally {
    if (context.mounted) Navigator.of(context, rootNavigator: true).pop();
  }
}

class FormFieldUI extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final bool secret;
  final TextInputType? keyboard;
  const FormFieldUI(this.label,this.controller,{super.key,this.validator,this.secret=false,this.keyboard});
  @override
  State<FormFieldUI> createState() => _FormFieldUIState();
}

class _FormFieldUIState extends State<FormFieldUI> {
  late bool _obscure;
  @override
  void initState() {
    super.initState();
    _obscure = widget.secret;
  }
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(
    controller:widget.controller,validator:widget.validator,obscureText:widget.secret&&_obscure,keyboardType:widget.keyboard,
    decoration:InputDecoration(
      labelText:widget.label,
      suffixIcon:!widget.secret?null:TextButton(
        onPressed:()=>setState(()=>_obscure=!_obscure),
        style:TextButton.styleFrom(foregroundColor:const Color(0xFF24633F),padding:const EdgeInsets.symmetric(horizontal:12)),
        child:Text(_obscure?'Tampilkan':'Sembunyikan',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:11)),
      ),
    ),
  ));
}
String? requiredText(String? v)=>v==null || v.trim().isEmpty?'Wajib diisi':null;
String? passwordCheck(String? v)=>v==null||v.length<6?'Minimal 6 karakter':null;

class BannerUI extends StatelessWidget {
  final String title, text;
  final IconData icon;
  final bool dark;
  const BannerUI(this.title,this.text,{super.key,this.icon=Icons.info_outline_rounded,this.dark=false});
  @override
  Widget build(BuildContext context)=>Surface(dark:dark,child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
    IconTile(icon,colors:dark?const [limeLight,lime]:const [Color(0xFF6DA98B),deep],iconColor:dark?deep:Colors.white),
    const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:TextStyle(fontWeight:FontWeight.w700,color:dark?Colors.white:ink)),
      const SizedBox(height:4),Text(text,style:TextStyle(color:dark?Colors.white70:muted,fontSize:12,height:1.4)),
    ])),
  ]));
}

class ReservationCard extends StatelessWidget {
  final DemoReservation r;
  final bool admin;
  final VoidCallback onTap;
  const ReservationCard(this.r,{super.key,this.admin=false,required this.onTap});
  @override
  Widget build(BuildContext context)=>InkWell(onTap:onTap,borderRadius:BorderRadius.circular(18),child:Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Avatar(admin?r.account.photo:r.worker.photo,size:40),const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('RSV-${r.id} • ${r.item.category.toUpperCase()}',style:const TextStyle(color:muted,fontSize:11,fontWeight:FontWeight.w700)),
        const SizedBox(height:4),
        Text(admin?r.account.name:'${r.item.name} ${r.item.package}',style:const TextStyle(fontWeight:FontWeight.w700,fontSize:14)),
        if(admin)Text('@${r.account.username}',style:const TextStyle(color:muted,fontSize:11)),
        Text(admin?'${r.item.name} ${r.item.package}':r.worker.name,style:const TextStyle(color:muted,fontSize:12)),
      ])),
      const SizedBox(width:6),statusPill(r.status),
    ]),
    const SizedBox(height:10),
    Text(schedule(r),style:const TextStyle(color:muted,fontSize:12)),
    if(r.overdueVerification) const Padding(padding:EdgeInsets.only(top:8),child:Pill('VERIFIKASI TERLAMBAT',foreground:warning,background:Color(0xFFFFEFD6))),
    if(r.status=='Batal') Padding(padding:const EdgeInsets.only(top:8),child:Text(r.cancelReason,style:const TextStyle(color:danger,fontSize:12))),
  ])));
}

Widget reservationInfo(DemoReservation r,{bool admin=false})=>Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  const SectionTitle('Ringkasan Reservasi'),
  DetailLine('ID reservasi','RSV-${r.id}'),
  if(admin)...[DetailLine('Pelanggan',r.account.name),DetailLine('Username',r.account.username),DetailLine('Nomor HP',r.account.phone)],
  DetailLine('Layanan','${r.item.name} ${r.item.package}'),
  DetailLine('Karyawan',r.worker.name),
  if(r.color!=null) DetailLine('Warna',r.color!),
  DetailLine('Jadwal',dateTimeLabel(r.start)),
  DetailLine('Jam selesai slot','${clock(r.minute+r.item.duration)} WIB'),
  DetailLine('Durasi','${r.item.duration} menit'),
  DetailLine('Total',rupiah(r.item.price)),
  DetailLine('Pembayaran',r.proof.isEmpty?'Belum ada bukti':r.proof),
  if(r.overdueVerification) const DetailLine('Verifikasi','Terlambat'),
  if(r.latest?.reviewed!=null)...[
    DetailLine('Diperiksa oleh',admin?r.latest!.reviewer:'Admin Manajerial'),
    DetailLine('Waktu periksa',dateTimeLabel(r.latest!.reviewed!)),
  ],
  if(r.latest?.reason.isNotEmpty==true) DetailLine('Alasan penolakan',r.latest!.reason),
  if(r.originalStart!=null) ...[DetailLine('Jadwal awal',dateTimeLabel(r.originalStart!)),const DetailLine('Jatah reschedule','1/1 terpakai')],
  if(r.completed!=null) ...[
    if(r.actualArrival!=null)DetailLine('Hadir aktual',dateTimeLabel(r.actualArrival!)),
    DetailLine('Kehadiran tercatat',dateTimeLabel(r.completed!)),DetailLine('Dicatat oleh',admin?r.attendanceBy:'Admin Manajerial'),
  ],
  if(r.cancelled!=null)...[DetailLine('Dibatalkan',dateTimeLabel(r.cancelled!)),DetailLine('Alasan',r.cancelReason),DetailLine('Oleh',admin||r.cancelBy=='Sistem'?r.cancelBy:'Admin Manajerial')],
]));

Widget paymentHistory(DemoReservation r)=>Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  const SectionTitle('Riwayat bukti pembayaran'),
  if(r.proofs.isEmpty) emptyState('Belum ada bukti pembayaran.')
  else for(var i=0;i<r.proofs.length;i++) ...[
    if(i>0)const Divider(),
    DetailLine('Bukti ${i+1}',r.proofs[i].status),
    DetailLine('File',r.proofs[i].file.split('/').last),
    ProofPreviewButton(path:r.proofs[i].file),
    DetailLine('Dikirim',dateTimeLabel(r.proofs[i].uploaded)),
    if(r.proofs[i].reviewed!=null) DetailLine('Diperiksa',dateTimeLabel(r.proofs[i].reviewed!)),
    if(r.proofs[i].reason.isNotEmpty) DetailLine('Alasan',r.proofs[i].reason),
  ],
]));

class SuccessPage extends StatelessWidget {
  final String title,heading,description,button;
  final DemoReservation r;
  const SuccessPage({super.key,required this.title,required this.heading,required this.description,required this.r,this.button='Kembali'});
  @override
  Widget build(BuildContext context)=>FlowPage(title:title,badge:statusPill(r.status),children:[
    Surface(child:Column(children:[const Icon(Icons.check_circle_rounded,size:66,color:primary),const SizedBox(height:12),
      Text(heading,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:18),textAlign:TextAlign.center),
      const SizedBox(height:8),Text(description,textAlign:TextAlign.center,style:const TextStyle(color:muted))])),
    reservationInfo(r),
  ],footer:PrimaryButton(button,onTap:()=>Navigator.pop(context)));
}

// Refresh nyata; waktu database tidak dapat dimajukan dari klien.
Future<void> refreshDataUI(BuildContext context) async {
  try{await reloadData();if(context.mounted)message(context,'Data diperbarui.');}
  catch(e){if(context.mounted)message(context,errorText(e));}
}

class ProofPreviewButton extends StatelessWidget {
 final String path;
 const ProofPreviewButton({super.key,required this.path});
 @override Widget build(BuildContext context)=>TextButton.icon(
  onPressed:()async{
    try{final url=await runWithLoading(context,()=>proofUrl(path),label:'Memuat gambar bukti...');if(!context.mounted)return;
      await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
        backgroundColor:soft,
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(24)),
        title:const Text('Bukti pembayaran'),
        content:ConstrainedBox(
          constraints:BoxConstraints(maxWidth:360,maxHeight:MediaQuery.of(ctx).size.height*.52),
          child:Image.network(url,fit:BoxFit.contain,
            loadingBuilder:(context,child,progress)=>progress==null?child:
              const Center(child:CircularProgressIndicator()),
            errorBuilder:(_,__,___)=>const Text('Gambar tidak dapat dimuat.'))),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Tutup'))]));
    }catch(e){if(context.mounted)message(context,errorText(e));}
  },icon:const Icon(Icons.image_outlined),label:const Text('Lihat gambar'));
}
