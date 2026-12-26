import 'package:expensex/domain/entities/models.dart';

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

  /// Percent change vs previous period. Both zero -> 0 (flat, honest).
  /// Previous zero but current > 0 -> null (no meaningful %, show "—").
  static double? percentChange(int current,int previous){
    if(previous==0) return current==0?0:null;
    return (current-previous)*100/previous;
  }
  static Totals prevMonthTotals(List<Tx> txs,DateTime now)=>
    monthTotals(txs,DateTime(now.year,now.month-1));
  /// Real daily totals for [type] over the last [days] days (oldest first).
  /// No transactions -> all zeros (flat sparkline, never fake data).
  static List<int> dailySeries(List<Tx> txs,TxType type,DateTime now,
      {int days=14}){
    final today=DateTime(now.year,now.month,now.day);
    return [for(var i=days-1;i>=0;i--)
      alive(txs).where((t)=>t.type==type&&
        DateTime(t.date.year,t.date.month,t.date.day)==
          today.subtract(Duration(days:i)))
        .fold(0,(s,t)=>s+t.amountMinor)];
  }
  /// Group sorted-desc transactions by calendar day, newest day first.
  static List<(DateTime,List<Tx>)> groupByDay(List<Tx> txs){
    final sorted=[...txs]..sort((a,b)=>b.date.compareTo(a.date));
    final out=<(DateTime,List<Tx>)>[];
    for(final t in sorted){
      final day=DateTime(t.date.year,t.date.month,t.date.day);
      if(out.isEmpty||out.last.$1!=day){ out.add((day,[t])); }
      else{ out.last.$2.add(t); }
    }
    return out;
  }
  /// Calendar-year expense total (real transactions only).
  static int yearExpense(List<Tx> txs,DateTime now,{String? categoryId})=>
    alive(txs).where((t)=>t.type==TxType.expense&&t.date.year==now.year&&
      (categoryId==null||t.categoryId==categoryId))
      .fold(0,(s,t)=>s+t.amountMinor);
  /// Percent of budget used, rounded; 0 when no budget.
  static int percentUsed(int spent,int budget)=>
    budget<=0?0:(spent*100/budget).round();
}
