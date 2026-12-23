import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../utils/format_utils.dart';

IconData categoryIcon(String key){
  switch(key){
    case 'food': return Icons.restaurant_rounded;
    case 'shopping': return Icons.shopping_bag_rounded;
    case 'transport': return Icons.directions_bus_rounded;
    case 'education': return Icons.school_rounded;
    case 'health': return Icons.favorite_rounded;
    case 'entertainment': return Icons.movie_rounded;
    case 'bills': return Icons.receipt_long_rounded;
    case 'salary': return Icons.payments_rounded;
    case 'business': return Icons.business_center_rounded;
    default: return Icons.category_rounded;
  }
}
const categoryIconKeys=['food','shopping','transport','education','health',
  'entertainment','bills','salary','business','other'];
const categoryColors=[0xFF6C3CE9,0xFFFF7043,0xFF42A5F5,0xFF26A69A,0xFFEF5350,
  0xFFFFCA28,0xFF66BB6A,0xFFAB47BC];

class TxTile extends StatelessWidget {
  const TxTile({super.key,required this.tx,this.onTap});
  final Tx tx; final VoidCallback? onTap;
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    final cat=c.categoryOf(tx.categoryId);
    final income=tx.type==TxType.income;
    return Card(child:ListTile(
      onTap:onTap,
      leading:CircleAvatar(backgroundColor:Color(cat.colorValue).withValues(alpha:.15),
        child:Icon(categoryIcon(cat.iconKey),color:Color(cat.colorValue))),
      title:Text(tx.title,maxLines:1,overflow:TextOverflow.ellipsis,
        style:const TextStyle(fontWeight:FontWeight.w600)),
      subtitle:Text('${cat.name(c.lang.value)} • ${fmtDate(tx.date,c.lang.value)}'),
      trailing:Text('${income?'+':'-'}${money(tx.amountMinor,c.currency.value)}',
        style:TextStyle(fontWeight:FontWeight.bold,
          color:income?Colors.green.shade600:Colors.red.shade500)),
    ));
  }
}
class EmptyState extends StatelessWidget {
  const EmptyState({super.key,required this.title,required this.hint});
  final String title,hint;
  @override Widget build(BuildContext context)=>Center(child:Padding(
    padding:const EdgeInsets.all(32),child:Column(mainAxisSize:MainAxisSize.min,
      children:[Icon(Icons.account_balance_wallet_outlined,size:64,
        color:Theme.of(context).colorScheme.primary),
        const SizedBox(height:16),
        Text(title,style:Theme.of(context).textTheme.titleMedium,
          textAlign:TextAlign.center),
        const SizedBox(height:8),Text(hint,textAlign:TextAlign.center)])));
}
Future<bool> confirmDelete(BuildContext context) async =>
  await Get.dialog<bool>(AlertDialog(
    title:Text('confirmDelete'.tr),content:Text('confirmDeleteBody'.tr),
    actions:[TextButton(onPressed:()=>Get.back(result:false),
        child:Text('cancel'.tr)),
      FilledButton(onPressed:()=>Get.back(result:true),
        child:Text('delete'.tr))]))??false;
