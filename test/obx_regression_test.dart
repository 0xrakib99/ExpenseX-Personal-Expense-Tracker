import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/models/models.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/app/services/voice_parser.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/analytics/analytics_view.dart';
import 'package:expensex/modules/budget/budget_view.dart';
import 'package:expensex/modules/categories/categories_view.dart';
import 'package:expensex/modules/dashboard/dashboard_view.dart';
import 'package:expensex/modules/settings/settings_view.dart';
import 'package:expensex/modules/transactions/transactions_view.dart';
import 'package:expensex/modules/voice/voice_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

/// Regression guard for the GetX "improper use of Obx" red screen Rakib hit
/// on "add by voice" (v13): an Obx builder that reads an observable only on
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

  Future<void> presentSheet(
      WidgetTester tester, Widget sheet, String lang) async {
    await tester.pumpWidget(app(
      Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              key: const Key('openSheet'),
              onPressed: () => showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => sheet,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      lang,
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('openSheet')));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets(
      'voice mic tap opens listening sheet with empty heard text, '
      'no Obx exception, leave and re-enter', (tester) async {
    phone(tester);
    await setup('bn');
    await tester.pumpWidget(app(const DashboardView(), 'bn'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    for (var round = 0; round < 2; round++) {
      await tester.ensureVisible(find.byKey(const Key('homeVoiceBtn')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.byKey(const Key('homeVoiceBtn')));
      // First frames: nothing heard yet (_heard == '').
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull,
          reason: 'listening sheet Obx must read an observable even when '
              'nothing has been heard yet');
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('voiceHeardText')), findsOneWidget);
      expect(find.byKey(const Key('voiceCancelBtn')), findsOneWidget);
      // v18: tap always shows debug status + native Google voice button.
      expect(find.byKey(const Key('voiceDebugStatus')), findsOneWidget);
      expect(find.byKey(const Key('voiceNativeBtn')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('voiceCancelBtn')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      // Flush the initialize() timeout timer (v18 hang guard).
      await tester.pump(const Duration(seconds: 5));
    }
  });

  testWidgets('voice confirm sheet with empty heard text, no Obx exception',
      (tester) async {
    phone(tester);
    final c = await setup('en');
    await presentSheet(
        tester, VoiceConfirmSheet(parsed: parseVoiceExpense('')), 'en');
    expect(find.byKey(const Key('voiceConfirmHeard')), findsOneWidget);
    expect(tester.takeException(), isNull,
        reason: 'confirm sheet Obx must read an observable even when the '
            'heard text is empty');
    // Toggle the value the builder reads while the sheet is open.
    c.hideBalance.value = true;
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    c.hideBalance.value = false;
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('voiceConfirmCancel')));
    await tester.tap(find.byKey(const Key('voiceConfirmCancel')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });

  testWidgets('voice confirm income বেতন ৫০০০ টাকা পেলাম saves',
      (tester) async {
    phone(tester);
    final c = await setup('bn');
    await presentSheet(tester,
        VoiceConfirmSheet(parsed: parseVoiceExpense('বেতন ৫০০০ টাকা পেলাম')),
        'bn');
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.byKey(const Key('voiceConfirmSave')));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.byKey(const Key('voiceConfirmSave')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(c.aliveTxs.single.type, TxType.income);
    expect(c.aliveTxs.single.amountMinor, 500000);
    expect(c.totals.income, 500000);
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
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
