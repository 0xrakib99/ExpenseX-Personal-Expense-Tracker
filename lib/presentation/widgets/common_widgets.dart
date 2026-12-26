import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:expensex/presentation/controllers/app_controller.dart';
import 'package:expensex/domain/entities/models.dart';
import 'package:expensex/domain/services/finance_service.dart';
import 'package:expensex/core/theme/app_theme.dart';
import 'package:expensex/core/utils/format_utils.dart';

IconData categoryIcon(String key) {
  switch (key) {
    case 'food':
      return Icons.restaurant_rounded;
    case 'shopping':
      return Icons.shopping_bag_rounded;
    case 'transport':
      return Icons.directions_bus_rounded;
    case 'education':
      return Icons.school_rounded;
    case 'health':
      return Icons.favorite_rounded;
    case 'entertainment':
      return Icons.movie_rounded;
    case 'bills':
      return Icons.receipt_long_rounded;
    case 'salary':
      return Icons.payments_rounded;
    case 'business':
      return Icons.business_center_rounded;
    default:
      return Icons.category_rounded;
  }
}

const categoryIconKeys = [
  'food',
  'shopping',
  'transport',
  'education',
  'health',
  'entertainment',
  'bills',
  'salary',
  'business',
  'other',
];
const categoryColors = [
  0xFF6C3CE9,
  0xFFFF7043,
  0xFF42A5F5,
  0xFF26A69A,
  0xFFEF5350,
  0xFFFFCA28,
  0xFF66BB6A,
  0xFFAB47BC,
];

/// Eye toggle for the global hide-amounts choice (AppController
/// .hideBalance, persisted). Same choice on every screen: tapping it
/// anywhere masks/unmasks every read-only amount in the app at once.
class HideBalanceEye extends StatelessWidget {
  const HideBalanceEye({super.key, required this.buttonKey, this.color});
  final Key buttonKey;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Obx(
      () => IconButton(
        key: buttonKey,
        tooltip: (c.hideBalance.value ? 'showBalance' : 'hideBalance').tr,
        onPressed: c.toggleHideBalance,
        icon: Icon(
          c.hideBalance.value
              ? Icons.visibility_off_rounded
              : Icons.visibility_rounded,
          color: color,
        ),
      ),
    );
  }
}

/// Lime circular + button (screenshot style).
class LimeFab extends StatelessWidget {
  const LimeFab({super.key, required this.onPressed, this.tooltip});
  final VoidCallback onPressed;
  final String? tooltip;
  @override
  Widget build(BuildContext context) => FloatingActionButton(
    heroTag: null,
    key: const Key('limeFab'),
    onPressed: onPressed,
    tooltip: tooltip,
    backgroundColor: AppTheme.lime,
    foregroundColor: Colors.black,
    shape: const CircleBorder(),
    child: const Icon(Icons.add, size: 30),
  );
}

/// Lime pill FAB with the + icon and label both inside the button.
/// Use this (never a circular shape) whenever a FAB carries text.
class LimeExtendedFab extends StatelessWidget {
  const LimeExtendedFab({
    super.key,
    required this.onPressed,
    required this.label,
    this.tooltip,
  });
  final VoidCallback onPressed;
  final String label;
  final String? tooltip;
  @override
  Widget build(BuildContext context) => ConstrainedBox(
    // Never wider than the screen (minus Scaffold FAB margins): a long
    // Bangla label ellipsizes inside the pill instead of spilling out.
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width - 32,
    ),
    child: FloatingActionButton.extended(
      heroTag: null,
      key: const Key('limeExtendedFab'),
      onPressed: onPressed,
      tooltip: tooltip ?? label,
      backgroundColor: AppTheme.lime,
      foregroundColor: Colors.black,
      shape: const StadiumBorder(),
      extendedPadding: const EdgeInsets.symmetric(horizontal: 18),
      icon: const Icon(Icons.add, size: 24),
      label: Flexible(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    ),
  );
}

/// Real-data sparkline. All-zero series draws an honest flat line.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.color});
  final List<int> values;
  final Color color;
  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(double.infinity, 44),
    painter: _SparkPainter(values, color),
  );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.color);
  final List<int> values;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final maxV = values.fold<int>(0, (m, v) => v > m ? v : m);
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1
          ? size.width / 2
          : i * size.width / (values.length - 1);
      final ratio = maxV == 0 ? 0.0 : values[i] / maxV;
      final y = size.height - 4 - ratio * (size.height - 10);
      points.add(Offset(x, maxV == 0 ? size.height / 2 : y));
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withValues(alpha: .16));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(points.last, 3.4, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.values != values || old.color != color;
}

/// Filter value: null = ALL, 'income'/'expense', or a category id.
class TxFilterChips extends StatelessWidget {
  const TxFilterChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.extra,
  });
  final String? selected;
  final ValueChanged<String?> onSelected;
  final Widget? extra;
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Obx(() {
      final cats = c.aliveCategories;
      final lang = c.lang.value;
      Widget chip(String label, String? value, Key key) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          key: key,
          label: Text(label.toUpperCase()),
          selected: selected == value,
          onSelected: (_) => onSelected(value),
        ),
      );
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            chip('all'.tr, null, const Key('chipAll')),
            chip('income'.tr, 'income', const Key('chipIncome')),
            chip('expense'.tr, 'expense', const Key('chipExpense')),
            for (final cat in cats)
              chip(cat.name(lang), cat.id, Key('chipCat-${cat.id}')),
            ?extra,
          ],
        ),
      );
    });
  }
}

bool txMatchesFilter(Tx t, String? filter) {
  if (filter == null) return true;
  if (filter == 'income') return t.type == TxType.income;
  if (filter == 'expense') return t.type == TxType.expense;
  return t.categoryId == filter;
}

String dayHeaderLabel(DateTime day, String lang, [DateTime? now]) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final date = DateFormat(
    'MMM d',
    lang == 'bn' ? 'bn' : 'en',
  ).format(day).toUpperCase();
  if (day == today) return '${'today'.tr.toUpperCase()} — $date';
  if (day == today.subtract(const Duration(days: 1))) {
    return '${'yesterday'.tr.toUpperCase()} — $date';
  }
  return DateFormat(
    'EEE, d MMM yyyy',
    lang == 'bn' ? 'bn' : 'en',
  ).format(day).toUpperCase();
}

/// Grouped TODAY / YESTERDAY / date sections of transaction rows.
class GroupedTxList extends StatelessWidget {
  const GroupedTxList({
    super.key,
    required this.txs,
    required this.onTap,
    this.dark = false,
  });
  final List<Tx> txs;
  final ValueChanged<Tx> onTap;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final lang = c.lang.value;
    final groups = FinanceService.groupByDay(txs);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (day, items) in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
            child: Text(
              dayHeaderLabel(day, lang),
              key: Key('dayHeader-${day.toIso8601String()}'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: dark
                    ? const Color(0xFF9B93AD)
                    : Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: .55),
              ),
            ),
          ),
          for (final t in items)
            TxTile(tx: t, dark: dark, onTap: () => onTap(t)),
        ],
      ],
    );
  }
}

class TxTile extends StatelessWidget {
  const TxTile({super.key, required this.tx, this.onTap, this.dark = false});
  final Tx tx;
  final VoidCallback? onTap;
  final bool dark;
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    final cat = c.categoryOf(tx.categoryId);
    final income = tx.type == TxType.income;
    final scheme = Theme.of(context).colorScheme;
    final catColor = Color(cat.colorValue);
    return Container(
      margin: EdgeInsets.only(bottom: dark ? 4 : 10),
      decoration: BoxDecoration(
        color: dark ? Colors.transparent : scheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: dark
            ? Border(
                bottom: BorderSide(color: Colors.white.withValues(alpha: .06)),
              )
            : Border.all(color: scheme.outlineVariant.withValues(alpha: .6)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF241A3D)
                      : catColor.withValues(alpha: .16),
                  borderRadius: BorderRadius.circular(14),
                  border: dark
                      ? Border.all(color: Colors.white.withValues(alpha: .07))
                      : null,
                ),
                child: Icon(categoryIcon(cat.iconKey), color: catColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dark ? tx.title.toUpperCase() : tx.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: dark ? Colors.white : null,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: dark ? .4 : 0,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cat.name(c.lang.value),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: dark
                            ? const Color(0xFF9B93AD)
                            : scheme.onSurface.withValues(alpha: .55),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Obx(
                      () => FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          signedMoneyOrMasked(
                            tx.amountMinor,
                            c.currency.value,
                            c.hideBalance.value,
                            income: income,
                          ),
                        maxLines: 1,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: dark
                              ? (income
                                    ? AppTheme.lime
                                    : const Color(0xFFFF6B5E))
                              : (income
                                    ? AppTheme.incomeColor(context)
                                    : AppTheme.expenseColor(context)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat(
                        'h:mm a',
                        c.lang.value == 'bn' ? 'bn' : 'en',
                      ).format(tx.date),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: dark
                            ? const Color(0xFF9B93AD)
                            : scheme.onSurface.withValues(alpha: .5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.hint});
  final String title, hint;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(hint, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

Future<bool> confirmDelete(BuildContext context) async =>
    await Get.dialog<bool>(
      AlertDialog(
        title: Text('confirmDelete'.tr),
        content: Text('confirmDeleteBody'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: Text('delete'.tr),
          ),
        ],
      ),
    ) ??
    false;
