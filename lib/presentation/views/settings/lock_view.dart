import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';

class LockView extends StatefulWidget {
  const LockView({super.key});
  @override State<LockView> createState()=>_LockViewState();
}
class _LockViewState extends State<LockView> {
  final _pin=TextEditingController();
  Future<void> _unlock() async {
    final c=Get.find<AppController>();
    if(await c.verifyPin(_pin.text)){
      Get.offAll(()=>const MainView());
    }else{
      Get.snackbar('ExpenseX','wrongPin'.tr);
    }
  }
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(body:SafeArea(child:Center(child:SingleChildScrollView(
      padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,
        children:[
          ClipRRect(borderRadius:BorderRadius.circular(24),
            child:Image.asset('assets/icon.png',width:90,height:90)),
          const SizedBox(height:20),
          Text('appLock'.tr,style:Theme.of(context).textTheme.headlineSmall
            ?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:24),
          TextField(controller:_pin,obscureText:true,
            keyboardType:TextInputType.number,maxLength:6,
            decoration:InputDecoration(labelText:'enterPin'.tr,
              hintText:'pinHint'.tr,prefixIcon:const Icon(Icons.lock_outline))),
          const SizedBox(height:16),
          SizedBox(width:double.infinity,child:FilledButton(
            onPressed:_unlock,child:Text('unlock'.tr))),
          if(c.biometricEnabled.value) ...[
            const SizedBox(height:12),
            OutlinedButton.icon(icon:const Icon(Icons.fingerprint),
              label:Text('biometric'.tr),onPressed:() async {
                if(await c.biometricUnlock()){
                  Get.offAll(()=>const MainView());
                }
              }),
          ],
        ])))));
  }
}
