import 'dart:convert';
import 'package:expensex/domain/entities/models.dart';

class BackupData {
  BackupData({required this.txs,required this.categories,required this.budgets,
    required this.settings});
  final List<Tx> txs; final List<Category> categories;
  final List<Budget> budgets; final Map<String,dynamic> settings;
}
class MergeResult {
  MergeResult(this.data,this.added,this.updated,this.unchanged);
  final BackupData data; final int added,updated,unchanged;
}

class BackupService {
  static const format='expensex-backup'; static const version=1;
  static String encode(BackupData d)=>jsonEncode({
    'format':format,'version':version,
    'exportedAt':DateTime.now().toIso8601String(),
    'transactions':d.txs.map((e)=>e.toJson()).toList(),
    'categories':d.categories.map((e)=>e.toJson()).toList(),
    'budgets':d.budgets.map((e)=>e.toJson()).toList(),
    'settings':d.settings});
  static BackupData decode(String text){
    dynamic raw;
    try{ raw=jsonDecode(text); }catch(_){ throw const FormatException('invalid'); }
    if(raw is! Map<String,dynamic>||raw['format']!=format){
      throw const FormatException('invalid');
    }
    final v=(raw['version'] as num?)?.toInt()??0;
    if(v<1||v>version) throw const FormatException('version');
    List<T> list<T>(String k,T Function(Map<String,dynamic>) f)=>
      ((raw[k] as List?)??[]).map((e)=>f(Map<String,dynamic>.from(e as Map))).toList();
    return BackupData(
      txs:list('transactions',Tx.fromJson),
      categories:list('categories',Category.fromJson),
      budgets:list('budgets',Budget.fromJson),
      settings:Map<String,dynamic>.from((raw['settings'] as Map?)??{}));
  }
  static MergeResult merge(BackupData current,BackupData incoming){
    var added=0,updated=0,unchanged=0;
    List<T> mergeList<T>(List<T> cur,List<T> inc,String Function(T) id,
        DateTime Function(T) upd,String Function(T) json){
      final map={for(final e in cur) id(e):e};
      for(final e in inc){
        final old=map[id(e)];
        if(old==null){ map[id(e)]=e; added++; }
        else if(upd(e).isAfter(upd(old))||
            (upd(e).isAtSameMomentAs(upd(old))&&json(e).compareTo(json(old))>0)){
          map[id(e)]=e; updated++;
        } else { unchanged++; }
      }
      return map.values.toList();
    }
    final txs=mergeList(current.txs,incoming.txs,(e)=>e.id,(e)=>e.updatedAt,
      (e)=>jsonEncode(e.toJson()));
    final cats=mergeList(current.categories,incoming.categories,(e)=>e.id,
      (e)=>e.updatedAt,(e)=>jsonEncode(e.toJson()));
    final buds=mergeList(current.budgets,incoming.budgets,(e)=>e.id,
      (e)=>e.updatedAt,(e)=>jsonEncode(e.toJson()));
    return MergeResult(BackupData(txs:txs,categories:cats,budgets:buds,
      settings:current.settings),added,updated,unchanged);
  }
}
