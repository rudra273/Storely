import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';
import '../../utils/calculator.dart';
import '../../utils/money.dart';
import '../../models/bill_totals.dart';

/// Calculator for the counter: sums, GST and profit.
class CalculatorScreen extends StatelessWidget {
  const CalculatorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.calcTitle),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.calcSum),
              Tab(text: l10n.calcGst),
              Tab(text: l10n.calcProfit),
            ],
          ),
        ),
        body: const SafeArea(
          child: TabBarView(children: [_SumTab(), _GstTab(), _ProfitTab()]),
        ),
      ),
    );
  }
}

/// Up to two decimals, without a rupee sign: sums are not always money.
String _plain(double value) {
  final text = roundMoney(value).toStringAsFixed(2);
  return text
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceFirst(RegExp(r'^-0$'), '0');
}

class _SumTab extends StatefulWidget {
  const _SumTab();

  @override
  State<_SumTab> createState() => _SumTabState();
}

class _SumTabState extends State<_SumTab> with AutomaticKeepAliveClientMixin {
  static const _rows = [
    ['C', '%', '⌫', '÷'],
    ['7', '8', '9', '×'],
    ['4', '5', '6', '−'],
    ['1', '2', '3', '+'],
    ['00', '0', '.', '='],
  ];

  String _expression = '';

  @override
  bool get wantKeepAlive => true;

  void _press(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      switch (key) {
        case 'C':
          _expression = '';
        case '⌫':
          if (_expression.isNotEmpty) {
            _expression = _expression.substring(0, _expression.length - 1);
          }
        case '=':
          final result = calculate(_expression);
          if (result != null) {
            _expression = _plain(result).replaceFirst('-', '−');
          }
        default:
          _expression = calculatorInput(_expression, key);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final result = calculate(_expression);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.bottomRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _expression.isEmpty ? '0' : _expression,
                      key: const ValueKey('calc-expression'),
                      style: AppText.title2.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    ),
                    Text(
                      result == null ? '' : _plain(result),
                      key: const ValueKey('calc-result'),
                      style: AppText.display.copyWith(
                        fontSize: 44,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            flex: 5,
            child: Column(
              children: [
                for (final row in _rows)
                  Expanded(
                    child: Row(
                      children: [
                        for (final key in row)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              child: _CalcKey(
                                label: key,
                                semantics: switch (key) {
                                  'C' => l10n.calcClear,
                                  '⌫' => l10n.calcDelete,
                                  _ => null,
                                },
                                onTap: () => _press(key),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CalcKey extends StatelessWidget {
  final String label;
  final String? semantics;
  final VoidCallback onTap;

  const _CalcKey({required this.label, this.semantics, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final equals = label == '=';
    final operator = '÷×−+%C⌫'.contains(label);
    return Semantics(
      button: true,
      label: semantics ?? label,
      excludeSemantics: true,
      child: Material(
        color: equals
            ? AppColors.yellow500
            : operator
            ? AppColors.accentSoftOf(context)
            : AppColors.surfaceOf(context),
        borderRadius: AppRadius.lgRadius,
        child: InkWell(
          key: ValueKey('calc-$label'),
          onTap: onTap,
          borderRadius: AppRadius.lgRadius,
          child: Center(
            child: label == '⌫'
                ? Icon(
                    Icons.backspace_outlined,
                    size: 24,
                    color: AppColors.labelOf(context),
                  )
                : Text(
                    label,
                    textScaler: TextScaler.noScaling,
                    style: AppText.title2.copyWith(
                      fontSize: 26,
                      color: equals
                          ? AppColors.ink900
                          : AppColors.labelOf(context),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

final _amountInput = [
  FilteringTextInputFormatter.allow(RegExp(r'^\d{0,9}(\.\d{0,2})?')),
];

class _GstTab extends StatefulWidget {
  const _GstTab();

  @override
  State<_GstTab> createState() => _GstTabState();
}

class _GstTabState extends State<_GstTab> with AutomaticKeepAliveClientMixin {
  static const _rates = [5.0, 12.0, 18.0, 28.0, 40.0];
  final _amount = TextEditingController();
  double _rate = 5;
  bool _included = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final split = gstSplit(
      double.tryParse(_amount.text) ?? 0,
      _rate,
      included: _included,
    );
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        TextField(
          key: const ValueKey('calc-gst-amount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: _amountInput,
          decoration: InputDecoration(
            labelText: l10n.calcAmount,
            prefixText: '₹ ',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            for (final rate in _rates)
              ChoiceChip(
                label: Text('${rate.toInt()}%'),
                selected: rate == _rate,
                showCheckmark: false,
                onSelected: (_) => setState(() => _rate = rate),
              ),
          ],
        ),
        SwitchListTile(
          key: const ValueKey('calc-gst-included'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.calcGstIncluded),
          value: _included,
          onChanged: (value) => setState(() => _included = value),
        ),
        _Results([
          (l10n.calcBeforeGst, rupees(split.base)),
          (l10n.calcGst, rupees(split.gst)),
          (l10n.calcWithGst, rupees(split.total)),
        ]),
      ],
    );
  }
}

class _ProfitTab extends StatefulWidget {
  const _ProfitTab();

  @override
  State<_ProfitTab> createState() => _ProfitTabState();
}

class _ProfitTabState extends State<_ProfitTab>
    with AutomaticKeepAliveClientMixin {
  final _cost = TextEditingController();
  final _price = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _cost.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = context.l10n;
    final cost = double.tryParse(_cost.text) ?? 0;
    final price = double.tryParse(_price.text) ?? 0;
    final profit = roundMoney(price - cost);
    String percent(double of) =>
        of <= 0 ? '–' : '${(profit / of * 100).toStringAsFixed(1)}%';
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        for (final (controller, label, key) in [
          (_cost, l10n.calcCost, 'calc-cost'),
          (_price, l10n.calcPrice, 'calc-price'),
        ]) ...[
          TextField(
            key: ValueKey(key),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: _amountInput,
            decoration: InputDecoration(labelText: label, prefixText: '₹ '),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        _Results([
          (l10n.calcProfit, rupees(profit)),
          (l10n.calcMargin, percent(price)),
          (l10n.calcMarkup, percent(cost)),
        ]),
      ],
    );
  }
}

class _Results extends StatelessWidget {
  final List<(String, String)> lines;

  const _Results(this.lines);

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Column(
      children: [
        for (final (label, value) in lines)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                Expanded(child: Text(label, style: AppText.body)),
                const SizedBox(width: AppSpacing.md),
                Text(
                  value,
                  style: AppText.title3.copyWith(fontFeatures: AppText.tabular),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
