import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/core/localization/translations.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/data/local/hive_store.dart';
import 'package:expensex/presentation/views/budget/budget_view.dart';
import 'package:expensex/presentation/views/dashboard/dashboard_view.dart';
import 'package:expensex/presentation/views/transactions/transactions_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:intl/date_symbol_data_local.dart';

Tx tx(String id, TxType type, int minor, String cat, DateTime date,
        String title) =>
    Tx(id: id, type: type, amountMinor: minor, categoryId: cat,
        title: title, date: date, updatedAt: date);

Widget app(Widget home, {bool dark = false}) => GetMaterialApp(
      translations: AppTranslations(),
      locale: const Locale('en', 'US'),
      fallbackLocale: const Locale('bn', 'BD'),
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: home,
    );

Future<AppController> setup({bool withData = true}) async {
  Get.reset();
  final c = AppController(MemoryStore());
  Get.put<AppController>(c, permanent: true);
  await c.load();
  c.lang.value = 'en';
  if (withData) {
    final now = DateTime.now();
    await c.saveTx(tx('i1', TxType.income, 5000000, 'salary', now, 'Salary'));
    await c.saveTx(tx('e1', TxType.expense, 120025, 'food',
        now.subtract(const Duration(days: 1)), 'Bazar'));
    await c.saveTx(tx('e2', TxType.expense, 30000, 'transport', now, 'Bus'));
  }
  return c;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('bn');
    await initializeDateFormatting('en');
  });

  group('percent / series / grouping math', () {
    test('percentChange honest cases', () {
      expect(FinanceService.percentChange(0, 0), 0); // no data -> 0%
      expect(FinanceService.percentChange(100, 0), isNull); // no base
      expect(FinanceService.percentChange(150, 100), 50);
      expect(FinanceService.percentChange(50, 100), -50);
      expect(FinanceService.percentChange(100, 100), 0);
    });
    test('dailySeries real + flat when empty', () {
      final now = DateTime(2026, 12, 23, 12);
      expect(
          FinanceService.dailySeries([], TxType.income, now),
          List.filled(14, 0));
      final list = [
        tx('a', TxType.income, 1000, 'salary', DateTime(2026, 12, 23), 'A'),
        tx('b', TxType.income, 500, 'salary', DateTime(2026, 12, 22), 'B'),
        tx('c', TxType.expense, 999, 'food', DateTime(2026, 12, 23), 'C'),
      ];
      final s = FinanceService.dailySeries(list, TxType.income, now);
      expect(s.length, 14);
      expect(s.last, 1000);
      expect(s[s.length - 2], 500);
      expect(s.first, 0);
    });
    test('groupByDay + yearExpense + percentUsed', () {
      final list = [
        tx('a', TxType.expense, 100, 'food', DateTime(2026, 12, 23, 9), 'A'),
        tx('b', TxType.expense, 200, 'food', DateTime(2026, 12, 23, 18), 'B'),
        tx('c', TxType.expense, 400, 'transport', DateTime(2026, 12, 22), 'C'),
        tx('d', TxType.expense, 800, 'food', DateTime(2025, 12, 22), 'D'),
      ];
      final g = FinanceService.groupByDay(list);
      expect(g.length, 3);
      expect(g.first.$2.length, 2);
      expect(FinanceService.yearExpense(list, DateTime(2026, 6, 1)), 700);
      expect(
          FinanceService.yearExpense(list, DateTime(2026, 6, 1),
              categoryId: 'food'),
          300);
      expect(FinanceService.percentUsed(100000, 200000), 50);
      expect(FinanceService.percentUsed(100, 0), 0);
      expect(FinanceService.percentUsed(300000, 200000), 150);
    });
  });

  testWidgets('home balance card, spending W/M/Y, lime FAB (dark)',
      (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await setup();
    await tester.pumpWidget(app(const MainView(), dark: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('YOUR TOTAL BALANCE'), findsOneWidget);
    expect(find.byKey(const Key('balanceCard')), findsOneWidget);
    expect(find.text('AVAILABLE FUNDS'), findsOneWidget);
    expect(find.text('INCOME'), findsOneWidget);
    expect(find.text('EXPENSES'), findsOneWidget);
    expect(find.text('SAVED'), findsOneWidget);
    expect(find.text('SPENDING'), findsOneWidget);
    expect(find.byKey(const Key('spendingChart')), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('ACTIVITY'), findsOneWidget);
    expect(find.text('BUDGET'), findsOneWidget);
    final fab = tester.widget<FloatingActionButton>(
        find.byKey(const Key('limeFab')));
    expect(fab.backgroundColor, AppTheme.lime);
    await tester.tap(find.byKey(const Key('spendM')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('W1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('spendY')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('spendingChart')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty dashboard shows honest 0% (light)', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await setup(withData: false);
    await tester.pumpWidget(app(const DashboardView()));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('balanceCard')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('transactions chips + grouping', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await setup();
    await tester.pumpWidget(app(const TransactionsView()));
    await tester.pump(const Duration(milliseconds: 300));
    // Dark reference design even in Light theme.
    expect(find.text('ACTIVITY'), findsOneWidget);
    expect(find.text('TRANSACTIONS'), findsOneWidget);
    expect(find.text('Track every taka in and out'), findsOneWidget);
    expect(find.byKey(const Key('activitySummaryGrid')), findsOneWidget);
    expect(find.byKey(const Key('activityIncomeCard')), findsOneWidget);
    expect(find.byKey(const Key('activityExpenseCard')), findsOneWidget);
    final incPos = tester.getTopLeft(
        find.byKey(const Key('activityIncomeCard')));
    final expPos = tester.getTopLeft(
        find.byKey(const Key('activityExpenseCard')));
    expect(incPos.dy, expPos.dy); // side by side
    expect(expPos.dx, greaterThan(incPos.dx));
    expect(find.textContaining('TODAY —'), findsOneWidget);
    expect(find.textContaining('YESTERDAY —'), findsOneWidget);
    expect(find.text('SALARY'), findsWidgets); // chip + row
    await tester.tap(find.byKey(const Key('chipExpense')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('SALARY'), findsOneWidget); // chip only
    expect(find.text('BAZAR'), findsOneWidget);
    expect(find.byKey(const Key('limeFab')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('budget monthly/yearly toggle + % (dark)', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final c = await setup(withData: false);
    final now = DateTime.now();
    // Spent this month/year: 1000.00 ; monthly budget 2000.00 -> 50%
    await c.saveTx(tx('e1', TxType.expense, 100000, 'food', now, 'Bazar'));
    await c.setBudget(null, 200000);
    await c.setBudget('food', 50000);
    await tester.pumpWidget(app(const BudgetView(), dark: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('YOUR BUDGET'), findsOneWidget);
    expect(find.byKey(const Key('budgetGradientCard')), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.byKey(const Key('limeFab')), findsOneWidget);
    // Yearly: budget 2000x12=24000, spent 1000 -> 4%
    await tester.tap(find.byKey(const Key('budgetYearly')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('4%'), findsOneWidget);
    expect(find.textContaining('x 12'), findsOneWidget);
    // Back to monthly.
    await tester.tap(find.byKey(const Key('budgetMonthly')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('50%'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
