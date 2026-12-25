import 'package:expensex/app/controllers/app_controller.dart';
import 'package:expensex/app/models/models.dart';
import 'package:expensex/app/services/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';
import 'package:expensex/data/repositories/repositories.dart';
import 'package:expensex/modules/analytics/analytics_view.dart';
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
    // Balance + income + expenses + saved are all masked.
    expect(find.text('••••'), findsNWidgets(4));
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
    expect(keys['bn_BD']!['version'], contains('1.0.0+12'));
    expect(keys['en_US']!['version'], contains('1.0.0+12'));
  });
}
