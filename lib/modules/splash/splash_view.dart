import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../dashboard/dashboard_view.dart';
import '../settings/lock_view.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});
  @override State<SplashView> createState()=>_SplashViewState();
}
class _SplashViewState extends State<SplashView> {
  @override void initState(){ super.initState(); _go(); }
  Future<void> _go() async {
    final c=Get.find<AppController>();
    await Future.wait([c.load(),Future<void>.delayed(
      const Duration(milliseconds:1100))]);
    await c.notifications.init();
    if(!mounted) return;
    if(c.lockEnabled.value){
      Get.offAll(()=>const LockView());
    }else{
      Get.offAll(()=>const MainView());
    }
  }
  @override Widget build(BuildContext context)=>Scaffold(
    body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
      Container(width:110,height:110,
        decoration:BoxDecoration(borderRadius:BorderRadius.circular(28),
          gradient:const LinearGradient(colors:[Color(0xFF7C3AED),Color(0xFF4C1D95)])),
        child:const Icon(Icons.account_balance_wallet_rounded,
          size:56,color:Color(0xFFD4F542))),
      const SizedBox(height:20),
      const Text('ExpenseX',style:TextStyle(fontSize:32,fontWeight:FontWeight.bold)),
      const SizedBox(height:24),const CircularProgressIndicator(),
    ])));
}
