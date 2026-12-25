part of 'reports_screens.dart';

/// One month's files for the shop's accountant, made here and shared together.
class CaFilesScreen extends StatefulWidget {
  /// Opens on last month, the one an accountant is working on.
  final DateTime? month;

  const CaFilesScreen({super.key, this.month});

  @override
  State<CaFilesScreen> createState() => _CaFilesScreenState();
}

class _CaFilesScreenState extends State<CaFilesScreen> {
  late DateTime _month =
      widget.month ?? DateTime(DateTime.now().year, DateTime.now().month - 1);
  late Future<CaMonth> _data = CaMonth.load(_month);
  final Set<CaFile> _leftOut = {CaFile.billsPdf};
  bool _making = false;

  void _reload() => setState(() {
    _data = CaMonth.load(_month);
  });

  Future<void> _fix(Widget page) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) _reload();
  }

  Future<void> _share(CaMonth data, List<CaFile> files) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _making = true);
    try {
      // Bills made since the page opened belong in the files too.
      final fresh = await CaMonth.load(data.month);
      final made = await fresh.write(files);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [for (final file in made) XFile(file.path)],
          subject: [
            fresh.shop?.name ?? 'Storely',
            DateFormat('MMMM yyyy').format(fresh.month),
          ].join(' · '),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.caFailed(friendlyError(error)))),
      );
    } finally {
      if (mounted) setState(() => _making = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (!canDo(ShopJob.reports)) return AskOwnerPage(title: l10n.caFilesTitle);
    return FutureBuilder<CaMonth>(
      future: _data,
      builder: (context, snap) {
        final ready = snap.connectionState == ConnectionState.done;
        final data = ready ? snap.data : null;
        final files = [
          for (final file in data?.files ?? const <CaFile>[])
            if (!_leftOut.contains(file)) file,
        ];
        return Scaffold(
          backgroundColor: AppColors.backgroundOf(context),
          appBar: navyAppBar(title: l10n.caFilesTitle),
          body: Column(
            children: [
              IgnorePointer(
                ignoring: _making,
                child: _MonthBar(
                  month: _month,
                  onChanged: (month) {
                    _month = month;
                    _reload();
                  },
                ),
              ),
              Expanded(
                child: ready && snap.hasError
                    ? AppErrorState(
                        title: l10n.reportsLoadFailed,
                        error: snap.error,
                        onRetry: _reload,
                      )
                    : data == null
                    ? const AppSkeletonList(rows: 6)
                    : _list(context, data),
              ),
            ],
          ),
          bottomNavigationBar: data == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.all(AppSpacing.lg),
                  child: FilledButton.icon(
                    key: const ValueKey('ca-share'),
                    onPressed: _making || files.isEmpty
                        ? null
                        : () => _share(data, files),
                    icon: _making
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.ios_share_rounded),
                    label: Text(
                      _making
                          ? l10n.caMaking
                          : files.isEmpty
                          ? l10n.caPick
                          : l10n.caShare(files.length),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _list(BuildContext context, CaMonth data) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final open = _month.year == now.year && _month.month == now.month;
    final bills = l10n.caBills(data.invoiceCount);
    (IconData, String, String) about(CaFile file) => switch (file) {
      CaFile.gstr1 => (Icons.table_chart_outlined, 'GSTR-1', 'Excel · $bills'),
      CaFile.gstSummary => (
        Icons.percent_rounded,
        l10n.caGstSummary,
        data.seesPurchases ? l10n.caGstSummaryHint : l10n.caGstSummarySales,
      ),
      CaFile.sales => (
        Icons.receipt_long_outlined,
        l10n.caSales,
        [
          'Excel · $bills',
          if (data.returnCount > 0) l10n.caReturns(data.returnCount),
        ].join(', '),
      ),
      CaFile.purchases => (
        Icons.local_shipping_outlined,
        l10n.storePurchases,
        'Excel · ${l10n.caPurchases(data.livePurchases.length)}',
      ),
      CaFile.expenses => (
        Icons.payments_outlined,
        l10n.expenses,
        'Excel · ${l10n.caExpenses(data.expenses.length)}',
      ),
      CaFile.money => (
        Icons.account_balance_wallet_outlined,
        l10n.caMoney,
        l10n.caMoneyHint,
      ),
      CaFile.balances => (
        Icons.people_outline_rounded,
        l10n.caBalances,
        l10n.caBalancesHint,
      ),
      CaFile.stock => (
        Icons.inventory_2_outlined,
        l10n.caStock,
        l10n.caStockHint,
      ),
      CaFile.profit => (
        Icons.trending_up_rounded,
        l10n.reportsProfitLoss,
        'PDF',
      ),
      CaFile.billsPdf => (
        Icons.picture_as_pdf_outlined,
        l10n.caAllBills,
        l10n.caAllBillsHint(l10n.caBills(data.live.length)),
      ),
    };
    void toggle(CaFile file) => setState(
      () =>
          _leftOut.contains(file) ? _leftOut.remove(file) : _leftOut.add(file),
    );
    Widget card(Iterable<CaFile> files) => CompactListCard(
      rows: [
        for (final file in files)
          if (about(file) case (final icon, final title, final hint))
            MergeSemantics(
              child: CompactListRow(
                key: ValueKey('ca-file-${file.name}'),
                leading: AppIconTile(icon: icon),
                title: title,
                subtitle: hint,
                onTap: _making ? null : () => toggle(file),
                trailing: Checkbox(
                  value: !_leftOut.contains(file),
                  onChanged: _making ? null : (_) => toggle(file),
                ),
              ),
            ),
      ],
    );
    Widget note(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        text,
        style: AppText.footnote.copyWith(
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
    );
    Widget head(String text) => Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
      child: Text(text, style: AppText.headline),
    );

    final gst = data.files.where(
      (f) => f == CaFile.gstr1 || f == CaFile.gstSummary,
    );
    final accounts = data.files.where(
      (f) => !gst.contains(f) && f != CaFile.billsPdf,
    );
    final items = data.itemsWithoutHsn;
    final purchases = data.purchasesWithoutGstin;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.xxl,
      ),
      children: [
        if (open) note(l10n.caMonthOpen),
        if (items.isNotEmpty || purchases.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          _CaFixCard(
            items: items.length,
            purchases: purchases.length,
            onItems: canDo(ShopJob.items)
                ? () => _fix(_CaFixItemsPage(month: _month))
                : null,
            onPurchases: () => _fix(_CaFixSuppliersPage(month: _month)),
          ),
        ],
        head(l10n.caGst),
        if (gst.isEmpty) note(l10n.caGstOff) else card(gst),
        if (data.files.contains(CaFile.gstr1) && data.hasCess)
          note(l10n.caCess),
        head(l10n.caAccounts),
        card(accounts),
        if (!data.seesPurchases) note(l10n.caNoPurchases),
        if (data.files.contains(CaFile.billsPdf)) ...[
          head(l10n.caOptional),
          card(const [CaFile.billsPdf]),
        ],
      ],
    );
  }
}

/// What the accountant would send back, with a way to fix each.
class _CaFixCard extends StatelessWidget {
  final int items;
  final int purchases;

  /// Null when this person may not edit items.
  final VoidCallback? onItems;
  final VoidCallback onPurchases;

  const _CaFixCard({
    required this.items,
    required this.purchases,
    required this.onItems,
    required this.onPurchases,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget row(String key, String text, VoidCallback? onFix) {
      final label = Text(text, style: AppText.subheadline);
      if (onFix == null) return label;
      final fix = TextButton(
        key: ValueKey(key),
        onPressed: onFix,
        child: Text(l10n.caFix, semanticsLabel: '${l10n.caFix}: $text'),
      );
      return AppText.isLarge(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [label, fix],
            )
          : Row(
              children: [
                Expanded(child: label),
                fix,
              ],
            );
    }

    return AppCard(
      key: const ValueKey('ca-fix'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: AppColors.dangerOf(context),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(l10n.caFixTitle, style: AppText.subtitle)),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (items > 0) row('ca-fix-items', l10n.caNoHsn(items), onItems),
          if (purchases > 0)
            row('ca-fix-suppliers', l10n.caNoGstin(purchases), onPurchases),
        ],
      ),
    );
  }
}

/// A list of things to fix, loaded again after each one is saved.
class _CaFixPage extends StatefulWidget {
  final String title;
  final DateTime month;
  final List<Widget> Function(CaMonth data, VoidCallback reload) rows;

  const _CaFixPage({
    required this.title,
    required this.month,
    required this.rows,
  });

  @override
  State<_CaFixPage> createState() => _CaFixPageState();
}

class _CaFixPageState extends State<_CaFixPage> {
  int _version = 0;

  void _reload() {
    if (mounted) setState(() => _version++);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.backgroundOf(context),
    appBar: navyAppBar(title: widget.title),
    body: _ReportLoader<CaMonth>(
      reloadKey: _version,
      load: () => CaMonth.load(widget.month),
      builder: (data) {
        final rows = widget.rows(data, _reload);
        if (rows.isEmpty) {
          return AppEmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: context.l10n.caAllFixed,
            message: context.l10n.caAllFixedHint,
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          itemCount: rows.length,
          separatorBuilder: (context, _) =>
              Divider(height: 1, color: AppColors.separatorOf(context)),
          itemBuilder: (_, index) => rows[index],
        );
      },
    ),
  );
}

class _CaFixItemsPage extends StatelessWidget {
  final DateTime month;

  const _CaFixItemsPage({required this.month});

  Future<void> _edit(BuildContext context, int id, VoidCallback done) async {
    final db = DatabaseHelper.instance;
    final product = await db.getProductById(id);
    final categories = await db.getCategories();
    final units = await db.getUnits();
    if (!context.mounted || product == null) return;
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => ItemFormScreen(
          product: product,
          categories: categories,
          units: units,
          scanBarcode: scanItemBarcode,
        ),
      ),
    );
    done();
  }

  @override
  Widget build(BuildContext context) => _CaFixPage(
    title: context.l10n.caFixItems,
    month: month,
    rows: (data, reload) => [
      for (final item in data.itemsWithoutHsn)
        CompactListRow(
          key: ValueKey('ca-item-${item.productId ?? item.name}'),
          title: item.name,
          subtitle: item.productId == null ? context.l10n.caOneOff : null,
          trailing: item.productId == null
              ? null
              : Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.tertiaryLabelOf(context),
                ),
          onTap: switch (item.productId) {
            final id? => () => _edit(context, id, reload),
            null => null,
          },
        ),
    ],
  );
}

class _CaFixSuppliersPage extends StatelessWidget {
  final DateTime month;

  const _CaFixSuppliersPage({required this.month});

  @override
  Widget build(BuildContext context) => _CaFixPage(
    title: context.l10n.caFixSuppliers,
    month: month,
    rows: (data, reload) {
      // One row per supplier, however many bills it sent.
      final bySupplier = <String, List<PurchaseDocument>>{};
      for (final document in data.purchasesWithoutGstin) {
        bySupplier
            .putIfAbsent(document.supplierUuid ?? document.uuid, () => [])
            .add(document);
      }
      return [
        for (final entry in bySupplier.entries)
          if (data.suppliers[entry.key] case final party)
            CompactListRow(
              key: ValueKey('ca-supplier-${entry.key}'),
              title: party?.name ?? entry.value.first.supplier ?? '',
              subtitle: context.l10n.caPurchases(entry.value.length),
              trailing: party == null
                  ? null
                  : Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.tertiaryLabelOf(context),
                    ),
              onTap: party == null
                  ? null
                  : () async {
                      await Navigator.of(context).push<Party>(
                        MaterialPageRoute(
                          builder: (_) => PartyFormScreen(party: party),
                        ),
                      );
                      reload();
                    },
            ),
      ];
    },
  );
}
