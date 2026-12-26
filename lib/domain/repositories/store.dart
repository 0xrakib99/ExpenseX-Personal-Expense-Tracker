// Domain layer: storage contract. Presentation/domain depend on this
// abstraction only; Hive implementation lives in data/local.
import 'package:expensex/domain/entities/models.dart';

abstract class Store {
  Future<void> init();
  List<Tx> loadTxs(); Future<void> saveTx(Tx t);
  List<Category> loadCategories(); Future<void> saveCategory(Category c);
  List<Budget> loadBudgets(); Future<void> saveBudget(Budget b);
  Map<String,dynamic> loadSettings(); Future<void> saveSettings(Map<String,dynamic> s);
  Future<void> replaceAll(List<Tx> txs,List<Category> cats,List<Budget> buds);
}

