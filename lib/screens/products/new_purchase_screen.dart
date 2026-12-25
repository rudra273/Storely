part of '../products_screen.dart';

/// Local composer. Only completed line edits are staged; unfinished sheets remain
/// editable until the user adds the line. No stock changes before confirmation.
class NewPurchaseScreen extends StatefulWidget {
  final PurchaseComposerDraft initialDraft;
  final List<Product> catalog;
  final List<String> suppliers;

  /// Makes a supplier, named as typed or asked for when nothing was typed.
  final Future<String?> Function(String typed) addSupplier;
  final Future<String?> Function(BuildContext) scanBarcode;
  final Future<PurchaseDraftLine?> Function(Set<String>, DateTime, String?)
  addProduct;
  final Future<PurchaseDraftLine?> Function(
    PurchaseDraftLine,
    Set<String>,
    DateTime,
    String?,
  )
  editProduct;
  final Future<ImportParseResult?> Function(BuildContext) pickAndParseImport;
  final Future<int> Function(PurchaseComposerDraft) commitBatch;
  final PurchaseMemory memory;
  final bool? gstRegistered;
  final double lowStockThreshold;

  /// Rupees owed to each supplier, by lower-case name.
  final Future<Map<String, double>> Function()? supplierDues;

  /// Supplier names by GSTIN, to know who a photographed bill is from.
  final Map<String, String> supplierGstins;

  /// Storely Stocker for a shop. Null hides "Add using AI".
  final Stocker Function(String shopId)? stocker;

  /// A supplier's file, with Stocker for headings our own rules do not know.
  final Future<ImportParseResult?> Function(BuildContext, Stocker)?
  importWithAi;

  /// Opens "Add using AI" at once.
  final bool startWithAi;

  const NewPurchaseScreen({
    super.key,
    required this.initialDraft,
    required this.catalog,
    required this.suppliers,
    required this.addSupplier,
    required this.scanBarcode,
    required this.addProduct,
    required this.editProduct,
    required this.pickAndParseImport,
    required this.commitBatch,
    this.memory = const PurchaseMemory(),
    this.gstRegistered,
    this.lowStockThreshold = 5,
    this.supplierDues,
    this.supplierGstins = const {},
    this.stocker,
    this.importWithAi,
    this.startWithAi = false,
  });
  @override
  State<NewPurchaseScreen> createState() => _NewPurchaseScreenState();
}

class _NewPurchaseScreenState extends State<NewPurchaseScreen> {
  late PurchaseComposerDraft _saved;
  late DateTime _date;
  String? _supplier;
  late List<String> _suppliers;
  late List<PurchaseDraftLine> _lines;
  late List<Product> _imports;
  late PurchaseBillDetails _details;
  Map<String, double> _dues = const {};
  bool _saving = false;
  bool _unsaved = false;
  Future<void>? _saveLoop;
  bool _committing = false;
  bool _openingAi = false;
  String? _saveError;
  Set<String> get _names => _lines.map((l) => l.name.toLowerCase()).toSet();

  @override
  void initState() {
    super.initState();
    CloudService.instance.state.addListener(_accessChanged);
    _saved = widget.initialDraft;
    _date = _saved.date;
    _supplier = _saved.supplier;
    _suppliers = List.from(widget.suppliers);
    _lines = List.from(_saved.lines);
    _imports = List.from(_saved.importedRows);
    _details = _saved.details;
    _loadDues();
    if (widget.startWithAi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _addWithAi();
      });
    }
  }

  Future<void> _loadDues() async {
    try {
      final dues = await widget.supplierDues?.call();
      if (mounted && dues != null) setState(() => _dues = dues);
    } catch (_) {
      // Only a reminder beside the name; the purchase works without it.
    }
  }

  void _accessChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    CloudService.instance.state.removeListener(_accessChanged);
    super.dispose();
  }

  Future<void> _leaveUnsaved() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.npLeaveTitle),
        content: Text(context.l10n.npLeaveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.bsKeepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.npLeave),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.pop(context);
  }

  void _error(Object error) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  /// What is on screen, saved or not.
  PurchaseComposerDraft get _current => _saved
      .copyWith(
        date: _date,
        supplier: _supplier,
        clearSupplier: _supplier == null,
        lines: List.from(_lines),
        importedRows: List.from(_imports),
        details: _details,
      )
      .withPercentDiscount();

  Future<void> _change(Map<String, dynamic> fields) {
    // Whoever edits a field has looked at it, but not at the others.
    _details = _details.change({
      ...fields,
      'unclear': [
        for (final field in _details.unclear)
          if (!fields.containsKey(field)) field,
      ],
    });
    return _persist();
  }

  Future<PurchaseFieldValue?> _ask(PurchaseFieldSheet sheet) =>
      showModalBottomSheet<PurchaseFieldValue>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => sheet,
      );

  Future<void> _editField(String field, PurchaseFieldSheet sheet) async {
    final result = await _ask(sheet);
    if (!mounted || result == null) return;
    await _change({field: result.value});
  }

  Future<void> _editDiscount(PurchaseBillTotals totals) async {
    final result = await _ask(
      PurchaseFieldSheet(
        title: context.l10n.npBillDiscount,
        label: context.l10n.purDiscountField,
        value: _details.discount,
        percent: _details.discountPercent,
        percentOf: totals.subtotal + totals.tax,
      ),
    );
    if (!mounted || result == null) return;
    await _change({
      'discount': result.value,
      'discount_percent': result.percent,
    });
  }

  Future<void> _editRoundOff(PurchaseBillTotals totals) {
    // The total without the typed round-off, taken to the nearest rupee.
    final plain = totals.total - purchasePaise(_details.roundOff);
    final hundred = BigInt.from(100);
    final whole = (plain + BigInt.from(50)) ~/ hundred * hundred;
    return _editField(
      'round_off',
      PurchaseFieldSheet(
        title: context.l10n.purRoundOff,
        label: context.l10n.purRoundOffField,
        helper: context.l10n.purRoundOffHelp,
        value: _details.roundOff,
        signed: true,
        suggestion: whole == plain
            ? null
            : (
                label: context.l10n.npMakeIt(purchasePaiseMoney(whole)),
                value: purchaseCentsText(whole - plain),
              ),
      ),
    );
  }

  Future<void> _setPayment(String payment) async {
    if (payment == PurchaseBillDetails.partial) {
      final result = await _ask(
        PurchaseFieldSheet(
          title: context.l10n.npHowMuchPaid,
          label: context.l10n.npPaidNow,
          value: _details.paidNow,
          required: context.l10n.npPaidNowNeeded,
        ),
      );
      if (!mounted || result == null) return;
      return _change({'payment': payment, 'paid_now': result.value});
    }
    return _change({
      // A second tap takes the answer back.
      'payment': _details.payment == payment ? null : payment,
      'paid_now': null,
      if (payment == PurchaseBillDetails.paid) 'due_date': null,
    });
  }

  Future<void> _pickDueDate() async {
    final due = _details.dueDate;
    final date = await showDatePicker(
      context: context,
      initialDate: due == null || due.isBefore(_date) ? _date : due,
      firstDate: _date,
      lastDate: DateTime(_date.year + 3),
    );
    if (date != null && mounted) {
      await _change({'due_date': date.toIso8601String()});
    }
  }

  Future<void> _chooseSupplier() async {
    final choice = await Navigator.of(context).push<SupplierChoice>(
      MaterialPageRoute(
        builder: (_) => PurchaseSupplierPicker(
          suppliers: _suppliers,
          selected: _supplier,
          dues: _dues,
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice.add) return _addSupplier(choice.name ?? '');
    _supplier = choice.name;
    await _change({'supplier': null});
  }

  Future<void> _openPicker({bool scan = false}) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PurchaseItemPicker(
          products: widget.catalog,
          supplier: _supplier,
          memory: widget.memory,
          gstRegistered: widget.gstRegistered,
          lowStockThreshold: widget.lowStockThreshold,
          startWithScan: scan,
          scanBarcode: widget.scanBarcode,
          lines: () => List.of(_lines),
          onChanged: (lines) {
            _lines = lines;
            _imports.clear(); // Changed lines no longer match a whole file.
            _persist();
          },
          onNewItem: _addNew,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _remove(int index) async {
    final line = _lines.removeAt(index);
    // An edited/removed import no longer claims the original whole-file key.
    _imports.clear();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(context.l10n.npRemoved(line.name)),
          persist: false,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () {
              if (!mounted || _committing) return;
              _lines.insert(index.clamp(0, _lines.length), line);
              _persist();
            },
          ),
        ),
      );
    await _persist();
  }

  /// Quantity, GST, pack and discount of a new item, as printed on the bill.
  Future<void> _editNewItemBill(int index) async {
    final line = _lines[index];
    final updated = await showModalBottomSheet<PurchaseDraftLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PurchaseRestockSheet(product: line.product, line: line),
    );
    if (!mounted || updated == null || !_validLine(updated)) return;
    _lines[index] = line.withProduct(
      updated.product,
      quantityAdded: updated.quantityAdded,
      bill: updated.bill,
    );
    await _persist();
  }

  /// Saves what is on screen. A change made while a save runs is saved next.
  Future<void> _persist() {
    _unsaved = true;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    return _saveLoop ??= _save().whenComplete(() => _saveLoop = null);
  }

  Future<void> _save() async {
    while (_unsaved) {
      _unsaved = false;
      try {
        _saved = await DatabaseHelper.instance.savePurchaseDraft(_current);
        _saveError = null;
      } catch (error) {
        _saveError = friendlyError(error);
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  bool _validLine(PurchaseDraftLine line) {
    try {
      purchaseDecimal(line.quantityAdded);
      purchaseDecimal(line.product.purchasePrice);
      return true;
    } catch (error) {
      _error(error);
      return false;
    }
  }

  /// Shops registered for GST type costs before it, others with it in.
  bool _typedWithGst(Product product) => widget.gstRegistered == null
      ? costIncludesTax(product)
      : !widget.gstRegistered!;

  Future<void> _addNew() async {
    final line = await widget.addProduct(_names, _date, _supplier);
    if (!mounted || line == null) return;
    if (!_validLine(line)) return;
    _lines.add(
      withItemGst(
        line,
        // Picking an item already in stock fills in its own cost.
        rateIncludesTax: line.isRestock
            ? costIncludesTax(line.product)
            : _typedWithGst(line.product),
      ),
    );
    await _persist();
  }

  Future<void> _edit(int index) async {
    final line = _lines[index];
    final updated = line.isRestock
        ? await showModalBottomSheet<PurchaseDraftLine>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => PurchaseRestockSheet(
              product: line.restockTarget!,
              line: line,
              lastPack: widget.memory.packs[line.restockTarget!.uuid],
              onAddAnother: () => _addAgain(line.restockTarget!),
            ),
          )
        : await widget.editProduct(
            line,
            _names..remove(line.name.toLowerCase()),
            _date,
            _supplier,
          );
    if (!mounted || updated == null) return;
    if (!_validLine(updated)) return;
    final PurchaseDraftLine priced;
    try {
      // The restock sheet returns the whole bill line, the item form does not.
      priced = updated.bill != null
          ? updated
          : afterItemForm(
              line,
              updated,
              typedWithGst: _typedWithGst(updated.product),
            );
    } on FormatException catch (error) {
      _error(error);
      return;
    }
    final editedProduct = line.importKey == null
        ? priced.product
        : priced.product.copyWith(source: ProductSource.imported);
    _lines[index] = line.withProduct(
      editedProduct,
      quantityAdded: priced.quantityAdded,
      restockTarget: priced.restockTarget,
      bill: priced.bill,
    );
    if (line.newProductKey != null) {
      for (var i = 0; i < _lines.length; i++) {
        if (i == index || _lines[i].newProductKey != line.newProductKey) {
          continue;
        }
        final old = _lines[i];
        final fields = PurchaseDraftLine.productJson(editedProduct)
          ..['quantity_cache'] = old.product.quantity
          ..['purchase_price'] = old.product.purchasePrice
          ..['purchase_batch_no'] = old.product.purchaseBatchNo
          ..['purchase_expiry'] = old.product.purchaseExpiry?.toIso8601String();
        final other = old.withProduct(
          PurchaseDraftLine.productFromJson(fields),
        );
        _lines[i] = afterItemForm(
          old,
          other,
          typedWithGst: costIncludesTax(other.product),
        );
      }
    }
    _imports.clear(); // Legacy source batches had no per-row provenance.
    await _persist();
  }

  Future<void> _addAgain(Product product) async {
    final line = await showModalBottomSheet<PurchaseDraftLine>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PurchaseRestockSheet(
        product: product,
        lastPack: widget.memory.packs[product.uuid],
        gstRegistered: widget.gstRegistered,
      ),
    );
    if (!mounted || line == null || !_validLine(line)) return;
    _lines.add(line);
    await _persist();
  }

  Future<void> _import([Stocker? stocker]) async {
    try {
      final parsed = stocker == null
          ? await widget.pickAndParseImport(context)
          : await widget.importWithAi?.call(context, stocker);
      if (!mounted || parsed == null) return;
      final count = parsed.products.length + parsed.errors.length;
      if (count > 200) {
        throw ArgumentError(context.l10n.npTooManySplit);
      }
      final fingerprint = purchaseImportFingerprint(parsed);
      final duplicate =
          _lines.any((line) => line.importKey == fingerprint) ||
          await DatabaseHelper.instance.hasPurchaseImportFingerprint(
            fingerprint,
            fileKey: parsed.fileKey,
          ) ||
          (parsed.products.isNotEmpty &&
              await DatabaseHelper.instance.wouldImportDuplicate([
                for (final p in parsed.products)
                  p.copyWith(
                    supplier: _supplier,
                    clearSupplier: _supplier == null,
                  ),
              ], purchaseDate: _date));
      if (!mounted) return;
      final reviewed = await Navigator.of(context).push<ReviewedPurchaseImport>(
        MaterialPageRoute(
          builder: (_) => PurchaseImportReviewScreen(
            parsed: parsed,
            catalog: widget.catalog,
            fingerprint: fingerprint,
            possibleDuplicate: duplicate,
            remembered: (name) => widget.memory.itemFor(_supplier, name),
          ),
        ),
      );
      if (!mounted || reviewed == null) return;
      if (_lines.length + reviewed.rows.length > 200) {
        throw ArgumentError(context.l10n.npTooMany);
      }
      final added = <PurchaseDraftLine>[];
      for (final row in reviewed.rows) {
        final p = row.product.copyWith(
          supplier: _supplier,
          clearSupplier: _supplier == null,
        );
        final match = row.existing;
        final line = PurchaseDraftLine(
          product: match == null
              ? p
              : match.copyWith(
                  quantity: p.quantity,
                  purchasePrice: p.purchasePrice,
                  source: ProductSource.imported,
                  purchaseBatchNo: p.purchaseBatchNo,
                  purchaseExpiry: p.purchaseExpiry,
                ),
          quantityAdded: p.quantity,
          restockTarget: match,
          importKey: reviewed.fingerprint,
          importRowNumber: row.number,
          newProductKey: row.newProductKey,
          duplicateApproved: reviewed.duplicateApproved,
          bill: PurchaseLineBill(supplierItemName: row.product.name),
        );
        added.add(
          withItemGst(line, rateIncludesTax: _typedWithGst(line.product)),
        );
      }
      _lines.addAll(added);
      _details = _details.withFileKey(parsed.fileKey);
      await _persist();
    } catch (error) {
      _error(error);
    }
  }

  /// Photos or a file of a supplier bill, checked, then put on this purchase.
  Future<void> _addWithAi() async {
    if (_openingAi || widget.stocker == null) return;
    _openingAi = true;
    try {
      final stocker = widget.stocker!(_saved.shopId);
      final from = await showStockerSheet(context, stocker, purchase: true);
      if (!mounted || from == null) return;
      if (from == 'file') return await _import(stocker);
      final read = await readStockerPhotos(
        context,
        stocker,
        bill: true,
        from: from,
      );
      if (!mounted || read == null) return;
      final reading = read.bill!;
      final reviewed = await Navigator.of(context).push<ReviewedBillPhoto>(
        MaterialPageRoute(
          builder: (_) => BillPhotoReviewPage(
            reading: reading,
            catalog: widget.catalog,
            suppliers: _suppliers,
            gstins: widget.supplierGstins,
            supplier: _supplier,
            memory: widget.memory,
          ),
        ),
      );
      if (!mounted || reviewed == null) return;
      await _addBillPhoto(reading, reviewed, read.photosKey);
    } catch (error) {
      _error(error);
    } finally {
      _openingAi = false;
    }
  }

  Future<void> _addBillPhoto(
    BillPhotoReading reading,
    ReviewedBillPhoto reviewed,
    String photosKey,
  ) async {
    if (_lines.length + reviewed.choices.length > PurchaseItemPicker.maxLines) {
      throw ArgumentError(context.l10n.npTooMany);
    }
    var supplier = reviewed.supplier;
    if (supplier != null && reviewed.newSupplier) {
      supplier = await widget.addSupplier(supplier);
      if (!mounted) return;
      if (supplier != null && !_suppliers.contains(supplier)) {
        _suppliers.add(supplier);
      }
    }
    final read = purchaseFromPhoto(
      reading.bill!,
      reviewed.choices,
      supplierSettled: reviewed.supplierSettled,
    );
    final first = _lines.isEmpty;
    final date = first ? read.date ?? _date : _date;
    // What the owner typed before is kept.
    final typed = _details.toJson()..remove('unclear');
    final marks = {
      ..._details.unclear,
      for (final field in read.details.unclear)
        if (!typed.containsKey(field) && (field != 'date' || first)) field,
    };
    final details = PurchaseBillDetails.fromJson({
      ...read.details.toJson(),
      ...typed,
      'unclear': marks.toList(),
    });
    final before = await DatabaseHelper.instance.findRecordedPurchase(
      supplier: supplier ?? _supplier,
      invoiceNumber: details.invoiceNumber,
      date: date,
      total: details.printedTotal,
    );
    // The photos tell when the bill's own details do not.
    final again =
        before != null ||
        _details.fileKeys.contains(photosKey) ||
        await DatabaseHelper.instance.hasPurchaseImportFingerprint(
          photosKey,
          fileKey: photosKey,
        );
    if (!mounted) return;
    if (again && !await _addAgainAnyway(before)) return;
    if (!mounted) return;
    _lines.addAll(read.lines);
    _imports.clear();
    _supplier = supplier ?? _supplier;
    _date = date;
    _details = details.withFileKey(photosKey);
    await _persist();
  }

  Future<bool> _addAgainAnyway(PurchaseDocument? before) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(context.l10n.npMaybeSaved),
          content: Text(
            before == null
                ? context.l10n.npPhotosBefore
                : [
                    context.l10n.npBeforeFrom(
                      before.supplier ?? context.l10n.npThisSupplier,
                      purchaseDayText(context, before.date),
                      purchasePaiseMoney(purchaseTotalPaise(before)),
                    ),
                    if (before.invoiceNumber != null)
                      context.l10n.purBillNo(before.invoiceNumber!),
                  ].join(' '),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.npAddAnyway),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.npDoNotAdd),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _datePicker() async {
    final todayUtc = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final today = DateTime(todayUtc.year, todayUtc.month, todayUtc.day);
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isAfter(today) ? today : _date,
      firstDate: DateTime(2020),
      lastDate: today,
    );
    if (date == null || !mounted) return;
    _date = date;
    await _change({'date': null});
  }

  Future<void> _addSupplier(String typed) async {
    try {
      final supplier = await widget.addSupplier(typed);
      if (!mounted || supplier == null) return;
      if (!_suppliers.contains(supplier)) _suppliers.add(supplier);
      _supplier = supplier;
      await _change({'supplier': null});
    } catch (error) {
      _error(error);
    }
  }

  Future<void> _discard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.npDiscardTitle),
        content: Text(context.l10n.npDiscardBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.npKeepDraft),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.discard),
          ),
        ],
      ),
    );
    if (discard != true || !mounted) return;
    try {
      await DatabaseHelper.instance.discardPurchaseDraft(_saved);
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _error(error);
    }
  }

  /// Saves the purchase; [another] then opens an empty one.
  Future<void> _confirm({bool another = false}) async {
    if (_saving || _committing || _saveError != null || _lines.isEmpty) return;
    setState(() => _committing = true);
    try {
      final count = await widget.commitBatch(_saved);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
      Navigator.pop(context, another);
      messenger.showSnackBar(
        SnackBar(
          content: Text(context.l10n.npSaved(context.l10n.purItems(count))),
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _committing = false);
      _error(error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allowed = canDo(ShopJob.purchases);
    final busy = _saving || _committing;
    return PopScope(
      canPop: !busy && _saveError == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy && _saveError != null) _leaveUnsaved();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l10n.purNew),
          actions: [
            IconButton(
              tooltip: context.l10n.npDiscardDraft,
              onPressed: busy || !allowed ? null : _discard,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        body: !allowed
            ? AppEmptyState(
                icon: Icons.lock_outline_rounded,
                title: context.l10n.npOwnersOnly,
                message: context.l10n.npDraftKept,
              )
            : AbsorbPointer(absorbing: _committing, child: _bill()),
        bottomNavigationBar: allowed ? _footer(busy) : null,
      ),
    );
  }

  Widget _footer(bool busy) {
    final draft = _current;
    final totals = draft.totals;
    final problem = _lines.isEmpty ? null : draft.problemIn(context.l10n);
    final blocked =
        busy || _saveError != null || _lines.isEmpty || problem != null;
    return _PurchaseFooter(
      title: purchasePaiseMoney(totals.total),
      subtitle: _committing
          ? context.l10n.npSaving
          : _lines.isEmpty
          ? context.l10n.npStockHint
          : problem ?? _owedLabel(totals),
      problem: problem != null,
      actions: [
        OutlinedButton(
          onPressed: blocked ? null : () => _confirm(another: true),
          child: Text(context.l10n.npSaveNew),
        ),
        FilledButton(
          onPressed: blocked ? null : _confirm,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }

  String _owedLabel(PurchaseBillTotals totals) => switch (_details.payment) {
    PurchaseBillDetails.unpaid => context.l10n.npWillOwe(
      purchasePaiseMoney(totals.total),
    ),
    PurchaseBillDetails.partial => context.l10n.npWillOwe(
      purchasePaiseMoney(totals.total - purchasePaise(_details.paidNow)),
    ),
    PurchaseBillDetails.paid => context.l10n.npPaidFull,
    _ => context.l10n.purNotNoted,
  };

  /// The purchase as one sheet of paper, in the order of the supplier's bill.
  Widget _bill() {
    final draft = _current;
    final totals = draft.totals;
    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _saveState()),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          sliver: DecoratedSliver(
            decoration: BoxDecoration(
              color: AppColors.surfaceOf(context),
              borderRadius: AppRadius.lgRadius,
              border: Border.all(color: AppColors.cardBorderOf(context)),
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(child: _BillPart(child: _billHead())),
                SliverList.builder(
                  itemCount: _lines.length,
                  itemBuilder: (_, i) => _BillPart(
                    child: _PurchaseBillLine(
                      number: i + 1,
                      line: _lines[i],
                      // A line a photo left in doubt opens on its numbers.
                      onTap: () =>
                          !_lines[i].isRestock &&
                              (_lines[i].bill?.unclear.isNotEmpty ?? false)
                          ? _editNewItemBill(i)
                          : _edit(i),
                      onRemove: () => _remove(i),
                      onBillDetails: _lines[i].isRestock
                          ? null
                          : () => _editNewItemBill(i),
                    ),
                  ),
                ),
                SliverToBoxAdapter(child: _BillPart(child: _billFoot(totals))),
              ],
            ),
          ),
        ),
        // At large text the bottom bar has no room for the whole message.
        if (_lines.isNotEmpty && AppText.isLarge(context))
          if (draft.problemIn(context.l10n) case final problem?)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  0,
                ),
                child: Text(
                  problem,
                  key: const ValueKey('purchase-problem'),
                  style: AppText.body.copyWith(
                    color: AppColors.dangerOf(context),
                  ),
                ),
              ),
            ),
        SliverToBoxAdapter(child: _payment(totals)),
      ],
    );
  }

  Widget _saveState() {
    final error = _saveError;
    final muted = AppColors.secondaryLabelOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: error == null
          ? Row(
              children: [
                Icon(Icons.smartphone_rounded, size: 14, color: muted),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    _saving
                        ? context.l10n.npSavingDraft
                        : context.l10n.npDraftSaved,
                    style: AppText.footnote.copyWith(color: muted),
                  ),
                ),
              ],
            )
          : AppCard(
              color: AppColors.dangerSoftOf(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.npDraftFailed(error),
                    style: AppText.body.copyWith(
                      color: AppColors.dangerOf(context),
                    ),
                  ),
                  TextButton(
                    onPressed: _saving ? null : _persist,
                    child: Text(context.l10n.npTryAgain),
                  ),
                ],
              ),
            ),
    );
  }

  /// Supplier, bill number and date, then the way in to the items.
  Widget _billHead() {
    final due = _dues[_supplier?.toLowerCase()] ?? 0;
    final full = _lines.length >= PurchaseItemPicker.maxLines;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: _chooseSupplier,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                SupplierAvatar(name: _supplier),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _supplier ?? context.l10n.npChooseSupplier,
                        style: AppText.title3.copyWith(
                          color: AppColors.labelOf(context),
                        ),
                      ),
                      Text(
                        _supplier == null
                            ? context.l10n.npWhoFrom
                            : due > 0.005
                            ? context.l10n.npOweAlready(rupees(due))
                            : context.l10n.itemsSectionSupplier,
                        style: AppText.subheadline.copyWith(
                          color: AppColors.secondaryLabelOf(context),
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.tertiaryLabelOf(context),
                ),
              ],
            ),
          ),
        ),
        const BillTearLine(),
        _SideBySide(
          _BillCell(
            label: context.l10n.npBillNumber,
            value: _details.invoiceNumber,
            check: _details.unclear.contains('invoice_number'),
            placeholder: context.l10n.npAddNumber,
            onTap: () => _editField(
              'invoice_number',
              PurchaseFieldSheet(
                title: context.l10n.npSupplierBillNo,
                label: context.l10n.npBillNumber,
                helper: context.l10n.npBillNoHelp,
                value: _details.invoiceNumber,
                amount: false,
              ),
            ),
          ),
          _BillCell(
            label: context.l10n.billDateLabel,
            value: purchaseDay(context, _date),
            check: _details.unclear.contains('date'),
            onTap: _datePicker,
          ),
        ),
        const BillTearLine(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: full ? null : _openPicker,
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: Text(context.l10n.addItems),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.outlined(
                    tooltip: context.l10n.npScanItem,
                    onPressed: full ? null : () => _openPicker(scan: true),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 20),
                  ),
                ],
              ),
              Wrap(
                spacing: AppSpacing.sm,
                children: [
                  if (widget.stocker != null)
                    TextButton.icon(
                      onPressed: full ? null : _addWithAi,
                      icon: const StorelyAiMark(size: 18),
                      label: Text(context.l10n.itemsAddWithAi),
                    ),
                  TextButton.icon(
                    onPressed: full ? null : _addNew,
                    icon: const Icon(Icons.add_box_outlined, size: 18),
                    label: Text(context.l10n.npNewItem),
                  ),
                  TextButton.icon(
                    onPressed: full ? null : _import,
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: Text(context.l10n.npImportFile),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// The sums under the items, down to the total printed on the bill.
  Widget _billFoot(PurchaseBillTotals totals) {
    String? money(BigInt value, {bool less = false}) => value == BigInt.zero
        ? null
        : '${less ? '− ' : ''}${purchasePaiseMoney(value)}';
    final percent = _details.discountPercent;
    // Those on this bill are rows; the rest are offered below them.
    final extras = [
      (
        label: _details.tax == null || totals.lineTax == BigInt.zero
            ? context.l10n.isgGst
            : context.l10n.npGstTyped,
        value: money(totals.tax),
        edit: () => _editField(
          'tax',
          PurchaseFieldSheet(
            title: context.l10n.npGstOnBill,
            label: context.l10n.npGstAmount,
            value: _details.tax,
            helper: totals.lineTax > BigInt.zero
                ? context.l10n.npGstBlank(purchasePaiseMoney(totals.lineTax))
                : context.l10n.npGstLeaveOut,
          ),
        ),
      ),
      (
        label: context.l10n.purFreight,
        value: money(totals.charges),
        edit: () => _editField(
          'charges',
          PurchaseFieldSheet(
            title: context.l10n.npFreightTitle,
            label: context.l10n.npCharges,
            value: _details.charges,
          ),
        ),
      ),
      (
        label: percent == null
            ? context.l10n.billFeeDiscount
            : context.l10n.npDiscountPct(percent),
        value: money(totals.discount, less: true),
        edit: () => _editDiscount(totals),
      ),
      (
        label: context.l10n.purRoundOff,
        value: money(totals.roundOff),
        edit: () => _editRoundOff(totals),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_lines.isNotEmpty) const BillTearLine(),
        const SizedBox(height: AppSpacing.sm),
        BillAmountRow(
          label: totals.tax > BigInt.zero
              ? context.l10n.npItemsBeforeGst(
                  context.l10n.purItems(_lines.length),
                )
              : context.l10n.purItems(_lines.length),
          value: purchasePaiseMoney(totals.subtotal),
        ),
        for (final (:label, :value, :edit) in extras)
          if (value != null)
            BillAmountRow(label: label, value: value, onTap: edit),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Wrap(
            children: [
              for (final (:label, :value, :edit) in extras)
                if (value == null)
                  TextButton.icon(
                    onPressed: edit,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(label),
                  ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        const BillTearLine(),
        const SizedBox(height: AppSpacing.sm),
        BillAmountRow(
          label: context.l10n.total,
          value: purchasePaiseMoney(totals.total),
          strong: true,
        ),
        _PrintedTotalCheck(
          totals: totals,
          onTap: () => _editField(
            'printed_total',
            PurchaseFieldSheet(
              title: context.l10n.npPrintedTitle,
              label: context.l10n.npPrintedField,
              helper: context.l10n.npPrintedHelp,
              value: _details.printedTotal,
            ),
          ),
          onRoundOff: () => _change({
            'round_off': purchaseCentsText(
              purchasePaise(_details.roundOff) + totals.difference!,
            ),
          }),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }

  Map<String, String> get _payments => {
    PurchaseBillDetails.unpaid: context.l10n.npNotYet,
    PurchaseBillDetails.partial: context.l10n.npPartOfIt,
    PurchaseBillDetails.paid: context.l10n.npInFull,
  };
  Map<String, String> get _methods => {
    'cash': context.l10n.cash,
    'upi': context.l10n.paymentUpi,
    'card': context.l10n.cardPayment,
    'bank_transfer': context.l10n.bankPayment,
    'online': context.l10n.purOnline,
  };

  Widget _payment(PurchaseBillTotals totals) {
    final payment = _details.payment;
    final paid =
        payment == PurchaseBillDetails.partial ||
        payment == PurchaseBillDetails.paid;
    final owes =
        payment == PurchaseBillDetails.partial ||
        payment == PurchaseBillDetails.unpaid;
    final muted = AppText.subheadline.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    Widget chips(List<Widget> children) =>
        Wrap(spacing: AppSpacing.sm, children: children);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.npHavePaid, style: AppText.title3),
                const SizedBox(height: AppSpacing.xs),
                chips([
                  for (final MapEntry(:key, :value) in _payments.entries)
                    AppFilterChip(
                      label:
                          key == PurchaseBillDetails.partial && payment == key
                          ? context.l10n.purPaidAmount(
                              purchasePaiseMoney(
                                purchasePaise(_details.paidNow),
                              ),
                            )
                          : value,
                      selected: payment == key,
                      onTap: () => _setPayment(key),
                    ),
                ]),
                if (payment == PurchaseBillDetails.notRecorded)
                  Text(context.l10n.npUntilChoose, style: muted),
                if (paid) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(context.l10n.expPaidBy, style: muted),
                  chips([
                    for (final MapEntry(:key, :value) in _methods.entries)
                      AppFilterChip(
                        label: value,
                        selected: _details.paymentMethod == key,
                        onTap: () => _change({'payment_method': key}),
                      ),
                  ]),
                ],
                if (owes) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(context.l10n.npRestBy, style: muted),
                  chips(_dueChips()),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: () => _editField(
              'notes',
              PurchaseFieldSheet(
                title: context.l10n.npNote,
                label: context.l10n.npNoteField,
                value: _details.notes,
                amount: false,
                maxLength: 500,
              ),
            ),
            icon: const Icon(Icons.edit_note_rounded, size: 20),
            label: Text(_details.notes ?? context.l10n.expAddNote),
          ),
        ],
      ),
    );
  }

  List<Widget> _dueChips() {
    final due = _details.dueDate;
    DateTime after(int days) =>
        DateTime(_date.year, _date.month, _date.day + days);
    const days = [7, 15, 30];
    final shortcut = due != null && days.any((n) => after(n) == due);
    return [
      for (final n in days)
        AppFilterChip(
          label: due == after(n)
              ? '${context.l10n.npDays(n)} · ${DateFormat('d MMM', context.dateLocale).format(due!)}'
              : context.l10n.npDays(n),
          selected: due == after(n),
          onTap: () => _change({
            'due_date': due == after(n) ? null : after(n).toIso8601String(),
          }),
        ),
      AppFilterChip(
        label: due == null || shortcut
            ? context.l10n.npPickDate
            : purchaseDay(context, due),
        icon: Icons.event_outlined,
        selected: due != null && !shortcut,
        onTap: _pickDueDate,
        clearTooltip: context.l10n.npClearDue,
        onClear: due == null || shortcut
            ? null
            : () => _change({'due_date': null}),
      ),
    ];
  }
}

/// Lets the rows of the paper show their ink over its colour.
class _BillPart extends StatelessWidget {
  final Widget child;
  const _BillPart({required this.child});

  @override
  Widget build(BuildContext context) =>
      Material(type: MaterialType.transparency, child: child);
}

/// A small label with what is written under it, such as the bill number.
class _BillCell extends StatelessWidget {
  final String label;
  final String? value;
  final String placeholder;

  /// A photo did not show this clearly.
  final bool check;
  final VoidCallback onTap;
  const _BillCell({
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = '',
    this.check = false,
  });

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: AppText.footnote.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
            Text(
              value ?? placeholder,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppText.headline.copyWith(
                color: check
                    ? AppColors.dangerOf(context)
                    : value == null
                    ? AppColors.tertiaryLabelOf(context)
                    : AppColors.labelOf(context),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One numbered line of the bill.
class _PurchaseBillLine extends StatelessWidget {
  final int number;
  final PurchaseDraftLine line;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  /// GST, box and discount of an item that is new to the shop.
  final VoidCallback? onBillDetails;
  const _PurchaseBillLine({
    required this.number,
    required this.line,
    required this.onTap,
    required this.onRemove,
    required this.onBillDetails,
  });

  @override
  Widget build(BuildContext context) {
    final unclear = line.bill?.unclear ?? const [];
    final muted = AppText.footnote.copyWith(
      color: AppColors.secondaryLabelOf(context),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.xs,
          AppSpacing.sm,
        ),
        child: Row(
          children: [
            Text('$number', style: muted),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    line.name,
                    style: AppText.headline.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                  Text(_lineDetail(context, line), style: muted),
                  if (!line.isRestock || line.importRowNumber != null)
                    Text(
                      [
                        if (!line.isRestock) context.l10n.npNewToShop,
                        if (line.importRowNumber != null)
                          context.l10n.npFileRow('${line.importRowNumber}'),
                      ].join(' · '),
                      style: muted,
                    ),
                  if (unclear.isNotEmpty)
                    Text(
                      context.l10n.npCheck(
                        purchaseFieldNames(unclear, context.l10n),
                      ),
                      style: muted.copyWith(color: AppColors.dangerOf(context)),
                    ),
                  if (AppText.isLarge(context)) _amount(context),
                ],
              ),
            ),
            if (!AppText.isLarge(context)) ...[
              const SizedBox(width: AppSpacing.sm),
              _amount(context),
            ],
            if (onBillDetails != null)
              IconButton(
                tooltip: context.l10n.npLineDetails(line.name),
                onPressed: onBillDetails,
                icon: const Icon(Icons.tune_rounded, size: 20),
              ),
            IconButton(
              tooltip: context.l10n.npRemove(line.name),
              onPressed: onRemove,
              icon: Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.tertiaryLabelOf(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _amount(BuildContext context) => Text(
    purchasePaiseMoney(_lineTotal(line)),
    style: AppText.headline.copyWith(
      color: AppColors.labelOf(context),
      fontFeatures: AppText.tabular,
    ),
  );
}

/// Whether the purchase comes to what the supplier printed.
class _PrintedTotalCheck extends StatelessWidget {
  final PurchaseBillTotals totals;
  final VoidCallback onTap;
  final VoidCallback onRoundOff;
  const _PrintedTotalCheck({
    required this.totals,
    required this.onTap,
    required this.onRoundOff,
  });

  @override
  Widget build(BuildContext context) {
    final difference = totals.difference;
    final off = difference != null && difference != BigInt.zero;
    final (icon, color, text) = difference == null
        ? (
            Icons.fact_check_outlined,
            AppColors.tintOf(context),
            context.l10n.npCheckPrinted,
          )
        : off
        ? (
            Icons.error_outline_rounded,
            AppColors.dangerOf(context),
            difference.isNegative
                ? context.l10n.npMoreThan(
                    purchasePaiseMoney(difference.abs()),
                    purchasePaiseMoney(totals.printed!),
                  )
                : context.l10n.npLessThan(
                    purchasePaiseMoney(difference.abs()),
                    purchasePaiseMoney(totals.printed!),
                  ),
          )
        : (
            Icons.verified_outlined,
            AppColors.successOf(context),
            context.l10n.npMatches,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      text,
                      style: AppText.callout.copyWith(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // A rupee or less apart is how suppliers round.
        if (off && difference.abs() <= BigInt.from(100))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: TextButton(
              onPressed: onRoundOff,
              child: Text(
                context.l10n.npPutRoundOff(purchasePaiseMoney(difference)),
              ),
            ),
          ),
      ],
    );
  }
}
