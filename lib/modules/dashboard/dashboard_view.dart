import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../../app/services/finance_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';
import '../budget/budget_view.dart';
import '../categories/categories_view.dart';
import '../reports/reports_view.dart';
import '../settings/settings_view.dart';
import '../transactions/transactions_view.dart';

class MainView extends StatefulWidget {
  const MainView({super.key});
  @override State<MainView> createState()=>_MainViewState();
}
class _MainViewState extends State<MainView> {
  int _index=0;
  @override Widget build(BuildContext context){
    final pages=[DashboardView(onSeeAll:()=>setState(()=>_index=1)),
      const TransactionsView(),const BudgetView(),const ReportsView(),
      const SettingsView()];
    return Scaffold(body:IndexedStack(index:_index,children:pages),
      bottomNavigationBar:NavigationBar(selectedIndex:_index,
        onDestinationSelected:(i)=>setState(()=>_index=i),destinations:[
          NavigationDestination(icon:const Icon(Icons.home_outlined),
            selectedIcon:const Icon(Icons.home),label:'dashboard'.tr),
          NavigationDestination(icon:const Icon(Icons.history),
            label:'history'.tr),
          NavigationDestination(icon:const Icon(Icons.pie_chart_outline),
            selectedIcon:const Icon(Icons.pie_chart),label:'budget'.tr),
          NavigationDestination(icon:const Icon(Icons.bar_chart_outlined),
            selectedIcon:const Icon(Icons.bar_chart),label:'reports'.tr),
          NavigationDestination(icon:const Icon(Icons.settings_outlined),
            selectedIcon:const Icon(Icons.settings),label:'settings'.tr),
        ]));
  }
}

class DashboardView extends StatelessWidget {
  const DashboardView({super.key,this.onSeeAll});
  final VoidCallback? onSeeAll;
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(
      appBar:AppBar(title:const Text('ExpenseX',
        style:TextStyle(fontWeight:FontWeight.bold)),
        actions:[IconButton(icon:const Icon(Icons.category_outlined),
          tooltip:'categories'.tr,
          onPressed:()=>Get.to(()=>const CategoriesView()))]),
      body:Obx((){
        final totals=c.totals; final month=c.monthTotals;
        final recent=c.aliveTxs.take(5).toList();
        final cur=c.currency.value; final lang=c.lang.value;
        final name=c.profileName.value;
        final six=FinanceService.lastSixMonths(c.txs,DateTime.now());
        final maxV=six.fold<double>(1,(m,e){
          final v=(e.$2.income>e.$2.expense?e.$2.income:e.$2.expense)/100;
          return v>m?v:m;
        });
        return ListView(padding:const EdgeInsets.all(16),children:[
          Text(name.isEmpty?'welcome'.tr:'${'hello'.tr}, $name',
            style:Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:16),
          Container(padding:const EdgeInsets.all(22),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(24),
              gradient:const LinearGradient(colors:
                [AppTheme.purple,AppTheme.purpleDark])),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('balance'.tr,style:const TextStyle(color:Colors.white70)),
              Text(money(totals.balance,cur),style:const TextStyle(
                color:Colors.white,fontSize:34,fontWeight:FontWeight.bold)),
              const SizedBox(height:18),
              Row(children:[
                Expanded(child:_mini('income'.tr,money(month.income,cur),
                  Icons.arrow_downward)),
                Expanded(child:_mini('expense'.tr,money(month.expense,cur),
                  Icons.arrow_upward)),
              ]),
              Text('thisMonth'.tr,style:const TextStyle(color:Colors.white60,
                fontSize:12)),
            ])),
          const SizedBox(height:20),
          Text('quickAdd'.tr,style:Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:10),
          Row(children:[
            Expanded(child:FilledButton.icon(
              icon:const Icon(Icons.add),label:Text('addExpense'.tr),
              onPressed:()=>Get.to(()=>const TxFormView()))),
            const SizedBox(width:12),
            Expanded(child:OutlinedButton.icon(
              icon:const Icon(Icons.add),label:Text('addIncome'.tr),
              onPressed:()=>Get.to(()=>const TxFormView(
                initialType:TxType.income)))),
          ]),
          const SizedBox(height:12),
          Row(children:[
            Expanded(child:OutlinedButton.icon(
              icon:const Icon(Icons.category_outlined),
              label:Text('categories'.tr),
              onPressed:()=>Get.to(()=>const CategoriesView()))),
            const SizedBox(width:12),
            Expanded(child:OutlinedButton.icon(
              icon:const Icon(Icons.pie_chart_outline),label:Text('budget'.tr),
              onPressed:()=>Get.to(()=>const BudgetView()))),
          ]),
          const SizedBox(height:24),
          Text('monthlySummary'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          const SizedBox(height:12),
          Card(child:Padding(padding:const EdgeInsets.all(16),
            child:SizedBox(height:190,child:BarChart(BarChartData(
              maxY:maxV*1.2,gridData:const FlGridData(show:false),
              borderData:FlBorderData(show:false),
              titlesData:FlTitlesData(
                topTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                rightTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                leftTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                bottomTitles:AxisTitles(sideTitles:SideTitles(showTitles:true,
                  getTitlesWidget:(v,meta){
                    final i=v.toInt();
                    if(i<0||i>=six.length) return const SizedBox();
                    return Padding(padding:const EdgeInsets.only(top:6),
                      child:Text(DateFormat('MMM',lang=='bn'?'bn':'en')
                        .format(six[i].$1),style:const TextStyle(fontSize:11)));
                  }))),
              barGroups:[for(var i=0;i<six.length;i++)
                BarChartGroupData(x:i,barRods:[
                  BarChartRodData(toY:six[i].$2.income/100,width:9,
                    color:Colors.green.shade400,
                    borderRadius:BorderRadius.circular(4)),
                  BarChartRodData(toY:six[i].$2.expense/100,width:9,
                    color:AppTheme.purple,
                    borderRadius:BorderRadius.circular(4)),
                ])]))))),
          const SizedBox(height:20),
          Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
            Text('recent'.tr,style:Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight:FontWeight.bold)),
            TextButton(onPressed:onSeeAll,child:Text('seeAll'.tr)),
          ]),
          if(recent.isEmpty)
            EmptyState(title:'noTransactions'.tr,hint:'noTransactionsHint'.tr)
          else
            for(final t in recent)
              TxTile(tx:t,onTap:()=>Get.to(()=>TxDetailsView(tx:t))),
          const SizedBox(height:24),
        ]);
      }),
      floatingActionButton:FloatingActionButton(
        onPressed:()=>Get.to(()=>const TxFormView()),
        child:const Icon(Icons.add)),
    );
  }
  Widget _mini(String label,String value,IconData icon)=>Row(children:[
    CircleAvatar(radius:16,backgroundColor:Colors.white24,
      child:Icon(icon,color:Colors.white,size:16)),
    const SizedBox(width:8),
    Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(label,style:const TextStyle(color:Colors.white70,fontSize:12)),
      Text(value,style:const TextStyle(color:Colors.white,
        fontWeight:FontWeight.bold),overflow:TextOverflow.ellipsis),
    ]))]);
}
