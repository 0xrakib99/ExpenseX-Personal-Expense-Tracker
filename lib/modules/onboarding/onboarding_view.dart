import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../dashboard/dashboard_view.dart';

class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});
  @override State<OnboardingView> createState()=>_OnboardingViewState();
}
class _OnboardingViewState extends State<OnboardingView> {
  final _page=PageController(); final _name=TextEditingController();
  int _index=0;
  Future<void> _finish() async {
    await Get.find<AppController>().completeOnboarding(_name.text);
    Get.offAll(()=>const MainView());
  }
  @override Widget build(BuildContext context){
    final pages=[
      (Icons.account_balance_wallet_rounded,'onboard1Title','onboard1Body'),
      (Icons.pie_chart_rounded,'onboard2Title','onboard2Body'),
      (Icons.bar_chart_rounded,'onboard3Title','onboard3Body'),
    ];
    return Scaffold(body:SafeArea(child:Padding(padding:const EdgeInsets.all(24),
      child:Column(children:[
        Align(alignment:Alignment.centerRight,
          child:TextButton(onPressed:_finish,child:Text('skip'.tr))),
        Expanded(child:PageView.builder(controller:_page,
          onPageChanged:(i)=>setState(()=>_index=i),itemCount:pages.length,
          itemBuilder:(_,i)=>Column(mainAxisAlignment:MainAxisAlignment.center,
            children:[
              CircleAvatar(radius:56,backgroundColor:
                Theme.of(context).colorScheme.primaryContainer,
                child:Icon(pages[i].$1,size:56,
                  color:Theme.of(context).colorScheme.primary)),
              const SizedBox(height:28),
              Text(pages[i].$2.tr,textAlign:TextAlign.center,
                style:Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight:FontWeight.bold)),
              const SizedBox(height:12),
              Text(pages[i].$3.tr,textAlign:TextAlign.center),
            ]))),
        Row(mainAxisAlignment:MainAxisAlignment.center,
          children:List.generate(pages.length,(i)=>Container(
            width:_index==i?24:8,height:8,margin:const EdgeInsets.all(4),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(8),
              color:_index==i?Theme.of(context).colorScheme.primary
                :Theme.of(context).colorScheme.outlineVariant)))),
        const SizedBox(height:16),
        if(_index==pages.length-1)
          TextField(controller:_name,decoration:InputDecoration(
            labelText:'nameOptional'.tr,prefixIcon:const Icon(Icons.person_outline))),
        const SizedBox(height:16),
        SizedBox(width:double.infinity,child:FilledButton(
          onPressed:(){
            if(_index<pages.length-1){
              _page.nextPage(duration:const Duration(milliseconds:300),
                curve:Curves.easeOut);
            }else{ _finish(); }
          },
          child:Text(_index<pages.length-1?'next'.tr:'getStarted'.tr))),
      ]))));
  }
}
