import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/data/services/export_service.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';
import 'package:expensex/presentation/widgets/common_widgets.dart';
import 'package:expensex/presentation/views/budget/budget_view.dart';
import 'package:expensex/presentation/views/categories/categories_view.dart';
import 'package:expensex/presentation/views/settings/settings_view.dart';

enum _Tab { income, outcome, budget }

enum _Range { monthly, yearly }

enum _Sort { percent, spent, name }

enum _SummaryPeriod { day, week, month, year }

/// Analytics (v7): screenshot design — Income / Outcome / Budget tabs.
/// Replaces the old Reports screen; CSV/PDF export lives in the download
/// menu so nothing is duplicated. All numbers come from real transactions.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});
  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  _Tab _tab = _Tab.income;
  _Range _range = _Range.monthly;
  _Sort _sort = _Sort.percent;
  _SummaryPeriod _summaryPeriod = _SummaryPeriod.month;
  String? _catFilter;
  bool _alertDismissed = false;

  Future<void> _share(String name, List<int> bytes, String mime) async {
    if (kIsWeb) {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(bytes),
              name: name,
              mimeType: mime,
            ),
          ],
          subject: name,
        ),
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/$name');
    await f.writeAsBytes(bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(f.path, mimeType: mime)],
        subject: name,
      ),
    );
  }

  List<Tx> _periodTxs(AppController c, TxType type) {
    final now = DateTime.now();
    final list =
        _range == _Range.monthly
              ? FinanceService.inPeriod(c.txs, ReportPeriod.monthly, now)
              : FinanceService.alive(
                  c.txs,
                ).where((t) => t.date.year == now.year).toList()
          ..sort((a, b) => b.date.compareTo(a.date));
    return list.where((t) => t.type == type).toList();
  }

  Future<void> _export(AppController c, bool pdf) async {
    final type = _tab == _Tab.income ? TxType.income : TxType.expense;
    final list = _tab == _Tab.budget
        ? FinanceService.inPeriod(c.txs, ReportPeriod.monthly, DateTime.now())
        : _periodTxs(c, type);
    final totals = FinanceService.totals(list);
    if (pdf) {
      final bytes = await ExportService.pdf(
        txs: list,
        cats: c.categoryMap,
        lang: c.lang.value,
        currency: c.currency.value,
        title: 'analytics',
        income: totals.income,
        expense: totals.expense,
      );
      await _share('expensex-analytics.pdf', bytes, 'application/pdf');
    } else {
      final csv = ExportService.csv(list, c.categoryMap, c.lang.value);
      await _share('expensex-analytics.csv', utf8.encode(csv), 'text/csv');
    }
  }

  void _menuSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.arrow_back_rounded),
              title: Text('back'.tr),
              onTap: () {
                Navigator.pop(ctx);
                Get.back<void>();
              },
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: Text('categories'.tr),
              onTap: () {
                Navigator.pop(ctx);
                Get.to(() => const CategoriesView());
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: Text('settings'.tr),
              onTap: () {
                Navigator.pop(ctx);
                Get.to(() => const SettingsView());
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('analyticsMenu'),
          icon: const Icon(Icons.menu_rounded),
          tooltip: 'menu'.tr,
          onPressed: _menuSheet,
        ),
        title: Text('analytics'.tr, key: const Key('analyticsTitle')),
        centerTitle: true,
        actions: [
          Obx(
            () => IconButton(
              key: const Key('analyticsHideBalanceToggle'),
              tooltip: (c.hideBalance.value ? 'showBalance' : 'hideBalance').tr,
              onPressed: c.toggleHideBalance,
              icon: Icon(
                c.hideBalance.value
                    ? Icons.visibility_off_rounded
                    : Icons.visibility_rounded,
              ),
            ),
          ),
          PopupMenuButton<bool>(
            key: const Key('analyticsDownload'),
            icon: const Icon(Icons.download_rounded),
            tooltip: 'shareReport'.tr,
            onSelected: (pdf) => _export(c, pdf),
            itemBuilder: (_) => [
              PopupMenuItem(value: false, child: Text('exportCsv'.tr)),
              PopupMenuItem(value: true, child: Text('exportPdf'.tr)),
            ],
          ),
        ],
      ),
      body: Obx(() {
        // Read observables synchronously for GetX tracking.
        final txCount = c.txs.length;
        final budgetCount = c.budgets.length;
        final lang = c.lang.value;
        final cur = c.currency.value;
        final hidden = c.hideBalance.value;
        assert(hidden == c.hideBalance.value);
        assert(txCount >= 0 && budgetCount >= 0);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _summaryGrid(c, cur, scheme),
            const SizedBox(height: 14),
            _tabBar(scheme),
            const SizedBox(height: 16),
            if (_tab == _Tab.budget)
              _budgetTab(c, lang, cur, scheme)
            else
              _flowTab(c, lang, cur, scheme),
          ],
        );
      }),
    );
  }

  /// Income / Expenses / Saving summary cards in a 3-column grid
  /// (this month, real data). Tapping a card opens its tab — easy to use.
  Widget _summaryGrid(AppController c, String cur, ColorScheme scheme) {
    final hidden = c.hideBalance.value;
    final now = DateTime.now();
    final m = switch (_summaryPeriod) {
      _SummaryPeriod.day => FinanceService.totals(
        FinanceService.inPeriod(c.txs, ReportPeriod.daily, now),
      ),
      _SummaryPeriod.week => FinanceService.totals(
        FinanceService.inPeriod(c.txs, ReportPeriod.weekly, now),
      ),
      _SummaryPeriod.month => c.monthTotals,
      _SummaryPeriod.year => FinanceService.totals(
        FinanceService.alive(
          c.txs,
        ).where((t) => t.date.year == now.year).toList(),
      ),
    };
    final saving = m.income - m.expense;
    Widget card(
      Key key,
      IconData icon,
      String label,
      int amount,
      Color color,
      _Tab tab,
    ) {
      final selected = _tab == tab;
      return InkWell(
        key: key,
        borderRadius: BorderRadius.circular(18),
        onTap: () => setState(() {
          _tab = tab;
          _catFilter = null;
        }),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? color
                  : scheme.outlineVariant.withValues(alpha: .7),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface.withValues(alpha: .6),
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  moneyOrMasked(amount, cur, hidden),
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget periodChip(_SummaryPeriod v, String label, Key key) {
      final selected = _summaryPeriod == v;
      return Expanded(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _summaryPeriod = v),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? scheme.onSurface
                  : scheme.onSurface.withValues(alpha: .06),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected
                    ? scheme.surface
                    : scheme.onSurface.withValues(alpha: .65),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          key: const Key('summaryPeriodSelector'),
          children: [
            periodChip(_SummaryPeriod.day, 'day'.tr, const Key('periodDay')),
            const SizedBox(width: 8),
            periodChip(_SummaryPeriod.week, 'week'.tr, const Key('periodWeek')),
            const SizedBox(width: 8),
            periodChip(
              _SummaryPeriod.month,
              'month'.tr,
              const Key('periodMonth'),
            ),
            const SizedBox(width: 8),
            periodChip(_SummaryPeriod.year, 'year'.tr, const Key('periodYear')),
          ],
        ),
        const SizedBox(height: 12),
        GridView.count(
          key: const Key('summaryGrid'),
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.84,
          children: [
            card(
              const Key('summaryIncome'),
              Icons.arrow_downward_rounded,
              'income'.tr,
              m.income,
              AppTheme.incomeColor(context),
              _Tab.income,
            ),
            card(
              const Key('summaryExpenses'),
              Icons.arrow_upward_rounded,
              'expenses'.tr,
              m.expense,
              AppTheme.expenseColor(context),
              _Tab.outcome,
            ),
            card(
              const Key('summarySaving'),
              Icons.savings_rounded,
              'savedAmount'.tr,
              saving,
              const Color(0xFF3B5BFF),
              _Tab.budget,
            ),
          ],
        ),
      ],
    );
  }

  Widget _tabBar(ColorScheme scheme) {
    Widget tab(_Tab t, String label, Key key) {
      final selected = _tab == t;
      return Expanded(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() {
            _tab = t;
            _catFilter = null;
          }),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? scheme.onSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected
                    ? scheme.surface
                    : scheme.onSurface.withValues(alpha: .55),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      key: const Key('analyticsTabs'),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .7)),
      ),
      child: Row(
        children: [
          tab(_Tab.income, 'income'.tr, const Key('tabIncome')),
          tab(_Tab.outcome, 'outcome'.tr, const Key('tabOutcome')),
          tab(_Tab.budget, 'budget'.tr, const Key('tabBudget')),
        ],
      ),
    );
  }

  Widget _card(ColorScheme scheme, Widget child) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
    decoration: BoxDecoration(
      color: scheme.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: scheme.outlineVariant.withValues(alpha: .7)),
    ),
    child: child,
  );

  // ---------- Income / Outcome ----------
  Widget _flowTab(
    AppController c,
    String lang,
    String cur,
    ColorScheme scheme,
  ) {
    final hidden = c.hideBalance.value;
    final income = _tab == _Tab.income;
    final type = income ? TxType.income : TxType.expense;
    final now = DateTime.now();
    final period = _periodTxs(c, type);
    final total = period.fold(0, (s, t) => s + t.amountMinor);
    final prevTotal = _range == _Range.monthly
        ? FinanceService.prevMonthTotals(c.txs, now)
        : FinanceService.totals(
            FinanceService.alive(
              c.txs,
            ).where((t) => t.date.year == now.year - 1).toList(),
          );
    final prev = income ? prevTotal.income : prevTotal.expense;
    final pct = FinanceService.percentChange(total, prev);
    final accent = income
        ? AppTheme.incomeColor(context)
        : AppTheme.expenseColor(context);

    // Bars: monthly -> last 6 months, yearly -> Jan..Dec of this year.
    final bars = <(DateTime, int)>[];
    if (_range == _Range.monthly) {
      for (final (start, t) in FinanceService.lastSixMonths(c.txs, now)) {
        bars.add((start, income ? t.income : t.expense));
      }
    } else {
      for (var m = 1; m <= 12; m++) {
        final start = DateTime(now.year, m);
        final end = DateTime(now.year, m + 1);
        final v = FinanceService.alive(c.txs)
            .where(
              (t) =>
                  t.type == type && FinanceService.inRange(t.date, start, end),
            )
            .fold(0, (s, t) => s + t.amountMinor);
        bars.add((start, v));
      }
    }
    final maxV = bars.fold<int>(1, (m, e) => math.max(m, e.$2));
    final highlight = _range == _Range.monthly
        ? bars.length - 1
        : now.month - 1;

    final catIds = <String>{for (final t in period) t.categoryId}.toList();
    final shown = _catFilter == null
        ? period
        : period.where((t) => t.categoryId == _catFilter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _card(
          scheme,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      income ? 'incomeAnalytics'.tr : 'outcomeAnalytics'.tr,
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: .6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  DropdownButton<_Range>(
                    key: const Key('analyticsRange'),
                    value: _range,
                    underline: const SizedBox.shrink(),
                    items: [
                      DropdownMenuItem(
                        value: _Range.monthly,
                        child: Text('monthly'.tr),
                      ),
                      DropdownMenuItem(
                        value: _Range.yearly,
                        child: Text('yearly'.tr),
                      ),
                    ],
                    onChanged: (v) => setState(() {
                      _range = v ?? _Range.monthly;
                      _catFilter = null;
                    }),
                  ),
                ],
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        moneyOrMasked(total, cur, hidden),
                        key: const Key('analyticsTotal'),
                        style: const TextStyle(
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      pct == null
                          ? '—'
                          : '${pct >= 0 ? '↗' : '↘'} ${pct.abs().toStringAsFixed(1)}%',
                      key: const Key('analyticsPct'),
                      style: TextStyle(
                        color: pct == null
                            ? scheme.onSurface.withValues(alpha: .5)
                            : (pct >= 0
                                  ? AppTheme.incomeColor(context)
                                  : AppTheme.expenseColor(context)),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                key: const Key('analyticsBars'),
                height: 170,
                child: BarChart(
                  BarChartData(
                    maxY: maxV / 100 * 1.15,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: scheme.outlineVariant.withValues(alpha: .5),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 44,
                          getTitlesWidget: (v, meta) => Text(
                            _compact((v * 100).round(), cur, hidden),
                            style: TextStyle(
                              fontSize: 10,
                              color: scheme.onSurface.withValues(alpha: .5),
                            ),
                          ),
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, meta) {
                            final i = v.toInt();
                            if (i < 0 || i >= bars.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                DateFormat(
                                  'MMM',
                                  lang == 'bn' ? 'bn' : 'en',
                                ).format(bars[i].$1),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: i == highlight
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: scheme.onSurface.withValues(alpha: .6),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      for (var i = 0; i < bars.length; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: bars[i].$2 / 100,
                              width: _range == _Range.yearly ? 14 : 26,
                              color: i == highlight
                                  ? const Color(0xFF3B5BFF)
                                  : scheme.onSurface.withValues(alpha: .14),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _card(
          scheme,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _catTab(
                      null,
                      'all'.tr,
                      scheme,
                      const Key('analyticsCatAll'),
                    ),
                    for (final id in catIds)
                      _catTab(
                        id,
                        c.categoryOf(id).name(lang),
                        scheme,
                        Key('analyticsCat-$id'),
                      ),
                  ],
                ),
              ),
              const Divider(height: 20),
              if (shown.isEmpty)
                EmptyState(
                  title: 'noTransactions'.tr,
                  hint: 'noTransactionsHint'.tr,
                )
              else
                for (final t in shown.take(30))
                  _txRow(c, t, lang, cur, scheme, accent),
            ],
          ),
        ),
      ],
    );
  }

  Widget _catTab(String? id, String label, ColorScheme scheme, Key key) {
    final selected = _catFilter == id;
    return InkWell(
      key: key,
      onTap: () => setState(() => _catFilter = id),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? scheme.onSurface : Colors.transparent,
              width: 2.4,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected
                ? scheme.onSurface
                : scheme.onSurface.withValues(alpha: .55),
          ),
        ),
      ),
    );
  }

  Widget _txRow(
    AppController c,
    Tx t,
    String lang,
    String cur,
    ColorScheme scheme,
    Color accent,
  ) {
    final hidden = c.hideBalance.value;
    final cat = c.categoryOf(t.categoryId);
    final income = t.type == TxType.income;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: Color(cat.colorValue).withValues(alpha: .18),
            child: Icon(
              categoryIcon(cat.iconKey),
              color: Color(cat.colorValue),
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  fmtDate(t.date, lang),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurface.withValues(alpha: .55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hidden
                    ? maskedAmount
                    : '${income ? '+' : '-'}${money(t.amountMinor, cur)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: income
                      ? AppTheme.incomeColor(context)
                      : AppTheme.expenseColor(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                cat.name(lang),
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurface.withValues(alpha: .55),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _compact(int minor, String cur, bool hidden) {
    if (hidden) return maskedAmount;
    final v = minor / 100;
    final sym = money(0, cur).replaceAll(RegExp(r'[0-9.,-]'), '');
    if (v.abs() >= 100000) return '$sym${(v / 100000).toStringAsFixed(1)}L';
    if (v.abs() >= 1000) {
      return '$sym${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k';
    }
    return money(minor, cur);
  }

  // ---------- Budget ----------
  Widget _budgetTab(
    AppController c,
    String lang,
    String cur,
    ColorScheme scheme,
  ) {
    final hidden = c.hideBalance.value;
    final now = DateTime.now();
    final monthTxs = FinanceService.inPeriod(c.txs, ReportPeriod.monthly, now);
    final byCat = FinanceService.expenseByCategory(monthTxs);
    final spent = c.monthTotals.expense;
    final overall = c.budgetFor(null);
    final catBudgets = c.budgets
        .where(
          (b) =>
              !b.deleted &&
              b.monthKey == monthKeyOf(now) &&
              b.categoryId != null,
        )
        .toList();
    final totalBudget =
        overall?.amountMinor ??
        catBudgets.fold<int>(0, (s, b) => s + b.amountMinor);
    final pctUsed = FinanceService.percentUsed(spent, totalBudget);

    // Highest-usage category budget drives the alert (real data only).
    (String, int)? alert;
    for (final b in catBudgets) {
      if (b.amountMinor <= 0) continue;
      final p = FinanceService.percentUsed(
        c.spentFor(b.categoryId),
        b.amountMinor,
      );
      if (alert == null || p > alert.$2) {
        alert = (c.categoryOf(b.categoryId!).name(lang), p);
      }
    }
    if (alert == null && overall != null && overall.amountMinor > 0) {
      alert = ('overall'.tr, pctUsed);
    }

    final entries = byCat.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // Budget items: category budgets, or expense categories when none set.
    final items = <(String, int, int)>[]; // categoryId, spent, budget
    if (catBudgets.isNotEmpty) {
      for (final b in catBudgets) {
        items.add((b.categoryId!, c.spentFor(b.categoryId), b.amountMinor));
      }
    } else {
      for (final e in entries) {
        items.add((e.key, e.value, 0));
      }
    }
    switch (_sort) {
      case _Sort.percent:
        items.sort(
          (a, b) => FinanceService.percentUsed(
            b.$2,
            b.$3,
          ).compareTo(FinanceService.percentUsed(a.$2, a.$3)),
        );
      case _Sort.spent:
        items.sort((a, b) => b.$2.compareTo(a.$2));
      case _Sort.name:
        items.sort(
          (a, b) => c
              .categoryOf(a.$1)
              .name(lang)
              .compareTo(c.categoryOf(b.$1).name(lang)),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (alert != null && alert.$2 >= 50 && !_alertDismissed) ...[
          Container(
            key: const Key('budgetAlert'),
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
              color: const Color(0xFF3B5BFF).withValues(alpha: .10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF3B5BFF).withValues(alpha: .35),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_rounded, color: Color(0xFF3B5BFF)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'spendingAlert'.trParams({
                          'what': alert.$1,
                          'pct': '${alert.$2}',
                        }),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF3B5BFF),
                        ),
                      ),
                      Text(
                        'considerReducing'.trParams({'what': alert.$1}),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurface.withValues(alpha: .65),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 19),
                  onPressed: () => setState(() => _alertDismissed = true),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        _card(
          scheme,
          Column(
            children: [
              if (entries.isEmpty)
                EmptyState(title: 'noTransactions'.tr, hint: 'noBudgetHint'.tr)
              else ...[
                SizedBox(
                  key: const Key('budgetDonut'),
                  height: 250,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 78,
                          startDegreeOffset: -90,
                          sections: [
                            for (final e in entries)
                              PieChartSectionData(
                                value: e.value.toDouble(),
                                color: Color(c.categoryOf(e.key).colorValue),
                                radius: 34,
                                title: spent == 0
                                    ? ''
                                    : '${(e.value * 100 / spent).round()}%',
                                titlePositionPercentageOffset: 1.45,
                                titleStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface.withValues(
                                    alpha: .75,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.onSurface.withValues(alpha: .07),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              totalBudget > 0 ? '$pctUsed%' : '—',
                              key: const Key('budgetCenterPct'),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'youveSpent'.tr,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurface.withValues(alpha: .55),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              moneyOrMasked(spent, cur, hidden),
                              style: const TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          if (totalBudget > 0)
                            Text(
                              'ofBudget'.trParams({
                                'amount': moneyOrMasked(
                                  totalBudget,
                                  cur,
                                  hidden,
                                ),
                              }),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurface.withValues(alpha: .55),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 14,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final e in entries)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: Color(c.categoryOf(e.key).colorValue),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            c.categoryOf(e.key).name(lang),
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'budgetItem'.tr,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            PopupMenuButton<_Sort>(
              key: const Key('budgetSort'),
              initialValue: _sort,
              onSelected: (v) => setState(() => _sort = v),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: _Sort.percent,
                  child: Text('sortPercent'.tr),
                ),
                PopupMenuItem(value: _Sort.spent, child: Text('sortSpent'.tr)),
                PopupMenuItem(value: _Sort.name, child: Text('sortName'.tr)),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: .8),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.swap_vert_rounded, size: 17),
                    const SizedBox(width: 4),
                    Text(
                      'sort'.tr,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          _card(
            scheme,
            EmptyState(title: 'noBudget'.tr, hint: 'noBudgetHint'.tr),
          )
        else
          for (final (id, itemSpent, itemBudget) in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _card(
                scheme,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: Color(
                            c.categoryOf(id).colorValue,
                          ).withValues(alpha: .18),
                          child: Icon(
                            categoryIcon(c.categoryOf(id).iconKey),
                            size: 18,
                            color: Color(c.categoryOf(id).colorValue),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.categoryOf(id).name(lang),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          hidden
                              ? maskedAmount
                              : itemBudget > 0
                              ? '${money(itemSpent, cur)} / ${money(itemBudget, cur)}'
                              : money(itemSpent, cur),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurface.withValues(alpha: .6),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.more_horiz_rounded, size: 20),
                          tooltip: 'budget'.tr,
                          onPressed: () => Get.to(() => const BudgetView()),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: itemBudget > 0
                            ? FinanceService.budgetProgress(
                                itemSpent,
                                itemBudget,
                              )
                            : (spent == 0 ? 0 : itemSpent / spent),
                        minHeight: 7,
                        backgroundColor: scheme.onSurface.withValues(
                          alpha: .08,
                        ),
                        color: Color(c.categoryOf(id).colorValue),
                      ),
                    ),
                    if (itemBudget > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        '${moneyOrMasked(math.max(0, itemBudget - itemSpent), cur, hidden)} ${'remaining'.tr.toLowerCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurface.withValues(alpha: .55),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
