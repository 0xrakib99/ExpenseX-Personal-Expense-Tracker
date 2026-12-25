import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
import '../models/models.dart';
import '../services/backup_service.dart';
import '../services/finance_service.dart';
import '../services/notification_service.dart';
import '../services/pin_service.dart';
import '../../data/repositories/repositories.dart';

class AppController extends GetxController {
  AppController(this.store,{NotificationService? notifications})
    : notifications=notifications??NotificationService();
  final Store store; final NotificationService notifications;
  final txs=<Tx>[].obs; final categories=<Category>[].obs;
  final budgets=<Budget>[].obs;
  final lang='bn'.obs; final dark=false.obs; final currency='BDT'.obs;
  final profileName=''.obs;
  final lockEnabled=false.obs; final biometricEnabled=false.obs;
  final hideBalance=false.obs;
  final voiceLang='auto'.obs;
  final ready=false.obs;
  final _secure=const FlutterSecureStorage();

  List<Tx> get aliveTxs=>FinanceService.alive(txs)
    ..sort((a,b)=>b.date.compareTo(a.date));
  List<Category> get aliveCategories=>
    categories.where((c)=>!c.deleted).toList();
  Map<String,Category> get categoryMap=>{for(final c in categories) c.id:c};
  Totals get totals=>FinanceService.totals(txs);
  Totals get monthTotals=>FinanceService.monthTotals(txs,DateTime.now());
  Category categoryOf(String id)=>categoryMap[id]??
    Category(id:id,nameEn:'Other',nameBn:'অন্যান্য',iconKey:'other',
      colorValue:0xFF78909C,updatedAt:DateTime.now());

  Future<void> load() async {
    await store.init();
    txs.assignAll(store.loadTxs());
    var cats=store.loadCategories();
    if(cats.isEmpty){
      cats=defaultCategories();
      for(final c in cats){ await store.saveCategory(c); }
    }
    categories.assignAll(cats);
    budgets.assignAll(store.loadBudgets());
    final s=store.loadSettings();
    lang.value=s['lang'] as String? ?? 'bn';
    dark.value=s['dark'] as bool? ?? false;
    currency.value=s['currency'] as String? ?? 'BDT';
    profileName.value=s['profileName'] as String? ?? '';
    lockEnabled.value=s['lockEnabled'] as bool? ?? false;
    biometricEnabled.value=s['biometricEnabled'] as bool? ?? false;
    hideBalance.value=s['hideBalance'] as bool? ?? false;
    final vl=s['voiceLang'] as String? ?? 'auto';
    voiceLang.value=['auto','bn','en'].contains(vl)?vl:'auto';
    ready.value=true;
    try{
      if(Get.context!=null){
        Get.updateLocale(lang.value=='bn'?const Locale('bn','BD'):const Locale('en','US'));
        Get.changeThemeMode(dark.value?ThemeMode.dark:ThemeMode.light);
      }
    }catch(_){}
  }
  Future<void> _saveSettings()=>store.saveSettings({
    'lang':lang.value,'dark':dark.value,'currency':currency.value,
    'profileName':profileName.value,
    'lockEnabled':lockEnabled.value,'biometricEnabled':biometricEnabled.value,
    'hideBalance':hideBalance.value,'voiceLang':voiceLang.value});
  Future<void> setLang(String v) async { lang.value=v; await _saveSettings();
    Get.updateLocale(v=='bn'?const Locale('bn','BD'):const Locale('en','US')); }
  Future<void> setDark(bool v) async { dark.value=v; await _saveSettings();
    Get.changeThemeMode(v?ThemeMode.dark:ThemeMode.light); }
  Future<void> setCurrency(String v) async { currency.value=v; await _saveSettings(); }
  Future<void> setProfileName(String v) async { profileName.value=v.trim(); await _saveSettings(); }
  Future<void> setHideBalance(bool v) async { hideBalance.value=v; await _saveSettings(); }
  Future<void> toggleHideBalance()=>setHideBalance(!hideBalance.value);
  Future<void> setVoiceLang(String v) async {
    voiceLang.value=['auto','bn','en'].contains(v)?v:'auto';
    await _saveSettings(); }
  Future<void> saveTx(Tx t) async {
    await store.saveTx(t);
    final i=txs.indexWhere((e)=>e.id==t.id);
    if(i>=0){ txs[i]=t; }else{ txs.add(t); }
    txs.refresh();
    await checkBudgetWarnings();
  }
  Future<void> deleteTx(Tx t) async =>
    saveTx(t.copyWith(deleted:true,updatedAt:DateTime.now()));

  Future<void> saveCategory(Category c) async {
    await store.saveCategory(c);
    final i=categories.indexWhere((e)=>e.id==c.id);
    if(i>=0){ categories[i]=c; }else{ categories.add(c); }
    categories.refresh();
  }
  bool categoryInUse(String id)=>aliveTxs.any((t)=>t.categoryId==id);
  Future<bool> deleteCategory(Category c) async {
    if(categoryInUse(c.id)) return false;
    await saveCategory(c.copyWith(deleted:true,updatedAt:DateTime.now()));
    return true;
  }

  Budget? budgetFor(String? categoryId,[DateTime? now]){
    final mk=monthKeyOf(now??DateTime.now());
    for(final b in budgets){
      if(!b.deleted&&b.monthKey==mk&&b.categoryId==categoryId) return b;
    }
    return null;
  }
  Future<void> setBudget(String? categoryId,int amountMinor) async {
    final existing=budgetFor(categoryId);
    final b=existing?.copyWith(amountMinor:amountMinor,updatedAt:DateTime.now())??
      Budget(id:newId('budget'),monthKey:monthKeyOf(DateTime.now()),
        categoryId:categoryId,amountMinor:amountMinor,updatedAt:DateTime.now());
    await store.saveBudget(b);
    final i=budgets.indexWhere((e)=>e.id==b.id);
    if(i>=0){ budgets[i]=b; }else{ budgets.add(b); }
    budgets.refresh();
    await checkBudgetWarnings();
  }
  Future<void> deleteBudget(Budget b) async {
    final d=b.copyWith(deleted:true,updatedAt:DateTime.now());
    await store.saveBudget(d);
    final i=budgets.indexWhere((e)=>e.id==b.id);
    if(i>=0) budgets[i]=d;
    budgets.refresh();
  }
  int spentFor(String? categoryId){
    if(categoryId==null) return monthTotals.expense;
    return FinanceService.categoryExpense(txs,categoryId,DateTime.now());
  }
  Future<void> checkBudgetWarnings() async {
    final mk=monthKeyOf(DateTime.now());
    for(final b in budgets.where((b)=>!b.deleted&&b.monthKey==mk)){
      if(b.amountMinor<=0) continue;
      final spent=spentFor(b.categoryId);
      final pct=(spent*100/b.amountMinor).round();
      if(pct>=80){
        final what=b.categoryId==null?'overall'.tr
          :categoryOf(b.categoryId!).name(lang.value);
        await notifications.showBudgetWarning(
          pct>=100?'overBudget'.tr:'nearBudget'.tr,
          'budgetWarningBody'.trParams({'pct':'$pct','what':what}));
      }
    }
  }

  BackupData backupData()=>BackupData(txs:txs.toList(),
    categories:categories.toList(),budgets:budgets.toList(),settings:{
      'lang':lang.value,'dark':dark.value,'currency':currency.value,
      'profileName':profileName.value});
  String exportBackup()=>BackupService.encode(backupData());
  MergeResult previewImport(String text)=>
    BackupService.merge(backupData(),BackupService.decode(text));
  Future<void> applyImport(MergeResult r) async {
    await store.replaceAll(r.data.txs,r.data.categories,r.data.budgets);
    txs.assignAll(r.data.txs); categories.assignAll(r.data.categories);
    budgets.assignAll(r.data.budgets);
  }

  Future<void> setPin(String pin) async {
    final salt=DateTime.now().microsecondsSinceEpoch.toString();
    await _secure.write(key:'pin_salt',value:salt);
    await _secure.write(key:'pin_hash',value:PinService.hash(pin,salt));
    lockEnabled.value=true; await _saveSettings();
  }
  Future<bool> verifyPin(String pin) async {
    final salt=await _secure.read(key:'pin_salt');
    final hash=await _secure.read(key:'pin_hash');
    if(salt==null||hash==null) return false;
    return PinService.verify(pin,salt,hash);
  }
  Future<void> disableLock() async {
    await _secure.delete(key:'pin_salt');
    await _secure.delete(key:'pin_hash');
    lockEnabled.value=false; biometricEnabled.value=false;
    await _saveSettings();
  }
  Future<bool> biometricAvailable() async {
    try{
      final auth=LocalAuthentication();
      return await auth.isDeviceSupported()&&await auth.canCheckBiometrics;
    }catch(_){ return false; }
  }
  Future<bool> biometricUnlock() async {
    try{
      return await LocalAuthentication().authenticate(
        localizedReason:'unlock'.tr,biometricOnly:true);
    }catch(_){ return false; }
  }
  Future<void> setBiometric(bool v) async {
    biometricEnabled.value=v; await _saveSettings();
  }
}
