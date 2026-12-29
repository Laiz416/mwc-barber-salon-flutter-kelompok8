import 'package:flutter/material.dart';
import '../models/demo_data.dart';
import '../widgets/ui.dart';
import 'auth_screens.dart';
import '../services/demo_actions.dart';

class LoginScreen extends StatefulWidget {
  final ValueChanged<DemoAccount> onLogin;
  final String? initialError;
  const LoginScreen({super.key, required this.onLogin,this.initialError});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final username = TextEditingController();
  final password = TextEditingController();
  bool busy=false;
  bool obscure = true;
  String? error;
  @override void initState(){super.initState();error=widget.initialError;}
  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }
  void fillAfterRegistration(DemoAccount account) {
    setState(() {
      username.text = account.username;
      password.clear();
      error = null;
    });
  }
  Future<void> submit() async {
    if(busy)return;
    FocusScope.of(context).unfocus();
    if(username.text.trim().isEmpty||password.text.isEmpty){setState(()=>error='Isi username dan password.');return;}
    setState((){busy=true;error=null;});
    try{final a=await signIn(username.text,password.text);if(mounted)widget.onLogin(a);}
    catch(e){if(mounted)setState(()=>error=errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Widget inputLabel(String label) => Padding(
    padding: const EdgeInsets.only(left: 2, bottom: 4), child: Text(label,
      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: primary)));
  Widget hero() => ClipRRect(
    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
    child: Container(
      decoration: const BoxDecoration(
        image: DecorationImage(image: AssetImage('assets/images/interior.jpg'), fit: BoxFit.cover),
      ),
      child: Container(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [primary.withOpacity(.58), deep.withOpacity(.84)])),
        child: SafeArea(bottom: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 17),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const BrandLogo(size: 44),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('MWC BARBER', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.w700)),
                Text('Tampil rapi, tanpa antre', style: TextStyle(fontSize: 12, color: Color(0xFFC1D5C5))),
              ])),
            ]),
            const SizedBox(height: 61),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.18), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white24)),
              child: Row(children: [
                Expanded(child: Container(height: 34, alignment: Alignment.center, decoration: BoxDecoration(gradient: accentGradient, borderRadius: BorderRadius.circular(12)), child: const Text('Masuk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: deep)))),
                Expanded(child: SizedBox(height: 34, child: TextButton(
                  onPressed: () async {
                    final a = await Navigator.push<DemoAccount>(context, MaterialPageRoute(builder: (_) => const RegisterPage()));
                    if (a != null && mounted) { fillAfterRegistration(a); }
                  },
                  style: TextButton.styleFrom(foregroundColor: Colors.white, padding: EdgeInsets.zero),
                  child: const Text('Daftar Baru', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ))),
              ]),
            ),
          ]),
        )),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ScreenBackground(child: Column(children: [
      Expanded(child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: EdgeInsets.zero, children: [
        hero(),
        Padding(padding: const EdgeInsets.fromLTRB(16, 18, 16, 14), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Surface(padding: const EdgeInsets.fromLTRB(13, 15, 13, 12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              inputLabel('Username'),
              TextField(controller: username, textInputAction: TextInputAction.next, autocorrect: false,
                style: const TextStyle(fontSize: 13, color: ink, fontWeight: FontWeight.w700)),
              const SizedBox(height: 9),
              inputLabel('Password'),
              TextField(controller: password, obscureText: obscure, style: const TextStyle(fontSize: 13, color: ink, fontWeight: FontWeight.w700),
                onSubmitted: (_) => submit(),
                decoration: InputDecoration(suffixIcon: TextButton(
                  onPressed: () => setState(() => obscure = !obscure),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF24633F), padding: const EdgeInsets.symmetric(horizontal: 12)),
                  child: Text(obscure ? 'Tampilkan' : 'Sembunyikan', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11)),
                ))),
              const SizedBox(height: 6),
              Align(alignment: Alignment.centerRight, child: TextButton(
                onPressed: () async {
                  final recovered = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => RecoveryPage(initialUsername:username.text)));
                  if (recovered != null && mounted) {
                    setState((){username.text=recovered;password.clear();error=null;});
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Password berhasil diperbarui. Silakan masuk.')));
                  }
                },
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF24633F), padding: const EdgeInsets.symmetric(horizontal: 1), minimumSize: const Size(0, 30), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                child: const Text('Lupa Password?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              )),
              if (error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(error!, style: const TextStyle(fontSize: 12, color: danger))),
            ])),
          ],
        )),
      ])),
    ])),
    bottomNavigationBar: ActionFooter(child: PrimaryButton(busy?'Memuat...':'Masuk Sekarang', onTap: busy?null:submit)),
  );
}
