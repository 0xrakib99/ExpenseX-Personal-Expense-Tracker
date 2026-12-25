import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/models/models.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/budget/budget_view.dart';
import 'package:expensex/modules/dashboard/dashboard_view.dart';
import 'package:expensex/modules/analytics/analytics_view.dart';
import 'package:expensex/modules/settings/settings_view.dart';
import 'package:expensex/modules/transactions/transactions_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<AppController> setup(Locale locale) async {
  Get.reset();
  final c=AppController(MemoryStore());
  Get.put<AppController>(c,permanent:true);
  await c.load();
  c.lang.value=locale.languageCode;
  await c.saveTx(Tx(id:'t1',type:TxType.income,amountMinor:5000000,
    categoryId:'salary',title:'Salary',date:DateTime.now(),
    updatedAt:DateTime.now()));
  await c.saveTx(Tx(id:'t2',type:TxType.expense,amountMinor:120025,
    categoryId:'food',title:'Bazar',date:DateTime.now(),
    updatedAt:DateTime.now()));
  await c.setBudget(null,200000);
  return c;
}
Widget app(Widget home,Locale locale)=>GetMaterialApp(
  translations:AppTranslations(),locale:locale,
  fallbackLocale:const Locale('bn','BD'),
  theme:AppTheme.light(),darkTheme:AppTheme.dark(),home:home);

void main(){
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });
  for(final locale in [const Locale('bn','BD'),const Locale('en','US')]){
    testWidgets('screens render ${locale.languageCode} no overflow',
      (tester) async {
      tester.view.physicalSize=const Size(360,640);
      tester.view.devicePixelRatio=1.0;
      addTearDown(tester.view.reset);
      await setup(locale);
      for(final screen in [const DashboardView(),const TransactionsView(),
          const BudgetView(),const AnalyticsView(),const SettingsView()]){
        await tester.pumpWidget(app(screen,locale));
        await tester.pump(const Duration(milliseconds:300));
        expect(tester.takeException(),isNull,
          reason:'$screen ${locale.languageCode}');
      }
    });
  }
  testWidgets('fresh empty dashboard shows empty state',(tester) async {
    Get.reset();
    final c=AppController(MemoryStore());
    Get.put<AppController>(c,permanent:true);
    await c.load();
    await tester.pumpWidget(app(const DashboardView(),const Locale('en','US')));
    await tester.pump(const Duration(milliseconds:300));
    await tester.drag(find.byType(ListView),const Offset(0,-600));
    await tester.pump(const Duration(milliseconds:300));
    expect(find.text('No transactions yet'),findsWidgets);
    expect(tester.takeException(),isNull);
  });
}
