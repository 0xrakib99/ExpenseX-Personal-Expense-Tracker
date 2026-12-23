import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';

class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});
  @override State<TransactionsView> createState()=>_TransactionsViewState();
}
class _TransactionsViewState extends State<TransactionsView> {
  String _query=''; TxType? _type; String? _category; DateTimeRange? _range;
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(
      appBar:AppBar(title:Text('history'.tr)),
      body:Column(children:[
        Padding(padding:const EdgeInsets.fromLTRB(16,8,16,0),
          child:TextField(onChanged:(v)=>setState(()=>_query=v.toLowerCase()),
            decoration:InputDecoration(hintText:'search'.tr,
              prefixIcon:const Icon(Icons.search)))),
        SingleChildScrollView(scrollDirection:Axis.horizontal,
          padding:const EdgeInsets.all(12),child:Row(children:[
            ChoiceChip(label:Text('all'.tr),selected:_type==null,
              onSelected:(_)=>setState(()=>_type=null)),
            const SizedBox(width:8),
            ChoiceChip(label:Text('income'.tr),selected:_type==TxType.income,
              onSelected:(_)=>setState(()=>_type=TxType.income)),
            const SizedBox(width:8),
            ChoiceChip(label:Text('expense'.tr),selected:_type==TxType.expense,
              onSelected:(_)=>setState(()=>_type=TxType.expense)),
            const SizedBox(width:8),
            ActionChip(avatar:const Icon(Icons.date_range,size:18),
              label:Text(_range==null?'filterDate'.tr:
                '${fmtDate(_range!.start,c.lang.value)} - ${fmtDate(_range!.end,c.lang.value)}'),
              onPressed:() async {
                final r=await showDateRangePicker(context:context,
                  firstDate:DateTime(2000),lastDate:DateTime(2100));
                if(r!=null){ setState(()=>_range=r); }
              }),
            if(_range!=null) IconButton(icon:const Icon(Icons.clear),
              tooltip:'clear'.tr,onPressed:()=>setState(()=>_range=null)),
          ])),
        SizedBox(height:44,child:Obx((){
          final cats=c.aliveCategories; final lang=c.lang.value;
          return ListView(scrollDirection:Axis.horizontal,
            padding:const EdgeInsets.symmetric(horizontal:12),children:[
              ChoiceChip(label:Text('all'.tr),selected:_category==null,
                onSelected:(_)=>setState(()=>_category=null)),
              for(final cat in cats) Padding(
                padding:const EdgeInsets.only(left:8),
                child:ChoiceChip(label:Text(cat.name(lang)),
                  selected:_category==cat.id,
                  onSelected:(_)=>setState(()=>_category=cat.id))),
            ]);
        })),
        Expanded(child:Obx((){
          c.lang.value;
          var list=c.aliveTxs.where((t){
            if(_type!=null&&t.type!=_type) return false;
            if(_category!=null&&t.categoryId!=_category) return false;
            if(_range!=null){
              final end=_range!.end.add(const Duration(days:1));
              if(t.date.isBefore(_range!.start)||!t.date.isBefore(end)){ return false; }
            }
            if(_query.isNotEmpty&&
              !'${t.title} ${t.note}'.toLowerCase().contains(_query)){ return false; }
            return true;
          }).toList();
          if(list.isEmpty){
            return EmptyState(title:'noTransactions'.tr,
              hint:'noTransactionsHint'.tr);
          }
          return ListView.builder(padding:const EdgeInsets.all(16),
            itemCount:list.length,itemBuilder:(_,i)=>TxTile(tx:list[i],
              onTap:()=>Get.to(()=>TxDetailsView(tx:list[i]))));
        })),
      ]),
      floatingActionButton:FloatingActionButton(
        onPressed:()=>Get.to(()=>const TxFormView()),
        child:const Icon(Icons.add)),
    );
  }
}

class TxFormView extends StatefulWidget {
  const TxFormView({super.key,this.existing,this.initialType=TxType.expense});
  final Tx? existing; final TxType initialType;
  @override State<TxFormView> createState()=>_TxFormViewState();
}
class _TxFormViewState extends State<TxFormView> {
  final _form=GlobalKey<FormState>();
  late final _title=TextEditingController(text:widget.existing?.title??'');
  late final _amount=TextEditingController(text:widget.existing==null?''
    :(widget.existing!.amountMinor/100).toStringAsFixed(
      widget.existing!.amountMinor%100==0?0:2));
  late final _note=TextEditingController(text:widget.existing?.note??'');
  late TxType _type=widget.existing?.type??widget.initialType;
  late String _category=widget.existing?.categoryId??'food';
  late DateTime _date=widget.existing?.date??DateTime.now();
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(
      appBar:AppBar(title:Text(widget.existing==null
        ?'addTransaction'.tr:'editTransaction'.tr)),
      body:Form(key:_form,child:ListView(padding:const EdgeInsets.all(20),
        children:[
          SegmentedButton<TxType>(
            segments:[ButtonSegment(value:TxType.expense,label:Text('expense'.tr),
                icon:const Icon(Icons.arrow_upward)),
              ButtonSegment(value:TxType.income,label:Text('income'.tr),
                icon:const Icon(Icons.arrow_downward))],
            selected:{_type},onSelectionChanged:(s)=>setState(()=>_type=s.first)),
          const SizedBox(height:20),
          TextFormField(controller:_amount,keyboardType:
            const TextInputType.numberWithOptions(decimal:true),
            decoration:InputDecoration(labelText:'amount'.tr,
              prefixIcon:const Icon(Icons.payments_outlined)),
            validator:(v)=>parseAmountMinor(v??'')==null?'amountInvalid'.tr:null),
          const SizedBox(height:16),
          TextFormField(controller:_title,
            decoration:InputDecoration(labelText:'title'.tr,
              prefixIcon:const Icon(Icons.title)),
            validator:(v)=>(v==null||v.trim().isEmpty)?'titleRequired'.tr:null),
          const SizedBox(height:16),
          Obx((){
            final cats=c.aliveCategories; final lang=c.lang.value;
            if(!cats.any((e)=>e.id==_category)&&cats.isNotEmpty){
              _category=cats.first.id;
            }
            return DropdownButtonFormField<String>(initialValue:_category,
              decoration:InputDecoration(labelText:'category'.tr),
              items:cats.map((cat)=>DropdownMenuItem(value:cat.id,
                child:Row(children:[Icon(categoryIcon(cat.iconKey),
                  color:Color(cat.colorValue)),const SizedBox(width:10),
                  Text(cat.name(lang))]))).toList(),
              onChanged:(v)=>setState(()=>_category=v!));
          }),
          const SizedBox(height:16),
          ListTile(contentPadding:EdgeInsets.zero,
            leading:const Icon(Icons.calendar_month_outlined),
            title:Text('date'.tr),subtitle:Text(fmtDate(_date,c.lang.value)),
            trailing:const Icon(Icons.chevron_right),
            onTap:() async {
              final d=await showDatePicker(context:context,initialDate:_date,
                firstDate:DateTime(2000),lastDate:DateTime(2100));
              if(d!=null){ setState(()=>_date=DateTime(d.year,d.month,d.day,
                _date.hour,_date.minute)); }
            }),
          ExpansionTile(title:Text('note'.tr),children:[
            TextFormField(controller:_note,maxLines:3,
              decoration:InputDecoration(labelText:'note'.tr))]),
          const SizedBox(height:24),
          FilledButton(onPressed:() async {
            if(!_form.currentState!.validate()) return;
            final now=DateTime.now();
            final tx=widget.existing?.copyWith(type:_type,
                amountMinor:parseAmountMinor(_amount.text)!,
                categoryId:_category,title:_title.text.trim(),
                note:_note.text.trim(),date:_date,updatedAt:now) ??
              Tx(id:newId('tx'),type:_type,
                amountMinor:parseAmountMinor(_amount.text)!,
                categoryId:_category,title:_title.text.trim(),
                note:_note.text.trim(),date:_date,updatedAt:now);
            await c.saveTx(tx);
            Get.back();
            Get.snackbar('ExpenseX','saved'.tr);
          },child:Text('save'.tr)),
        ])));
  }
}

class TxDetailsView extends StatelessWidget {
  const TxDetailsView({super.key,required this.tx});
  final Tx tx;
  @override Widget build(BuildContext context){
    final c=Get.find<AppController>();
    return Scaffold(appBar:AppBar(title:Text('details'.tr)),
      body:Obx((){
        final current=c.txs.firstWhere((e)=>e.id==tx.id,orElse:()=>tx);
        final cat=c.categoryOf(current.categoryId);
        final income=current.type==TxType.income;
        return ListView(padding:const EdgeInsets.all(20),children:[
          Center(child:CircleAvatar(radius:40,
            backgroundColor:Color(cat.colorValue).withValues(alpha:.15),
            child:Icon(categoryIcon(cat.iconKey),size:40,
              color:Color(cat.colorValue)))),
          const SizedBox(height:16),
          Text(current.title,textAlign:TextAlign.center,
            style:Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight:FontWeight.bold)),
          Text('${income?'+':'-'}${money(current.amountMinor,c.currency.value)}',
            textAlign:TextAlign.center,
            style:TextStyle(fontSize:28,fontWeight:FontWeight.bold,
              color:income?Colors.green.shade600:Colors.red.shade500)),
          const SizedBox(height:24),
          Card(child:Column(children:[
            ListTile(title:Text('category'.tr),
              trailing:Text(cat.name(c.lang.value))),
            ListTile(title:Text('date'.tr),
              trailing:Text(fmtDate(current.date,c.lang.value))),
            ListTile(title:Text(income?'income'.tr:'expense'.tr),
              trailing:Text(money(current.amountMinor,c.currency.value))),
            if(current.note.isNotEmpty)
              ListTile(title:Text('note'.tr),subtitle:Text(current.note)),
          ])),
          const SizedBox(height:24),
          FilledButton.icon(icon:const Icon(Icons.edit),label:Text('edit'.tr),
            onPressed:()=>Get.to(()=>TxFormView(existing:current))),
          const SizedBox(height:12),
          OutlinedButton.icon(icon:const Icon(Icons.delete_outline),
            label:Text('delete'.tr),onPressed:() async {
              if(await confirmDelete(context)){
                await c.deleteTx(current); Get.back();
                Get.snackbar('ExpenseX','deleted'.tr);
              }
            }),
        ]);
      }));
  }
}
