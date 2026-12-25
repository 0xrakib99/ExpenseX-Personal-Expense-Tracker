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
  // Rakib's logo (already carries the ExpenseX name, so no duplicate
  // title text under it).
  @override Widget build(BuildContext context)=>Scaffold(
    body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
      Image.asset('assets/icon/expensex_logo.png',
        key:const Key('splashLogo'),width:180,height:180),
      const SizedBox(height:28),const CircularProgressIndicator(),
    ])));
}
