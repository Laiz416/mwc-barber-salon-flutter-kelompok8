import 'dart:async';
import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';
import '../services/demo_actions.dart';
import 'admin_reservations.dart';
import 'master_data.dart';

class OwnerDashboard extends StatefulWidget {
  final DemoAccount account;
  final VoidCallback logout;
  const OwnerDashboard({super.key, required this.account, required this.logout});
  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}
class _OwnerDashboardState extends State<OwnerDashboard> {
  int tab=0,masterTab=0;
  Timer? _dashboardTimer;
  bool _refreshing=false;
  @override
  void initState(){
    super.initState();
    _dashboardTimer=Timer.periodic(const Duration(seconds:30),(_)=>_refreshDashboard());
  }
  @override
  void dispose(){
    _dashboardTimer?.cancel();
    super.dispose();
  }
  Future<void> _refreshDashboard()async{
    if(!mounted||tab!=0||_refreshing||activeAccount?.uid!=widget.account.uid||
        ModalRoute.of(context)?.isCurrent==false)return;
    _refreshing=true;
    try{
      await reloadData();
      if(mounted&&tab==0)setState((){});
    }catch(_){ /* Tombol Refresh dashboard tetap tersedia saat koneksi gagal. */ }
    finally{_refreshing=false;}
  }

  void selectTab(int i){
    if(i==tab)return;
    setState((){tab=i;if(i==2)masterTab=0;});
    reloadData().then((_){if(mounted)setState((){});}).catchError((Object e){if(mounted)message(context,errorText(e));});
  }

  Widget navigation()=>BottomMenu(labels:const ['Dashboard','Reservasi','Kelola Data'],icons:const [Icons.dashboard_rounded,Icons.calendar_today_rounded,Icons.tune_rounded],
    index:tab,onTap:selectTab);
  String valuePeriod = 'Harian', countPeriod = 'Harian';
  Widget filters(List<String> items, String selected, ValueChanged<String> onTap, {bool dark = false}) => Row(children: [
    for (int i = 0; i < items.length; i++) ...[
      if (i > 0) const SizedBox(width: 8),
      Expanded(child: ChoiceChipUI(items[i], selected: selected == items[i], selectedColor: dark ? lime : null, onTap: () => onTap(items[i]))),
    ],
  ]);

  Widget metric(String n, String label, Color color) => Expanded(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(n, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 22)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: muted, fontSize: 11)),
    ],
  ));

  // Grafik menggunakan persis daftar yang dipakai kartu jumlah reservasi.
  Widget chart(List<DemoReservation> orders) {
    final today = DateTime.utc(nowWib.year, nowWib.month, nowWib.day);
    final starts = <DateTime>[];
    final ends = <DateTime>[];
    final labels = <String>[];
    if (countPeriod == 'Harian') {
      starts.add(today); ends.add(today.add(const Duration(days: 1)));
      labels.add(dateLabel(today));
    } else if (countPeriod == 'Mingguan') {
      final monday = today.subtract(Duration(days: today.weekday - 1));
      for (int i = 0; i < 7; i++) {
        final day = monday.add(Duration(days: i));
        starts.add(day); ends.add(day.add(const Duration(days: 1))); labels.add(weekdays[i]);
      }
    } else {
      // Minggu kalender Senin–Minggu dipotong pada awal dan akhir bulan.
      final first = DateTime.utc(today.year, today.month);
      final nextMonth = DateTime.utc(today.year, today.month + 1);
      var start = first;
      while (start.isBefore(nextMonth)) {
        final nextMonday = start.add(Duration(days: 8 - start.weekday));
        final end = nextMonday.isAfter(nextMonth) ? nextMonth : nextMonday;
        starts.add(start); ends.add(end);
        labels.add('${start.day}–${end.subtract(const Duration(days: 1)).day}');
        start = end;
      }
    }
    final salon = <int>[], barber = <int>[];
    for (int i = 0; i < starts.length; i++) {
      final bucket = orders.where((r) => !r.created.isBefore(starts[i]) && r.created.isBefore(ends[i]));
      salon.add(bucket.where((r) => r.item.category == 'Salon').length);
      barber.add(bucket.where((r) => r.item.category == 'Barbershop').length);
    }
    final max = [...salon, ...barber, 1].reduce((a, b) => a > b ? a : b);
    Widget bar(int n, Color color) => Flexible(child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
      Text(n.toString(), style: const TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Container(width: countPeriod == 'Harian' ? 44 : 12, height: 54.0 * n / max,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
    ]));
    return Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionTitle('Grafik $countPeriod'),
      const SizedBox(height: 8),
      Row(children: const [
        CircleAvatar(radius: 5, backgroundColor: primary), SizedBox(width: 4),
        Text('Salon', style: TextStyle(fontSize: 12, color: muted)), SizedBox(width: 12),
        CircleAvatar(radius: 5, backgroundColor: lime), SizedBox(width: 4),
        Text('Barbershop', style: TextStyle(fontSize: 12, color: muted)),
      ]),
      const SizedBox(height: 16),
      if (orders.isEmpty) emptyState('Belum ada reservasi pada periode ini.', icon: Icons.bar_chart_rounded)
      else Row(children: List.generate(starts.length, (i) => Expanded(child: Column(children: [
        SizedBox(height: 78, child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
          bar(salon[i], primary), const SizedBox(width: 3), bar(barber[i], lime),
        ])),
        const Divider(height: 1),
        const SizedBox(height: 8), Text(labels[i], style: const TextStyle(color: muted, fontSize: 10, fontWeight: FontWeight.w700)),
      ])))),
    ]));
  }
  Widget shortcut(String title, IconData icon, List<Color> colors) => Expanded(child: TapScale(child: InkWell(
    onTap: () => setState((){masterTab=title=='Layanan'?0:title=='Karyawan'?1:2;tab=2;}), borderRadius: BorderRadius.circular(18), child: Surface(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 12), child: Column(children: [
        IconTile(icon, colors: colors), const SizedBox(height: 10),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    ),
  )));
  Widget auditRow(DemoReservation r, {bool proofOnly = false}) => InkWell(
    onTap: () async {await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>AdminReservationDetail(account:widget.account,r:r)));if(mounted)setState((){});},
    child: Padding(padding: const EdgeInsets.symmetric(vertical: 9), child: Row(children: [
      Avatar(r.account.photo, size: 36), const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.account.name + ' • #RSV-' + r.id.toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(r.item.shortName, style: const TextStyle(color: muted, fontSize: 11)),
        Text(schedule(r), style: const TextStyle(color: muted, fontSize: 11)),
      ])),
      const SizedBox(width: 5),
      if (proofOnly) const Pill('Menunggu Staff') else statusPill(r.status),
    ])),
  );
  Widget reservationList(List<DemoReservation> items, {bool proofOnly = false}) => Surface(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6), child: items.isEmpty ?
      emptyState('Belum ada reservasi.') :
      Column(children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 1),
          auditRow(items[i], proofOnly: proofOnly),
        ],
      ]),
  );
  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (tab == 1) {
      body = AdminReservationsPage(account: widget.account, embedded: true);
    } else if (tab == 2) {
      body = MasterPage(account: widget.account, initialTab: masterTab, embedded: true);
    } else {
      final paid = paidReservationsInPeriod(reservations, valuePeriod);
      final revenue = paid.fold<int>(0, (n, r) => n + r.item.price);
      final orders = reservations.where((r) => withinPeriod(r.created, countPeriod)).toList();
      final salon = orders.where((r) => r.item.category == 'Salon').length;
      final barber = orders.where((r) => r.item.category == 'Barbershop').length;
      final waiting = reservations.where((r) => r.status == 'Dipesan' && r.proof == 'Menunggu').toList();
      final recent = reservations.where((r) => sameDay(r.created, nowWib)).toList()..sort((a,b) => b.created.compareTo(a.created));
      body = Column(children: [
        Header('Dashboard Pemilik', subtitle: widget.account.name + ' • Pemilik',
          trailing: InkWell(onTap: () => accountMenu(context, widget.account.name, widget.logout), child: Avatar(widget.account.photo, size: 37, highlighted: true))),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 13, 16, 12), children: [
          TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.refresh),label:const Text('Refresh dashboard')),
          Surface(dark: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Total Transaksi', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            filters(const ['Harian', 'Bulanan', 'Tahunan'], valuePeriod, (v) => setState(() => valuePeriod = v), dark: true),
            const SizedBox(height: 12),
            Text(rupiah(revenue), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('${paid.length} pembayaran valid • $valuePeriod', style: const TextStyle(color: Color(0xFFC0D2C3), fontSize: 12)),
          ])),
          const SizedBox(height: 12),
          Surface(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SectionTitle('Jumlah Reservasi'),
            const SizedBox(height: 12),
            filters(const ['Harian', 'Mingguan', 'Bulanan'], countPeriod, (v) => setState(() => countPeriod = v)),
            const SizedBox(height: 16),
            Row(children: [
              metric(orders.length.toString(), 'Semua', primary),
              metric(salon.toString(), 'Salon', primary),
              metric(barber.toString(), 'Barbershop', primary),
            ]),
          ])),
          const SizedBox(height: 12), chart(orders), const SizedBox(height: 12),
          Row(children: [
            shortcut('Layanan', Icons.list_alt_rounded, const [Color(0xFF6DA98B), deep]), const SizedBox(width: 10),
            shortcut('Karyawan', Icons.groups_rounded, const [Color(0xFF6DB5A2), Color(0xFF174D49)]), const SizedBox(width: 10),
            shortcut('Jam Buka', Icons.access_time_filled_rounded, const [Color(0xFFFFCB72), Color(0xFFD78C18)]),
          ]),
          const SizedBox(height: 14),
          const SectionTitle('Menunggu Verifikasi Pembayaran'),
          const SizedBox(height: 8),
          reservationList(waiting, proofOnly: true), const SizedBox(height: 12),
          const SectionTitle('Reservasi Terbaru Hari Ini'), const SizedBox(height: 8),
          reservationList(recent),
        ])),
      ]);
    }
    return ExitGuard(
      onBack: () {
        if (tab != 0) {
          selectTab(0);
          return true;
        }
        return false;
      },
      child: Scaffold(body: ScreenBackground(child: Column(children: [
        Expanded(child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: tabTransition,
          child: KeyedSubtree(key: ValueKey(tab == 2 ? 'tab-2-$masterTab' : 'tab-$tab'), child: body),
        )),
        navigation(),
      ]))),
    );
  }
}
