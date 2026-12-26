import 'dart:convert';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/data/services/backup_service.dart';
import 'package:expensex/data/services/export_service.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/data/services/pin_service.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:flutter_test/flutter_test.dart';

Tx tx(String id,TxType type,int minor,String cat,DateTime date,
  {bool deleted=false,DateTime? updated,String title='T'})=>Tx(id:id,type:type,
  amountMinor:minor,categoryId:cat,title:title,date:date,
  updatedAt:updated??date,deleted:deleted);

void main(){
  // Hand-computed fixture:
  // income 50000.00 salary + 1500.50 business = 51500.50
  // expense 1200.25 food + 300 transport + 99.75 food = 1600.00
  // balance = 49900.50 ; deleted 999 expense ignored
  final fixture=[
    tx('1',TxType.income,5000000,'salary',DateTime(2026,12,1)),
    tx('2',TxType.income,150050,'business',DateTime(2026,12,2)),
    tx('3',TxType.expense,120025,'food',DateTime(2026,12,2)),
    tx('4',TxType.expense,30000,'transport',DateTime(2026,12,3)),
    tx('5',TxType.expense,9975,'food',DateTime(2026,12,31,23,59)),
    tx('6',TxType.expense,99900,'food',DateTime(2026,12,3),deleted:true),
    tx('7',TxType.expense,50000,'bills',DateTime(2027,1,1)),
  ];
  test('hand-computed balance and month totals',(){
    final all=FinanceService.totals(fixture);
    expect(all.income,5150050); expect(all.expense,210000);
    expect(all.balance,4940050);
    final dec=FinanceService.monthTotals(fixture,DateTime(2026,12,15));
    expect(dec.income,5150050); expect(dec.expense,160000);
    expect(dec.balance,4990050);
    expect(FinanceService.categoryExpense(fixture,'food',DateTime(2026,12,15)),
      130000);
  });
  test('daily weekly monthly boundaries',(){
    // 2026-12-23 is Wednesday; week Mon 21 - Sun 27
    final list=[
      tx('a',TxType.expense,100,'food',DateTime(2026,12,23,0,0)),
      tx('b',TxType.expense,200,'food',DateTime(2026,12,23,23,59)),
      tx('c',TxType.expense,400,'food',DateTime(2026,12,24)),
      tx('d',TxType.expense,800,'food',DateTime(2026,12,21)),
      tx('e',TxType.expense,1600,'food',DateTime(2026,12,27,23,59)),
      tx('f',TxType.expense,3200,'food',DateTime(2026,12,28)),
      tx('g',TxType.expense,6400,'food',DateTime(2026,11,30,23,59)),
      tx('h',TxType.expense,12800,'food',DateTime(2027,1,1)),
    ];
    final now=DateTime(2026,12,23,12);
    expect(FinanceService.totals(
      FinanceService.inPeriod(list,ReportPeriod.daily,now)).expense,300);
    expect(FinanceService.totals(
      FinanceService.inPeriod(list,ReportPeriod.weekly,now)).expense,
      100+200+400+800+1600);
    expect(FinanceService.totals(
      FinanceService.inPeriod(list,ReportPeriod.monthly,now)).expense,
      100+200+400+800+1600+3200);
  });
  test('budget progress and remaining math',(){
    expect(FinanceService.budgetProgress(80000,100000),0.8);
    expect(FinanceService.budgetProgress(150000,100000),1.0);
    expect(FinanceService.budgetProgress(10,0),0);
  });
  test('edit and delete reverse exactly once via controller',() async {
    final c=AppController(MemoryStore());
    await c.load();
    expect(c.txs,isEmpty); // fresh empty, no demo data
    expect(c.aliveCategories.length,10);
    final t=tx('x',TxType.expense,10000,'food',DateTime(2026,12,5));
    await c.saveTx(t);
    expect(c.totals.balance,-10000);
    await c.saveTx(t.copyWith(amountMinor:25000,type:TxType.income,
      updatedAt:DateTime(2026,12,6)));
    expect(c.totals.income,25000); expect(c.totals.expense,0);
    expect(c.totals.balance,25000);
    await c.deleteTx(c.txs.first);
    expect(c.totals.balance,0); expect(c.aliveTxs,isEmpty);
    expect(c.txs.single.deleted,isTrue); // tombstone kept
  });
  test('csv content',(){
    final cats={for(final c in defaultCategories()) c.id:c};
    final csv=ExportService.csv(fixture.take(3).toList(),cats,'en');
    final lines=csv.trim().split('\n');
    expect(lines.first,'Date,Type,Title,Category,Amount,Note');
    expect(lines.length,4);
    expect(csv,contains('50000.00'));
    expect(csv,contains('-1200.25'));
    expect(csv,contains('Food'));
  });
  test('pdf generation',() async {
    final cats={for(final c in defaultCategories()) c.id:c};
    final bytes=await ExportService.pdf(txs:fixture,cats:cats,lang:'en',
      currency:'BDT',title:'monthly',income:5150050,expense:160000);
    expect(bytes.length,greaterThan(1000));
    expect(String.fromCharCodes(bytes.take(4)),'%PDF');
  });
  test('backup roundtrip, double import, tombstone merge',(){
    final data=BackupData(txs:fixture,categories:defaultCategories(),
      budgets:[Budget(id:'b1',monthKey:'2026-12',amountMinor:200000,
        updatedAt:DateTime(2026,12,1))],settings:{'lang':'bn'});
    final text=BackupService.encode(data);
    final decoded=BackupService.decode(text);
    expect(decoded.txs.length,fixture.length);
    expect(FinanceService.totals(decoded.txs).balance,4940050);
    // double import into itself: nothing changes
    final again=BackupService.merge(decoded,BackupService.decode(text));
    expect(again.added,0); expect(again.updated,0);
    expect(again.data.txs.length,fixture.length);
    // newer tombstone wins over older alive copy
    final tomb=tx('3',TxType.expense,120025,'food',DateTime(2026,12,2),
      deleted:true,updated:DateTime(2026,12,10));
    final merged=BackupService.merge(decoded,BackupData(txs:[tomb],
      categories:[],budgets:[],settings:{}));
    expect(merged.updated,1);
    expect(merged.data.txs.firstWhere((e)=>e.id=='3').deleted,isTrue);
    // older edit does not resurrect
    final old=tx('3',TxType.expense,1,'food',DateTime(2026,12,2),
      updated:DateTime(2026,12,3));
    final merged2=BackupService.merge(merged.data,BackupData(txs:[old],
      categories:[],budgets:[],settings:{}));
    expect(merged2.data.txs.firstWhere((e)=>e.id=='3').deleted,isTrue);
    expect(()=>BackupService.decode('{"format":"nope"}'),
      throwsFormatException);
    expect(()=>BackupService.decode(jsonEncode(
      {'format':'expensex-backup','version':99})),throwsFormatException);
  });
  test('pin hashing',(){
    expect(PinService.validPin('1234'),isTrue);
    expect(PinService.validPin('123'),isFalse);
    expect(PinService.validPin('12a4'),isFalse);
    final h=PinService.hash('1234','salt1');
    expect(h,isNot(contains('1234')));
    expect(PinService.verify('1234','salt1',h),isTrue);
    expect(PinService.verify('9999','salt1',h),isFalse);
  });
}
