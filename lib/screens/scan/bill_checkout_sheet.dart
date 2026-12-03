part of '../scan_screen.dart';

class _CheckoutError extends StatelessWidget {
  final String message;

  const _CheckoutError({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('checkout-error'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.body.copyWith(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _BillCheckoutSheet extends StatefulWidget {
  final List<BillItem> items;
  final Map<String, dynamic> initialState;
  final Future<void> Function(Map<String, dynamic>) onRawChanged;

  /// Payable totals for the current checkout controls, from the same
  /// calculator used to save the bill, so the preview always matches the
  /// saved invoice.
  final BillTotals Function({
    required String discountMode,
    required double discountValue,
    required String taxMode,
    required String roundOffMode,
    required double roundOffIncrement,
    String? placeOfSupplyStateCode,
    String? customerGstin,
  })
  totalsFor;
  final String defaultTaxMode;
  final String defaultRoundOffMode;
  final double defaultRoundOffIncrement;
  final double maxFixedDiscount;
  final bool canBackdate;
  final Bill? initialBill;
  final Future<void> Function() onReview;
  final Future<({int id, BillTotals totals})> Function(_BillDraft) onSave;

  const _BillCheckoutSheet({
    required this.items,
    required this.initialState,
    required this.onRawChanged,
    required this.onSave,
    required this.onReview,
    required this.totalsFor,
    required this.defaultTaxMode,
    required this.defaultRoundOffMode,
    required this.defaultRoundOffIncrement,
    required this.maxFixedDiscount,
    this.canBackdate = true,
    this.initialBill,
  });

  @override
  State<_BillCheckoutSheet> createState() => _BillCheckoutSheetState();
}

class _BillCheckoutSheetState extends State<_BillCheckoutSheet> {
  final _customerController = TextEditingController();
  final _phoneController = TextEditingController(text: '+91 ');
  final _gstinController = TextEditingController();
  final _legalNameController = TextEditingController();
  final _tradeNameController = TextEditingController();
  final _addressController = TextEditingController();
  final _stateCodeController = TextEditingController();
  final _discountController = TextEditingController();
  final _paidAmountController = TextEditingController();
  final _cashReceivedController = TextEditingController();
  final _transactionIdController = TextEditingController();
  final _notesController = TextEditingController();

  var _discountMode = Bill.discountModePercent;
  var _discountValue = 0.0;
  late String _taxMode;
  late String _roundOffMode;
  late double _roundOffIncrement;
  var _billType = Bill.typeB2c;
  DateTime? _billDate;
  String? _paymentStatus = Bill.statusPaid;
  bool _showLines = false;
  bool _showPartyDetails = false;
  bool _showDiscount = false;
  bool _showRoundOff = false;
  bool _showNotes = false;
  bool _showMore = false;
  bool _showPaymentDetails = false;
  bool _allowUnassignedCredit = false;
  bool _saving = false;
  bool _reviewRequired = false;
  bool _frozen = false;
  _BillDraft? _attemptDraft;
  var _paymentMethod = 'cash';

  /// Paper / design / copies for this bill only (null: saved settings).
  InvoiceOptions? _invoiceOptions;

  /// The saved party selected from the bill’s party picker.
  int? _partyId;

  /// A dues balance has an account to land on: a picked party, or a phone
  /// that finds or creates one.
  bool get _hasCustomer => _partyId != null || _checkoutPhone() != null;

  @override
  void initState() {
    super.initState();
    _taxMode = widget.defaultTaxMode;
    _roundOffMode = widget.defaultRoundOffMode;
    _roundOffIncrement = widget.defaultRoundOffIncrement;
    final bill = widget.initialBill;
    if (bill != null) {
      _partyId = bill.customerId;
      _setCheckoutControllerText(_customerController, bill.customerName);
      _setCheckoutControllerText(
        _phoneController,
        _formatCheckoutCustomerPhoneInput(bill.customerPhone ?? ''),
      );
      _setCheckoutControllerText(_gstinController, bill.customerGstin ?? '');
      _setCheckoutControllerText(
        _legalNameController,
        bill.customerGstLegalName ?? '',
      );
      _setCheckoutControllerText(
        _tradeNameController,
        bill.customerGstTradeName ?? '',
      );
      _setCheckoutControllerText(
        _addressController,
        bill.customerAddressSnapshot ?? '',
      );
      _setCheckoutControllerText(
        _stateCodeController,
        bill.placeOfSupplyStateCode ?? '',
      );
      _discountMode = bill.discountMode;
      _discountValue = bill.discountValue;
      if (bill.discountValue > 0) {
        _setCheckoutControllerText(
          _discountController,
          bill.discountValue.toStringAsFixed(2),
        );
      }
      _taxMode = bill.taxMode;
      _roundOffMode = bill.roundOffMode;
      _roundOffIncrement = bill.roundOffIncrement;
      _billType = bill.billType;
      if (bill.notes != null && bill.notes!.isNotEmpty) {
        _setCheckoutControllerText(_notesController, bill.notes!);
      }
      _paymentStatus = null;
      _paymentMethod = 'cash';
    }
    final raw = widget.initialState['raw'];
    if (raw is Map) {
      for (final entry in _rawControllers.entries) {
        if (raw[entry.key] is String) {
          entry.value.text = raw[entry.key] as String;
        }
      }
      _discountMode = raw['discountMode'] == Bill.discountModeAmount
          ? Bill.discountModeAmount
          : Bill.discountModePercent;
      _discountValue = double.tryParse(_discountController.text) ?? 0;
      if (raw['taxMode'] == Bill.taxModeInclusive ||
          raw['taxMode'] == Bill.taxModeExclusive) {
        _taxMode = raw['taxMode'] as String;
      }
      if (const {
        Bill.roundOffNone,
        Bill.roundOffNearest,
        Bill.roundOffUp,
        Bill.roundOffDown,
      }.contains(raw['roundOffMode'])) {
        _roundOffMode = raw['roundOffMode'] as String;
      }
      final rawInc = (raw['roundOffIncrement'] as num?)?.toDouble();
      if (rawInc != null &&
          Bill.roundOffIncrements.any((inc) => (inc - rawInc).abs() < 1e-6)) {
        _roundOffIncrement = rawInc;
      }
      _billType = raw['billType'] == Bill.typeB2b ? Bill.typeB2b : Bill.typeB2c;
      _partyId = (raw['partyId'] as num?)?.toInt();
      _paymentStatus =
          {
            Bill.statusPaid,
            Bill.statusPartial,
            Bill.statusUnpaid,
          }.contains(raw['settlement'])
          ? raw['settlement'] as String
          : raw.containsKey('settlement')
          ? null
          : _paymentStatus;
      _paymentMethod = normalizeCheckoutPaymentMethod(raw['method']);
      _showPaymentDetails =
          _cashReceivedController.text.isNotEmpty ||
          _transactionIdController.text.isNotEmpty ||
          _paymentMethod != 'cash';
      _allowUnassignedCredit = raw['consent'] == true;
      if (raw['billDate'] is String) {
        final parsed = DateTime.tryParse(raw['billDate'] as String);
        if (parsed != null && widget.canBackdate) {
          _billDate = parsed;
        }
      }
    }
    final pending = widget.initialState['pending'];
    if (pending is Map) {
      _attemptDraft = _BillDraft.fromMap(
        Map<String, dynamic>.from(pending['draft'] as Map),
      );
      _frozen = true;
    }
    for (final controller in _rawControllers.values) {
      controller.addListener(_rawChanged);
    }
    _lastRaw = jsonEncode(_raw());
    if (!_frozen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _lastRaw = null;
        _rawChanged();
      });
    }
  }

  Map<String, TextEditingController> get _rawControllers => {
    'name': _customerController,
    'phone': _phoneController,
    'gstin': _gstinController,
    'legal': _legalNameController,
    'trade': _tradeNameController,
    'address': _addressController,
    'state': _stateCodeController,
    'discount': _discountController,
    'partial': _paidAmountController,
    'cash': _cashReceivedController,
    'reference': _transactionIdController,
    'notes': _notesController,
  };
  String? _lastRaw;
  String? _draftError;

  /// Why the last save or review was refused. Shown inside the sheet: a
  /// snackbar would sit behind this full-screen sheet.
  String? _checkoutError;
  bool _persisting = false;
  int _rawWrites = 0;
  Map<String, dynamic> _raw() => {
    for (final entry in _rawControllers.entries) entry.key: entry.value.text,
    'discountMode': _discountMode,
    'taxMode': _taxMode,
    'roundOffMode': _roundOffMode,
    'roundOffIncrement': _roundOffIncrement,
    'billType': _billType,
    'billDate': _billDate?.toIso8601String(),
    'settlement': _paymentStatus,
    'method': _paymentMethod,
    'consent': _allowUnassignedCredit,
    'partyId': _partyId,
  };
  void _rawChanged() {
    if (_frozen) return;
    final raw = _raw();
    final encoded = jsonEncode(raw);
    if (_lastRaw == encoded) return;
    _lastRaw = encoded;
    _rawWrites++;
    _persisting = true;
    widget
        .onRawChanged(raw)
        .then(
          (_) {
            if (!mounted) return;
            setState(() {
              _rawWrites--;
              _persisting = _rawWrites > 0;
              _draftError = null;
            });
          },
          onError: (Object error) {
            if (!mounted) return;
            setState(() {
              _rawWrites--;
              _persisting = _rawWrites > 0;
              _draftError = 'Could not keep checkout entries: $error';
            });
          },
        );
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _rawChanged();
  }

  @override
  void dispose() {
    for (final controller in _rawControllers.values) {
      controller.removeListener(_rawChanged);
    }
    _customerController.dispose();
    _phoneController.dispose();
    _gstinController.dispose();
    _legalNameController.dispose();
    _tradeNameController.dispose();
    _addressController.dispose();
    _stateCodeController.dispose();
    _discountController.dispose();
    _paidAmountController.dispose();
    _cashReceivedController.dispose();
    _transactionIdController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _checkoutPhone() {
    final digits = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty || digits == '91' ? null : digits;
  }

  Future<void> _pickBillDate() async {
    if (_frozen || !widget.canBackdate) return;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _billDate != null
        ? DateTime(_billDate!.year, _billDate!.month, _billDate!.day)
        : today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(today) ? today : initial,
      firstDate: DateTime(2000, 1, 1),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    final pickedDay = DateTime(picked.year, picked.month, picked.day);
    if (pickedDay.isAfter(today)) {
      _showCheckoutError('Bill date cannot be in the future.');
      return;
    }
    setState(() {
      _billDate = pickedDay == today
          ? null
          : DateTime(pickedDay.year, pickedDay.month, pickedDay.day, 12, 0);
    });
  }

  String _billDateLabel() {
    final date = _billDate;
    if (date == null || DateUtils.isSameDay(date, DateTime.now())) {
      return context.l10n.billToday;
    }
    return DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(date);
  }

  Future<void> _submit(double total, {bool startNew = false}) async {
    if (_saving || _reviewRequired || _draftError != null) return;
    setState(() => _checkoutError = null);
    if (!_frozen && _billDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final chosenDay = DateTime(
        _billDate!.year,
        _billDate!.month,
        _billDate!.day,
      );
      if (chosenDay.isAfter(today)) {
        _showCheckoutError('Bill date cannot be in the future.');
        return;
      }
      if (chosenDay.isBefore(today) && !widget.canBackdate) {
        _showCheckoutError('Only a shop owner or admin can backdate bills.');
        return;
      }
    }
    if (!_frozen &&
        _discountMode == Bill.discountModeAmount &&
        _discountValue > widget.maxFixedDiscount + 1e-6) {
      _showCheckoutError('Discount cannot exceed subtotal.');
      return;
    }
    if (!_frozen && _billType == Bill.typeB2b && !_validateB2bFields()) return;
    try {
      if (_attemptDraft == null) {
        final phone = _checkoutPhone();
        if (phone != null && (phone.length < 10 || phone.length > 12)) {
          throw const FormatException('Enter a valid customer phone number.');
        }
        final paise = checkoutPaidPaise(
          settlement: _paymentStatus,
          partialText: _paidAmountController.text,
          totalPaise: decimalScaledInteger(total.toStringAsFixed(2), scale: 2),
          hasCustomer: _hasCustomer,
          allowUnassignedCredit: _allowUnassignedCredit,
        );
        final paidAmount = paise.toDouble() / 100;
        final normalizedMethod = _paymentStatus == Bill.statusUnpaid
            ? 'cash'
            : _paymentMethod;
        final trimmedReference = _transactionIdController.text.trim();
        final effectiveDiscountValue = _discountMode == Bill.discountModePercent
            ? _discountValue.clamp(0, 100).toDouble()
            : _discountValue;
        _attemptDraft = _BillDraft(
          partyId: _partyId,
          customerName: _customerController.text,
          customerPhone: _checkoutPhone(),
          billType: _billType,
          customerGstin: _gstinController.text,
          customerGstLegalName: _legalNameController.text,
          customerGstTradeName: _tradeNameController.text,
          customerAddress: _addressController.text,
          placeOfSupplyStateCode: _stateCodeController.text.trim().isEmpty
              ? _gstinController.text.trim()
              : _stateCodeController.text,
          discountPercent: _discountMode == Bill.discountModePercent
              ? effectiveDiscountValue
              : 0,
          discountMode: _discountMode,
          discountValue: effectiveDiscountValue,
          taxMode: _taxMode,
          roundOffMode: _roundOffMode,
          roundOffIncrement: _roundOffIncrement,
          paidAmount: paidAmount,
          paymentMethod: normalizedMethod,
          transactionReference:
              (_paymentStatus == Bill.statusUnpaid ||
                  normalizedMethod == 'cash' ||
                  trimmedReference.isEmpty)
              ? null
              : trimmedReference,
          billDate: _billDate,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      }
      FocusManager.instance.primaryFocus?.unfocus();
      setState(() {
        _saving = true;
        _frozen = true;
      });
      final saved = await widget.onSave(_attemptDraft!);
      if (!mounted) return;
      Navigator.pop(context, (
        draft: _attemptDraft!,
        id: saved.id,
        totals: saved.totals,
        invoiceOptions: _invoiceOptions,
        startNew: startNew,
      ));
    } catch (error) {
      if (!mounted) return;
      if (error is CheckoutReviewChanged) {
        _frozen = false;
        _reviewRequired = true;
      }
      _showCheckoutError(
        error
            .toString()
            .replaceFirst('FormatException: ', '')
            .replaceFirst('Bad state: ', ''),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openInvoiceOptions() async {
    final saved = await DatabaseHelper.instance.getBillSettings();
    if (!mounted) return;
    final result = await showInvoiceOptionsSheet(
      context,
      saved: saved,
      current: _invoiceOptions,
    );
    if (!mounted || result == null) return;
    setState(() => _invoiceOptions = result.options);
  }

  bool _validateB2bFields() {
    final customerName = _customerController.text.trim();
    final gstin = _gstinController.text.trim().toUpperCase();
    final address = _addressController.text.trim();
    final stateCode = _stateCodeController.text.trim();
    if (customerName.isEmpty) {
      _showCheckoutError('Customer name is required for B2B bills');
      return false;
    }
    if (!_isValidGstin(gstin)) {
      _showCheckoutError('Enter a valid 15-character customer GSTIN');
      return false;
    }
    if (address.isEmpty) {
      _showCheckoutError('Business address is required for B2B bills');
      return false;
    }
    if (stateCode.isNotEmpty && !RegExp(r'^\d{2}$').hasMatch(stateCode)) {
      _showCheckoutError('Place of supply state code must be 2 digits');
      return false;
    }
    return true;
  }

  bool _isValidGstin(String value) {
    return RegExp(
      r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
    ).hasMatch(value);
  }

  void _showCheckoutError(String message) {
    setState(() => _checkoutError = message);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final discountExceedsSubtotal =
        _discountMode == Bill.discountModeAmount &&
        _discountValue > widget.maxFixedDiscount + 1e-6;
    final previewDiscountValue = _discountMode == Bill.discountModePercent
        ? _discountValue.clamp(0, 100).toDouble()
        : _discountValue.clamp(0, widget.maxFixedDiscount).toDouble();
    final totals = widget.totalsFor(
      discountMode: _discountMode,
      discountValue: previewDiscountValue,
      taxMode: _taxMode,
      roundOffMode: _roundOffMode,
      roundOffIncrement: _roundOffIncrement,
      placeOfSupplyStateCode: _stateCodeController.text,
      customerGstin: _gstinController.text,
    );
    final discount = totals.discountAmount;
    final total = totals.grandTotal;
    final totalPaise = decimalScaledInteger(total.toStringAsFixed(2), scale: 2);
    final changePaise =
        _paymentStatus == Bill.statusPaid && _paymentMethod == 'cash'
        ? checkoutChangePaise(
            cashText: _cashReceivedController.text,
            totalPaise: totalPaise,
          )
        : null;
    final parsedPaid = _paymentStatus == Bill.statusPaid
        ? total
        : _paymentStatus == Bill.statusPartial
        ? (double.tryParse(_paidAmountController.text) ?? 0)
        : 0.0;
    final paidAmount = parsedPaid.clamp(0, total).toDouble();
    final l10n = context.l10n;
    final roundOffRule = switch (_roundOffMode) {
      Bill.roundOffUp => l10n.bsRoundUp,
      Bill.roundOffDown => l10n.bsRoundDown,
      Bill.roundOffNearest => l10n.bsRoundNearest,
      _ => l10n.bsRoundNone,
    };
    final itemLines = widget.items;
    final canSave =
        !_saving && !_reviewRequired && !_persisting && _draftError == null;

    return PopScope(
      canPop: !_frozen && !_persisting && _draftError == null,
      onPopInvokedWithResult: (_, _) =>
          FocusManager.instance.primaryFocus?.unfocus(),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: FractionallySizedBox(
          heightFactor: 0.94,
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.createBillInvoice,
                          style: AppText.title,
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('checkout-close'),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: _frozen || _persisting || _draftError != null
                            ? null
                            : () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        IgnorePointer(
                          ignoring: _frozen,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _customerController.text.trim().isEmpty
                                          ? l10n.walkInCash
                                          : _customerController.text.trim(),
                                      key: const ValueKey(
                                        'checkout-party-summary',
                                      ),
                                      style: AppText.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (_partyId != null ||
                                      _customerController.text
                                          .trim()
                                          .isNotEmpty)
                                    TextButton(
                                      key: const ValueKey(
                                        'checkout-edit-party-details',
                                      ),
                                      onPressed: () => setState(
                                        () => _showPartyDetails =
                                            !_showPartyDetails,
                                      ),
                                      child: Text(l10n.billEditDetails),
                                    ),
                                ],
                              ),
                              if (itemLines.length > 3)
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: TextButton.icon(
                                    onPressed: () => setState(
                                      () => _showLines = !_showLines,
                                    ),
                                    icon: Icon(
                                      _showLines
                                          ? Icons.expand_less
                                          : Icons.expand_more,
                                    ),
                                    label: Text(
                                      l10n.billCheckoutItems(itemLines.length),
                                    ),
                                  ),
                                ),
                              if (itemLines.length <= 3 || _showLines)
                                for (final line in itemLines)
                                  _BillSummaryRow(
                                    label:
                                        '${line.productName} × ${_formatQuantityInput(line.quantity)}',
                                    value: rupees(line.subtotal),
                                  ),
                              _BillSummaryRow(
                                label: l10n.subtotal,
                                value: rupees(totals.subtotal),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              if (_showPartyDetails) ...[
                                SegmentedButton<String>(
                                  segments: const [
                                    ButtonSegment(
                                      value: Bill.typeB2c,
                                      icon: Icon(Icons.person_outline_rounded),
                                      label: Text('B2C'),
                                    ),
                                    ButtonSegment(
                                      value: Bill.typeB2b,
                                      icon: Icon(Icons.business_outlined),
                                      label: Text('B2B'),
                                    ),
                                  ],
                                  selected: {_billType},
                                  onSelectionChanged: (value) =>
                                      setState(() => _billType = value.first),
                                ),
                                if (_billType == Bill.typeB2b) ...[
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    controller: _gstinController,
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    decoration: InputDecoration(
                                      labelText: context.l10n.customerGstin,
                                      prefixIcon: Icon(Icons.badge_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    controller: _legalNameController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                      labelText: context.l10n.legalName,
                                      prefixIcon: Icon(
                                        Icons.business_center_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    controller: _tradeNameController,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    decoration: InputDecoration(
                                      labelText: context.l10n.tradeNameOpt,
                                      prefixIcon: Icon(
                                        Icons.storefront_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    controller: _addressController,
                                    minLines: 2,
                                    maxLines: 3,
                                    textCapitalization:
                                        TextCapitalization.sentences,
                                    decoration: InputDecoration(
                                      labelText: context.l10n.businessAddress,
                                      prefixIcon: Icon(
                                        Icons.location_on_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    controller: _stateCodeController,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(2),
                                    ],
                                    decoration: InputDecoration(
                                      labelText: context.l10n.placeOfSupplyCode,
                                      prefixIcon: Icon(Icons.map_outlined),
                                    ),
                                  ),
                                ],
                              ],
                              if (_showNotes) ...[
                                const SizedBox(height: AppSpacing.sm),
                                TextField(
                                  readOnly: _frozen,
                                  key: const ValueKey('checkout-notes'),
                                  controller: _notesController,
                                  maxLength: 500,
                                  minLines: 1,
                                  maxLines: 3,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                    labelText: l10n.billNotesOptional,
                                    prefixIcon: const Icon(
                                      Icons.notes_outlined,
                                    ),
                                  ),
                                ),
                              ],
                              if (_showDiscount) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        readOnly: _frozen,
                                        key: const ValueKey(
                                          'checkout-discount',
                                        ),
                                        controller: _discountController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: [
                                          TextInputFormatter.withFunction((
                                            oldValue,
                                            newValue,
                                          ) {
                                            final isValid = RegExp(
                                              r'^\d*\.?\d{0,2}$',
                                            ).hasMatch(newValue.text);
                                            return isValid
                                                ? newValue
                                                : oldValue;
                                          }),
                                        ],
                                        decoration: InputDecoration(
                                          labelText:
                                              _discountMode ==
                                                  Bill.discountModePercent
                                              ? context.l10n.discountPercent
                                              : 'Discount (₹)',
                                          prefixText:
                                              _discountMode ==
                                                  Bill.discountModeAmount
                                              ? '₹ '
                                              : null,
                                          suffixText:
                                              _discountMode ==
                                                  Bill.discountModePercent
                                              ? '%'
                                              : null,
                                          errorText: discountExceedsSubtotal
                                              ? 'Cannot exceed subtotal'
                                              : null,
                                        ),
                                        onChanged: (value) {
                                          setState(() {
                                            _discountValue =
                                                double.tryParse(value) ?? 0;
                                            _allowUnassignedCredit = false;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SegmentedButton<String>(
                                      key: const ValueKey(
                                        'checkout-discount-mode',
                                      ),
                                      showSelectedIcon: false,
                                      segments: const [
                                        ButtonSegment(
                                          value: Bill.discountModePercent,
                                          label: Text('%'),
                                        ),
                                        ButtonSegment(
                                          value: Bill.discountModeAmount,
                                          label: Text('₹'),
                                        ),
                                      ],
                                      selected: {_discountMode},
                                      onSelectionChanged: _frozen
                                          ? null
                                          : (value) => setState(() {
                                              _discountMode = value.first;
                                              _allowUnassignedCredit = false;
                                            }),
                                    ),
                                  ],
                                ),
                              ],
                              if (_showMore) ...[
                                const SizedBox(height: AppSpacing.sm),
                                SizedBox(
                                  width: double.infinity,
                                  child: SegmentedButton<String>(
                                    key: const ValueKey('checkout-tax-mode'),
                                    showSelectedIcon: false,
                                    segments: [
                                      ButtonSegment(
                                        value: Bill.taxModeInclusive,
                                        label: Text(l10n.bsTaxInclusive),
                                      ),
                                      ButtonSegment(
                                        value: Bill.taxModeExclusive,
                                        label: Text(l10n.bsTaxExclusive),
                                      ),
                                    ],
                                    selected: {_taxMode},
                                    onSelectionChanged: _frozen
                                        ? null
                                        : (value) => setState(() {
                                            _taxMode = value.first;
                                            _allowUnassignedCredit = false;
                                          }),
                                  ),
                                ),
                              ],
                              if (_showRoundOff) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
                                    key: const ValueKey(
                                      'checkout-round-off-mode',
                                    ),
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      for (final entry in [
                                        (Bill.roundOffNone, l10n.bsRoundNone),
                                        (
                                          Bill.roundOffNearest,
                                          l10n.bsRoundNearest,
                                        ),
                                        (Bill.roundOffUp, l10n.bsRoundUp),
                                        (Bill.roundOffDown, l10n.bsRoundDown),
                                      ])
                                        ChoiceChip(
                                          key: ValueKey(
                                            'checkout-round-off-mode-${entry.$1}',
                                          ),
                                          label: Text(entry.$2),
                                          selected: _roundOffMode == entry.$1,
                                          onSelected: _frozen
                                              ? null
                                              : (_) => setState(() {
                                                  _roundOffMode = entry.$1;
                                                  _allowUnassignedCredit =
                                                      false;
                                                }),
                                        ),
                                    ],
                                  ),
                                ),
                                if (_roundOffMode != Bill.roundOffNone) ...[
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      key: const ValueKey(
                                        'checkout-round-off-increment',
                                      ),
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        for (final inc
                                            in Bill.roundOffIncrements)
                                          ChoiceChip(
                                            key: ValueKey(
                                              'checkout-round-off-increment-${inc.toStringAsFixed(2)}',
                                            ),
                                            label: Text(
                                              inc == 0.5
                                                  ? '₹0.50'
                                                  : '₹${inc.toStringAsFixed(0)}',
                                            ),
                                            selected:
                                                (_roundOffIncrement - inc)
                                                    .abs() <
                                                1e-6,
                                            onSelected: _frozen
                                                ? null
                                                : (_) => setState(() {
                                                    _roundOffIncrement = inc;
                                                    _allowUnassignedCredit =
                                                        false;
                                                  }),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                              Wrap(
                                spacing: AppSpacing.sm,
                                children: [
                                  _checkoutLink(
                                    'checkout-expand-discount',
                                    l10n.billFeeDiscount,
                                    _showDiscount,
                                    () => setState(
                                      () => _showDiscount = !_showDiscount,
                                    ),
                                  ),
                                  _checkoutLink(
                                    'checkout-expand-round-off',
                                    l10n.billShiftedDefaultRoundOff(
                                      _roundOffMode == Bill.roundOffNone
                                          ? roundOffRule
                                          : '$roundOffRule ${rupees(_roundOffIncrement)}',
                                    ),
                                    _showRoundOff,
                                    () => setState(
                                      () => _showRoundOff = !_showRoundOff,
                                    ),
                                  ),
                                  _checkoutLink(
                                    'checkout-expand-notes',
                                    l10n.billNotes,
                                    _showNotes,
                                    () => setState(
                                      () => _showNotes = !_showNotes,
                                    ),
                                  ),
                                  _checkoutLink(
                                    'checkout-bill-date',
                                    '${l10n.billDateLabel} · ${_billDateLabel()}',
                                    false,
                                    widget.canBackdate ? _pickBillDate : null,
                                  ),
                                  _checkoutLink(
                                    'checkout-expand-more',
                                    l10n.billItemMore,
                                    _showMore,
                                    () =>
                                        setState(() => _showMore = !_showMore),
                                  ),
                                  _checkoutLink(
                                    'checkout-invoice-options',
                                    _invoiceOptions == null
                                        ? l10n.ioButton
                                        : invoiceOptionsSummary(
                                            context,
                                            _invoiceOptions!,
                                          ),
                                    false,
                                    _openInvoiceOptions,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              SegmentedButton<String>(
                                segments: [
                                  ButtonSegment(
                                    value: Bill.statusPaid,
                                    label: Text(l10n.billPaidInFull),
                                  ),
                                  ButtonSegment(
                                    value: Bill.statusPartial,
                                    label: Text(l10n.partial),
                                  ),
                                  ButtonSegment(
                                    value: Bill.statusUnpaid,
                                    label: Text(l10n.unpaid),
                                  ),
                                ],
                                emptySelectionAllowed: _paymentStatus == null,
                                selected: {?_paymentStatus},
                                style:
                                    _paymentStatus == null &&
                                        _checkoutError != null
                                    ? SegmentedButton.styleFrom(
                                        side: const BorderSide(
                                          color: AppColors.error,
                                        ),
                                      )
                                    : null,
                                onSelectionChanged: (value) => setState(() {
                                  _paymentStatus = value.firstOrNull;
                                  _checkoutError = null;
                                  _allowUnassignedCredit = false;
                                  if (_paymentStatus == Bill.statusPaid) {
                                    _setCheckoutControllerText(
                                      _paidAmountController,
                                      total.toStringAsFixed(2),
                                    );
                                  } else if (_paymentStatus ==
                                      Bill.statusUnpaid) {
                                    _setCheckoutControllerText(
                                      _paidAmountController,
                                      '',
                                    );
                                  }
                                }),
                              ),
                              if (_paymentStatus == Bill.statusPartial) ...[
                                const SizedBox(height: 12),
                                TextField(
                                  readOnly: _frozen,
                                  key: const ValueKey(
                                    'checkout-partial-amount',
                                  ),
                                  controller: _paidAmountController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    labelText: context.l10n.amountReceived,
                                    prefixText: '₹ ',
                                  ),
                                  onChanged: (_) => setState(
                                    () => _allowUnassignedCredit = false,
                                  ),
                                ),
                              ],
                              if (_paymentStatus != null &&
                                  _paymentStatus != Bill.statusUnpaid) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final method
                                          in checkoutPaymentMethods)
                                        if (_showPaymentDetails ||
                                            const {
                                              'cash',
                                              'upi',
                                              'card',
                                            }.contains(method))
                                          ChoiceChip(
                                            key: ValueKey(
                                              'checkout-method-$method',
                                            ),
                                            label: Text(_methodLabel(method)),
                                            selected: _paymentMethod == method,
                                            onSelected: _frozen
                                                ? null
                                                : (_) => setState(() {
                                                    _paymentMethod = method;
                                                    if (method != 'cash') {
                                                      _showPaymentDetails =
                                                          true;
                                                    }
                                                    _allowUnassignedCredit =
                                                        false;
                                                  }),
                                          ),
                                    ],
                                  ),
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: _checkoutLink(
                                    'checkout-payment-details',
                                    l10n.billPaymentDetails,
                                    _showPaymentDetails,
                                    () => setState(
                                      () => _showPaymentDetails =
                                          !_showPaymentDetails,
                                    ),
                                  ),
                                ),
                                if (_showPaymentDetails &&
                                    _paymentStatus == Bill.statusPaid &&
                                    _paymentMethod == 'cash') ...[
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    key: const ValueKey(
                                      'checkout-cash-received',
                                    ),
                                    controller: _cashReceivedController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: [
                                      TextInputFormatter.withFunction((
                                        oldValue,
                                        newValue,
                                      ) {
                                        final isValid = RegExp(
                                          r'^\d*\.?\d{0,2}$',
                                        ).hasMatch(newValue.text);
                                        return isValid ? newValue : oldValue;
                                      }),
                                    ],
                                    onChanged: (_) => setState(() {}),
                                    decoration: InputDecoration(
                                      labelText: l10n.billCashReceived,
                                      hintText: l10n.optional,
                                      prefixText: '₹ ',
                                    ),
                                  ),
                                  if (changePaise != null &&
                                      changePaise > BigInt.zero) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.softBgOf(context),
                                        borderRadius: AppRadius.smRadius,
                                        border: Border.all(
                                          color: AppColors.borderOf(context),
                                        ),
                                      ),
                                      child: Text(
                                        'Change to return ${rupeesFromPaise(changePaise)}',
                                        key: const ValueKey(
                                          'checkout-change-due',
                                        ),
                                        style: AppText.subtitle.copyWith(
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                                if (_showPaymentDetails &&
                                    _paymentMethod != 'cash') ...[
                                  const SizedBox(height: 12),
                                  TextField(
                                    readOnly: _frozen,
                                    key: const ValueKey('checkout-reference'),
                                    controller: _transactionIdController,
                                    maxLength: 100,
                                    onChanged: (_) => setState(
                                      () => _allowUnassignedCredit = false,
                                    ),
                                    textCapitalization:
                                        TextCapitalization.characters,
                                    decoration: InputDecoration(
                                      labelText: l10n.txnIdOptional,
                                      prefixIcon: const Icon(
                                        Icons.receipt_long_outlined,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      'Storely records the payment method and reference on the invoice; it does not collect the payment itself.',
                                      style: AppText.caption,
                                    ),
                                  ),
                                ],
                              ],
                              if (discount > 0)
                                _BillSummaryRow(
                                  label: l10n.billFeeDiscount,
                                  value: '- ${rupees(discount)}',
                                ),
                              if (totals.gstAmount > 0)
                                _BillSummaryRow(
                                  label: l10n.billGstTaxPreview,
                                  value: rupees(totals.gstAmount),
                                ),
                              if (totals.cessAmount > 0)
                                _BillSummaryRow(
                                  valueKey: const ValueKey('checkout-cess'),
                                  label: 'Cess',
                                  value: rupees(totals.cessAmount),
                                ),
                              if (totals.roundOffAmount != 0)
                                _BillSummaryRow(
                                  label: l10n.roundOff,
                                  value: rupees(totals.roundOffAmount),
                                ),
                              if (_paymentStatus == Bill.statusPartial &&
                                  paidAmount > 0)
                                _BillSummaryRow(
                                  label: l10n.balance,
                                  value: rupees(total - paidAmount),
                                ),
                              if ((_paymentStatus == Bill.statusPartial ||
                                      _paymentStatus == Bill.statusUnpaid) &&
                                  !_hasCustomer)
                                CheckboxListTile(
                                  key: const ValueKey(
                                    'checkout-unassigned-consent',
                                  ),
                                  title: const Text(
                                    'Keep this balance unassigned',
                                  ),
                                  subtitle: const Text(
                                    'Pick a saved customer or add a phone number to put this balance on their account. Unassigned balances can be collected from the invoice.',
                                  ),
                                  value: _allowUnassignedCredit,
                                  onChanged: (value) => setState(
                                    () =>
                                        _allowUnassignedCredit = value ?? false,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        if (_draftError != null) ...[
                          Text(_draftError!),
                          TextButton(
                            onPressed: () {
                              _lastRaw = null;
                              _rawChanged();
                            },
                            child: const Text('Retry keeping checkout entries'),
                          ),
                        ],
                        if (_reviewRequired)
                          TextButton(
                            key: const ValueKey('checkout-review-latest'),
                            onPressed: _saving
                                ? null
                                : () async {
                                    setState(() => _saving = true);
                                    try {
                                      await widget.onReview();
                                      if (!mounted) return;
                                      setState(() {
                                        _reviewRequired = false;
                                        _attemptDraft = null;
                                        _paymentStatus = null;
                                        _allowUnassignedCredit = false;
                                        _paidAmountController.clear();
                                      });
                                    } catch (error) {
                                      if (mounted) {
                                        _showCheckoutError(error.toString());
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _saving = false);
                                      }
                                    }
                                  },
                            child: const Text(
                              'Review latest settings and total',
                            ),
                          ),
                        if (_frozen)
                          const Text(
                            'Checkout details are kept. Retry this same save to recover its result.',
                          ),
                        if (_checkoutError case final message?)
                          _CheckoutError(message: message),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BillSummaryRow(
                        valueKey: const ValueKey('checkout-grand-total'),
                        label: l10n.grandTotal,
                        value: rupees(total),
                        isTotal: true,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              key: const ValueKey('checkout-save-new'),
                              onPressed: canSave
                                  ? () => _submit(total, startNew: true)
                                  : null,
                              child: Text(
                                l10n.saveAndNewBill,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: FilledButton(
                              key: const ValueKey('checkout-save'),
                              onPressed: canSave ? () => _submit(total) : null,
                              child: Text(
                                l10n.generateBill,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _checkoutLink(
    String key,
    String label,
    bool open,
    VoidCallback? action,
  ) {
    return TextButton.icon(
      key: ValueKey(key),
      onPressed: action,
      icon: Icon(open ? Icons.remove : Icons.add, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        minimumSize: const Size(0, 38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }

  String _methodLabel(String method) {
    final l10n = context.l10n;
    return switch (method) {
      'upi' => l10n.billPaymentUpi,
      'card' => l10n.billPaymentCard,
      'bank' => l10n.billPaymentBank,
      'online' => l10n.billPaymentOnline,
      _ => l10n.billPaymentCash,
    };
  }
}

String _formatCheckoutCustomerPhoneInput(String? phone) {
  if (phone == null) return '';
  final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length == 12 && digits.startsWith('91')) {
    return '+91 ${digits.substring(2)}';
  }
  if (digits.length == 10) return '+91 $digits';
  return phone;
}

void _setCheckoutControllerText(
  TextEditingController controller,
  String value,
) {
  controller.value = TextEditingValue(
    text: value,
    selection: TextSelection.collapsed(offset: value.length),
  );
}
