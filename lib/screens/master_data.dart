import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/demo_data.dart';
import '../services/demo_actions.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';

Future<PlatformFile?> pickMasterPhoto(BuildContext context) =>
  pickImageWithPermission(context,maxBytes:2*1024*1024,maxLabel:'2 MiB',title:'Pilih Foto');

String dayName(int n)=>const ['Senin','Selasa','Rabu','Kamis','Jumat','Sabtu','Minggu'][n-1];
String weeklyLabel(Employee e)=>e.weeklyDaysOff.isEmpty?'Tidak ditetapkan':e.weeklyDaysOff.map(dayName).join(', ');
Future<void> openEmployeeHolidays(BuildContext context,DemoAccount account,Employee e) async {
  await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>EmployeeHolidaysPage(account:account,employee:e)));
}
int? parseTime(String value){
  final m=RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if(m==null)return null;
  final h=int.parse(m.group(1)!),n=int.parse(m.group(2)!);
  return h<24&&n<60?h*60+n:null;
}
String? timeCheck(String? v)=>parseTime(v??'')==null?'Gunakan HH:mm':null;

class MasterPage extends StatefulWidget{
  final DemoAccount account;final int initialTab;final Widget? navigation;final bool embedded;
  const MasterPage({super.key,required this.account,this.initialTab=0,this.navigation,this.embedded=false});
  @override State<MasterPage> createState()=>_MasterPageState();
}
class _MasterPageState extends State<MasterPage>{
  late int tab;
  String query='';
  late List<OpeningHours> draft;
  bool get owner=>isOwner(widget.account);
  @override void initState(){super.initState();tab=widget.initialTab;draft=List.of(openingHours);}
  Future<void> editService(Service? s)async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>ServiceForm(account:widget.account,old:s)));if(mounted)setState((){});
  }
  Future<void> editEmployee(Employee? e)async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>EmployeeForm(account:widget.account,old:e)));if(mounted)setState((){});
  }
  Future<void> removeService(Service s)async{
    if(!await ask(context,'Hapus layanan?','${s.name} • ${s.package}'))return;
    if(!mounted)return;
    final err=await deleteService(widget.account,s);if(!mounted)return;if(err!=null)message(context,err);else setState((){});
  }
  Future<void> removeEmployee(Employee e)async{
    if(!await ask(context,'Hapus karyawan?',e.name))return;
    if(!mounted)return;
    final err=await deleteEmployee(widget.account,e);if(!mounted)return;if(err!=null)message(context,err);else setState((){});
  }
  void detailService(Service s)=>infoDialog(context,title:s.name,badge:Pill(s.active?'Aktif':'Nonaktif'),content:Column(children:[
    MasterPhoto(s.photo,size:84),DetailLine('Kategori',s.category),DetailLine('Paket',s.package),DetailLine('Harga',rupiah(s.price)),DetailLine('Durasi','${s.duration} menit'),DetailLine('Deskripsi',s.description),
  ]));
  void detailEmployee(Employee e)=>infoDialog(context,title:e.name,badge:Pill(e.active?'Aktif':'Nonaktif'),content:Column(children:[
    Avatar(e.photo,size:56),DetailLine('Jenis',e.type),DetailLine('Jabatan',e.job),DetailLine('Jam kerja','${clock(e.start)}–${clock(e.end)} WIB'),DetailLine('Libur rutin',weeklyLabel(e)),
  ]));
  void detailCustomer(DemoAccount a)=>infoDialog(context,title:a.name,content:Column(children:[
    Avatar(accountPhoto(a),size:56),DetailLine('Username',a.username),DetailLine('Nomor HP',a.phone),
    DetailLine('Jumlah reservasi',reservations.where((r)=>r.account.username==a.username).length.toString()),
  ]));
  Widget serviceCard(Service s)=>Surface(child:Column(children:[
    InkWell(onTap:()=>detailService(s),child:Row(children:[
      MasterPhoto(s.photo),const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(s.name,style:const TextStyle(fontWeight:FontWeight.w700)),Text('${s.category} • ${s.package} • ${s.duration} mnt',style:const TextStyle(color:muted,fontSize:12)),
      ])),Pill(s.active?'AKTIF':'NONAKTIF'),
    ])),
    const SizedBox(height:8),
    Row(children:[Expanded(child:Text(rupiah(s.price),style:const TextStyle(fontWeight:FontWeight.w700,fontSize:15))),
      if(owner)...[TextButton(onPressed:()=>editService(s),child:const Text('Edit')),TextButton(onPressed:()=>removeService(s),style:TextButton.styleFrom(foregroundColor:danger),child:const Text('Hapus'))],
    ]),
  ]));
  Widget employeeCard(Employee e)=>Surface(child:Column(children:[
    InkWell(onTap:()=>detailEmployee(e),child:Row(children:[Avatar(e.photo,size:44),const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(e.name,style:const TextStyle(fontWeight:FontWeight.w700)),Text('${e.type} • ${e.job}',style:const TextStyle(color:muted,fontSize:12)),
        Text('${clock(e.start)}–${clock(e.end)} • Libur ${weeklyLabel(e)}',style:const TextStyle(color:muted,fontSize:11)),
      ])),Pill(e.active?'AKTIF':'NONAKTIF')])),
    Align(alignment:Alignment.centerRight,child:Wrap(alignment:WrapAlignment.end,children:[
      TextButton(onPressed:()async{await openEmployeeHolidays(context,widget.account,e);if(mounted)setState((){});},child:const Text('Libur Khusus')),
      if(owner)...[TextButton(onPressed:()=>editEmployee(e),child:const Text('Edit')),TextButton(onPressed:()=>removeEmployee(e),style:TextButton.styleFrom(foregroundColor:danger),child:const Text('Hapus'))],
    ])),
  ]));
  Future<void> pickHours(OpeningHours h,bool start)async{
    final value=start?h.open:h.close;
    final t=await showTimePicker(context:context,initialTime:TimeOfDay(hour:value~/60,minute:value%60));
    if(t==null||!mounted)return;
    final n=t.hour*60+t.minute;
    setState(()=>draft[h.day-1]=OpeningHours(h.day,start?n:h.open,start?h.close:n,h.active));
  }
  Widget hoursCard(OpeningHours h)=>Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(dayName(h.day),style:const TextStyle(fontWeight:FontWeight.w700))),Pill(h.active?'BUKA':'TUTUP'),
      if(owner)Switch(value:h.active,onChanged:(v)=>setState(()=>draft[h.day-1]=OpeningHours(h.day,h.open,h.close,v))),
    ]),
    if(owner)...[const SizedBox(height:8), Row(children:[
      Expanded(child:PrimaryButton(clock(h.open),secondary:true,onTap:()=>pickHours(h,true))),const SizedBox(width:12),
      Expanded(child:PrimaryButton(clock(h.close),secondary:true,onTap:()=>pickHours(h,false))),
    ])]else DetailLine('Jam operasional','${clock(h.open)}–${clock(h.close)} WIB'),
  ]));
  Future<void> editHoliday(SpecialHoliday? h)async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>HolidayForm(account:widget.account,old:h)));
    if(mounted)setState((){});
  }
  Future<void> removeHoliday(SpecialHoliday h)async{
    if(!await ask(context,'Hapus hari libur?', '${h.reason} • ${h.period}. Jam operasional biasa kembali berlaku.'))return;
    if(!mounted)return;
    final err=await deleteHoliday(widget.account,h);
    if(mounted){message(context,err??'Hari libur dihapus.');setState((){});}
  }
  Widget holidayCard(SpecialHoliday h)=>Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[const Icon(Icons.event_busy_rounded,color:primary),const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(h.reason,style:const TextStyle(fontWeight:FontWeight.w700)),Text(h.period,style:const TextStyle(color:muted,fontSize:12)),
      ])),
      Pill(wibDate(h.end).isBefore(wibDate(nowWib))?'LEWAT':h.covers(nowWib)?'LIBUR':'MENDATANG'),
    ]),
    if(owner)Row(mainAxisAlignment:MainAxisAlignment.end,children:[
      TextButton(onPressed:()=>editHoliday(h),child:const Text('Edit')),
      TextButton(onPressed:()=>removeHoliday(h),style:TextButton.styleFrom(foregroundColor:danger),child:const Text('Hapus')),
    ]),
  ]));
  @override Widget build(BuildContext context){
    if(!isAdmin(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Data master hanya untuk Admin.')]);
    final q=query.trim().toLowerCase();
    final customers=accounts.where((a)=>a.role==AccountRole.customer&&(a.name.toLowerCase().contains(q)||a.username.toLowerCase().contains(q)||a.phone.contains(q))).toList();
    final titles=['Layanan','Karyawan','Jam Operasional','Pelanggan'];
    // Aksi simpan / tambah ada dalam daftar sehingga navigasi bawah tetap tersedia.
    return FlowPage(title:owner?(tab==3?'Pelanggan':'Kelola ${titles[tab]}'):'Data Master',
      back:!widget.embedded&&widget.navigation==null,navigation:widget.navigation,embedded:widget.embedded,children:[
      Row(children:[for(var i=0;i<4;i++)... [if(i>0)const SizedBox(width:5),Expanded(child:ChoiceChipUI(['Layanan','Karyawan','Jam Buka','Pelanggan'][i],selected:tab==i,onTap:()=>setState((){tab=i;query='';draft=List.of(openingHours);})))]]),
      if(tab==0)...[
        if(owner)PrimaryButton('+ Tambah Layanan Baru',onTap:()=>editService(null)),
        if(services.isEmpty)Surface(child:emptyState('Belum ada layanan.')),
        for(final s in services)serviceCard(s),
      ]else if(tab==1)...[
        if(owner)PrimaryButton('+ Tambah Karyawan',onTap:()=>editEmployee(null)),
        if(employees.isEmpty)Surface(child:emptyState('Belum ada karyawan.')),
        for(final e in employees)employeeCard(e),
      ]else if(tab==2)...[
        if(owner)PrimaryButton('Simpan Jam Operasional',onTap:()async{
          final err=await saveHours(widget.account,draft);if(!mounted)return;message(context,err??'Jam operasional tersimpan.');if(err==null)setState(()=>draft=List.of(openingHours));
        }),
        for(final h in owner?draft:openingHours)hoursCard(h),
        if(owner)const BannerUI('Ketentuan jam operasional','Jam tutup harus sesudah jam buka dan tidak boleh mengganggu reservasi aktif.'),
        const SectionTitle('Hari Libur Khusus'),
        if(owner)PrimaryButton('+ Tambah Hari Libur',onTap:()=>editHoliday(null)),
        if(specialHolidays.isEmpty)Surface(child:emptyState('Belum ada hari libur khusus.')),
        for(final h in specialHolidays)holidayCard(h),
        if(owner)const BannerUI('Ketentuan','Berlaku untuk seluruh layanan Salon dan Barbershop. Periode yang memiliki reservasi aktif tidak dapat dijadikan libur.'),
      ]else...[
        TextField(onChanged:(v)=>setState(()=>query=v),decoration:const InputDecoration(prefixIcon:Icon(Icons.search_rounded),hintText:'Cari nama / username / HP')),
        if(customers.isEmpty)Surface(child:emptyState('Pelanggan tidak ditemukan.')),
        for(final a in customers)InkWell(onTap:()=>detailCustomer(a),child:Surface(child:Row(children:[
          Avatar(a.photo,size:44),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(a.name,style:const TextStyle(fontWeight:FontWeight.w700)),
            Text('@${a.username}',style:const TextStyle(color:muted,fontSize:12)),Text(a.phone,style:const TextStyle(color:muted,fontSize:12)),
          ])),const Icon(Icons.chevron_right_rounded),
        ]))),
      ],
    ]);
  }
}

class ServiceForm extends StatefulWidget{
  final DemoAccount account;final Service? old;
  const ServiceForm({super.key,required this.account,this.old});
  @override State<ServiceForm> createState()=>_ServiceFormState();
}
class _ServiceFormState extends State<ServiceForm>{
  final keyForm=GlobalKey<FormState>();
  final name=TextEditingController(),price=TextEditingController(),duration=TextEditingController(),description=TextEditingController();
  String category='Salon',package='Biasa';bool active=true,busy=false;
  PlatformFile? photoFile;
  @override void initState(){super.initState();final s=widget.old;if(s!=null){name.text=s.name;price.text=s.price.toString();duration.text=s.duration.toString();description.text=s.description;category=s.category;package=s.package;active=s.active;}}
  @override void dispose(){name.dispose();price.dispose();duration.dispose();description.dispose();super.dispose();}
  Future<void> save()async{
    if(busy||!keyForm.currentState!.validate())return;
    setState(()=>busy=true);
    final id=widget.old?.id??services.fold<int>(0,(n,s)=>s.id>n?s.id:n)+1;
    String photo=widget.old?.photo??(category=='Salon'?'salon':'barbershop');
    try{if(photoFile!=null)photo=await uploadMasterPhoto(widget.account,'layanan',photoFile!.bytes!,fileExtension(photoFile!));}
    catch(e){if(mounted){setState(()=>busy=false);message(context,errorText(e));}return;}
    final next=Service(id,name.text.trim(),name.text.trim(),category,package,int.parse(price.text.trim()),int.parse(duration.text.trim()),description.text.trim(),active:active,photo:photo);
    final err=await saveService(widget.account,next,widget.old);if(!mounted)return;
    if(err!=null){setState(()=>busy=false);message(context,err);return;}Navigator.pop(context);
  }
  @override Widget build(BuildContext context){
    if(!isOwner(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Khusus Pemilik.')]);
    return FlowPage(title:widget.old==null?'Tambah Layanan':'Edit Layanan',children:[
      Surface(child:Form(key:keyForm,child:Column(children:[
        if(photoFile?.bytes!=null)Image.memory(photoFile!.bytes!,width:96,height:96,fit:BoxFit.cover)else MasterPhoto(widget.old?.photo??'salon',size:96),
        TextButton.icon(onPressed:busy?null:()async{try{final f=await pickMasterPhoto(context);if(f!=null&&mounted)setState(()=>photoFile=f);}catch(e){if(mounted)message(context,errorText(e));}},icon:const Icon(Icons.image_outlined),label:const Text('Pilih / ganti foto layanan')),
        const SizedBox(height:8),
        FormFieldUI('Nama layanan',name,validator:requiredText),
        DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Kategori'),items:['Salon','Barbershop'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>category=v!)),
        const SizedBox(height:12),
        DropdownButtonFormField<String>(value:package,decoration:const InputDecoration(labelText:'Paket'),items:['Biasa','Premium'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>package=v!)),
        const SizedBox(height:12),
        FormFieldUI('Harga (Rp)',price,keyboard:TextInputType.number,validator:(v)=>(int.tryParse(v?.trim()??'')??-1)>=0?null:'Harga harus angka nonnegatif'),
        FormFieldUI('Durasi slot (menit)',duration,keyboard:TextInputType.number,validator:(v)=>((int.tryParse(v?.trim()??'')??0)>15 && (int.tryParse(v?.trim()??'')??0)<1440)?null:'Durasi harus 16–1439 menit'),
        FormFieldUI('Deskripsi',description),
        SwitchListTile(contentPadding:EdgeInsets.zero,value:active,onChanged:(v)=>setState(()=>active=v),title:const Text('Layanan aktif')),
      ]))),
    ],footer:PrimaryButton(busy?'Menyimpan...':'Simpan Layanan',onTap:busy?null:save));
  }
}

class EmployeeForm extends StatefulWidget{
  final DemoAccount account;final Employee? old;
  const EmployeeForm({super.key,required this.account,this.old});
  @override State<EmployeeForm> createState()=>_EmployeeFormState();
}
class _EmployeeFormState extends State<EmployeeForm>{
  final form=GlobalKey<FormState>();
  final name=TextEditingController(),job=TextEditingController(),start=TextEditingController(text:'09:00'),end=TextEditingController(text:'19:00');
  String type='Stylist';final Set<int> offDays={};bool active=true,busy=false;
  PlatformFile? photoFile;
  @override void initState(){super.initState();final e=widget.old;if(e!=null){name.text=e.name;job.text=e.job;start.text=clock(e.start);end.text=clock(e.end);type=e.type;offDays.addAll(e.weeklyDaysOff);active=e.active;}}
  @override void dispose(){name.dispose();job.dispose();start.dispose();end.dispose();super.dispose();}
  Future<void> save()async{
    if(busy||!form.currentState!.validate())return;
    setState(()=>busy=true);
    final id=widget.old?.id??employees.fold<int>(0,(n,e)=>e.id>n?e.id:n)+1;
    String photo=widget.old?.photo??'person';
    try{if(photoFile!=null)photo=await uploadMasterPhoto(widget.account,'karyawan',photoFile!.bytes!,fileExtension(photoFile!));}
    catch(e){if(mounted){setState(()=>busy=false);message(context,errorText(e));}return;}
    final e=Employee(id,name.text.trim(),type,job.text.trim(),photo,parseTime(start.text)!,parseTime(end.text)!,offDays.isEmpty?0:offDays.first,active:active,daysOff:offDays.toList()..sort());
    final err=await saveEmployee(widget.account,e,widget.old);if(!mounted)return;
    if(err!=null){setState(()=>busy=false);message(context,err);return;}Navigator.pop(context);
  }
  @override Widget build(BuildContext context){
    if(!isOwner(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Khusus Pemilik.')]);
    return FlowPage(title:widget.old==null?'Tambah Karyawan':'Edit Karyawan',children:[
      Surface(child:Form(key:form,child:Column(children:[
        if(photoFile?.bytes!=null)Image.memory(photoFile!.bytes!,width:96,height:96,fit:BoxFit.cover)else Avatar(widget.old?.photo??'person',size:96),
        TextButton.icon(onPressed:busy?null:()async{try{final f=await pickMasterPhoto(context);if(f!=null&&mounted)setState(()=>photoFile=f);}catch(e){if(mounted)message(context,errorText(e));}},icon:const Icon(Icons.image_outlined),label:const Text('Pilih / ganti foto karyawan')),
        const SizedBox(height:8),
        FormFieldUI('Nama karyawan',name,validator:requiredText),
        DropdownButtonFormField<String>(value:type,decoration:const InputDecoration(labelText:'Jenis karyawan'),items:['Stylist','Barber'].map((s)=>DropdownMenuItem(value:s,child:Text(s))).toList(),onChanged:(v)=>setState(()=>type=v!)),
        const SizedBox(height:12),
        FormFieldUI('Jabatan / deskripsi',job),
        FormFieldUI('Jam mulai (HH:mm)',start,validator:timeCheck),
        FormFieldUI('Jam selesai (HH:mm)',end,validator:timeCheck),
        const Align(alignment:Alignment.centerLeft,child:SectionTitle('Hari Libur Rutin')),
        const SizedBox(height:8),
        Wrap(spacing:6,runSpacing:6,children:[for(var d=1;d<=7;d++) FilterChip(label:Text(dayName(d)),selected:offDays.contains(d),selectedColor:limeLight,checkmarkColor:deep,onSelected:busy?null:(v)=>setState((){if(v){offDays.add(d);}else{offDays.remove(d);}}))]),
        const SizedBox(height:6),
        Text(offDays.isEmpty?'Tidak ada libur rutin yang ditetapkan.':'${offDays.length} hari dipilih. Dapat dikosongkan.',style:const TextStyle(color:muted,fontSize:12)),
        SwitchListTile(contentPadding:EdgeInsets.zero,value:active,onChanged:(v)=>setState(()=>active=v),title:const Text('Karyawan aktif')),
      ]))),
      const SectionTitle('Libur Khusus Karyawan'),
      if(widget.old==null)const BannerUI('Simpan karyawan dahulu','Setelah tersimpan, kelola periode libur berdasarkan tanggal.')
      else ...[PrimaryButton('Kelola Libur Khusus',secondary:true,onTap:busy?null:()async{await openEmployeeHolidays(context,widget.account,widget.old!);if(mounted)setState((){});}),
        const BannerUI('Periode libur','Libur khusus disimpan terpisah dari perubahan data karyawan.')],
    ],footer:PrimaryButton(busy?'Menyimpan...':'Simpan Karyawan',onTap:busy?null:save));
  }
}

class EmployeeHolidaysPage extends StatefulWidget{
  final DemoAccount account;final Employee employee;
  const EmployeeHolidaysPage({super.key,required this.account,required this.employee});
  @override State<EmployeeHolidaysPage> createState()=>_EmployeeHolidaysPageState();
}
class _EmployeeHolidaysPageState extends State<EmployeeHolidaysPage>{
  Future<void> edit(EmployeeHoliday? h)async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>HolidayForm(account:widget.account,old:h,employee:widget.employee)));
    if(mounted)setState((){});
  }
  Future<void> remove(EmployeeHoliday h)async{
    if(!await ask(context,'Hapus libur khusus?',h.period))return;
    if(!mounted)return;
    final err=await deleteEmployeeHoliday(widget.account,h);
    if(mounted){message(context,err??'Libur khusus dihapus.');setState((){});}
  }
  @override Widget build(BuildContext context){
    if(!isAdmin(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Hanya untuk Admin.')]);
    final owner=isOwner(widget.account);
    final items=employeeHolidays.where((h)=>h.employeeId==widget.employee.id).toList();
    return FlowPage(title:'Libur Khusus Karyawan',subtitle:widget.employee.name,children:[
      Surface(child:DetailLine('Libur rutin',weeklyLabel(firstOrNone(employees.where((e)=>e.id==widget.employee.id))??widget.employee))),
      if(owner)PrimaryButton('+ Tambah Libur Khusus',onTap:()=>edit(null)),
      if(items.isEmpty)Surface(child:emptyState('Belum ada libur khusus.')),
      for(final h in items)Surface(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const Icon(Icons.event_busy_rounded,color:primary),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(h.reason,style:const TextStyle(fontWeight:FontWeight.w700)),Text(h.period,style:const TextStyle(color:muted,fontSize:12))])),Pill(wibDate(h.end).isBefore(wibDate(nowWib))?'LEWAT':h.covers(nowWib)?'LIBUR':'MENDATANG')]),
        if(owner)Row(mainAxisAlignment:MainAxisAlignment.end,children:[TextButton(onPressed:()=>edit(h),child:const Text('Edit')),TextButton(onPressed:()=>remove(h),style:TextButton.styleFrom(foregroundColor:danger),child:const Text('Hapus'))]),
      ])),
      if(owner)const BannerUI('Ketentuan','Hanya berlaku untuk karyawan ini. Tidak boleh mengganggu reservasi aktif.'),
    ]);
  }
}

class HolidayForm extends StatefulWidget{
  final DemoAccount account;
  final SpecialHoliday? old;
  final Employee? employee;
  const HolidayForm({super.key,required this.account,this.old,this.employee});
  @override State<HolidayForm> createState()=>_HolidayFormState();
}
class _HolidayFormState extends State<HolidayForm>{
  final form=GlobalKey<FormState>();
  final reason=TextEditingController();
  late DateTime start,end;
  bool busy=false;
  DateTime get today=>DateTime(nowWib.year,nowWib.month,nowWib.day);
  DateTime localDate(DateTime d)=>DateTime(d.year,d.month,d.day);
  @override void initState(){
    super.initState(); start=localDate(widget.old?.start??today);end=localDate(widget.old?.end??today);reason.text=widget.old?.reason??'';
  }
  @override void dispose(){reason.dispose();super.dispose();}
  Future<void> pick(bool first)async{
    final min=first?(start.isBefore(today)?start:today):start;
    final last=today.add(const Duration(days:365));
    final max=end.isAfter(last)?end:last;
    final selected=await showDatePicker(context:context,initialDate:first?start:end,firstDate:min,lastDate:max,currentDate:today);
    if(selected==null||!mounted)return;
    setState((){if(first){start=selected;if(end.isBefore(start))end=start;}else{end=selected;}});
  }
  Future<void> save()async{
    if(busy||!form.currentState!.validate())return;
    if(end.isBefore(start)){message(context,'Tanggal selesai tidak boleh sebelum tanggal mulai.');return;}
    setState(()=>busy=true);
    final h=SpecialHoliday(widget.old?.id??0,start,end,reason.text.trim());
    final err=widget.employee==null?await saveHoliday(widget.account,h):await saveEmployeeHoliday(widget.account,widget.employee!.id,h);
    if(!mounted)return;
    if(err!=null){setState(()=>busy=false);message(context,err);return;}
    Navigator.pop(context);
  }
  @override Widget build(BuildContext context){
    if(!isOwner(widget.account))return FlowPage(title:'Akses Terbatas',children:[emptyState('Khusus Pemilik.')]);
    return FlowPage(title:widget.employee==null?(widget.old==null?'Tambah Hari Libur':'Edit Hari Libur'):(widget.old==null?'Tambah Libur Khusus':'Edit Libur Khusus'),subtitle:widget.employee?.name,children:[
      Surface(child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        FormFieldUI('Alasan libur',reason,validator:(v)=>v==null||v.trim().isEmpty||v.trim().length>150?'Isi alasan (maksimal 150 karakter).':null),
        const SectionTitle('Tanggal mulai'),const SizedBox(height:8),
        PrimaryButton(fullDate(start),secondary:true,onTap:busy?null:()=>pick(true)),
        const SizedBox(height:12),const SectionTitle('Tanggal selesai'),const SizedBox(height:8),
        PrimaryButton(fullDate(end),secondary:true,onTap:busy?null:()=>pick(false)),
      ]))),
      if(widget.employee==null)const BannerUI('Seluruh layanan tutup','Tanggal mulai dan selesai termasuk hari libur. Reservasi aktif tidak dibatalkan otomatis.')
      else const BannerUI('Libur karyawan','Tanggal mulai dan selesai termasuk hari libur. Reservasi aktif tidak dibatalkan otomatis.'),
    ],footer:PrimaryButton(busy?'Menyimpan...':'Simpan Hari Libur',onTap:busy?null:save));
  }
}
