import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../models/party.dart';
import '../../services/dues_reminder.dart';
import '../../theme/app_theme.dart';

/// Write one message and send it to customers from the shop's own WhatsApp.
/// WhatsApp opens for each customer and the owner presses send there; nothing
/// is sent by the app itself.
class WhatsAppMarketingScreen extends StatefulWidget {
  final String shopName;

  const WhatsAppMarketingScreen({super.key, required this.shopName});

  @override
  State<WhatsAppMarketingScreen> createState() =>
      _WhatsAppMarketingScreenState();
}

class _WhatsAppMarketingScreenState extends State<WhatsAppMarketingScreen> {
  static const _name = '{name}';
  static const _awayDays = 30;

  final _message = TextEditingController();
  late Future<List<PartySummary>> _customers = _load();
  final _opened = <String>{};
  int _template = 0;
  bool _awayOnly = false;
  bool _started = false;

  /// Customers with a phone number WhatsApp can open.
  static Future<List<PartySummary>> _load() async => [
    for (final party in await DatabaseHelper.instance.getPartySummaries(
      type: PartyType.customer,
    ))
      if (DuesReminder.whatsAppLink(party.party.phone, '') != null) party,
  ];

  List<(String, String)> _templates(AppLocalizations l10n) => [
    (l10n.waOffer, l10n.waOfferText(_name, widget.shopName)),
    (l10n.waNewStock, l10n.waNewStockText(_name, widget.shopName)),
    (l10n.waFestival, l10n.waFestivalText(_name, widget.shopName)),
    (l10n.waThanks, l10n.waThanksText(_name, widget.shopName)),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _message.text = _templates(context.l10n).first.$2;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send(Party customer) async {
    final link = DuesReminder.whatsAppLink(
      customer.phone,
      _message.text.replaceAll(_name, customer.name),
    );
    var opened = false;
    try {
      opened =
          link != null &&
          await launchUrl(link, mode: LaunchMode.externalApplication);
    } catch (_) {
      // Reported below, like a phone without WhatsApp.
    }
    if (!mounted) return;
    if (opened) {
      setState(() => _opened.add(customer.uuid));
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.whatsappOpenFailed)));
    }
  }

  /// For groups and status: the greeting has no customer name.
  Future<void> _shareToMany() => SharePlus.instance.share(
    ShareParams(
      text: _message.text.replaceAll(' $_name', '').replaceAll(_name, ''),
    ),
  );

  bool _away(PartySummary customer) {
    final last = customer.lastActivityAt;
    return last != null && DateTime.now().difference(last).inDays >= _awayDays;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = AppColors.secondaryLabelOf(context);
    final templates = _templates(l10n);
    return Scaffold(
      appBar: navyAppBar(title: l10n.waTitle),
      body: FutureBuilder<List<PartySummary>>(
        future: _customers,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return AppErrorState(
              error: snapshot.error,
              onRetry: () => setState(() => _customers = _load()),
            );
          }
          final all = snapshot.data;
          if (all == null) return const AppSkeletonList();
          final shown = _awayOnly ? all.where(_away).toList() : all;
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                sliver: SliverList.list(
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final (i, (label, text)) in templates.indexed)
                          ChoiceChip(
                            key: ValueKey('wa-template-$i'),
                            label: Text(label),
                            selected: i == _template,
                            showCheckmark: false,
                            onSelected: (_) => setState(() {
                              _template = i;
                              _message.text = text;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      key: const ValueKey('wa-message'),
                      controller: _message,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: 700,
                      decoration: InputDecoration(
                        labelText: l10n.waMessage,
                        helperText: l10n.waNameHint(_name),
                        helperMaxLines: 3,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      key: const ValueKey('wa-share'),
                      onPressed: _shareToMany,
                      icon: const Icon(Icons.groups_outlined, size: 20),
                      label: Text(l10n.waShareGroup),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(l10n.waCustomers, style: AppText.headline),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.waHow,
                      style: AppText.subheadline.copyWith(color: muted),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        for (final away in [false, true])
                          ChoiceChip(
                            key: ValueKey('wa-away-$away'),
                            label: Text(
                              away
                                  ? l10n.waAway(_awayDays)
                                  : l10n.partiesChipAll,
                            ),
                            selected: away == _awayOnly,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _awayOnly = away),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (shown.isEmpty)
                SliverToBoxAdapter(
                  child: AppEmptyState(
                    art: AppArts.parties,
                    title: l10n.waNobody,
                    message: _awayOnly ? null : l10n.waNobodyHint,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.xxxl,
                  ),
                  sliver: SliverList.separated(
                    itemCount: shown.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, i) {
                      final customer = shown[i].party;
                      final opened = _opened.contains(customer.uuid);
                      return AppCard(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.xs,
                          AppSpacing.xs,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(customer.name, style: AppText.subtitle),
                                  Text(
                                    customer.phone ?? '',
                                    style: AppText.footnote.copyWith(
                                      color: muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              key: ValueKey('wa-send-${customer.name}'),
                              onPressed: () => _send(customer),
                              icon: Icon(
                                opened
                                    ? Icons.check_circle_rounded
                                    : Icons.send_rounded,
                                size: 18,
                              ),
                              label: Text(opened ? l10n.waOpened : l10n.waSend),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
