import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';
import 'package:expensex/presentation/widgets/common_widgets.dart';

/// Budget screen (v2 screenshot design): big title, MONTHLY/YEARLY toggle,
/// purple gradient card with real % used, category budget rows, lime FAB.
/// Yearly is honest: budget = this month's budget x 12 (labelled on screen),
/// spent = real calendar-year expense.
class BudgetView extends StatefulWidget {
  const BudgetView({super.key});
  @override
  State<BudgetView> createState() => _BudgetViewState();
}

class _BudgetViewState extends State<BudgetView> {
  bool _yearly = false;

  int _budgetAmount(AppController c, String? catId) {
    final b = c.budgetFor(catId);
    if (b == null) return 0;
    return _yearly ? b.amountMinor * 12 : b.amountMinor;
  }

  int _spent(AppController c, String? catId) => _yearly
      ? FinanceService.yearExpense(c.txs, DateTime.now(), categoryId: catId)
      : c.spentFor(catId);

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final cats = c.aliveCategories;
          final cur = c.currency.value;
          final hidden = c.hideBalance.value;
          final lang = c.lang.value;
          final _ = c.budgets.length; // observe budgets
          final overall = c.budgetFor(null);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            children: [
              Row(children: [
                Expanded(
                  child: Text(
                    'yourBudget'.tr.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .5),
                  ),
                ),
                const HideBalanceEye(
                    buttonKey: Key('budgetHideBalanceToggle')),
              ]),
              const SizedBox(height: 14),
              _toggle(context),
              if (_yearly) ...[
                const SizedBox(height: 8),
                Text('yearlyNote'.tr,
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: .55))),
              ],
              const SizedBox(height: 16),
              if (overall == null)
                _noBudgetCard(context, c)
              else
                _gradientCard(context, c, cur, hidden),
              const SizedBox(height: 22),
              Text('categoryBudgets'.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              for (final cat in cats)
                _categoryRow(context, c, cat, cur, lang, hidden),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.notifications_outlined),
                label: Text('allowNotifications'.tr),
                onPressed: () async {
                  final ok = await c.notifications.requestPermission();
                  Get.snackbar('ExpenseX', ok ? 'saved'.tr : 'notifications'.tr);
                },
              ),
            ],
          );
        }),
      ),
      floatingActionButton: LimeFab(
        tooltip: 'setBudget'.tr,
        onPressed: () {
          final c = Get.find<AppController>();
          _edit(context, c, null, c.budgetFor(null)?.amountMinor);
        },
      ),
    );
  }

  Widget _toggle(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget seg(String label, bool yearly, Key key) {
      final selected = _yearly == yearly;
      return Expanded(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(999),
          onTap: () => setState(() => _yearly = yearly),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11),
            decoration: BoxDecoration(
              color: selected ? AppTheme.lime : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 1,
                color: selected
                    ? Colors.black
                    : scheme.onSurface.withValues(alpha: .6),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      child: Row(children: [
        seg('monthly'.tr, false, const Key('budgetMonthly')),
        seg('yearly'.tr, true, const Key('budgetYearly')),
      ]),
    );
  }

  Widget _noBudgetCard(BuildContext context, AppController c) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.pie_chart_outline),
        title: Text('noBudget'.tr),
        subtitle: Text('noBudgetHint'.tr),
        trailing: FilledButton(
            onPressed: () => _edit(context, c, null),
            child: Text('setBudget'.tr)),
      ),
    );
  }

  Widget _gradientCard(
      BuildContext context, AppController c, String cur, bool hidden) {
    final budget = _budgetAmount(c, null);
    final spent = _spent(c, null);
    final left = budget - spent;
    final pct = FinanceService.percentUsed(spent, budget);
    final progress = FinanceService.budgetProgress(spent, budget);
    return Container(
      key: const Key('budgetGradientCard'),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.purple, AppTheme.purpleDark],
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(
              (_yearly ? 'yearly' : 'monthly').tr.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4),
            ),
          ),
          if (pct >= 100)
            Flexible(child: _badge('overBudget'.tr))
          else if (pct >= 80)
            Flexible(child: _badge('nearBudget'.tr)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, color: Colors.white),
            tooltip: 'edit'.tr,
            onPressed: () =>
                _edit(context, c, null, c.budgetFor(null)?.amountMinor),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            tooltip: 'delete'.tr,
            onPressed: () async {
              final b = c.budgetFor(null);
              if (b != null && await confirmDelete(context)) {
                await c.deleteBudget(b);
              }
            },
          ),
        ]),
        Text('$pct%',
            key: const Key('budgetPct'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 52,
                fontWeight: FontWeight.w900)),
        Text('used'.tr,
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 10,
            backgroundColor: Colors.white24,
            valueColor: AlwaysStoppedAnimation(
                pct >= 100 ? AppTheme.expenseDark : AppTheme.lime),
          ),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
              child: _amount(
                  'spent'.tr, moneyOrMasked(spent, cur, hidden))),
          Expanded(
              child: _amount(
                  'budget'.tr, moneyOrMasked(budget, cur, hidden))),
          Expanded(
              child: _amount('left'.tr, moneyOrMasked(left, cur, hidden),
                  color: left < 0 ? AppTheme.expenseDark : Colors.white)),
        ]),
      ]),
    );
  }

  Widget _badge(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: Colors.white24, borderRadius: BorderRadius.circular(999)),
        child: Text(text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w700)),
      );

  Widget _amount(String label, String value, {Color color = Colors.white}) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 1)),
        const SizedBox(height: 2),
        Text(value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: color, fontSize: 16, fontWeight: FontWeight.w800)),
      ]);

  Widget _categoryRow(BuildContext context, AppController c, Category cat,
      String cur, String lang, bool hidden) {
    final scheme = Theme.of(context).colorScheme;
    final monthly = c.budgetFor(cat.id);
    final budget = _budgetAmount(c, cat.id);
    final spent = _spent(c, cat.id);
    final left = budget - spent;
    final pct = FinanceService.percentUsed(spent, budget);
    final catColor = Color(cat.colorValue);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      child: Column(children: [
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(categoryIcon(cat.iconKey), color: catColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(cat.name(lang),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    monthly == null
                        ? 'noBudget'.tr
                        : '${moneyOrMasked(spent, cur, hidden)} / '
                            '${moneyOrMasked(budget, cur, hidden)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurface.withValues(alpha: .55)),
                  ),
                ]),
          ),
          if (monthly != null)
            Text('$pct%',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: pct >= 100
                        ? AppTheme.expenseColor(context)
                        : scheme.onSurface)),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(monthly == null
                ? Icons.add_circle_outline
                : Icons.edit_outlined),
            tooltip: 'setBudget'.tr,
            onPressed: () => _edit(context, c, cat.id, monthly?.amountMinor),
          ),
          if (monthly != null)
            IconButton(
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'delete'.tr,
              onPressed: () async {
                if (await confirmDelete(context)) {
                  await c.deleteBudget(monthly);
                }
              },
            ),
        ]),
        if (monthly != null) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Column(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: FinanceService.budgetProgress(spent, budget),
                  minHeight: 8,
                  backgroundColor: scheme.outlineVariant.withValues(alpha: .5),
                  valueColor: AlwaysStoppedAnimation(pct >= 100
                      ? AppTheme.expense
                      : pct >= 80
                          ? Colors.orange
                          : catColor),
                ),
              ),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Text(
                      '${'spent'.tr}: ${moneyOrMasked(spent, cur, hidden)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                      '${'left'.tr}: ${moneyOrMasked(left, cur, hidden)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: left < 0
                              ? AppTheme.expenseColor(context)
                              : null)),
                ),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }

  Future<void> _edit(BuildContext context, AppController c, String? catId,
      [int? current]) async {
    final ctrl = TextEditingController(
        text: current == null
            ? ''
            : (current / 100)
                .toStringAsFixed(current % 100 == 0 ? 0 : 2));
    final form = GlobalKey<FormState>();
    await Get.dialog(AlertDialog(
      title: Text('setBudget'.tr),
      content: Form(
        key: form,
        child: TextFormField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
              labelText: 'amount'.tr, helperText: 'monthlyBudget'.tr),
          validator: (v) =>
              parseAmountMinor(v ?? '') == null ? 'amountInvalid'.tr : null,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Get.back(), child: Text('cancel'.tr)),
        FilledButton(
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            await c.setBudget(catId, parseAmountMinor(ctrl.text)!);
            Get.back();
            Get.snackbar('ExpenseX', 'saved'.tr);
          },
          child: Text('save'.tr),
        ),
      ],
    ));
  }
}
