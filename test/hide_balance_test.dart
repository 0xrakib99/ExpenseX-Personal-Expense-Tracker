import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/models/models.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'dart:io';

import 'package:expensex/modules/analytics/analytics_view.dart';
import 'package:expensex/modules/budget/budget_view.dart';
import 'package:expensex/modules/transactions/transactions_view.dart';
import 'package:expensex/modules/dashboard/dashboard_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Tx tx(String id, TxType type, int minor, String cat, String title) {
  final now = DateTime.now();
  return Tx(
    id: id,
    type: type,
    amountMinor: minor,
    categoryId: cat,
    title: title,
    date: now,
    updatedAt: now,
  );
}

Widget app(Widget home, {Locale locale = const Locale('en', 'US')}) =>
    GetMaterialApp(
      translations: AppTranslations(),
      locale: locale,
      fallbackLocale: const Locale('bn', 'BD'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: home,
    );

/// Fixture (minor = paisa): income 500000 (৳5,000), expense 120000 (৳1,200)
/// balance 380000 (৳3,800), saved this month ৳3,800.
Future<(AppController, MemoryStore)> setup() async {
  Get.reset();
  final store = MemoryStore();
  final c = AppController(store);
  Get.put<AppController>(c, permanent: true);
  await c.load();
  c.lang.value = 'en';
  await c.saveTx(tx('i1', TxType.income, 500000, 'salary', 'Salary'));
  await c.saveTx(tx('e1', TxType.expense, 120000, 'food', 'Bazar'));
  return (c, store);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  test('moneyOrMasked masks every amount with the same ••••', () {
    expect(moneyOrMasked(380000, 'BDT', false), '৳3,800');
    expect(moneyOrMasked(380000, 'BDT', true), '••••');
    expect(moneyOrMasked(0, 'BDT', true), '••••');
    expect(moneyOrMasked(-500, 'BDT', true), '••••');
    expect(maskedAmount, '••••');
  });

  test('hideBalance defaults off, toggle persists, load restores it', () async {
    final (c, store) = await setup();
    expect(c.hideBalance.value, isFalse);
    await c.toggleHideBalance();
    expect(c.hideBalance.value, isTrue);
    expect(store.settings['hideBalance'], isTrue);
    // Another settings save must not wipe the choice.
    await c.setDark(true);
    expect(store.settings['hideBalance'], isTrue);
    // Fresh controller over the same store (app restart) restores it.
    final c2 = AppController(store);
    await c2.load();
    expect(c2.hideBalance.value, isTrue);
    await c2.toggleHideBalance();
    expect(store.settings['hideBalance'], isFalse);
  });

  testWidgets('home eye toggle hides balance/income/expenses/saved', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, _) = await setup();
    await tester.pumpWidget(app(const DashboardView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('hideBalanceToggle')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_rounded), findsOneWidget);
    expect(find.text('৳3,800'), findsWidgets); // balance + saved
    expect(find.text('৳5,000'), findsOneWidget);
    expect(find.text('৳1,200'), findsOneWidget);

    await tester.tap(find.byKey(const Key('hideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isTrue);
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
    // Balance + income + expenses + saved + 2 recent rows are all masked.
    expect(find.text('••••'), findsNWidgets(6));
    expect(find.text('+৳5,000'), findsNothing);
    expect(find.text('-৳1,200'), findsNothing);
    expect(find.text('৳3,800'), findsNothing);
    expect(find.text('৳5,000'), findsNothing);
    expect(find.text('৳1,200'), findsNothing);

    await tester.tap(find.byKey(const Key('hideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isFalse);
    expect(find.text('••••'), findsNothing);
    expect(find.text('৳3,800'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('analytics amounts follow the same hide choice', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, _) = await setup();
    await c.setHideBalance(true);
    await tester.pumpWidget(app(const AnalyticsView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('analyticsHideBalanceToggle')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
    expect(find.text('••••'), findsWidgets);
    expect(find.text('৳5,000'), findsNothing);
    expect(find.text('৳1,200'), findsNothing);
    expect(find.text('৳3,800'), findsNothing);

    await tester.tap(find.byKey(const Key('analyticsHideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isFalse);
    expect(find.text('৳5,000'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bangla tooltip labels exist', (tester) async {
    final keys = AppTranslations().keys;
    expect(keys['bn_BD']!['hideBalance'], 'ব্যালান্স লুকান');
    expect(keys['bn_BD']!['showBalance'], 'ব্যালান্স দেখান');
    expect(keys['en_US']!['hideBalance'], 'Hide balance');
    expect(keys['en_US']!['showBalance'], 'Show balance');
    expect(keys['bn_BD']!['version'], contains('1.0.0+16'));
    expect(keys['en_US']!['version'], contains('1.0.0+16'));
  });
  test('signedMoneyOrMasked and maskDigitsInText', () {
    expect(signedMoneyOrMasked(500000, 'BDT', false, income: true), '+৳5,000');
    expect(signedMoneyOrMasked(120000, 'BDT', false, income: false), '-৳1,200');
    expect(signedMoneyOrMasked(500000, 'BDT', true, income: true), '••••');
    expect(signedMoneyOrMasked(120000, 'BDT', true, income: false), '••••');
    expect(maskDigitsInText('bazar 500 taka', true), 'bazar •••• taka');
    expect(maskDigitsInText('বাজার ৫০০ টাকা', true), 'বাজার •••• টাকা');
    expect(maskDigitsInText('bazar 500 taka', false), 'bazar 500 taka');
  });

  testWidgets('activity cards and rows follow hide, eye unhides there', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, _) = await setup();
    await c.setHideBalance(true);
    await tester.pumpWidget(app(const TransactionsView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('activityHideBalanceToggle')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off_rounded), findsOneWidget);
    // Income card + expense card + 2 transaction rows.
    expect(find.text('••••'), findsNWidgets(4));
    expect(find.textContaining('5,000'), findsNothing);
    expect(find.textContaining('1,200'), findsNothing);

    await tester.tap(find.byKey(const Key('activityHideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isFalse);
    expect(find.text('••••'), findsNothing);
    expect(find.text('৳5,000'), findsOneWidget);
    expect(find.text('+৳5,000'), findsOneWidget);
    expect(find.text('-৳1,200'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('budget card and category rows follow hide, % stays', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, _) = await setup();
    await c.setBudget(null, 1000000); // ৳10,000 overall, spent ৳1,200 = 12%
    await c.setBudget('food', 200000); // ৳2,000, spent ৳1,200 = 60%
    await c.setHideBalance(true);
    await tester.pumpWidget(app(const BudgetView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('budgetHideBalanceToggle')), findsOneWidget);
    expect(find.text('••••'), findsWidgets);
    expect(find.textContaining('10,000'), findsNothing);
    expect(find.textContaining('2,000'), findsNothing);
    expect(find.textContaining('1,200'), findsNothing);
    expect(find.text('12%'), findsOneWidget); // percent may stay

    await tester.tap(find.byKey(const Key('budgetHideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isFalse);
    expect(find.textContaining('10,000'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transaction details follow hide, eye unhides there', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final (c, _) = await setup();
    await c.setHideBalance(true);
    final expense = c.txs.firstWhere((t) => t.id == 'e1');
    await tester.pumpWidget(app(TxDetailsView(tx: expense)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('detailsHideBalanceToggle')), findsOneWidget);
    expect(find.text('••••'), findsNWidgets(2)); // headline + row
    expect(find.textContaining('1,200'), findsNothing);

    await tester.tap(find.byKey(const Key('detailsHideBalanceToggle')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.hideBalance.value, isFalse);
    expect(find.text('-৳1,200'), findsOneWidget);
    expect(find.text('৳1,200'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('source guard: no raw money() in read-only UI surfaces', () {
    // Every read-only amount must go through moneyOrMasked /
    // signedMoneyOrMasked / maskDigitsInText. Analytics keeps money()
    // only inside hidden-guarded branches (widget test above covers it);
    // export/backup keep real amounts on purpose (user-initiated).
    const guarded = [
      'lib/core/widgets/common_widgets.dart',
      'lib/modules/dashboard/dashboard_view.dart',
      'lib/modules/transactions/transactions_view.dart',
      'lib/modules/budget/budget_view.dart',
      'lib/modules/categories/categories_view.dart',
      'lib/modules/settings/settings_view.dart',
      'lib/modules/voice/voice_entry.dart',
    ];
    for (final path in guarded) {
      final src = File(path).readAsStringSync();
      expect(
        src.contains('money('),
        isFalse,
        reason: '$path must mask via moneyOrMasked, not raw money()',
      );
    }
    final analytics = File(
      'lib/modules/analytics/analytics_view.dart',
    ).readAsStringSync();
    expect(analytics.contains('moneyOrMasked'), isTrue);
    final export = File(
      'lib/app/services/export_service.dart',
    ).readAsStringSync();
    expect(
      export.contains('toStringAsFixed'),
      isTrue,
      reason: 'user-initiated export keeps real amounts',
    );
  });
}
