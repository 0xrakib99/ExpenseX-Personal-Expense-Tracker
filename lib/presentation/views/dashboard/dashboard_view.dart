import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';
import 'package:expensex/presentation/widgets/common_widgets.dart';
import 'package:expensex/presentation/views/budget/budget_view.dart';
import 'package:expensex/presentation/views/categories/categories_view.dart';
import 'package:expensex/presentation/views/analytics/analytics_view.dart';
import 'package:expensex/presentation/views/settings/settings_view.dart';
import 'package:expensex/presentation/views/transactions/transactions_view.dart';

class MainView extends StatefulWidget {
  const MainView({super.key});
  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardView(onSeeAll: () => setState(() => _index = 1)),
      const TransactionsView(),
      const BudgetView(),
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        key: const Key('mainBottomNav'),
        decoration: BoxDecoration(
          color: const Color(0xFF0D0618),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: .08)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                _navItem(0, Icons.home_rounded, 'home'),
                _navItem(1, Icons.attach_money_rounded, 'activity'),
                _navItem(2, Icons.pie_chart_rounded, 'budget'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int i, IconData icon, String label) {
    final selected = _index == i;
    final color = selected ? AppTheme.lime : const Color(0xFF8E87A3);
    return Expanded(
      child: InkWell(
        key: Key('nav$i'),
        onTap: () => setState(() => _index = i),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 4),
            Obx(() {
              Get.find<AppController>().lang.value;
              return Text(
              label.tr.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: color,
              ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

enum _SpendRange { week, month, year }

class DashboardView extends StatefulWidget {
  const DashboardView({super.key, this.onSeeAll});
  final VoidCallback? onSeeAll;
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  _SpendRange _range = _SpendRange.week;

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('ExpenseX'),
        actions: [
          IconButton(
            icon: const Icon(Icons.category_outlined),
            tooltip: 'categories'.tr,
            onPressed: () => Get.to(() => const CategoriesView()),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart_outlined),
            tooltip: 'analytics'.tr,
            onPressed: () => Get.to(() => const AnalyticsView()),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'settings'.tr,
            onPressed: () => Get.to(() => const SettingsView()),
          ),
        ],
      ),
      body: Obx(() {
        final totals = c.totals;
        final month = c.monthTotals;
        final cur = c.currency.value;
        final hidden = c.hideBalance.value;
        final saved = month.income - month.expense;
        final bars = _bars(c);
        final maxV = bars.fold<int>(1, (m, e) => math.max(m, e.$2));
        final recent = c.aliveTxs.take(5).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Text(
              'yourTotalBalance'.tr.toUpperCase(),
              key: const Key('totalBalanceTitle'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                letterSpacing: .2,
                height: 1.05,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              key: const Key('balanceCard'),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF8B5CF6), AppTheme.purpleDark],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'availableFunds'.tr.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      IconButton(
                        key: const Key('hideBalanceToggle'),
                        tooltip: (hidden ? 'showBalance' : 'hideBalance').tr,
                        onPressed: c.toggleHideBalance,
                        icon: Icon(
                          hidden
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 40,
                          minHeight: 40,
                        ),
                      ),
                      const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      moneyOrMasked(totals.balance, cur, hidden),
                      key: const Key('balanceText'),
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      _stat(
                        'income'.tr,
                        moneyOrMasked(month.income, cur, hidden),
                        Icons.arrow_downward_rounded,
                        AppTheme.incomeDark,
                      ),
                      _stat(
                        'expenses'.tr,
                        moneyOrMasked(month.expense, cur, hidden),
                        Icons.arrow_upward_rounded,
                        AppTheme.expenseDark,
                      ),
                      _stat(
                        'savedAmount'.tr,
                        moneyOrMasked(saved, cur, hidden),
                        Icons.savings_rounded,
                        AppTheme.lime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'thisMonth'.tr,
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'spending'.tr.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .6,
                    ),
                  ),
                ),
                _rangeToggle(),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              key: const Key('spendingChart'),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Theme.of(
                    context,
                  ).colorScheme.outlineVariant.withValues(alpha: .6),
                ),
              ),
              child: SizedBox(
                height: 170,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final b in bars)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: 8 + 118 * (b.$2 / maxV),
                              width: 18,
                              decoration: BoxDecoration(
                                color: b.$2 == maxV && b.$2 > 0
                                    ? AppTheme.lime
                                    : AppTheme.purple.withValues(alpha: .75),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              b.$1,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurface.withValues(alpha: .55),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'recent'.tr,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: widget.onSeeAll,
                  child: Text('seeAll'.tr),
                ),
              ],
            ),
            if (recent.isEmpty)
              EmptyState(
                title: 'noTransactions'.tr,
                hint: 'noTransactionsHint'.tr,
              )
            else
              GroupedTxList(
                txs: recent,
                onTap: (t) => Get.to(() => TxDetailsView(tx: t)),
              ),
          ],
        );
      }),
      floatingActionButton: LimeFab(
        tooltip: 'addTransaction'.tr,
        onPressed: () => Get.to(() => const TxFormView()),
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon, Color color) =>
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _rangeToggle() {
    Widget item(_SpendRange r, String label, Key key) {
      final selected = _range == r;
      return InkWell(
        key: key,
        borderRadius: BorderRadius.circular(999),
        onTap: () => setState(() => _range = r),
        child: Container(
          width: 38,
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppTheme.lime : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: selected
                  ? Colors.black
                  : Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: .6),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: .6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          item(_SpendRange.week, 'W', const Key('spendW')),
          item(_SpendRange.month, 'M', const Key('spendM')),
          item(_SpendRange.year, 'Y', const Key('spendY')),
        ],
      ),
    );
  }

  List<(String, int)> _bars(AppController c) {
    final now = DateTime.now();
    final lang = c.lang.value == 'bn' ? 'bn' : 'en';
    int expenseBetween(DateTime s, DateTime e) => FinanceService.alive(c.txs)
        .where(
          (t) =>
              t.type == TxType.expense && FinanceService.inRange(t.date, s, e),
        )
        .fold(0, (sum, t) => sum + t.amountMinor);
    switch (_range) {
      case _SpendRange.week:
        final today = DateTime(now.year, now.month, now.day);
        return [
          for (var i = 6; i >= 0; i--)
            (
              DateFormat(
                'E',
                lang,
              ).format(today.subtract(Duration(days: i))).substring(0, 1),
              expenseBetween(
                today.subtract(Duration(days: i)),
                today.subtract(Duration(days: i - 1)),
              ),
            ),
        ];
      case _SpendRange.month:
        final first = DateTime(now.year, now.month);
        final days = DateTime(now.year, now.month + 1, 0).day;
        final weeks = (days / 7).ceil();
        return [
          for (var w = 0; w < weeks; w++)
            (
              'W${w + 1}',
              expenseBetween(
                first.add(Duration(days: w * 7)),
                first.add(Duration(days: math.min((w + 1) * 7, days))),
              ),
            ),
        ];
      case _SpendRange.year:
        return [
          for (var m = 1; m <= 12; m++)
            (
              DateFormat(
                'MMM',
                lang,
              ).format(DateTime(now.year, m)).substring(0, 1),
              expenseBetween(DateTime(now.year, m), DateTime(now.year, m + 1)),
            ),
        ];
    }
  }
}
