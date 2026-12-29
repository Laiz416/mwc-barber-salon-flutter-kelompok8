import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import '../models/demo_data.dart';
import '../services/demo_actions.dart';
import '../widgets/ui.dart';
import '../widgets/flow_ui.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override State<RegisterPage> createState()=>_RegisterPageState();
}
class _RegisterPageState extends State<RegisterPage> {
  final form=GlobalKey<FormState>();
  final name=TextEditingController(), username=TextEditingController(), phone=TextEditingController(), password=TextEditingController();
  @override void dispose(){name.dispose();username.dispose();phone.dispose();password.dispose();super.dispose();}
  bool busy=false;
  Future<void> save()async{
    if(busy||!form.currentState!.validate())return;
    setState(()=>busy=true);
    final uname=username.text.trim().toLowerCase();
    try{
      final code=await registerAccount(name.text,uname,phone.text,password.text);
      if(!mounted)return;
      if(code!=null){await showRecoveryCode(context,code);}
      else {message(context,'Akun berhasil dibuat. Buat kode pemulihan melalui menu Akun setelah masuk.');}
      if(mounted)Navigator.pop(context,DemoAccount(name.text.trim(),uname,'Pelanggan','person',phone.text.trim(),AccountRole.customer));
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>FlowPage(title:'Daftar Akun',children:[
    Surface(child:Form(key:form,child:Column(children:[
      FormFieldUI('Nama lengkap',name,validator:(v)=>v==null||v.trim().isEmpty||v.trim().length>100?'Nama wajib diisi, maksimal 100 karakter.':null),
      FormFieldUI('Username',username,validator:(v){
        if(v==null||!RegExp(r'^[a-zA-Z0-9_]{1,50}$').hasMatch(v.trim()))return 'Gunakan 1–50 huruf, angka atau underscore.';
  
        return null;}),
      FormFieldUI('Nomor HP / WhatsApp',phone,keyboard:TextInputType.phone,validator:(v){
        if(!validPhone(v?.trim()??''))return 'Nomor HP tidak valid';

        return null;
      }),
      FormFieldUI('Password (min. 6 karakter)',password,secret:true,validator:passwordCheck),
    ]))),
  ],footer:PrimaryButton(busy?'Memuat...':'Daftar Sekarang',onTap:busy?null:save));
}

Future<void> showRecoveryCode(BuildContext context,String code) async {
  await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>AlertDialog(
    title:const Text('Simpan Kode Pemulihan'),
    content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      const Text('Simpan kode ini di tempat aman. Kode hanya ditampilkan sekali dan dapat digunakan saat lupa password. Jangan bagikan kepada orang lain.'),
      const SizedBox(height:16),
      SelectableText(code,textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:18)),
      const SizedBox(height:12),
      OutlinedButton.icon(icon:const Icon(Icons.copy_rounded),label:const Text('Salin Kode'),onPressed:()async{
        await Clipboard.setData(ClipboardData(text:code));
        if(ctx.mounted)message(ctx,'Kode disalin.');
      }),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Sudah Saya Simpan'))],
  ));
}

class RecoveryPage extends StatefulWidget {
  final DemoAccount? current;
  final String initialUsername;
  const RecoveryPage({super.key,this.current,this.initialUsername=''});
  @override State<RecoveryPage> createState()=>_RecoveryPageState();
}
class _RecoveryPageState extends State<RecoveryPage>{
  final form=GlobalKey<FormState>();
  final user=TextEditingController(),phone=TextEditingController(),code=TextEditingController(),password=TextEditingController(),confirm=TextEditingController();
  bool busy=false;
  bool get signedIn=>widget.current!=null;
  @override void initState(){super.initState();user.text=widget.current?.username??widget.initialUsername;}
  @override void dispose(){user.dispose();phone.dispose();code.dispose();password.dispose();confirm.dispose();super.dispose();}
  String? passwordLimit(String? value){
    final err=passwordCheck(value);
    if(err!=null)return err;
    return utf8.encode(value!).length>72?'Maksimal 72 byte':null;
  }
  Future<void> save()async{
    if(busy||!form.currentState!.validate())return;
    if(signedIn&&(user.text.trim().toLowerCase()!=widget.current!.username||phone.text.trim()!=widget.current!.phone)){
      message(context,'Data tidak cocok dengan akun aktif.');return;
    }
    setState(()=>busy=true);
    try{
      if(signedIn){
        await changePassword(password.text);
        if(mounted)Navigator.pop(context,true);
      }else{
        await resetForgottenPassword(user.text,phone.text,code.text,password.text);
        if(mounted)Navigator.pop(context,user.text.trim().toLowerCase());
      }
    }catch(e){if(mounted)message(context,errorText(e));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override Widget build(BuildContext context)=>FlowPage(
    title:signedIn?'Ubah Password':'Pulihkan Password',
    subtitle:signedIn?'Keamanan akun':'Verifikasi kepemilikan akun',
    children:[
      BannerUI(signedIn?'Password baru':'Kode pemulihan',signedIn?'Isi data akun dan password baru.':'Masukkan kode yang disimpan ketika mendaftar atau dari menu Akun. Kode berlaku satu kali.',icon:Icons.verified_user_rounded),
      Surface(child:Form(key:form,child:Column(children:[
        FormFieldUI('Username terdaftar',user,validator:requiredText),
        FormFieldUI('Nomor HP terdaftar',phone,keyboard:TextInputType.phone,validator:requiredText),
        if(!signedIn)FormFieldUI('Kode pemulihan',code,secret:true,validator:(v)=>RegExp(r'^[a-fA-F0-9]{32}$').hasMatch((v??'').replaceAll(RegExp(r'[\s-]'),''))?null:'Masukkan kode pemulihan 32 karakter.'),
        FormFieldUI('Password baru',password,secret:true,validator:passwordLimit),
        FormFieldUI('Konfirmasi password',confirm,secret:true,validator:(v)=>v==password.text?null:'Password tidak sama'),
      ]))),
      if(!signedIn)const BannerUI('Belum punya kode?','Jika masih dapat masuk, buat kode melalui menu Akun. Jika tidak, hubungi pengelola.'),
    ],
    footer:PrimaryButton(busy?'Memproses...':'Simpan Password',onTap:busy?null:save),
  );
}
