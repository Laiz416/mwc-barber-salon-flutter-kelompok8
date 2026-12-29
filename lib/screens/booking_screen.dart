import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';
import '../services/demo_actions.dart';

class BookingScreen extends StatefulWidget {
  final String category;
  final DemoAccount account;
  const BookingScreen({super.key, required this.category, required this.account});
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  String? serviceName;
  Service? service;
  Employee? employee;
  String? color;
  DateTime? date;
  int? minute;
  bool loadingSlots=false;
  bool get salon => widget.category == 'Salon';
  bool get coloring => salon && serviceName == 'Hair Coloring';
  List<Service> get master => activeServices(widget.category);
  List<Employee> get people => employees.where((e) =>
    e.active && e.type == (salon ? 'Stylist' : 'Barber')).toList();
  bool get canPickEmployee => !loadingSlots && service != null && (salon || date != null);
  bool get canPickDate => !loadingSlots && service != null && (!salon || (employee != null && (!coloring || color != null)));
  bool get canPickTime => !loadingSlots && service != null && employee != null && date != null && (!coloring || color != null);
  bool get complete => canPickTime && minute != null && available(minute!);

  @override
  void initState(){
    super.initState();
    if(master.isNotEmpty)serviceName=master.first.name;
  }

  // K03: hanya pilihan yang bergantung pada perubahan sebelumnya yang direset.
  void pickService(String name) {
    if (name == serviceName) return;
    setState(() {
      serviceName = name;
      service = null; employee = null; color = null; date = null; minute = null;
    });
  }
  void pickPackage(Service s) {
    if (service?.id == s.id) return;
    setState(() {
      service = s; employee = null; color = null; date = null; minute = null;
    });
  }
  void pickEmployee(Employee e) {
    if (employee?.id == e.id) return;
    setState(() {
      employee = e;
      if (salon) date = null;
      minute = null;
    });
  }
  void pickColor(String value) {
    if (color == value) return;
    setState(() { color = value; date = null; minute = null; });
  }
  Future<void> pickDate(DateTime d) async {
    if(loadingSlots)return;
    setState(() { date = d; if (!salon) employee = null; minute = null; loadingSlots=true; });
    try{
      final selectedPeople=salon && employee!=null?[employee!]:people;
      for(final e in selectedPeople){occupiedSlots.remove(slotKey(e.id,d));}
      await loadHolidays();
      if(holidayOn(d)!=null)return;
      for(final e in selectedPeople){await loadSlots(e.id,d);}
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>loadingSlots=false);}
  }

  bool available(int m) => canPickTime && slotAvailable(service!, employee!, date!, m);
  bool hasSlot(Employee e, DateTime d) => service != null &&
    List.generate(96, (i) => i * 15).any((m) => slotAvailable(service!, e, d, m));

  Widget rowChoices<T>(List<T> values, Widget Function(T) buildItem) => Row(children: [
    for (int i = 0; i < values.length; i++) ...[
      if (i != 0) const SizedBox(width: 8),
      Expanded(child: buildItem(values[i])),
    ],
  ]);

  // Dua kartu satu baris, tinggi mengikuti isi kartu terpanjang.
  Widget cardRows<T>(List<T> items, Widget Function(T) buildItem) {
    if (items.isEmpty) return Surface(child: emptyState('Belum ada pilihan tersedia.'));
    return Column(children: [
      for (int i = 0; i < items.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 12),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: buildItem(items[i])), const SizedBox(width: 12),
          Expanded(child: i + 1 < items.length ? buildItem(items[i + 1]) : const SizedBox.shrink()),
        ])),
      ],
    ]);
  }

  Widget serviceChoices() {
    final names = master.map((s) => s.name).toSet().toList();
    const icons = <String, IconData>{
      'Hair Coloring': Icons.color_lens_rounded, 'Creambath': Icons.spa_rounded,
      'Hair Spa': Icons.water_drop_rounded, 'Hair Mask': Icons.face_retouching_natural_rounded,
      'Smoothing': Icons.auto_fix_high_rounded, 'Keratin Treatment': Icons.auto_awesome_rounded,
    };
    return cardRows<String>(names, (name) {
      final selected = name == serviceName;
      return SelectableCard(selected: selected, onTap: () => pickService(name), child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: Row(children: [
        Icon(icons[name] ?? Icons.content_cut_rounded, color: selected ? lime : primary, size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text(name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
          color: selected ? Colors.white : ink))),
        Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 16, color: selected ? lime : muted),
      ])));
    });
  }

  Widget packageCard(Service s) {
    final selected = service?.id == s.id;
    return SelectableCard(selected: selected, onTap: () => pickPackage(s), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          MasterPhoto(s.photo,size:40),
          const Spacer(),
          Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: selected ? lime : muted, size: 20),
        ]),
        const SizedBox(height: 12),
        Text(s.package, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: selected ? Colors.white : ink)),
        const SizedBox(height: 4),
        Text(rupiah(s.price), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: selected ? lime : primary)),
        const SizedBox(height: 4),
        Text('${s.duration} menit', style: TextStyle(fontSize: 12, color: selected ? Colors.white70 : muted)),
        const SizedBox(height: 8),
        ConstrainedBox(constraints: const BoxConstraints(minHeight: 32),
          child: Text(s.category == 'Barbershop' ? s.description.replaceAll(' + ', '\n') : s.description, style: TextStyle(fontSize: 11, height: 1.3,
            color: selected ? Colors.white70 : muted))),
        if(s.name == 'Haircut & Grooming' && s.package == 'Premium') Padding(padding: const EdgeInsets.only(top:6), child:Text('Fade sesuai pilihan. Beard grooming opsional; harga tetap.', style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : muted))),
      ],
    ));
  }

  Widget employeeCard(Employee e) {
    final selected = employee?.id == e.id;
    final enabled = canPickEmployee && (salon || hasSlot(e, date!));
    return SelectableCard(selected: selected, enabled: enabled, onTap: () => pickEmployee(e), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Avatar(e.photo, size: 42, highlighted: selected),
          const Spacer(),
          Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            color: selected ? lime : muted, size: 20),
        ]),
        const SizedBox(height: 8),
        Text(e.name, style: TextStyle(color: selected ? Colors.white : ink, fontWeight: FontWeight.w700, fontSize: 13)),
        const SizedBox(height: 4),
        Text(e.job, style: TextStyle(color: selected ? Colors.white70 : muted, fontSize: 11)),
        if (!salon) ConstrainedBox(constraints: const BoxConstraints(minHeight: 18), child: !enabled && canPickEmployee
          ? Text(date != null && employeeDayOff(e,date!) ? 'Libur pada tanggal ini' : 'Tidak tersedia', style: const TextStyle(color: muted, fontSize: 11))
          : const SizedBox.shrink()),
      ],
    ));
  }

  Widget helper(String message) => Padding(padding: const EdgeInsets.only(top: 8),
    child: Text(message, style: const TextStyle(color: muted, fontSize: 12)));

  Widget dates() {
    final options = List.generate(4, (i) => DateTime(nowWib.year, nowWib.month, nowWib.day + i));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      rowChoices<DateTime>(options, (d) => ChoiceChipUI(dateShort(d), selected: date != null && sameDay(date!, d),
        enabled: canPickDate, onTap: () => pickDate(d))),
      if (date != null && !options.any((d) => sameDay(date!, d))) helper('Dipilih: ' + dateLabel(date!)),
      if(date!=null&&holidayOn(date!)!=null)Padding(
        padding: const EdgeInsets.only(top: 10),
        child: BannerUI('Jadwal tidak tersedia',holidayMessage(holidayOn(date!)!),icon:Icons.event_busy_rounded),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Align(
          alignment: Alignment.centerRight,
          child: PillActionButton(
            onTap: !canPickDate ? null : () async {
              final picked = await showDatePicker(context: context, currentDate: nowWib,
                initialDate: date ?? options.first,
                firstDate: DateTime(nowWib.year, nowWib.month, nowWib.day),
                lastDate: nowWib.add(const Duration(days: 365)));
              if (picked != null && mounted) pickDate(picked);
            },
            icon: Icons.calendar_today_rounded,
            label: 'Tanggal lain',
          ),
        ),
      ),
    ]);
  }

  Widget times() {
    final quick = [600, 780, 900, 1020];
    final valid = canPickTime ? List.generate(96, (i) => i * 15).where(available).toList() : <int>[];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      rowChoices<int>(quick, (m) => ChoiceChipUI(clock(m), selected: minute == m, enabled: available(m),
        onTap: () => setState(() => minute = m))),
      if (minute != null && !quick.contains(minute)) helper('Jam dipilih: ' + clock(minute!)),
      if (loadingSlots) helper('Memuat jadwal tersedia...')
      else if(date!=null&&holidayOn(date!)!=null)helper('Tidak ada jam tersedia karena hari libur khusus.')
      else if (date!=null&&employee!=null&&employeeDayOff(employee!,date!)) helper('Karyawan tidak tersedia pada tanggal tersebut. Pilih tanggal atau karyawan lain.')
      else if (!canPickTime) helper('Lengkapi pilihan sebelumnya.')
      else if (valid.isEmpty) helper('Tidak ada slot tersedia. Booking ditutup tepat 2 jam sebelum jadwal. Pilih tanggal atau karyawan lain.'),
      Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Align(
          alignment: Alignment.centerRight,
          child: PillActionButton(
            onTap: valid.isEmpty ? null : () => showModalBottomSheet<void>(context: context, builder: (sheetContext) {
              return SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: Column(
                mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const SectionTitle('Jam tersedia'), const SizedBox(height: 12),
                  Flexible(child: SingleChildScrollView(child: Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final m in valid) SizedBox(width: 76, child: ChoiceChipUI(clock(m), selected: minute == m,
                      onTap: () { setState(() => minute = m); Navigator.pop(sheetContext); })),
                  ]))),
                ],
              )));
            }),
            icon: Icons.schedule_rounded,
            label: 'Jam lain (15 menit)',
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final options = master.where((s) => s.name == serviceName).toList()
      ..sort((a,b)=>(a.package=='Biasa'?0:1).compareTo(b.package=='Biasa'?0:1));
    return Scaffold(
      body: ScreenBackground(child: Column(children: [
        Header('Booking ${widget.category}', back: true,
          trailing: const Pill('TUTUP H-2 JAM', foreground: warning, background: Color(0xFFFFE8C3))),
        Expanded(child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
          if (salon || master.map((s)=>s.name).toSet().length>1) ...[
            const SectionTitle('Pilih Layanan'), const SizedBox(height: 8),
            serviceChoices(), const SizedBox(height: 16),
          ],
          if (!salon && master.map((s)=>s.name).toSet().length<=1) ...[
            Text(serviceName ?? 'Belum ada layanan aktif', style: const TextStyle(color: muted, fontSize: 13)),
            const SizedBox(height: 12),
          ],
          const SectionTitle('Pilih Paket'), const SizedBox(height: 8),
          cardRows<Service>(options, packageCard), const SizedBox(height: 16),
          if (!salon) ...[const SectionTitle('Pilih Tanggal'), const SizedBox(height: 8), dates(), const SizedBox(height: 14)],
          SectionTitle(salon ? 'Pilih Stylist' : 'Pilih Barber'), const SizedBox(height: 8),
          cardRows<Employee>(people, employeeCard),
          if (!canPickEmployee) helper(salon ? 'Pilih paket terlebih dahulu.' : 'Pilih paket dan tanggal terlebih dahulu.'),
          if (salon && coloring) ...[
            const SizedBox(height: 16), const SectionTitle('Pilih Warna'), const SizedBox(height: 8),
            rowChoices<String>(['Ash Brown', 'Caramel', 'Natural Black'], (c) => ChoiceChipUI(c,
              selected: color == c, selectedColor: const Color(0xFFF3AE8A), enabled: employee != null,
              onTap: () => pickColor(c))),
          ],
          const SizedBox(height: 16),
          SectionTitle(salon ? 'Tanggal & Jam' : 'Pilih Jam'), const SizedBox(height: 8),
          if (salon) ...[dates(), const SizedBox(height: 14)],
          times(), const SizedBox(height: 12),
          if (service != null) Text('Durasi total ${service!.duration} menit',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: muted)),
        ])),
      ])),
      bottomNavigationBar: ActionFooter(child: Row(children: [
        Expanded(flex: 4, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          const Text('Total', style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w700)),
          Text(rupiah(service?.price ?? 0), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ])),
        const SizedBox(width: 12),
        Expanded(flex: 5, child: PrimaryButton('Lihat Ringkasan', onTap: complete ? () async {
          final saved = await Navigator.push<DemoReservation>(context, MaterialPageRoute(builder: (_) =>
            BookingSummary(account:widget.account,service: service!, employee: employee!, color: coloring ? color : null, date: date!, minute: minute!)));
          if(saved!=null && mounted) Navigator.pop(context,saved);
          } : null)),
      ])),
    );
  }
}

class BookingSummary extends StatelessWidget {
  final DemoAccount account;
  final Service service;
  final Employee employee;
  final String? color;
  final DateTime date;
  final int minute;
  const BookingSummary({super.key, required this.account, required this.service, required this.employee, this.color, required this.date, required this.minute});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: ScreenBackground(child: Column(children: [
      Header('Ringkasan Reservasi', subtitle: 'Periksa detail pesanan', back: true,
        trailing: Pill(service.category.toUpperCase(), foreground: warning, background: const Color(0xFFFFE8C3))),
      Expanded(child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
        Surface(dark: true, child: Row(children: [
          Avatar(employee.photo, size: 46, highlighted: true), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${service.name} ${service.package}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
            Text(employee.name + (color == null ? '' : ' • ' + color!), style: const TextStyle(color: Color(0xFFBDD0C2), fontSize: 12)),
            Text('${fullDate(date)} • ${clock(minute)}–${clock(minute + service.duration)} WIB',
              style: const TextStyle(color: lime, fontWeight: FontWeight.w700, fontSize: 12)),
          ])),
        ])), const SizedBox(height: 16),
        Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SectionTitle('Detail Pesanan'),
          DetailLine('Layanan', service.name), const Divider(height: 1),
          DetailLine('Paket', service.package), const Divider(height: 1),
          if (color != null) ...[DetailLine('Warna', color!), const Divider(height: 1)],
          DetailLine('Durasi slot', '${service.duration} menit'), const Divider(height: 1),
          DetailLine('TOTAL BAYAR', rupiah(service.price)),
        ])), const SizedBox(height: 16),
        const Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle('Aturan Ringkas'), SizedBox(height: 8),
          DetailLine('Bayar dalam 15 menit', 'Slot dikunci setelah simpan'),
          DetailLine('Ubah jadwal 1×', 'Maksimal H-1 jam'),
          DetailLine('Toleransi kedatangan', '15 menit'),
        ])),
      ])),
    ])),
    bottomNavigationBar: ActionFooter(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        const Expanded(child: Text('Total bayar', style: TextStyle(color: muted, fontSize: 12))),
        Text(rupiah(service.price), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: PrimaryButton('Ubah Jadwal', secondary: true, onTap: () => Navigator.pop(context))),
        const SizedBox(width: 12),
        Expanded(child: BookingSubmit(account:account,service:service,employee:employee,date:date,minute:minute,color:color)),
      ]),
    ])),
  );
}

class BookingSubmit extends StatefulWidget {
 final DemoAccount account;final Service service;final Employee employee;final DateTime date;final int minute;final String? color;
 const BookingSubmit({super.key,required this.account,required this.service,required this.employee,required this.date,required this.minute,this.color});
 @override State<BookingSubmit> createState()=>_BookingSubmitState();
}
class _BookingSubmitState extends State<BookingSubmit>{
 bool busy=false;
 Future<void> save()async{
  if(busy)return;
  setState(()=>busy=true);
  try{final r=await createReservation(widget.account,widget.service,widget.employee,widget.date,widget.minute,widget.color);if(mounted)Navigator.pop(context,r);}
  catch(e){if(mounted)message(context,errorText(e));}
  finally{if(mounted)setState(()=>busy=false);}
 }
 @override Widget build(BuildContext context)=>PrimaryButton(busy?'Menyimpan...':'Konfirmasi & Bayar',onTap:busy?null:save);
}
