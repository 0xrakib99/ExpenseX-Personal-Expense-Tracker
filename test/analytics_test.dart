import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/views/analytics/analytics_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Tx tx(
  String id,
  TxType type,
  int minor,
  String cat,
  DateTime date,
  String title,
) => Tx(
  id: id,
  type: type,
  amountMinor: minor,
  categoryId: cat,
  title: title,
  date: date,
  updatedAt: date,
);

Widget app(
  Widget home, {
  bool dark = false,
  Locale locale = const Locale('en', 'US'),
}) => GetMaterialApp(
  translations: AppTranslations(),
  locale: locale,
  fallbackLocale: const Locale('bn', 'BD'),
  theme: AppTheme.light(),
  darkTheme: AppTheme.dark(),
  themeMode: dark ? ThemeMode.dark : ThemeMode.light,
  home: home,
);

/// Hand-computed fixture (minor units = paisa):
/// this month income  = salary 198000 + other 20000 = 218000  (৳2,180)
/// last month income  = 200000 -> change +9.0%
/// this month expense = shopping 57000 + food 43000 = 100000 (৳1,000)
/// shopping budget 100000 -> 57% used (alert), overall budget 200000 -> 50%
Future<AppController> setup() async {
  Get.reset();
  final c = AppController(MemoryStore());
  Get.put<AppController>(c, permanent: true);
  await c.load();
  c.lang.value = 'en';
  final now = DateTime.now();
  final prev = DateTime(now.year, now.month - 1, 15);
  await c.saveTx(
    tx('i0', TxType.income, 200000, 'salary', prev, 'Prev Salary'),
  );
  await c.saveTx(
    tx('i1', TxType.income, 198000, 'salary', now, 'Salary Deposit'),
  );
  await c.saveTx(tx('i2', TxType.income, 20000, 'other', now, 'Affiliate'));
  await c.saveTx(tx('e1', TxType.expense, 57000, 'shopping', now, 'Shopping'));
  await c.saveTx(tx('e2', TxType.expense, 43000, 'food', now, 'Bazar'));
  await c.setBudget(null, 200000);
  await c.setBudget('shopping', 100000);
  return c;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  testWidgets('analytics income tab: total, %, bars, category filter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await setup();
    await tester.pumpWidget(app(const AnalyticsView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.byKey(const Key('analyticsTabs')), findsOneWidget);
    expect(find.byKey(const Key('summaryGrid')), findsOneWidget);
    expect(find.byKey(const Key('summaryIncome')), findsOneWidget);
    expect(find.byKey(const Key('summaryExpenses')), findsOneWidget);
    expect(find.byKey(const Key('summarySaving')), findsOneWidget);
    // Saving = 218000 - 100000 = 118000 paisa = ৳1,180
    expect(find.text('৳1,180'), findsOneWidget);
    expect(find.byKey(const Key('summaryPeriodSelector')), findsOneWidget);
    await tester.tap(find.byKey(const Key('periodYear')));
    await tester.pump(const Duration(milliseconds: 300));
    // Year saving = (218000+200000) - 100000 = 318000 paisa = ৳3,180
    expect(find.text('৳3,180'), findsOneWidget);
    await tester.tap(find.byKey(const Key('periodMonth')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Income Analytics'), findsOneWidget);
    expect(find.text('৳2,180'), findsWidgets);
    expect(find.text('↗ 9.0%'), findsOneWidget);
    expect(find.byKey(const Key('analyticsBars')), findsOneWidget);
    expect(find.text('Salary Deposit'), findsOneWidget);
    // Category filter: Other shows Affiliate only.
    await tester.tap(find.byKey(const Key('analyticsCat-other')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Affiliate'), findsOneWidget);
    expect(find.text('Salary Deposit'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('analytics outcome + budget tabs (dark)', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await setup();
    await tester.pumpWidget(app(const AnalyticsView(), dark: true));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('tabOutcome')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Outcome Analytics'), findsOneWidget);
    expect(find.text('৳1,000'), findsWidgets);
    await tester.tap(find.byKey(const Key('tabBudget')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('budgetAlert')), findsOneWidget);
    expect(find.textContaining('57% of budget'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('budgetDonut')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('budgetCenterPct'))).data,
      '50%',
    ); // 100000 / 200000 overall
    expect(find.text('Budget Item'), findsOneWidget);
    expect(find.byKey(const Key('budgetSort')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('analytics renders Bangla narrow, no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await setup();
    c.lang.value = 'bn';
    await tester.pumpWidget(
      app(const AnalyticsView(), locale: const Locale('bn', 'BD')),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('অ্যানালিটিক্স'), findsOneWidget);
    await tester.tap(find.byKey(const Key('tabBudget')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
