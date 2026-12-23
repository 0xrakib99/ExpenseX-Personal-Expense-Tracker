import 'dart:convert';
import 'package:hive/hive.dart';
import '../../app/models/models.dart';

abstract class Store {
  Future<void> init();
  List<Tx> loadTxs(); Future<void> saveTx(Tx t);
  List<Category> loadCategories(); Future<void> saveCategory(Category c);
  List<Budget> loadBudgets(); Future<void> saveBudget(Budget b);
  Map<String,dynamic> loadSettings(); Future<void> saveSettings(Map<String,dynamic> s);
  Future<void> replaceAll(List<Tx> txs,List<Category> cats,List<Budget> buds);
}

class HiveStore implements Store {
  late Box<String> _tx,_cat,_bud; late Box<dynamic> _set;
  @override Future<void> init() async {
    _tx=await Hive.openBox<String>('transactions');
    _cat=await Hive.openBox<String>('categories');
    _bud=await Hive.openBox<String>('budgets');
    _set=await Hive.openBox<dynamic>('settings');
  }
  List<T> _load<T>(Box<String> box,T Function(Map<String,dynamic>) f)=>
    box.values.map((s)=>f(Map<String,dynamic>.from(jsonDecode(s) as Map))).toList();
  @override List<Tx> loadTxs()=>_load(_tx,Tx.fromJson);
  @override Future<void> saveTx(Tx t)=>_tx.put(t.id,jsonEncode(t.toJson()));
  @override List<Category> loadCategories()=>_load(_cat,Category.fromJson);
  @override Future<void> saveCategory(Category c)=>_cat.put(c.id,jsonEncode(c.toJson()));
  @override List<Budget> loadBudgets()=>_load(_bud,Budget.fromJson);
  @override Future<void> saveBudget(Budget b)=>_bud.put(b.id,jsonEncode(b.toJson()));
  @override Map<String,dynamic> loadSettings()=>
    Map<String,dynamic>.from(_set.toMap().map((k,v)=>MapEntry(k.toString(),v)));
  @override Future<void> saveSettings(Map<String,dynamic> s) async {
    await _set.clear(); await _set.putAll(s);
  }
  @override Future<void> replaceAll(List<Tx> txs,List<Category> cats,
      List<Budget> buds) async {
    await _tx.clear(); await _cat.clear(); await _bud.clear();
    for(final t in txs){ await saveTx(t); }
    for(final c in cats){ await saveCategory(c); }
    for(final b in buds){ await saveBudget(b); }
  }
}

class MemoryStore implements Store {
  final txs=<String,Tx>{}; final cats=<String,Category>{};
  final buds=<String,Budget>{}; Map<String,dynamic> settings={};
  @override Future<void> init() async {}
  @override List<Tx> loadTxs()=>txs.values.toList();
  @override Future<void> saveTx(Tx t) async { txs[t.id]=t; }
  @override List<Category> loadCategories()=>cats.values.toList();
  @override Future<void> saveCategory(Category c) async { cats[c.id]=c; }
  @override List<Budget> loadBudgets()=>buds.values.toList();
  @override Future<void> saveBudget(Budget b) async { buds[b.id]=b; }
  @override Map<String,dynamic> loadSettings()=>Map.of(settings);
  @override Future<void> saveSettings(Map<String,dynamic> s) async { settings=Map.of(s); }
  @override Future<void> replaceAll(List<Tx> t,List<Category> c,List<Budget> b) async {
    txs..clear()..addEntries(t.map((e)=>MapEntry(e.id,e)));
    cats..clear()..addEntries(c.map((e)=>MapEntry(e.id,e)));
    buds..clear()..addEntries(b.map((e)=>MapEntry(e.id,e)));
  }
}
