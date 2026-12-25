import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/product.dart';
import '../../services/gst_reference.dart';
import '../../theme/app_theme.dart';

/// What the user picked: a code, and optionally one suggested rate row.
@immutable
class HsnPick {
  final HsnCode code;
  final GstRateRow? rate;
  final String? asOf;

  const HsnPick(this.code, {this.rate, this.asOf});
}

/// Opens the offline HSN/SAC finder; null when closed without a pick.
Future<HsnPick?> showHsnSearchSheet(
  BuildContext context, {
  String initialQuery = '',
  Future<GstReference> Function()? load,
}) {
  return showModalBottomSheet<HsnPick>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surfaceElevatedOf(context),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => _HsnSearchSheet(
      initialQuery: initialQuery,
      load: load ?? GstReference.load,
    ),
  );
}

String gstRateText(double rate) => rate == rate.roundToDouble()
    ? rate.toStringAsFixed(0)
    : rate.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

class _HsnSearchSheet extends StatefulWidget {
  final String initialQuery;
  final Future<GstReference> Function() load;

  const _HsnSearchSheet({required this.initialQuery, required this.load});

  @override
  State<_HsnSearchSheet> createState() => _HsnSearchSheetState();
}

class _HsnSearchSheetState extends State<_HsnSearchSheet> {
  late final TextEditingController _query = TextEditingController(
    text: widget.initialQuery,
  );
  late Future<GstReference> _reference = widget.load();
  Timer? _debounce;
  String _search = '';
  HsnCode? _selected;

  @override
  void initState() {
    super.initState();
    _search = widget.initialQuery.trim();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _onQuery(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _search = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.85,
        child: FutureBuilder<GstReference>(
          future: _reference,
          builder: (context, snapshot) {
            final Widget body;
            final ref = snapshot.data;
            if (snapshot.hasError) {
              final error = snapshot.error;
              final offline =
                  error is GstReferenceException &&
                  error.problem == GstReferenceProblem.offline;
              body = Column(
                children: [
                  _Message(offline ? l10n.hsnOffline : l10n.hsnLoadFailed),
                  if (offline || error is! GstReferenceException)
                    OutlinedButton(
                      key: const ValueKey('hsn-retry'),
                      onPressed: () => setState(() {
                        _reference = widget.load();
                      }),
                      child: Text(l10n.retry),
                    ),
                ],
              );
            } else if (ref == null) {
              body = const Center(child: CircularProgressIndicator());
            } else if (ref.isEmpty) {
              body = _Message(l10n.hsnUnavailable);
            } else if (_selected != null) {
              body = _CodeDetails(
                code: _selected!,
                reference: ref,
                onBack: () => setState(() => _selected = null),
              );
            } else {
              body = _Results(
                reference: ref,
                query: _search,
                onSelect: (code) => setState(() => _selected = code),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Text(l10n.hsnSearchTitle, style: AppText.title),
                ),
                if (_selected == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: TextField(
                      key: const ValueKey('hsn-search-field'),
                      controller: _query,
                      autofocus: widget.initialQuery.isEmpty,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQuery,
                      decoration: InputDecoration(
                        hintText: l10n.hsnSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Expanded(child: body),
                if (ref != null && !ref.isEmpty && ref.asOf != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.xs,
                      AppSpacing.lg,
                      AppSpacing.md,
                    ),
                    child: Text(
                      ref.rates.isEmpty
                          ? l10n.hsnCodesAsOf(ref.asOf!)
                          : l10n.hsnAsOf(ref.asOf!),
                      style: AppText.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String text;

  const _Message(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpacing.xl),
    child: Text(text, style: AppText.caption, textAlign: TextAlign.center),
  );
}

class _Results extends StatelessWidget {
  final GstReference reference;
  final String query;
  final ValueChanged<HsnCode> onSelect;

  const _Results({
    required this.reference,
    required this.query,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (query.isEmpty) return _Message(l10n.hsnSearchEmpty);
    final hits = reference.search(query);
    if (hits.isEmpty) return _Message(l10n.hsnNoResults);
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      itemCount: hits.length,
      separatorBuilder: (_, _) =>
          Divider(height: 1, color: AppColors.cardBorderOf(context)),
      itemBuilder: (context, i) {
        final code = hits[i];
        final rates = reference.ratesFor(code.code);
        final rateText = {
          for (final r in rates)
            r.isExempt
                ? context.l10n.hsnExemptShort
                : '${gstRateText(r.rate)}%',
        }.join(' / ');
        return ListTile(
          key: ValueKey('hsn-result-${code.code}'),
          contentPadding: EdgeInsets.zero,
          title: Text(code.code, style: AppText.subtitle),
          subtitle: Text(
            _describe(context, code),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.caption,
          ),
          trailing: rateText.isEmpty
              ? const Icon(Icons.chevron_right_rounded)
              : Text(rateText, style: AppText.caption),
          onTap: () => onSelect(code),
        );
      },
    );
  }
}

/// A vague entry ("Other") is shown with the heading it sits under.
String _describe(BuildContext context, HsnCode code) {
  final parent = code.parent;
  if (!code.isVague || parent == null) return code.description;
  return '${code.description} · '
      '${context.l10n.hsnUnder(parent.code, parent.description)}';
}

class _CodeDetails extends StatelessWidget {
  final HsnCode code;
  final GstReference reference;
  final VoidCallback onBack;

  const _CodeDetails({
    required this.code,
    required this.reference,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rates = reference.ratesFor(code.code);
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(l10n.hsnBackToResults),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(code.code, style: AppText.title),
              const SizedBox(height: AppSpacing.xs),
              Text(code.description, style: AppText.caption),
              if (code.parent case final parent?) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.hsnUnder(parent.code, parent.description),
                  style: AppText.caption,
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              OutlinedButton(
                key: const ValueKey('hsn-use-code'),
                onPressed: () =>
                    Navigator.pop(context, HsnPick(code, asOf: reference.asOf)),
                child: Text(l10n.hsnUseCodeOnly),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.hsnRatesTitle.toUpperCase(), style: AppText.label),
        const SizedBox(height: AppSpacing.sm),
        if (rates.isEmpty) _Message(l10n.hsnNoRates),
        for (final rate in rates) ...[
          _RateCard(
            rate: rate,
            onUse: isAllowedGstRate(rate.rate)
                ? () => Navigator.pop(
                    context,
                    HsnPick(code, rate: rate, asOf: reference.asOf),
                  )
                : null,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

class _RateCard extends StatelessWidget {
  final GstRateRow rate;
  final VoidCallback? onUse;

  const _RateCard({required this.rate, required this.onUse});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final percent = gstRateText(rate.rate);
    return AppCard(
      key: ValueKey('hsn-rate-${rate.id}'),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rate.isExempt
                ? l10n.hsnExempt
                : rate.cess == null || rate.cess == 0
                ? 'GST $percent%'
                : 'GST $percent% + Cess ${gstRateText(rate.cess!)}%',
            style: AppText.subtitle,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(rate.description, style: AppText.caption),
          if (rate.condition.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              rate.condition,
              style: AppText.caption.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${rate.source} · ${rate.effectiveFrom}',
            style: AppText.caption.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (onUse != null)
            FilledButton(
              onPressed: onUse,
              child: Text(
                rate.isExempt ? l10n.hsnUseExempt : l10n.hsnUseRate(percent),
              ),
            )
          else
            Text(
              l10n.hsnRateNotAllowed,
              style: AppText.caption.copyWith(
                color: AppColors.dangerOf(context),
              ),
            ),
        ],
      ),
    );
  }
}
