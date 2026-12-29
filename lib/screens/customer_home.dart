import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';
import 'booking_screen.dart';
import 'customer_flow.dart';
import '../services/demo_actions.dart';

class CustomerHome extends StatefulWidget {
  final DemoAccount account;
  final VoidCallback logout;
  const CustomerHome({super.key, required this.account, required this.logout});
  @override
  State<CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<CustomerHome> {
  int tab=0;
  bool _openingBooking=false;
  Future<void> booking(String category) async {
    if(_openingBooking)return;
    _openingBooking=true;
    try{
      try{await runWithLoading(context,reloadData,label:'Memuat layanan $category...');}
      catch(e){if(mounted)message(context,errorText(e));return;}
      if(!mounted)return;
      final r=await Navigator.push<DemoReservation>(context,MaterialPageRoute(builder:(_)=>BookingScreen(category:category,account:widget.account)));
      if(r!=null && mounted){
        await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>PaymentPage(account:widget.account,r:r)));
      }
      if(mounted)setState((){});
    }finally{_openingBooking=false;}
  }
  void openAccount()=>selectTab(2);
  void history()=>selectTab(1);
  void selectTab(int i){
    if(i==tab)return;
    setState(()=>tab=i);
    reloadData().then((_){if(mounted)setState((){});}).catchError((Object e){if(mounted)message(context,errorText(e));});
  }
  Widget navigation()=>BottomMenu(labels:const ['Beranda','Riwayat','Akun'],icons:const [Icons.home_rounded,Icons.history_rounded,Icons.account_circle_rounded],
    index:tab,onTap:selectTab);
  Future<void> reminders()async{
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>ReminderPage(account:widget.account)));
    if(mounted)setState((){});
  }

  Widget hero() => Stack(children: [
      // Fade hanya foto dan lapisan gelap, bukan teks atau tombol.
      // Ujung banner transparan menyatu dengan gradient ScreenBackground.
      Positioned.fill(child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.white, Colors.transparent, Colors.transparent],
          stops: [0, .76, .98, 1],
        ).createShader(bounds),
        child: Stack(fit: StackFit.expand, children: [
          Image.asset('assets/images/interior.jpg', fit: BoxFit.cover),
          DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [deep.withOpacity(.52), deep.withOpacity(.80)],
            stops: const [0, .76],
          ))),
        ]),
      )),
      SafeArea(bottom: false, child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const BrandLogo(size: 38), const SizedBox(width: 8),
            const Expanded(child: Text('MWC BARBER', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16))),
            InkWell(onTap: openAccount, child: Avatar(accountPhoto(widget.account), size: 36, highlighted: true)),
            const SizedBox(width: 7),
            CircleAction(icon: Icons.notifications_rounded, onTap: reminders, dot: true),
          ]),
          const SizedBox(height: 24),
          Pill(openingLabel, background: lime, foreground: deep),
          if(holidayOn(nowWib)!=null)...[const SizedBox(height: 6), Text(holidayOn(nowWib)!.reason,style:const TextStyle(color:Colors.white,fontSize:12))],
          const SizedBox(height: 6),
          const Text('Tampil Rapi,\nTanpa Antre', style: TextStyle(fontSize: 27, height: 1.11, color: Colors.white, fontWeight: FontWeight.w700)),
        ],
      ))),
    ]);

  Widget tile(String title, String description, String asset, IconData icon) => Expanded(
    child: TapScale(child: Material(color: primary, borderRadius: BorderRadius.circular(18), clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: () => booking(title), child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Gunakan rasio foto sumber, bukan memenuhi seluruh kartu vertikal.
          AspectRatio(aspectRatio: 314 / 194, child: Image.asset('assets/images/$asset.jpg', fit: BoxFit.cover)),
          Container(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: lime, size: 18), const SizedBox(width: 6),
              Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 4),
            ConstrainedBox(constraints: const BoxConstraints(minHeight: 32), child: Text(description, style: const TextStyle(fontSize: 11, height: 1.3, color: Color(0xFFC5D6C9)))),
          ])),
        ],
      )),
    )),
  );

  Future<void> showReservation(DemoReservation r) async {
    await Navigator.push<void>(context,MaterialPageRoute(builder:(_)=>r.status=='Dipesan'?PaymentPage(account:widget.account,r:r):CustomerDetailPage(account:widget.account,r:r)));
    if(mounted)setState((){});
  }
  Widget reservationRow(DemoReservation r) => InkWell(onTap: () => showReservation(r), child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 9), child: Row(children: [
      Avatar(r.worker.photo, size: 37), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.item.name + ' ' + r.item.package, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 3), Text(schedule(r), style: const TextStyle(fontSize: 11, color: muted)),
        Text(r.worker.name, style: const TextStyle(fontSize: 11, color: muted)),
      ])),
      const SizedBox(width: 4), statusPill(r.status),
    ]),
  ));
  @override
  Widget build(BuildContext context) {
    final upcoming = reservations.where((r) => r.account.username == widget.account.username &&
        (r.status == 'Dipesan' || r.status == 'Dikonfirmasi') && r.start.isAfter(nowWib)).toList();
    final Widget body;
    if (tab == 1) {
      body = HistoryPage(account: widget.account, embedded: true);
    } else if (tab == 2) {
      body = AccountPage(account: widget.account, logout: widget.logout, history: history, embedded: true);
    } else {
      body = ListView(padding: EdgeInsets.zero, children: [
        hero(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionTitle('Pilih Layanan',trailing:TextButton.icon(onPressed:()async{await refreshDataUI(context);if(mounted)setState((){});},icon:const Icon(Icons.refresh,size:16),label:const Text('Refresh'))), const SizedBox(height: 12),
          IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [tile('Salon', 'Coloring & perawatan rambut', 'salon', Icons.face_retouching_natural_rounded), const SizedBox(width: 12),
            tile('Barbershop', 'Fade cut & grooming', 'barbershop', Icons.content_cut_rounded)])),
          const SizedBox(height: 16),
          SectionTitle('Jadwal Kamu', trailing: InkWell(onTap: history, child: const Padding(
            padding: EdgeInsets.all(3), child: Text('Riwayat →', style: TextStyle(color: Color(0xFF24633F), fontSize: 12, fontWeight: FontWeight.w700))))),
          const SizedBox(height: 8),
          Surface(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8), child: upcoming.isEmpty ?
            emptyState('Belum ada jadwal. Pilih layanan untuk booking.') : Column(children: [
              for (int i = 0; i < upcoming.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                reservationRow(upcoming[i]),
              ],
            ])),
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
