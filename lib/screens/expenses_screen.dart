import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../l10n/l10n.dart';
import '../models/expense.dart';
import '../services/cloud_service.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import 'expenses/expense_category.dart';
import 'job_gate.dart';
import '../models/shop_job.dart';

/// Shop expenses by month, opened from Home → Workspace. Staff can view;
/// only the owner or an admin can add, edit or delete.
class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Expense> _expenses = [];
  bool _loading = true;
  Object? _error;

  /// Only this category is listed, or null for all of them.
  String? _category;

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _day(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  Future<void> _load() async {
    final month = _month;
    try {
      final expenses = await DatabaseHelper.instance.getExpenses(
        from: _day(month),
        to: _day(DateTime(month.year, month.month + 1, 0)),
      );
      // Another month was opened while this one was loading.
      if (!mounted || month != _month) return;
      setState(() {
        _expenses = expenses;
        _loading = false;
        _error = null;
        if (!expenses.any((e) => e.category == _category)) _category = null;
      });
    } catch (error) {
      if (!mounted || month != _month) return;
      setState(() {
        _loading = false;
        _error = error;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _error = null;
    });
    _load();
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _shiftMonth(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _expenses = [];
      _category = null;
      _loading = true;
      _error = null;
    });
    _load();
  }

  Future<void> _edit([Expense? expense]) async {
    final result = await showModalBottomSheet<_SheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _ExpenseSheet(expense: expense),
    );
    if (!mounted || result == null) return;
    if (result == _SheetResult.delete) return _delete(expense!);
    await _load();
  }

  Future<void> _delete(Expense expense) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.expDeleteTitle),
        content: Text(
          l10n.expDeleteBody(
            expenseCategoryLabel(context, expense.category),
            rupees(expense.amount),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: StorelyTheme.destructiveButton(ctx),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await DatabaseHelper.instance.deleteExpense(expense.id!);
      if (!mounted) return;
      await _load();
      if (!mounted) return;
      _snack(l10n.expDeleted);
    } catch (error) {
      if (!mounted) return;
      _snack(l10n.expDeleteFailed(friendlyError(error)));
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<CloudState>(
    valueListenable: CloudService.instance.state,
    builder: (context, _, _) {
      final canManage = canDo(ShopJob.expenses);
      final l10n = context.l10n;
      if (!canDo(ShopJob.expenses, ShopJob.reports)) {
        return AskOwnerPage(title: l10n.expenses);
      }
      return Scaffold(
        appBar: navyAppBar(title: l10n.expenses),
        floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
        floatingActionButton: canManage && _expenses.isNotEmpty
            ? FloatingActionButton.extended(
                key: const ValueKey('add-expense'),
                onPressed: () => _edit(),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.expAdd),
              )
            : null,
        body: _error != null
            ? AppErrorState(
                title: l10n.expLoadFailed,
                error: _error,
                onRetry: _retry,
              )
            : _loading || _expenses.isEmpty
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _summary(),
                  ),
                  Expanded(
                    child: _loading
                        ? const AppSkeletonList()
                        : AppEmptyState(
                            art: AppArts.expenses,
                            title: l10n.expEmpty,
                            message: canManage ? l10n.expEmptyHint : null,
                            actionKey: const ValueKey('add-expense'),
                            actionLabel: l10n.expAdd,
                            onAction: canManage ? () => _edit() : null,
                          ),
                  ),
                ],
              )
            : _list(canManage),
      );
    },
  );

  Widget _summary() => _MonthSummary(
    month: _month,
    total: _expenses.fold(0, (sum, e) => sum + e.amount),
    onShift: _shiftMonth,
  );

  Widget _list(bool canManage) {
    final l10n = context.l10n;
    final byCategory = <String, double>{};
    for (final e in _expenses) {
      byCategory[e.category] = (byCategory[e.category] ?? 0) + e.amount;
    }
    final totals = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final shown = _category == null
        ? _expenses
        : _expenses.where((e) => e.category == _category).toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverList.list(
            children: [
              _summary(),
              const SizedBox(height: AppSpacing.md),
              _CategoryTiles(
                totals: totals,
                selected: _category,
                onTap: (category) => setState(
                  () => _category = _category == category ? null : category,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(
                title: _category == null
                    ? l10n.expAll
                    : expenseCategoryLabel(context, _category!),
                actionLabel: _category == null ? null : l10n.expShowAll,
                onAction: _category == null
                    ? null
                    : () => setState(() => _category = null),
              ),
            ],
          ),
        ),
        SliverPadding(
          // Room to scroll the last row clear of the button.
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.minTouch * 2,
          ),
          sliver: SliverListCard(
            itemCount: shown.length,
            itemBuilder: (_, i) => _ExpenseRow(shown[i]),
            onTap: canManage ? (i) => _edit(shown[i]) : null,
          ),
        ),
      ],
    );
  }
}

/// What the month cost, with arrows to the months around it.
class _MonthSummary extends StatelessWidget {
  final DateTime month;
  final double total;
  final ValueChanged<int> onShift;
  const _MonthSummary({
    required this.month,
    required this.total,
    required this.onShift,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final current = month.year == now.year && month.month == now.month;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AppSpacing.sm,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              current
                  ? l10n.expSpent
                  : l10n.expSpentIn(
                      DateFormat('MMMM', context.dateLocale).format(month),
                    ),
              style: AppText.subheadline.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            Text(
              _money(total),
              style: AppText.title1.copyWith(fontFeatures: AppText.tabular),
            ),
          ],
        ),
        Material(
          color: AppColors.surfaceOf(context),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.mdRadius,
            side: BorderSide(color: AppColors.cardBorderOf(context)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l10n.expPrevMonth,
                onPressed: () => onShift(-1),
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Text(
                DateFormat('MMM yyyy', context.dateLocale).format(month),
                style: AppText.label,
              ),
              IconButton(
                tooltip: l10n.expNextMonth,
                onPressed: current ? null : () => onShift(1),
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A coloured tile for each category spent on this month, largest first.
class _CategoryTiles extends StatelessWidget {
  final List<MapEntry<String, double>> totals;
  final String? selected;
  final ValueChanged<String> onTap;
  const _CategoryTiles({
    required this.totals,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final columns = totals.length.clamp(1, AppText.isLarge(context) ? 1 : 3);
    return Column(
      spacing: AppSpacing.sm,
      children: [
        for (var start = 0; start < totals.length; start += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                for (var i = start; i < start + columns; i++)
                  Expanded(
                    child: i < totals.length
                        ? _tile(context, totals[i])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, MapEntry<String, double> entry) {
    final look = expenseCategoryLook(context, entry.key);
    final on = entry.key == selected;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        key: ValueKey('expense-tile-${entry.key}'),
        color: look.soft,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgRadius,
          side: on
              ? BorderSide(color: AppColors.labelOf(context), width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onTap(entry.key),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(look.icon, color: look.glyph),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  expenseCategoryLabel(context, entry.key),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.footnote.copyWith(
                    color: AppColors.labelOf(context),
                  ),
                ),
                const Spacer(),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _money(entry.value),
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                      fontFeatures: AppText.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpenseRow extends StatelessWidget {
  final Expense expense;
  const _ExpenseRow(this.expense);

  @override
  Widget build(BuildContext context) {
    final large = AppText.isLarge(context);
    final amount = Text(
      _money(expense.amount),
      style: AppText.headline.copyWith(
        color: AppColors.labelOf(context),
        fontFeatures: AppText.tabular,
      ),
    );
    return Row(
      children: [
        ExpenseCategoryIcon(expense.category),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                expenseCategoryLabel(context, expense.category),
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
              Text(
                [
                  _dayLabel(context, expense.date),
                  expenseMethodLabel(context, expense.paymentMethod),
                  if (expense.notes?.isNotEmpty ?? false) expense.notes!,
                ].join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppText.subheadline.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
              if (large) amount,
            ],
          ),
        ),
        if (!large) ...[const SizedBox(width: AppSpacing.sm), amount],
      ],
    );
  }
}

/// Paise only when there are any.
String _money(double value) =>
    rupees(value, decimals: (value * 100).round() % 100 == 0 ? 0 : 2);

String _dayLabel(BuildContext context, DateTime date) {
  final now = DateTime.now();
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  return switch (days) {
    0 => context.l10n.today,
    1 => context.l10n.expYesterday,
    _ => DateFormat(
      date.year == now.year ? 'd MMM' : 'd MMM yyyy',
      context.dateLocale,
    ).format(date),
  };
}

enum _SheetResult { saved, delete }

class _ExpenseSheet extends StatefulWidget {
  final Expense? expense;

  const _ExpenseSheet({this.expense});

  @override
  State<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends State<_ExpenseSheet> {
  late final _amount = TextEditingController(
    text: widget.expense == null
        ? ''
        : widget.expense!.amount.toStringAsFixed(2),
  );
  late final _notes = TextEditingController(text: widget.expense?.notes ?? '');
  late String _category = widget.expense?.category ?? Expense.categories.first;
  late String _method = widget.expense?.paymentMethod ?? 'cash';
  late DateTime _date = widget.expense?.date ?? DateTime.now();
  late bool _noting = widget.expense?.notes?.isNotEmpty ?? false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (!mounted || picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amount.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = context.l10n.expAmountNeeded);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.saveExpense(
        Expense(
          id: widget.expense?.id,
          date: _date,
          amount: amount,
          category: _category,
          paymentMethod: _method,
          notes: _notes.text,
        ),
      );
      if (!mounted) return;
      Navigator.pop(context, _SheetResult.saved);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = context.l10n.isgCouldNotSave(friendlyError(error));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final large = AppText.isLarge(context);
    final categories = {...Expense.categories, _category}.toList();
    final columns = large ? 2 : 4;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.expense == null ? l10n.expAdd : l10n.expEdit,
                  style: AppText.title,
                ),
              ),
              if (widget.expense != null)
                TextButton.icon(
                  key: const ValueKey('delete-expense'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.dangerOf(context),
                  ),
                  onPressed: _saving
                      ? null
                      : () => Navigator.pop(context, _SheetResult.delete),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: Text(l10n.delete),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            key: const ValueKey('expense-amount'),
            controller: _amount,
            autofocus: widget.expense == null,
            style: AppText.title1,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: l10n.expAmount,
              prefixText: '₹ ',
              errorText: _error,
              errorMaxLines: 3,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(l10n.expWhatFor, style: AppText.label),
          const SizedBox(height: AppSpacing.sm),
          for (var start = 0; start < categories.length; start += columns)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = start; i < start + columns; i++)
                    Expanded(
                      child: i < categories.length
                          ? _CategoryChoice(
                              category: categories[i],
                              selected: _category == categories[i],
                              onTap: () =>
                                  setState(() => _category = categories[i]),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(l10n.expPaidBy, style: AppText.label),
          const SizedBox(height: AppSpacing.sm),
          if (large)
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                for (final method in _methods)
                  AppFilterChip(
                    label: expenseMethodLabel(context, method),
                    selected: _method == method,
                    onTap: () => setState(() => _method = method),
                  ),
              ],
            )
          else
            SegmentedButton<String>(
              segments: [
                for (final method in _methods)
                  ButtonSegment(
                    value: method,
                    label: Text(expenseMethodLabel(context, method)),
                  ),
              ],
              selected: {_method},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _method = v.first),
            ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(_dayLabel(context, _date)),
              ),
              if (!_noting)
                OutlinedButton.icon(
                  key: const ValueKey('expense-add-note'),
                  onPressed: () => setState(() => _noting = true),
                  icon: const Icon(Icons.edit_note_rounded),
                  label: Text(l10n.expAddNote),
                ),
            ],
          ),
          if (_noting) ...[
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const ValueKey('expense-note'),
              controller: _notes,
              autofocus: _notes.text.isEmpty,
              maxLength: 300,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.expNote),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? l10n.expSaving : l10n.expSave),
          ),
        ],
      ),
    );
  }
}

const _methods = ['cash', 'upi', 'card', 'bank'];

/// A category to pick: its icon over its name.
class _CategoryChoice extends StatelessWidget {
  final String category;
  final bool selected;
  final VoidCallback onTap;
  const _CategoryChoice({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    inMutuallyExclusiveGroup: true,
    child: Material(
      key: ValueKey('expense-category-$category'),
      color: selected ? AppColors.fillOf(context) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgRadius,
        side: selected
            ? BorderSide(color: AppColors.labelOf(context), width: 2)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              ExpenseCategoryIcon(category),
              const SizedBox(height: AppSpacing.xs),
              Text(
                expenseCategoryLabel(context, category),
                textAlign: TextAlign.center,
                style: AppText.caption1,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
