import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../invoice/invoice_preview.dart';
import '../../invoice/templates/template_registry.dart';
import '../../invoice/zoomable_invoice.dart';
import '../../l10n/l10n.dart';
import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/checkout_settlement.dart';
import '../../models/invoice_options.dart';
import '../../models/shop_profile.dart';
import '../../services/bill_share.dart';
import '../../services/cloud_service.dart';
import '../../services/thermal/thermal_printer_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/money.dart';
import '../shared/bill_actions.dart';
import '../job_gate.dart';
import '../../models/shop_job.dart';

/// How the person left [BillReadyPage].
sealed class BillReadyResult {
  const BillReadyResult();
}

class BillReadyDone extends BillReadyResult {
  const BillReadyDone();
}

class BillReadyNewBill extends BillReadyResult {
  const BillReadyNewBill();
}

/// The bill was cancelled so its items can be changed in a new one.
class BillReadyEditItems extends BillReadyResult {
  final Bill cancelledBill;
  const BillReadyEditItems(this.cancelledBill);
}

/// The invoice just saved, full screen. It opens in the shop's own design;
/// swiping shows the same bill in the other designs for that paper. Print,
/// WhatsApp and Share use the design on screen.
class BillReadyPage extends StatefulWidget {
  final Bill bill;
  final ShopProfile? shop;

  /// Saved bill settings with checkout's one-off invoice options applied.
  final BillSettings settings;

  const BillReadyPage({
    super.key,
    required this.bill,
    required this.shop,
    required this.settings,
  });

  @override
  State<BillReadyPage> createState() => _BillReadyPageState();
}

class _BillReadyPageState extends State<BillReadyPage> {
  final _pages = PageController();
  late Bill _bill = widget.bill;
  late final InvoiceOptions _defaults = InvoiceOptions.from(widget.settings);
  late final List<_Design> _designs = _designsFor(_defaults);
  int _index = 0;
  bool _zoomed = false;
  bool _busy = false;

  /// The design on screen, as Print and Share take it.
  InvoiceOptions get _options => _designs[_index].options;

  /// The shop's default first, then the others in gallery order.
  static List<_Design> _designsFor(InvoiceOptions defaults) {
    final all = [
      if (defaults.isThermal)
        for (final t in InvoiceTemplates.thermals)
          _Design(t.displayName, defaults.copyWith(thermalTemplate: t.id))
      else
        for (final t in InvoiceTemplates.pages)
          _Design(t.displayName, defaults.copyWith(invoiceTemplate: t.id)),
    ];
    // An unknown saved id prints with the standard design.
    final id = defaults.isThermal
        ? InvoiceTemplates.thermal(defaults.templateId).id
        : InvoiceTemplates.page(defaults.templateId).id;
    final own = all.firstWhere((design) => design.options.templateId == id);
    return [own, ...all.where((design) => design != own)];
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, String failed) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on PrinterException catch (error) {
      _toast(error.message);
    } catch (_) {
      _toast(failed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _print() async {
    final options = _options;
    var receipt = ThermalPrinterService.instance.isConfigured;
    if (receipt && !options.isThermal) {
      // The shop has both: an A4/A5 bill can go to either.
      final choice = await showModalBottomSheet<bool>(
        context: context,
        builder: (_) => const _PrinterChoice(),
      );
      if (choice == null || !mounted) return;
      receipt = choice;
    }
    await _run(
      () => receipt
          ? ThermalPrinterService.instance.printBill(
              _bill,
              settings: options.applyTo(widget.settings),
            )
          : BillShare.printPdf(_bill, options: options),
      context.l10n.printDialogFailed,
    );
  }

  Future<void> _share() => _run(
    () => BillShare.showShareSheet(context, _bill, options: _options),
    context.l10n.actionFailed,
  );

  Future<void> _whatsApp() => _run(
    () => sendBillOnWhatsApp(context, _bill, options: _options),
    context.l10n.whatsappOpenFailed,
  );

  /// Reads the bill again after a change made here.
  Future<Bill?> _reload() async {
    final fresh = await DatabaseHelper.instance.getBillById(_bill.id!);
    if (!mounted || fresh == null || fresh.uuid != _bill.uuid) return null;
    setState(() => _bill = fresh);
    return fresh;
  }

  Future<void> _cancel() => _run(() async {
    if (await cancelBillWithReason(context, _bill)) await _reload();
  }, context.l10n.actionFailed);

  Future<void> _edit() => _run(() async {
    final items = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _EditChoice(),
    );
    if (items == null || !mounted) return;
    if (!items) {
      if (await editBillDetails(context, _bill)) await _reload();
      return;
    }
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelBillQuestion(billDisplayId(_bill))),
        content: Text(l10n.billEditItemsHint),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.keepBill),
          ),
          FilledButton(
            key: const ValueKey('bill-ready-edit-items-confirm'),
            onPressed: () => Navigator.pop(dialogContext, true),
            style: StorelyTheme.destructiveButton(context),
            child: Text(l10n.billEditItemsConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await DatabaseHelper.instance.cancelBill(
        _bill.id!,
        reason: l10n.correctionRequired,
      );
    } catch (error) {
      if (mounted) showBillActionError(context, error);
      return;
    }
    final cancelled = await _reload();
    if (cancelled == null || !cancelled.isCancelled || !mounted) return;
    Navigator.pop(context, BillReadyEditItems(cancelled));
  }, context.l10n.actionFailed);

  /// Whether the top bar holds the title and both [labels] beside their icons
  /// on this phone, in its language and text size.
  static bool _labelsFit(
    BuildContext context,
    String title,
    List<String> labels,
  ) {
    final theme = Theme.of(context);
    double width(String text, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final measured = painter.width;
      painter.dispose();
      return measured;
    }

    final titleStyle =
        theme.appBarTheme.titleTextStyle ?? theme.textTheme.titleLarge;
    var needed = 76 + width(title, titleStyle); // icon, gap and bar edges
    for (final label in labels) {
      // Icon, gap and padding of a _TopAction.
      needed += 46 + width(label, theme.textTheme.labelLarge);
    }
    return needed <= MediaQuery.sizeOf(context).width;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;
    final cancelled = _bill.isCancelled;
    final title = cancelled ? l10n.billIsCancelled : l10n.billCreated;
    final iconOnly = !_labelsFit(context, title, [l10n.edit, l10n.cancelBill]);
    final designs = PageView.builder(
      key: const ValueKey('bill-ready-designs'),
      controller: _pages,
      physics: _zoomed
          ? const NeverScrollableScrollPhysics()
          : const PageScrollPhysics(),
      itemCount: _designs.length,
      onPageChanged: (index) => setState(() {
        _index = index;
        _zoomed = false;
      }),
      itemBuilder: (context, index) => _DesignPage(
        // A changed bill is drawn again.
        key: ValueKey((index, identityHashCode(_bill))),
        bill: _bill,
        shop: widget.shop,
        // One copy is enough to look at; Print makes the saved number.
        settings: _designs[index].options
            .copyWith(copies: 1)
            .applyTo(widget.settings),
        onZoomChanged: (zoomed) {
          if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
        },
      ),
    );
    final picker = _DesignPicker(
      name: _designs[_index].name,
      index: _index,
      count: _designs.length,
      onGo: (index) => _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
    return Scaffold(
      backgroundColor: AppColors.softFillOf(context),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Icon(
              cancelled ? Icons.block_rounded : Icons.check_circle,
              color: cancelled
                  ? AppColors.dangerOf(context)
                  : AppColors.successOf(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
          ],
        ),
        actions: [
          ValueListenableBuilder<CloudState>(
            valueListenable: CloudService.instance.state,
            builder: (context, cloud, _) => canDo(ShopJob.returns) && !cancelled
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (cloud.isAdmin)
                        _TopAction(
                          key: const ValueKey('bill-ready-edit'),
                          icon: Icons.edit_outlined,
                          label: l10n.edit,
                          iconOnly: iconOnly,
                          onPressed: _busy ? null : _edit,
                        ),
                      _TopAction(
                        key: const ValueKey('bill-ready-cancel'),
                        icon: Icons.block_rounded,
                        label: l10n.cancelBill,
                        iconOnly: iconOnly,
                        color: AppColors.dangerOf(context),
                        onPressed: _busy ? null : _cancel,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      // With very large text the parts no longer fit together: scroll them.
      body: largeText
          ? ListView(
              children: [
                _Summary(bill: _bill),
                SizedBox(height: 420, child: designs),
                picker,
              ],
            )
          : Column(
              children: [
                _Summary(bill: _bill),
                Expanded(child: designs),
                picker,
              ],
            ),
      bottomNavigationBar: _Footer(
        busy: _busy,
        onPrint: _print,
        onWhatsApp: _whatsApp,
        onShare: _share,
        onNewBill: () => Navigator.pop(context, const BillReadyNewBill()),
        onDone: () => Navigator.pop(context, const BillReadyDone()),
      ),
    );
  }
}

class _Design {
  final String name;
  final InvoiceOptions options;
  const _Design(this.name, this.options);
}

/// An app bar button with its label, or the icon alone in larger text.
class _TopAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool iconOnly;
  final Color? color;
  final VoidCallback? onPressed;

  const _TopAction({
    super.key,
    required this.icon,
    required this.label,
    required this.iconOnly,
    required this.onPressed,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? AppColors.labelOf(context);
    if (iconOnly) {
      return IconButton(
        tooltip: label,
        color: tint,
        onPressed: onPressed,
        icon: Icon(icon),
      );
    }
    return TextButton.icon(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: tint,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

/// Who, which bill, and what was paid.
class _Summary extends StatelessWidget {
  final Bill bill;

  const _Summary({required this.bill});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = switch (bill.paymentStatus) {
      Bill.statusPaid => l10n.paid,
      Bill.statusPartial => l10n.partial,
      _ => l10n.unpaid,
    };
    final method = bill.paidAmount > 0.005
        ? ' · ${paymentMethodLabel(bill.paymentMethod)}'
        : '';
    return Container(
      width: double.infinity,
      color: AppColors.surfaceOf(context),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [
              bill.customerName,
              billDisplayId(bill),
              if (!bill.isCancelled) '$status$method',
            ].join(' • '),
            style: AppText.subheadline.copyWith(
              color: AppColors.secondaryLabelOf(context),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xl,
            runSpacing: AppSpacing.xs,
            children: [
              _Amount(l10n.total, bill.totalAmount, 'total'),
              if (!bill.isCancelled) ...[
                _Amount(l10n.received, bill.paidAmount, 'received'),
                _Amount(
                  l10n.billBalanceDue,
                  bill.balanceDue,
                  'balance',
                  color: bill.balanceDue > 0.005
                      ? AppColors.dangerOf(context)
                      : null,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Amount extends StatelessWidget {
  final String label;
  final double amount;
  final String id;
  final Color? color;

  const _Amount(this.label, this.amount, this.id, {this.color});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppText.caption.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
      Text(
        rupees(amount),
        key: ValueKey('checkout-completion-$id'),
        style: AppText.headline.copyWith(
          color: color ?? AppColors.labelOf(context),
          fontFeatures: AppText.tabular,
        ),
      ),
    ],
  );
}

/// The bill drawn in one design: the same PDF that is printed and shared.
class _DesignPage extends StatefulWidget {
  final Bill bill;
  final ShopProfile? shop;
  final BillSettings settings;
  final ValueChanged<bool> onZoomChanged;

  const _DesignPage({
    super.key,
    required this.bill,
    required this.shop,
    required this.settings,
    required this.onZoomChanged,
  });

  @override
  State<_DesignPage> createState() => _DesignPageState();
}

class _DesignPageState extends State<_DesignPage>
    with AutomaticKeepAliveClientMixin {
  List<ui.Image> _images = const [];
  bool _failed = false;

  /// Swiping back to a one-page bill is instant; long bills are drawn again
  /// rather than holding every page of every design in memory.
  @override
  bool get wantKeepAlive => _images.length == 1;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void dispose() {
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  Future<void> _render() async {
    try {
      final images = await InvoicePreview.rasterPages(
        bill: widget.bill,
        shop: widget.shop,
        settings: widget.settings,
      );
      if (!mounted) {
        for (final image in images) {
          image.dispose();
        }
        return;
      }
      setState(() => _images = images);
      updateKeepAlive();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_images.isNotEmpty) {
      return ZoomableInvoice(
        pages: _images,
        onZoomChanged: widget.onZoomChanged,
      );
    }
    return Center(
      child: _failed
          ? Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                context.l10n.billPreviewFailed,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            )
          : const CircularProgressIndicator(),
    );
  }
}

/// The design's name between arrows, with a dot per design.
class _DesignPicker extends StatelessWidget {
  final String name;
  final int index;
  final int count;
  final ValueChanged<int> onGo;

  const _DesignPicker({
    required this.name,
    required this.index,
    required this.count,
    required this.onGo,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('bill-ready-previous'),
            tooltip: l10n.billPreviousDesign,
            onPressed: index == 0 ? null : () => onGo(index - 1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  index == 0 ? '$name · ${l10n.billYourDefault}' : name,
                  key: const ValueKey('bill-ready-design-name'),
                  textAlign: TextAlign.center,
                  style: AppText.subheadline.copyWith(
                    color: AppColors.labelOf(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < count; i++)
                        Container(
                          width: 6,
                          height: 6,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: i == index
                                ? AppColors.labelOf(context)
                                : AppColors.separatorOf(context),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('bill-ready-next'),
            tooltip: l10n.billNextDesign,
            onPressed: index == count - 1 ? null : () => onGo(index + 1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  final bool busy;
  final VoidCallback onPrint;
  final VoidCallback onWhatsApp;
  final VoidCallback onShare;
  final VoidCallback onNewBill;
  final VoidCallback onDone;

  const _Footer({
    required this.busy,
    required this.onPrint,
    required this.onWhatsApp,
    required this.onShare,
    required this.onNewBill,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ink = AppColors.labelOf(context);
    return Material(
      color: AppColors.surfaceOf(context),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _FooterAction(
                    key: const ValueKey('bill-ready-print'),
                    icon: Icon(Icons.print_outlined, color: ink),
                    label: l10n.print,
                    onTap: busy ? null : onPrint,
                  ),
                  _FooterAction(
                    key: const ValueKey('bill-ready-whatsapp'),
                    icon: const _WhatsAppLogo(),
                    label: l10n.whatsapp,
                    onTap: busy ? null : onWhatsApp,
                  ),
                  _FooterAction(
                    key: const ValueKey('bill-ready-share'),
                    icon: Icon(Icons.share_outlined, color: ink),
                    label: l10n.share,
                    onTap: busy ? null : onShare,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('checkout-completion-new'),
                      onPressed: onNewBill,
                      child: Text(l10n.newBill, textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('checkout-completion-done'),
                      onPressed: onDone,
                      child: Text(l10n.done),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FooterAction extends StatelessWidget {
  final Widget icon;
  final String label;
  final VoidCallback? onTap;

  const _FooterAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(dimension: 26, child: Center(child: icon)),
              const SizedBox(height: 2),
              // One word each; shrinks rather than breaking mid-word.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: AppText.caption.copyWith(
                    color: AppColors.labelOf(context),
                    fontWeight: FontWeight.w600,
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

/// WhatsApp's green speech bubble with the handset.
class _WhatsAppLogo extends StatelessWidget {
  const _WhatsAppLogo();

  @override
  Widget build(BuildContext context) => const CustomPaint(
    painter: _BubblePainter(),
    child: SizedBox.square(
      dimension: 26,
      child: Icon(Icons.call, size: 15, color: Colors.white),
    ),
  );
}

class _BubblePainter extends CustomPainter {
  const _BubblePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF25D366);
    final w = size.width;
    canvas.drawCircle(size.center(Offset.zero), w * 0.47, paint);
    canvas.drawPath(
      Path()
        ..moveTo(w * 0.02, w * 0.98)
        ..lineTo(w * 0.09, w * 0.68)
        ..lineTo(w * 0.34, w * 0.91)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) => false;
}

/// Pops true for items and prices, false for customer details.
class _EditChoice extends StatelessWidget {
  const _EditChoice();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Text(l10n.billEditChoose, style: AppText.title3),
            ),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              key: const ValueKey('bill-ready-edit-details'),
              leading: const Icon(Icons.person_outline),
              title: Text(l10n.billEditCustomer),
              subtitle: Text(l10n.billEditCustomerHint),
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              key: const ValueKey('bill-ready-edit-items'),
              leading: const Icon(Icons.shopping_basket_outlined),
              title: Text(l10n.billEditItems),
              subtitle: Text(l10n.billEditItemsHint),
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pops true for the receipt printer, false for Android's print dialog.
class _PrinterChoice extends StatelessWidget {
  const _PrinterChoice();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('bill-ready-print-receipt'),
              leading: const Icon(Icons.receipt_long_outlined),
              title: Text(l10n.billPrintReceipt),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              key: const ValueKey('bill-ready-print-dialog'),
              leading: const Icon(Icons.print_outlined),
              title: Text(l10n.printDialogAction),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
  }
}
