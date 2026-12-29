import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/demo_actions.dart';
import 'services/reminder_service.dart';
import 'screens/customer_flow.dart';
import 'package:flutter/services.dart';
import 'models/demo_data.dart';
import 'screens/login_screen.dart';
import 'screens/customer_home.dart';
import 'screens/staff_home.dart';
import 'screens/owner_dashboard.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFFE8EFE5),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  if(!configured){
    runApp(const MaterialApp(home:Scaffold(body:Center(child:Padding(padding:EdgeInsets.all(24),child:Text('Isi SUPABASE_URL dan SUPABASE_KEY sesuai README, lalu jalankan kembali.'))))));
    return;
  }
  try{
    await Supabase.initialize(url:supabaseUrl,anonKey:supabaseKey);
    runApp(const MwcBarberApp());
  }catch(e){runApp(MaterialApp(home:Scaffold(body:Center(child:Text(errorText(e))))));}
}

class MwcBarberApp extends StatefulWidget {
  const MwcBarberApp({super.key});
  @override
  State<MwcBarberApp> createState() => _MwcBarberAppState();
}

class _MwcBarberAppState extends State<MwcBarberApp> with WidgetsBindingObserver {
  DemoAccount? account;
  bool splash = true;
  bool loggingOut = false;
  String? startupError;
  final navigatorKey = GlobalKey<NavigatorState>();
  final reminders = ReminderService.instance;
  bool openingTap = false;
  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    reminders.onTap = openReminder;
    restore();
  }
  @override
  void dispose(){WidgetsBinding.instance.removeObserver(this);reminders.onTap=null;super.dispose();}
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed) refreshOnResume();
  }
  Future<void> refreshOnResume() async {
    final a=account;
    if(a==null)return;
    try {
      final p=await readProfile();
      if(p.uid!=a.uid||p.role!=a.role)return;
      await reloadData();
      if(mounted)setState((){});
    }catch(_){}
    openReminder();
  }
  void openReminder(){
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if(!mounted||splash||openingTap)return;
      final payload=reminders.pendingPayload;
      if(payload==null)return;
      final a=account;
      reminders.pendingPayload=null;
      if(a==null||a.role!=AccountRole.customer)return;
      final fields=payload.split('|');
      if(fields.length!=5||fields[0]!=a.uid)return;
      final id=int.tryParse(fields[1]);
      if(id==null)return;
      openingTap=true;
      try{
        final profile=await readProfile();
        if(profile.uid!=a.uid||profile.role!=AccountRole.customer)return;
        await reloadData();
        if(!mounted||account?.uid!=a.uid)return;
        final r=firstOrNone(reservations.where((r)=>r.id==id&&owns(a,r)&&r.status=='Dikonfirmasi'));
        if(r!=null)navigatorKey.currentState?.push<void>(MaterialPageRoute(builder:(_)=>CustomerDetailPage(account:a,r:r)));
      }catch(_){}finally{openingTap=false;}
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }
  Future<void> restore()async{
    try{final a=await restoreSession();if(a==null)await reminders.clear();if(mounted)setState(()=>account=a);}
    catch(e){startupError=errorText(e);clearCache();await reminders.clear();}
    finally{if(mounted){setState(()=>splash=false);openReminder();}}
  }
  Future<void> logout()async{
    if(loggingOut)return;
    navigatorKey.currentState?.popUntil((route)=>route.isFirst);
    setState(()=>loggingOut=true);
    try{
      await Future.wait<void>([signOut(),Future<void>.delayed(const Duration(milliseconds:450))]);
      if(mounted)setState((){account=null;loggingOut=false;});
    }catch(e){
      if(mounted)setState((){startupError=errorText(e);loggingOut=false;});
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = account;
    final String pageKey;
    Widget page;
    if (splash) {
      pageKey = 'splash';
      page = const SplashPage();
    } else if (loggingOut) {
      pageKey = 'logout';
      page = const LogoutPage();
    } else if (current == null) {
      pageKey = 'login';
      page = ExitGuard(child: LoginScreen(initialError:startupError,onLogin: (value) => setState(() {account = value;startupError=null;})));
    } else {
      pageKey = '${current.role.name}-${current.uid}';
      switch (current.role) {
        case AccountRole.customer:
          page = CustomerHome(account: current, logout: logout);
          break;
        case AccountRole.staff:
          page = StaffHome(account: current, logout: logout);
          break;
        case AccountRole.owner:
          page = OwnerDashboard(account: current, logout: logout);
          break;
      }
    }
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'MWC BARBER',
      debugShowCheckedModeBanner: false,
      // Web dipakai untuk pengujian antarmuka ponsel; Android tetap native.
      builder: (context, child) => LayoutBuilder(builder: (context, constraints) {
        final page = child ?? const SizedBox.shrink();
        const mobileWidth = 480.0;
        if (!kIsWeb) return page;
        final width = constraints.maxWidth > mobileWidth ? mobileWidth : constraints.maxWidth;
        return ColoredBox(
          color: const Color(0xFFD7E0D7),
          child: Center(child: SizedBox(
            width: width,
            height: constraints.maxHeight,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: Size(width, constraints.maxHeight)),
              child: page,
            ),
          )),
        );
      }),
      theme: ThemeData(
        useMaterial3: false,
        primaryColor: primary,
        colorScheme: ColorScheme.fromSeed(seedColor: primary, primary: primary, secondary: lime),
        scaffoldBackgroundColor: const Color(0xFFE8EFE5),
        fontFamily: 'Inter',
        textTheme: const TextTheme(bodyMedium: TextStyle(color: ink, fontSize: 14), bodySmall: TextStyle(color: muted, fontSize: 12)),
        dividerColor: const Color(0xFFE0E7E0),
        iconTheme: const IconThemeData(color: primary, size: 22),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: deep,
          contentTextStyle: TextStyle(color: Colors.white, fontFamily: 'Inter'),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        ),
        inputDecorationTheme: InputDecorationTheme(
          isDense: true, filled: true, fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: border)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: primary, width: 1.5)),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: SmoothPageTransitionsBuilder(),
            TargetPlatform.iOS: SmoothPageTransitionsBuilder(),
            TargetPlatform.windows: SmoothPageTransitionsBuilder(),
            TargetPlatform.linux: SmoothPageTransitionsBuilder(),
            TargetPlatform.macOS: SmoothPageTransitionsBuilder(),
          },
        ),
      ),
      home: ColoredBox(
        color: deep,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: tabTransition,
          child: KeyedSubtree(key: ValueKey(pageKey), child: page),
        ),
      ),
    );
  }
}

class LogoutPage extends StatelessWidget {
  const LogoutPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(gradient: greenGradient),
      child: SafeArea(
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: const [
            BrandLogo(size: 76),
            SizedBox(height: 18),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.8, valueColor: AlwaysStoppedAnimation<Color>(lime))),
            SizedBox(height: 14),
            Text('Keluar dari akun...', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    ),
  );
}


class SplashPage extends StatelessWidget {
  const SplashPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Container(
      decoration: const BoxDecoration(image:DecorationImage(image:AssetImage('assets/images/interior.jpg'),fit:BoxFit.cover)),
      child: Container(color:deep.withOpacity(.66),child:SafeArea(child:Center(child:Column(
        mainAxisSize:MainAxisSize.min,children:const [
          BrandLogo(size:96),SizedBox(height:20),
          Text('MWC BARBER',style:TextStyle(color:Colors.white,fontSize:26,fontWeight:FontWeight.w700)),
          Text('SALON & BARBERSHOP',style:TextStyle(color:lime,fontSize:12,fontWeight:FontWeight.w700)),
          SizedBox(height:24),SizedBox(width:90,child:LinearProgressIndicator(backgroundColor:Colors.white24,valueColor:AlwaysStoppedAnimation<Color>(lime))),
        ],
      )))),
    ),
  );
}
