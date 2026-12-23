import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../dashboard/dashboard_view.dart';
import '../onboarding/onboarding_view.dart';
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
    if(!c.onboarded.value){
      Get.offAll(()=>const OnboardingView());
    }else if(c.lockEnabled.value){
      Get.offAll(()=>const LockView());
    }else{
      Get.offAll(()=>const MainView());
    }
  }
  @override Widget build(BuildContext context)=>Scaffold(
    body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
      ClipRRect(borderRadius:BorderRadius.circular(28),
        child:Image.asset('assets/icon.png',width:110,height:110)),
      const SizedBox(height:20),
      const Text('ExpenseX',style:TextStyle(fontSize:32,fontWeight:FontWeight.bold)),
      const SizedBox(height:24),const CircularProgressIndicator(),
    ])));
}
