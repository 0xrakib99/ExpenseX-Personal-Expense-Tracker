import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/controllers/app_controller.dart';
import '../../app/models/models.dart';
import '../../app/services/finance_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common_widgets.dart';
import '../voice/voice_entry.dart';

/// Activity screen — dark premium design from Rakib's reference screenshot,
/// shown dark regardless of the app Light/Dark setting.
class TransactionsView extends StatefulWidget {
  const TransactionsView({super.key});
  @override
  State<TransactionsView> createState() => _TransactionsViewState();
}

class _TransactionsViewState extends State<TransactionsView> {
  String _query = '';
  String? _filter;
  DateTimeRange? _range;
  bool _searchOpen = false;

  static const _bgTop = Color(0xFF1B0B33);
  static const _bgMid = Color(0xFF0D0618);
  static const _bgBottom = Color(0xFF12060A);
  static const _card = Color(0xFF1D1430);
  static const _muted = Color(0xFF9B93AD);

  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Scaffold(
      backgroundColor: _bgMid,
      floatingActionButton: LimeFab(
        tooltip: 'addTransaction'.tr,
        onPressed: () => Get.to(() => const TxFormView()),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_bgTop, _bgMid, _bgBottom],
                  stops: [0, .45, 1],
                ),
              ),
            ),
          ),
          // Warm glow low on the screen, as in the reference.
          Positioned(
            left: -90,
            bottom: -140,
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFB44A12).withValues(alpha: .34),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: -110,
            top: 180,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppTheme.purple.withValues(alpha: .26),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Obx(() {
              c.lang.value;
              c.currency.value;
              final hidden = c.hideBalance.value;
              final now = DateTime.now();
              final month = c.monthTotals;
              final prev = FinanceService.prevMonthTotals(c.txs, now);
              final list = c.aliveTxs.where((t) {
                if (!txMatchesFilter(t, _filter)) return false;
                if (_range != null) {
                  final end = _range!.end.add(const Duration(days: 1));
                  if (t.date.isBefore(_range!.start) || !t.date.isBefore(end)) {
                    return false;
                  }
                }
                if (_query.isNotEmpty &&
                    !'${t.title} ${t.note}'.toLowerCase().contains(_query)) {
                  return false;
                }
                return true;
              }).toList();
              return ListView(
                key: const Key('activityScroll'),
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 110),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppTheme.lime,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'activity'.tr.toUpperCase(),
                          key: const Key('activityEyebrow'),
                          style: const TextStyle(
                            color: AppTheme.lime,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.4,
                          ),
                        ),
                      ),
                      const HideBalanceEye(
                        buttonKey: Key('activityHideBalanceToggle'),
                        color: Colors.white70,
                      ),
                      const SizedBox(width: 8),
                      _iconBtn(
                        Icons.search_rounded,
                        'search'.tr,
                        const Key('activitySearchBtn'),
                        () => setState(() {
                          _searchOpen = !_searchOpen;
                          if (!_searchOpen) _query = '';
                        }),
                      ),
                      const SizedBox(width: 8),
                      _iconBtn(
                        Icons.date_range_rounded,
                        'filterDate'.tr,
                        const Key('activityDateBtn'),
                        () async {
                          final r = await showDateRangePicker(
                            context: context,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            initialDateRange: _range,
                          );
                          if (r != null) setState(() => _range = r);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'transactions'.tr.toUpperCase(),
                      key: const Key('transactionsTitle'),
                      maxLines: 1,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: .2,
                        height: 1.02,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'trackEvery'.tr,
                    style: const TextStyle(color: _muted, fontSize: 14.5),
                  ),
                  const SizedBox(height: 16),
                  const VoiceMicButton(
                    buttonKey: Key('activityVoiceBtn'),
                    dark: true,
                  ),
                  if (_searchOpen) ...[
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('activitySearchField'),
                      autofocus: true,
                      onChanged: (v) =>
                          setState(() => _query = v.toLowerCase()),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'search'.tr,
                        hintStyle: const TextStyle(color: _muted),
                        prefixIcon: const Icon(Icons.search, color: _muted),
                        filled: true,
                        fillColor: _card.withValues(alpha: .85),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: .12),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Colors.white.withValues(alpha: .12),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppTheme.lime),
                        ),
                      ),
                    ),
                  ],
                  if (_range != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: InputChip(
                        label: Text(
                          '${fmtDate(_range!.start, c.lang.value)} - ${fmtDate(_range!.end, c.lang.value)}',
                        ),
                        labelStyle: const TextStyle(color: Colors.black),
                        backgroundColor: AppTheme.lime,
                        deleteIconColor: Colors.black,
                        onDeleted: () => setState(() => _range = null),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  GridView.count(
                    key: const Key('activitySummaryGrid'),
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 172,
                    children: [
                      _summaryCard(
                        key: const Key('activityIncomeCard'),
                        label: 'income'.tr.toUpperCase(),
                        amount: moneyOrMasked(
                          month.income,
                          c.currency.value,
                          hidden,
                        ),
                        amountColor: AppTheme.lime,
                        pct: FinanceService.percentChange(
                          month.income,
                          prev.income,
                        ),
                        series: FinanceService.dailySeries(
                          c.txs,
                          TxType.income,
                          now,
                        ),
                        sparkColor: AppTheme.lime,
                      ),
                      _summaryCard(
                        key: const Key('activityExpenseCard'),
                        label: 'expenses'.tr.toUpperCase(),
                        amount: moneyOrMasked(
                          month.expense,
                          c.currency.value,
                          hidden,
                        ),
                        amountColor: const Color(0xFFFF6B5E),
                        pct: FinanceService.percentChange(
                          month.expense,
                          prev.expense,
                        ),
                        series: FinanceService.dailySeries(
                          c.txs,
                          TxType.expense,
                          now,
                        ),
                        sparkColor: const Color(0xFFFF6B5E),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _chips(c),
                  const SizedBox(height: 6),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 56),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            size: 54,
                            color: Colors.white.withValues(alpha: .28),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'noTransactions'.tr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'noTransactionsHint'.tr,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: _muted),
                          ),
                        ],
                      ),
                    )
                  else
                    GroupedTxList(
                      txs: list,
                      dark: true,
                      onTap: (t) => Get.to(() => TxDetailsView(tx: t)),
                    ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, String tooltip, Key key, VoidCallback onTap) =>
      InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .06),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: .12)),
          ),
          child: Icon(icon, size: 19, color: Colors.white70),
        ),
      );

  Widget _summaryCard({
    required Key key,
    required String label,
    required String amount,
    required Color amountColor,
    required double? pct,
    required List<int> series,
    required Color sparkColor,
  }) {
    final pctText = pct == null
        ? '—'
        : '${pct >= 0 ? '↑' : '↓'} ${pct.abs().round()}%';
    final pctGood = pct != null && pct >= 0;
    return Container(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 10),
      decoration: BoxDecoration(
        color: _card.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: .09)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color:
                      (pctGood
                              ? const Color(0xFF14532D)
                              : const Color(0xFF5B1A1A))
                          .withValues(alpha: .9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pctText,
                  style: TextStyle(
                    color: pctGood
                        ? const Color(0xFF4ADE80)
                        : const Color(0xFFF87171),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              maxLines: 1,
              style: TextStyle(
                color: amountColor,
                fontSize: 27,
                fontWeight: FontWeight.w900,
                letterSpacing: .2,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Sparkline(values: series, color: sparkColor),
        ],
      ),
    );
  }

  Widget _chips(AppController c) {
    Widget chip(String label, String? value, Key key) {
      final selected = _filter == value;
      return Padding(
        padding: const EdgeInsets.only(right: 10),
        child: InkWell(
          key: key,
          onTap: () => setState(() => _filter = value),
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
            decoration: BoxDecoration(
              color: selected
                  ? AppTheme.lime
                  : Colors.white.withValues(alpha: .04),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected
                    ? AppTheme.lime
                    : Colors.white.withValues(alpha: .16),
              ),
            ),
            child: Text(
              label.toUpperCase(),
              style: TextStyle(
                color: selected ? Colors.black : Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          chip('all'.tr, null, const Key('chipAll')),
          chip('income'.tr, 'income', const Key('chipIncome')),
          chip('expenses'.tr, 'expense', const Key('chipExpense')),
          for (final cat in c.aliveCategories)
            chip(cat.name(c.lang.value), cat.id, Key('chipCat-${cat.id}')),
        ],
      ),
    );
  }
}

class TxFormView extends StatefulWidget {
  const TxFormView({
    super.key,
    this.existing,
    this.initialType = TxType.expense,
  });
  final Tx? existing;
  final TxType initialType;
  @override
  State<TxFormView> createState() => _TxFormViewState();
}

class _TxFormViewState extends State<TxFormView> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title ?? '');
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : (widget.existing!.amountMinor / 100).toStringAsFixed(
            widget.existing!.amountMinor % 100 == 0 ? 0 : 2,
          ),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late TxType _type = widget.existing?.type ?? widget.initialType;
  late String _category = widget.existing?.categoryId ?? 'food';
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existing == null ? 'addTransaction'.tr : 'editTransaction'.tr,
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<TxType>(
              segments: [
                ButtonSegment(
                  value: TxType.expense,
                  label: Text('expense'.tr),
                  icon: const Icon(Icons.arrow_upward),
                ),
                ButtonSegment(
                  value: TxType.income,
                  label: Text('income'.tr),
                  icon: const Icon(Icons.arrow_downward),
                ),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'amount'.tr,
                prefixIcon: const Icon(Icons.payments_outlined),
              ),
              validator: (v) =>
                  parseAmountMinor(v ?? '') == null ? 'amountInvalid'.tr : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: InputDecoration(
                labelText: 'title'.tr,
                prefixIcon: const Icon(Icons.title),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'titleRequired'.tr : null,
            ),
            const SizedBox(height: 16),
            Obx(() {
              final cats = c.aliveCategories;
              final lang = c.lang.value;
              if (!cats.any((e) => e.id == _category) && cats.isNotEmpty) {
                _category = cats.first.id;
              }
              return DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(labelText: 'category'.tr),
                items: cats
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat.id,
                        child: Row(
                          children: [
                            Icon(
                              categoryIcon(cat.iconKey),
                              color: Color(cat.colorValue),
                            ),
                            const SizedBox(width: 10),
                            Text(cat.name(lang)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
              );
            }),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_month_outlined),
              title: Text('date'.tr),
              subtitle: Text(fmtDate(_date, c.lang.value)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (d != null) {
                  setState(
                    () => _date = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      _date.hour,
                      _date.minute,
                    ),
                  );
                }
              },
            ),
            ExpansionTile(
              title: Text('note'.tr),
              children: [
                TextFormField(
                  controller: _note,
                  maxLines: 3,
                  decoration: InputDecoration(labelText: 'note'.tr),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                final now = DateTime.now();
                final tx =
                    widget.existing?.copyWith(
                      type: _type,
                      amountMinor: parseAmountMinor(_amount.text)!,
                      categoryId: _category,
                      title: _title.text.trim(),
                      note: _note.text.trim(),
                      date: _date,
                      updatedAt: now,
                    ) ??
                    Tx(
                      id: newId('tx'),
                      type: _type,
                      amountMinor: parseAmountMinor(_amount.text)!,
                      categoryId: _category,
                      title: _title.text.trim(),
                      note: _note.text.trim(),
                      date: _date,
                      updatedAt: now,
                    );
                await c.saveTx(tx);
                Get.back();
                Get.snackbar('ExpenseX', 'saved'.tr);
              },
              child: Text('save'.tr),
            ),
          ],
        ),
      ),
    );
  }
}

class TxDetailsView extends StatelessWidget {
  const TxDetailsView({super.key, required this.tx});
  final Tx tx;
  @override
  Widget build(BuildContext context) {
    final c = Get.find<AppController>();
    return Scaffold(
      appBar: AppBar(
        title: Text('details'.tr),
        actions: const [
          HideBalanceEye(buttonKey: Key('detailsHideBalanceToggle')),
        ],
      ),
      body: Obx(() {
        final hidden = c.hideBalance.value;
        final current = c.txs.firstWhere(
          (e) => e.id == tx.id,
          orElse: () => tx,
        );
        final cat = c.categoryOf(current.categoryId);
        final income = current.type == TxType.income;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(
              child: CircleAvatar(
                radius: 40,
                backgroundColor: Color(cat.colorValue).withValues(alpha: .15),
                child: Icon(
                  categoryIcon(cat.iconKey),
                  size: 40,
                  color: Color(cat.colorValue),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              current.title,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(
              signedMoneyOrMasked(
                current.amountMinor,
                c.currency.value,
                hidden,
                income: income,
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: income ? Colors.green.shade600 : Colors.red.shade500,
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text('category'.tr),
                    trailing: Text(cat.name(c.lang.value)),
                  ),
                  ListTile(
                    title: Text('date'.tr),
                    trailing: Text(fmtDate(current.date, c.lang.value)),
                  ),
                  ListTile(
                    title: Text(income ? 'income'.tr : 'expense'.tr),
                    trailing: Text(
                      moneyOrMasked(
                        current.amountMinor,
                        c.currency.value,
                        hidden,
                      ),
                    ),
                  ),
                  if (current.note.isNotEmpty)
                    ListTile(
                      title: Text('note'.tr),
                      subtitle: Text(current.note),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              icon: const Icon(Icons.edit),
              label: Text('edit'.tr),
              onPressed: () => Get.to(() => TxFormView(existing: current)),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.delete_outline),
              label: Text('delete'.tr),
              onPressed: () async {
                if (await confirmDelete(context)) {
                  await c.deleteTx(current);
                  Get.back();
                  Get.snackbar('ExpenseX', 'deleted'.tr);
                }
              },
            ),
          ],
        );
      }),
    );
  }
}
