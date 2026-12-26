import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/views/analytics/analytics_view.dart';
import 'package:expensex/presentation/views/budget/budget_view.dart';
import 'package:expensex/presentation/views/categories/categories_view.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:expensex/presentation/views/settings/settings_view.dart';
import 'package:expensex/presentation/views/transactions/transactions_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Regression guard for the GetX "improper use of Obx" red screen: an Obx
/// builder that reads an observable only on
/// one branch of a ternary reads NOTHING on the other branch and throws.
/// Every screen is pumped, lazy lists are scrolled, and the values the
/// builders read (hide balance, language, theme) are toggled.
void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  Future<AppController> setup(String lang) async {
    Get.reset();
    final c = AppController(MemoryStore());
    Get.put<AppController>(c, permanent: true);
    await c.load();
    c.lang.value = lang;
    return c;
  }

  Widget app(Widget home, String lang) => GetMaterialApp(
        translations: AppTranslations(),
        locale:
            lang == 'bn' ? const Locale('bn', 'BD') : const Locale('en', 'US'),
        fallbackLocale: const Locale('bn', 'BD'),
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        home: home,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('no voice add button on Home, Activity or Settings',
      (tester) async {
    phone(tester);
    await setup('bn');
    for (final screen in [
      const DashboardView(),
      const TransactionsView(),
      const SettingsView(),
    ]) {
      await tester.pumpWidget(app(screen, 'bn'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.mic_rounded), findsNothing);
      expect(find.byIcon(Icons.mic_outlined), findsNothing);
      expect(find.byKey(const Key('homeVoiceBtn')), findsNothing);
      expect(find.byKey(const Key('activityVoiceBtn')), findsNothing);
      expect(find.byKey(const Key('voiceLangSetting')), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
      'every screen pumps, lazy lists scroll, hide/lang/theme toggles, '
      'no exception', (tester) async {
    phone(tester);
    final c = await setup('bn');
    final now = DateTime.now();
    for (var i = 0; i < 15; i++) {
      await c.saveTx(Tx(
        id: 'seed-$i',
        type: i.isEven ? TxType.expense : TxType.income,
        amountMinor: 1000 * (i + 1),
        categoryId: 'food',
        title: 'seed $i',
        date: now.subtract(Duration(days: i)),
        updatedAt: now,
      ));
    }
    final seed = c.aliveTxs.first;

    final screens = <String, Widget>{
      'Dashboard': const DashboardView(),
      'Transactions': const TransactionsView(),
      'Analytics': const AnalyticsView(),
      'Budget': const BudgetView(),
      'Categories': const CategoriesView(),
      'Settings': const SettingsView(),
      'TxForm': const TxFormView(),
      'CategoryForm': const CategoryFormView(),
      'TxDetails': TxDetailsView(tx: seed),
    };

    for (final entry in screens.entries) {
      await tester.pumpWidget(app(entry.value, 'bn'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull, reason: '${entry.key} bn');
      // Open lazy list items by scrolling where a scrollable exists.
      final scrollable = find.byType(Scrollable);
      if (scrollable.evaluate().isNotEmpty) {
        await tester.drag(scrollable.first, const Offset(0, -600));
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull,
            reason: '${entry.key} after scroll');
      }
      // Toggle every value the Obx builders read.
      c.hideBalance.value = true;
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: '${entry.key} hidden');
      c.hideBalance.value = false;
      c.lang.value = 'en';
      Get.updateLocale(const Locale('en', 'US'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: '${entry.key} en');
      c.lang.value = 'bn';
      Get.updateLocale(const Locale('bn', 'BD'));
      c.dark.value = true;
      Get.changeThemeMode(ThemeMode.dark);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: '${entry.key} dark');
      c.dark.value = false;
      Get.changeThemeMode(ThemeMode.light);
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull, reason: '${entry.key} light');
    }
  });
}
