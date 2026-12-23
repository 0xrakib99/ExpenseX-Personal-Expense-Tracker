import '../models/models.dart';

enum ReportPeriod { daily, weekly, monthly }

class Totals { const Totals(this.income,this.expense);
  final int income,expense; int get balance=>income-expense; }

class FinanceService {
  static List<Tx> alive(List<Tx> txs)=>txs.where((t)=>!t.deleted).toList();
  static Totals totals(List<Tx> txs){
    var inc=0,exp=0;
    for(final t in alive(txs)){
      if(t.type==TxType.income){inc+=t.amountMinor;}else{exp+=t.amountMinor;}
    }
    return Totals(inc,exp);
  }
  static bool inRange(DateTime d,DateTime start,DateTime endExclusive)=>
    !d.isBefore(start)&&d.isBefore(endExclusive);
  static (DateTime,DateTime) rangeFor(ReportPeriod p,DateTime now){
    final today=DateTime(now.year,now.month,now.day);
    switch(p){
      case ReportPeriod.daily: return (today,today.add(const Duration(days:1)));
      case ReportPeriod.weekly:
        final monday=today.subtract(Duration(days:today.weekday-1));
        return (monday,monday.add(const Duration(days:7)));
      case ReportPeriod.monthly:
        return (DateTime(now.year,now.month),DateTime(now.year,now.month+1));
    }
  }
  static List<Tx> inPeriod(List<Tx> txs,ReportPeriod p,DateTime now){
    final (s,e)=rangeFor(p,now);
    return alive(txs).where((t)=>inRange(t.date,s,e)).toList()
      ..sort((a,b)=>b.date.compareTo(a.date));
  }
  static Totals monthTotals(List<Tx> txs,DateTime now)=>
    totals(inPeriod(txs,ReportPeriod.monthly,now));
  static int categoryExpense(List<Tx> txs,String categoryId,DateTime now)=>
    inPeriod(txs,ReportPeriod.monthly,now)
      .where((t)=>t.type==TxType.expense&&t.categoryId==categoryId)
      .fold(0,(s,t)=>s+t.amountMinor);
  static Map<String,int> expenseByCategory(List<Tx> txs){
    final m=<String,int>{};
    for(final t in alive(txs).where((t)=>t.type==TxType.expense)){
      m[t.categoryId]=(m[t.categoryId]??0)+t.amountMinor;
    }
    return m;
  }
  /// Last 6 months incl current: list of (monthStart, totals) oldest first.
  static List<(DateTime,Totals)> lastSixMonths(List<Tx> txs,DateTime now){
    final out=<(DateTime,Totals)>[];
    for(var i=5;i>=0;i--){
      final start=DateTime(now.year,now.month-i);
      final end=DateTime(start.year,start.month+1);
      out.add((start,totals(alive(txs).where((t)=>inRange(t.date,start,end)).toList())));
    }
    return out;
  }
  static double budgetProgress(int spent,int budget)=>
    budget<=0?0:(spent/budget).clamp(0.0,1.0);
}
