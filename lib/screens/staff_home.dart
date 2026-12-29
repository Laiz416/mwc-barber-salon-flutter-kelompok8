import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';
import '../services/demo_actions.dart';
import 'admin_reservations.dart';
import 'master_data.dart';

class StaffHome extends StatefulWidget {
  final DemoAccount account;
  final VoidCallback logout;
  const StaffHome({super.key, required this.account, required this.logout});

  @override State<StaffHome> createState()=>_StaffHomeState();
}
class _StaffHomeState extends State<StaffHome>{
  int tab=0;
  bool _openingMode=false;
  DemoAccount get account=>widget.account;
  VoidCallback get logout=>widget.logout;
  void selectTab(int i){
    if(i==tab)return;
    setState(()=>tab=i);
    reloadData().then((_){if(mounted)setState((){});}).catchError((Object e){if(mounted)message(context,errorText(e));});
  }
  Widget navigation()=>BottomMenu(labels:const ['Beranda','Reservasi','Data'],icons:const [Icons.home_rounded,Icons.calendar_today_rounded,Icons.storage_rounded],
    index:tab,onTap:selectTab);
  Future<void> openMode(int mode)async{
    if(_openingMode)return;
    _openingMode=true;
    try{
      try{await runWithLoading(context,reloadData,label:'Memuat data reservasi...');}
      catch(e){if(mounted)message(context,errorText(e));}
      if(!mounted)return;
      await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>AdminReservationsPage(account:account,initialMode:mode)));
      if(mounted)setState((){});
    }finally{_openingMode=false;}
  }

  Widget metric(String value, String title, {bool accent = false}) => Expanded(child: Column(children: [
    Text(value, style: TextStyle(color: accent ? lime : Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
    const SizedBox(height: 3),
    Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFFBDD0C2), fontWeight: FontWeight.w700)),
  ]));

  Widget action(BuildContext context, String title, String sub, IconData icon, VoidCallback tap, {
    List<Color> colors = const [Color(0xFF6DA98B), deep], Color symbol = Colors.white,
    Widget? label, bool disabledLook = false,
  }) => Expanded(child: TapScale(child: InkWell(
    onTap: tap, borderRadius: BorderRadius.circular(18), child: Surface(
      color: disabledLook ? const Color(0xFFE9EFE7) : null,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 9),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [IconTile(icon, colors: colors, iconColor: symbol), const SizedBox(width: 6), if (label != null) Flexible(child: Align(alignment: Alignment.centerRight, child: label))]),
        const SizedBox(height: 9),
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: disabledLook ? const Color(0xFF778579) : ink, fontSize: 13, fontWeight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: muted)),
      ]),
    ),
  )));

  void restricted(BuildContext context) => infoDialog(context,
    title: 'Akses Terbatas', button: 'Mengerti',
    content: const Text('Dashboard hanya tersedia bagi Admin Pemilik.',
      textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.5)));
  Future<void> showDetails(BuildContext context, DemoReservation r) async {
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>r.verificationOpen ? VerificationPage(account:account,r:r) : AttendancePage(account:account,r:r)));
    if(mounted)setState((){});
  }

  Widget queueRow(BuildContext context, DemoReservation r) {
    final ready = r.status == 'Dikonfirmasi';
    final received = r.proof == 'Menunggu';
    return InkWell(onTap: () => showDetails(context, r), borderRadius: BorderRadius.circular(18), child: Surface(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 11),
      child: Row(children: [
        Avatar(r.account.photo, size: 36), const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.account.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text('${r.item.shortName} • #RSV-${r.id}',
            style: const TextStyle(fontSize: 10, color: muted)),
          Text(schedule(r), style: const TextStyle(fontSize: 11, color: muted)),
        ])),
        const SizedBox(width: 4),
        Pill(received ? 'Periksa' : ready ? 'Dikonfirmasi' : 'Belum upload',
          background: received ? lime : ready ? const Color(0xFFE0F5E4) : const Color(0xFFFFF0D8),
          foreground: received ? deep : ready ? const Color(0xFF24633F) : warning),
      ]),
    ));
  }
  Widget queueSection(String title, List<DemoReservation> items, int limit, int mode) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionTitle(title), const SizedBox(height: 8),
      if (items.isEmpty) Surface(child: emptyState('Tidak ada reservasi dalam antrean.')),
      for (final r in items.take(limit))
        Padding(padding: const EdgeInsets.only(bottom: 9), child: queueRow(context, r)),
      Align(alignment: Alignment.centerRight, child: TextButton.icon(
        onPressed: () => openMode(mode), icon: const Icon(Icons.chevron_right_rounded),
        label: const Text('Lihat Lebih Banyak'),
      )),
    ]);
  }
  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (tab == 1) {
      body = AdminReservationsPage(account: account, embedded: true);
    } else if (tab == 2) {
      body = MasterPage(account: account, embedded: true);
    } else {
      final today = reservations.where((r) => sameDay(r.date, nowWib)).toList();
      final verify = today.where((r) => r.verificationOpen).length;
      final paymentQueue = reservations.where((r) => r.verificationOpen).toList()..sort((a,b)=>a.start.compareTo(b.start));
      final pendingVerification = paymentQueue.length;
      final confirmed = today.where((r) => r.status == 'Dikonfirmasi').length;
      final done = today.where((r) => r.status == 'Selesai').length;
      final attendanceQueue = reservations.where((r) => r.attendanceOpen).toList()..sort((a,b)=>a.start.compareTo(b.start));
      final paymentLimit = attendanceQueue.isEmpty ? 2 : 1;
      final attendanceLimit = paymentQueue.isEmpty ? 2 : 1;
      body = Column(children: [
        Header('Beranda', subtitle: account.name + ' • Admin Manajerial', trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          InkWell(onTap: () => accountMenu(context, account.name, logout), child: Avatar(account.photo, size: 36, highlighted: true)),
          const SizedBox(width: 8),
          CircleAction(icon: Icons.notifications_rounded, onTap: () => openMode(2), dot: true),
        ])),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 12), children: [
          Surface(dark: true, padding: const EdgeInsets.fromLTRB(15, 12, 15, 14), child: Column(children: [
            Row(children: [
              const Expanded(child: Text('Antrean Hari Ini', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
              Pill(openingLabel, background: lime, foreground: primary),
            ]), const SizedBox(height: 14),
            Row(children: [
              metric(verify.toString(), 'Verifikasi', accent: true), Container(width: 1, height: 43, color: Colors.white12),
              metric(confirmed.toString(), 'Konfirmasi'), Container(width: 1, height: 43, color: Colors.white12),
              metric(done.toString(), 'Selesai'),
            ]),
          ])), const SizedBox(height: 14),
          const SectionTitle('Aksi Operasional'), const SizedBox(height: 9),
          Row(children: [
            action(context, 'Verifikasi Bayar', 'Cek bukti transfer', Icons.receipt_long_rounded, () => openMode(2),
              label: Pill(pendingVerification.toString(), background: lime, foreground: deep)),
            const SizedBox(width: 11),
            action(context, 'Konfirmasi Hadir', 'Kehadiran di kasir', Icons.how_to_reg_rounded, () => openMode(1),
              colors: const [limeLight, lime], symbol: deep),
          ]), const SizedBox(height: 11),
          Row(children: [
            action(context, 'Data Master', 'Layanan & karyawan', Icons.folder_copy_rounded, () => selectTab(2),
              colors: const [Color(0xFF91AEB2), Color(0xFF466575)]),
            const SizedBox(width: 11),
            action(context, 'Dashboard', 'Khusus Pemilik', Icons.dashboard_rounded, () => restricted(context),
              disabledLook: true, colors: const [Color(0xFFDFE5DB), Color(0xFFB9C3B8)], symbol: const Color(0xFF718071)),
          ]), const SizedBox(height: 14),
          TextButton(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},child:const Text('Refresh data')),
          queueSection('Verifikasi Pembayaran', paymentQueue, paymentLimit, 2),
          const SizedBox(height: 8),
          queueSection('Konfirmasi Kehadiran', attendanceQueue, attendanceLimit, 1),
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
          child: KeyedSubtree(key: ValueKey(tab), child: body),
        )),
        navigation(),
      ]))),
    );
  }
}
