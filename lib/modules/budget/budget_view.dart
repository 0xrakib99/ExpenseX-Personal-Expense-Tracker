import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/services/finance_service.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';

class BudgetView extends StatelessWidget {
  const BudgetView({super.key});
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text('budget'.tr)),
      body:Obx((){
        final overall=c.budgetFor(null);
        final cats=c.aliveCategories; final cur=c.currency.value;
        final lang=c.lang.value;
        // read budgets observable
        final _=c.budgets.length;
        return ListView(padding:const EdgeInsets.all(16),children:[
          Text('monthlyBudget'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:10),
          if(overall==null)
            Card(child:ListTile(
              leading:const Icon(Icons.pie_chart_outline),
              title:Text('noBudget'.tr),subtitle:Text('noBudgetHint'.tr),
              trailing:FilledButton(onPressed:()=>_edit(context,c,null),
                child:Text('setBudget'.tr))))
          else
            _budgetCard(context,c,null,overall.amountMinor,cur),
          const SizedBox(height:20),
          Text('categoryBudgets'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:10),
          for(final cat in cats)
            Builder(builder:(_){
              final b=c.budgetFor(cat.id);
              if(b==null){
                return Card(child:ListTile(
                  leading:CircleAvatar(
                    backgroundColor:Color(cat.colorValue).withValues(alpha:.15),
                    child:Icon(categoryIcon(cat.iconKey),
                      color:Color(cat.colorValue))),
                  title:Text(cat.name(lang)),
                  subtitle:Text('noBudget'.tr),
                  trailing:IconButton(icon:const Icon(Icons.add_circle_outline),
                    tooltip:'setBudget'.tr,
                    onPressed:()=>_edit(context,c,cat.id))));
              }
              return _budgetCard(context,c,cat.id,b.amountMinor,cur,
                title:cat.name(lang));
            }),
          const SizedBox(height:16),
          OutlinedButton.icon(icon:const Icon(Icons.notifications_outlined),
            label:Text('allowNotifications'.tr),onPressed:() async {
              final ok=await c.notifications.requestPermission();
              Get.snackbar('ExpenseX',ok?'saved'.tr:'notifications'.tr);
            }),
        ]);
      }));
  }
  Widget _budgetCard(BuildContext context,AppController c,String? catId,
      int amount,String cur,{String? title}){
    final spent=c.spentFor(catId);
    final remaining=amount-spent;
    final progress=FinanceService.budgetProgress(spent,amount);
    final pct=amount<=0?0:(spent*100/amount).round();
    final color=pct>=100?Colors.red:pct>=80?Colors.orange
      :Theme.of(context).colorScheme.primary;
    return Card(child:Padding(padding:const EdgeInsets.all(16),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          Expanded(child:Text(title??'monthlyBudget'.tr,
            style:const TextStyle(fontWeight:FontWeight.bold))),
          if(pct>=100) Chip(label:Text('overBudget'.tr),
            backgroundColor:Colors.red.withValues(alpha:.12))
          else if(pct>=80) Chip(label:Text('nearBudget'.tr),
            backgroundColor:Colors.orange.withValues(alpha:.15)),
          IconButton(icon:const Icon(Icons.edit_outlined),
            tooltip:'edit'.tr,onPressed:()=>_edit(context,c,catId,amount)),
          IconButton(icon:const Icon(Icons.delete_outline),
            tooltip:'delete'.tr,onPressed:() async {
              final b=c.budgetFor(catId);
              if(b!=null&&await confirmDelete(context)){
                await c.deleteBudget(b);
              }
            }),
        ]),
        Text('${'spent'.tr}: ${money(spent,cur)} / ${money(amount,cur)} ($pct%)'),
        const SizedBox(height:10),
        LinearProgressIndicator(value:progress,minHeight:10,color:color,
          borderRadius:BorderRadius.circular(8)),
        const SizedBox(height:8),
        Text('${'remaining'.tr}: ${money(remaining,cur)}',
          style:TextStyle(fontWeight:FontWeight.w600,
            color:remaining<0?Colors.red:null)),
      ])));
  }
  Future<void> _edit(BuildContext context,AppController c,String? catId,
      [int? current]) async {
    final ctrl=TextEditingController(text:current==null?''
      :(current/100).toStringAsFixed(current%100==0?0:2));
    final form=GlobalKey<FormState>();
    await Get.dialog(AlertDialog(title:Text('setBudget'.tr),
      content:Form(key:form,child:TextFormField(controller:ctrl,
        keyboardType:const TextInputType.numberWithOptions(decimal:true),
        decoration:InputDecoration(labelText:'amount'.tr),
        validator:(v)=>parseAmountMinor(v??'')==null?'amountInvalid'.tr:null)),
      actions:[
        TextButton(onPressed:()=>Get.back(),child:Text('cancel'.tr)),
        FilledButton(onPressed:() async {
          if(!form.currentState!.validate()) return;
          await c.setBudget(catId,parseAmountMinor(ctrl.text)!);
          Get.back(); Get.snackbar('ExpenseX','saved'.tr);
        },child:Text('save'.tr)),
      ]));
  }
}
