import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../../app/services/finance_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';
import '../budget/budget_view.dart';
import '../categories/categories_view.dart';
import '../reports/reports_view.dart';
import '../settings/settings_view.dart';
import '../transactions/transactions_view.dart';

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
      const ReportsView(),
      const SettingsView()
    ];
    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: 'dashboard'.tr),
          NavigationDestination(
              icon: const Icon(Icons.history), label: 'history'.tr),
          NavigationDestination(
              icon: const Icon(Icons.pie_chart_outline),
              selectedIcon: const Icon(Icons.pie_chart),
              label: 'budget'.tr),
          NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart),
              label: 'reports'.tr),
          NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings),
              label: 'settings'.tr),
        ],
      ),
    );
  }
}

class DashboardView extends StatefulWidget {
  const DashboardView({super.key, this.onSeeAll});
  final VoidCallback? onSeeAll;
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  String? _filter;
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
              onPressed: () => Get.to(() => const CategoriesView())),
        ],
      ),
      body: Obx(() {
        final totals = c.totals;
        final month = c.monthTotals;
        final prev = FinanceService.prevMonthTotals(c.txs, DateTime.now());
        final cur = c.currency.value;
        final name = c.profileName.value;
        final filtered = c.aliveTxs
            .where((t) => txMatchesFilter(t, _filter))
            .take(20)
            .toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Text(
              name.isEmpty ? 'welcome'.tr : '${'hello'.tr}, $name',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              '${'balance'.tr}: ${money(totals.balance, cur)}',
              key: const Key('balanceText'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: .65),
              ),
            ),
            const SizedBox(height: 16),
            _summaryCard(
              context,
              key: const Key('incomeCard'),
              label: 'income'.tr.toUpperCase(),
              amount: money(month.income, cur),
              pct: FinanceService.percentChange(month.income, prev.income),
              series: FinanceService.dailySeries(
                  c.txs, TxType.income, DateTime.now()),
              color: AppTheme.incomeColor(context),
              onAdd: () =>
                  Get.to(() => const TxFormView(initialType: TxType.income)),
            ),
            const SizedBox(height: 12),
            _summaryCard(
              context,
              key: const Key('expenseCard'),
              label: 'expenses'.tr.toUpperCase(),
              amount: money(month.expense, cur),
              pct: FinanceService.percentChange(month.expense, prev.expense),
              series: FinanceService.dailySeries(
                  c.txs, TxType.expense, DateTime.now()),
              color: AppTheme.expenseColor(context),
              onAdd: () => Get.to(() => const TxFormView()),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text('recent'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: TextButton(
                      onPressed: widget.onSeeAll,
                      child: Text('seeAll'.tr,
                          maxLines: 1, overflow: TextOverflow.ellipsis)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            // Chips span full width like the screenshot.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 0),
              child: TxFilterChips(
                selected: _filter,
                onSelected: (v) => setState(() => _filter = v),
              ),
            ),
            if (filtered.isEmpty)
              EmptyState(
                  title: 'noTransactions'.tr, hint: 'noTransactionsHint'.tr)
            else
              GroupedTxList(
                txs: filtered,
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

  Widget _summaryCard(
    BuildContext context, {
    required Key key,
    required String label,
    required String amount,
    required double? pct,
    required List<int> series,
    required Color color,
    required VoidCallback onAdd,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final pctText = pct == null
        ? '—'
        : '${pct > 0 ? '+' : ''}${pct.toStringAsFixed(pct % 1 == 0 ? 0 : 1)}%';
    return Container(
      key: key,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                  color: scheme.onSurface.withValues(alpha: .55),
                )),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(pctText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5)),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'addTransaction'.tr,
            onPressed: onAdd,
          ),
        ]),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(amount,
              maxLines: 1,
              style:
                  const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
        ),
        Text('${'thisMonth'.tr} • ${'vsLastMonth'.tr}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12,
                color: scheme.onSurface.withValues(alpha: .5))),
        const SizedBox(height: 8),
        Sparkline(values: series, color: color),
      ]),
    );
  }
}
