import 'dart:convert';
import 'dart:io';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/services/export_service.dart';
import '../../app/services/finance_service.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';

class ReportsView extends StatefulWidget {
  const ReportsView({super.key});
  @override State<ReportsView> createState()=>_ReportsViewState();
}
class _ReportsViewState extends State<ReportsView> {
  ReportPeriod _period=ReportPeriod.monthly;
  Future<void> _share(String name,List<int> bytes,String mime) async {
    if(kIsWeb){
      await SharePlus.instance.share(ShareParams(
        files:[XFile.fromData(Uint8List.fromList(bytes),name:name,mimeType:mime)],
        subject:name));
      return;
    }
    final dir=await getTemporaryDirectory();
    final f=File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    await SharePlus.instance.share(ShareParams(
      files:[XFile(f.path,mimeType:mime)],subject:name));
  }
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text('reports'.tr)),
      body:Obx((){
        final now=DateTime.now();
        final list=FinanceService.inPeriod(c.txs,_period,now);
        final totals=FinanceService.totals(list);
        final byCat=FinanceService.expenseByCategory(list);
        final cur=c.currency.value; final lang=c.lang.value;
        final (start,end)=FinanceService.rangeFor(_period,now);
        final days=end.difference(start).inDays.clamp(1,366);
        final avg=totals.expense~/days;
        String top='-';
        if(byCat.isNotEmpty){
          final e=byCat.entries.reduce((a,b)=>a.value>=b.value?a:b);
          top='${c.categoryOf(e.key).name(lang)} (${money(e.value,cur)})';
        }
        final maxV=(totals.income>totals.expense?totals.income:totals.expense)/100;
        return ListView(padding:const EdgeInsets.all(16),children:[
          SegmentedButton<ReportPeriod>(
            segments:[ButtonSegment(value:ReportPeriod.daily,label:Text('daily'.tr)),
              ButtonSegment(value:ReportPeriod.weekly,label:Text('weekly'.tr)),
              ButtonSegment(value:ReportPeriod.monthly,label:Text('monthly'.tr))],
            selected:{_period},
            onSelectionChanged:(s)=>setState(()=>_period=s.first)),
          const SizedBox(height:16),
          Row(children:[
            Expanded(child:_stat(context,'income'.tr,money(totals.income,cur),
              Colors.green.shade600)),
            const SizedBox(width:12),
            Expanded(child:_stat(context,'expense'.tr,money(totals.expense,cur),
              Colors.red.shade500)),
          ]),
          const SizedBox(height:12),
          _stat(context,'balance'.tr,money(totals.balance,cur),
            Theme.of(context).colorScheme.primary),
          const SizedBox(height:20),
          Text('incomeVsExpense'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          Card(child:Padding(padding:const EdgeInsets.all(16),
            child:SizedBox(height:180,child:BarChart(BarChartData(
              maxY:(maxV<=0?1:maxV)*1.2,
              gridData:const FlGridData(show:false),
              borderData:FlBorderData(show:false),
              titlesData:FlTitlesData(
                topTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                rightTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                leftTitles:const AxisTitles(sideTitles:SideTitles(showTitles:false)),
                bottomTitles:AxisTitles(sideTitles:SideTitles(showTitles:true,
                  getTitlesWidget:(v,meta)=>Padding(
                    padding:const EdgeInsets.only(top:6),
                    child:Text(v.toInt()==0?'income'.tr:'expense'.tr,
                      style:const TextStyle(fontSize:11)))))),
              barGroups:[
                BarChartGroupData(x:0,barRods:[BarChartRodData(
                  toY:totals.income/100,width:36,color:Colors.green.shade400,
                  borderRadius:BorderRadius.circular(8))]),
                BarChartGroupData(x:1,barRods:[BarChartRodData(
                  toY:totals.expense/100,width:36,
                  color:Theme.of(context).colorScheme.primary,
                  borderRadius:BorderRadius.circular(8))]),
              ]))))),
          const SizedBox(height:20),
          Text('byCategory'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          if(byCat.isEmpty)
            EmptyState(title:'noTransactions'.tr,hint:'noTransactionsHint'.tr)
          else Card(child:Padding(padding:const EdgeInsets.all(16),
            child:Column(children:[
              SizedBox(height:190,child:PieChart(PieChartData(
                sectionsSpace:2,centerSpaceRadius:42,
                sections:byCat.entries.map((e){
                  final cat=c.categoryOf(e.key);
                  return PieChartSectionData(value:e.value/100,
                    color:Color(cat.colorValue),radius:58,
                    title:'${(e.value*100/totals.expense).round()}%',
                    titleStyle:const TextStyle(color:Colors.white,
                      fontWeight:FontWeight.bold,fontSize:12));
                }).toList()))),
              const SizedBox(height:12),
              for(final e in byCat.entries)
                ListTile(dense:true,
                  leading:CircleAvatar(radius:10,
                    backgroundColor:Color(c.categoryOf(e.key).colorValue)),
                  title:Text(c.categoryOf(e.key).name(lang)),
                  trailing:Text(money(e.value,cur),
                    style:const TextStyle(fontWeight:FontWeight.bold))),
            ]))),
          const SizedBox(height:20),
          Text('statistics'.tr,style:Theme.of(context)
            .textTheme.titleMedium?.copyWith(fontWeight:FontWeight.bold)),
          Card(child:Column(children:[
            ListTile(title:Text('transactions'.tr),
              trailing:Text('${list.length}')),
            ListTile(title:Text('avgPerDay'.tr),
              trailing:Text(money(avg,cur))),
            ListTile(title:Text('topCategory'.tr),trailing:Text(top)),
          ])),
          const SizedBox(height:16),
          Row(children:[
            Expanded(child:OutlinedButton.icon(
              icon:const Icon(Icons.table_chart_outlined),
              label:Text('exportCsv'.tr),onPressed:() async {
                final csv=ExportService.csv(list,c.categoryMap,lang);
                await _share('expensex-report.csv',utf8.encode(csv),'text/csv');
              })),
            const SizedBox(width:12),
            Expanded(child:FilledButton.icon(
              icon:const Icon(Icons.picture_as_pdf_outlined),
              label:Text('exportPdf'.tr),onPressed:() async {
                final bytes=await ExportService.pdf(txs:list,
                  cats:c.categoryMap,lang:lang,currency:cur,
                  title:_period.name,income:totals.income,
                  expense:totals.expense);
                await _share('expensex-report.pdf',bytes,'application/pdf');
              })),
          ]),
          const SizedBox(height:24),
        ]);
      }));
  }
  Widget _stat(BuildContext context,String label,String value,Color color)=>
    Card(child:Padding(padding:const EdgeInsets.all(16),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(label,style:TextStyle(color:color,fontWeight:FontWeight.w600)),
        const SizedBox(height:6),
        Text(value,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold),
          overflow:TextOverflow.ellipsis),
      ])));
}
