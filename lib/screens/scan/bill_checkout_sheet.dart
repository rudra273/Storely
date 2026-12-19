part of '../scan_screen.dart';

class _CheckoutError extends StatelessWidget {
  final String message;

  const _CheckoutError({required this.message});

  @override
  Widget build(BuildContext context) {
    final danger = AppColors.dangerOf(context);
    return Container(
      key: const ValueKey('checkout-error'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: AppColors.isDark(context) ? 0.2 : 0.08),
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: danger.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: danger, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppText.subheadline.copyWith(color: danger),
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
    String? placeOfSupplyStateCode,
    String? customerGstin,
  })
  totalsFor;
  final String defaultTaxMode;
  final double maxFixedDiscount;
  final bool canBackdate;
  final String? invoiceNumber;
  final Bill? initialBill;
  final Future<void> Function() onReview;
  final Future<({int id, BillTotals totals})> Function(_BillDraft) onSave;

  /// Leaves the bill form to add or change items in the picker.
  final VoidCallback? onAddItems;

  const _BillCheckoutSheet({
    required this.items,
    required this.initialState,
    required this.onRawChanged,
    required this.onSave,
    required this.onReview,
    required this.totalsFor,
    required this.defaultTaxMode,
    required this.maxFixedDiscount,
    this.canBackdate = true,
    this.invoiceNumber,
    this.initialBill,
    this.onAddItems,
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
  var _billType = Bill.typeB2c;
  DateTime? _billDate;
  String? _paymentStatus = Bill.statusPaid;
  bool _showLines = false;
  bool _showPartyDetails = false;
  bool _showPaymentDetails = false;
  bool _allowUnassignedCredit = false;

  /// The payment status was picked by hand, not defaulted from the party.
  bool _settlementChosen = false;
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
      final named =
          _partyId != null || _customerController.text.trim().isNotEmpty;
      _settlementChosen = raw['settlementChosen'] == true;
      if (bill == null && !_settlementChosen) {
        // Default to paid in full so counter sales are not accidentally saved
        // on credit; credit/partial stays one tap away in the Payment card.
        _paymentStatus = Bill.statusPaid;
      } else if (bill == null && _paymentStatus == null && !named) {
        // Cleared because the items changed. Paid in full always matches the
        // new total, so a walk-in bill needs no fresh choice; a customer's
        // bill does, so a part payment is never carried over silently.
        _paymentStatus = Bill.statusPaid;
      }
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
    } else if (widget.initialState.isNotEmpty) {
      // Flat metadata format published by the web client's draft handoff.
      final flat = widget.initialState;
      final customer = flat['customer'] is Map
          ? flat['customer'] as Map
          : flat;
      String? str(Object? v) =>
          v is String ? v : (v is num ? v.toString() : null);
      void fill(TextEditingController c, Object? v) {
        final s = str(v);
        if (s != null && s.isNotEmpty) c.text = s;
      }

      fill(_customerController, customer['customer_name'] ?? customer['name']);
      final phone = str(customer['customer_phone'] ?? customer['phone']);
      if (phone != null && phone.isNotEmpty) {
        _phoneController.text = _formatCheckoutCustomerPhoneInput(phone);
      }
      fill(_gstinController, customer['customer_gstin'] ?? customer['gstin']);
      fill(_legalNameController, customer['customer_gst_legal_name']);
      fill(_tradeNameController, customer['customer_gst_trade_name']);
      fill(
        _addressController,
        customer['customer_address'] ?? customer['address'],
      );
      fill(
        _stateCodeController,
        customer['place_of_supply_state_code'] ?? customer['state'],
      );
      final disc = str(flat['discount'] ?? flat['discount_value']);
      if (disc != null && disc.isNotEmpty && disc != '0') {
        _discountController.text = disc;
      }
      _discountMode =
          (flat['discountMode'] ?? flat['discount_mode']) ==
              Bill.discountModeAmount
          ? Bill.discountModeAmount
          : Bill.discountModePercent;
      _discountValue = double.tryParse(_discountController.text) ?? 0;
      final tm = flat['taxMode'] ?? flat['tax_mode'];
      if (tm == Bill.taxModeInclusive || tm == Bill.taxModeExclusive) {
        _taxMode = tm as String;
      }
      _billType = (flat['billType'] ?? flat['bill_type']) == Bill.typeB2b
          ? Bill.typeB2b
          : Bill.typeB2c;
      fill(_notesController, flat['notes']);
      final bd = str(flat['billDate'] ?? flat['bill_date']);
      if (bd != null && bd.isNotEmpty) {
        final parsed = DateTime.tryParse(bd);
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
    'billType': _billType,
    'billDate': _billDate?.toIso8601String(),
    'settlement': _paymentStatus,
    'settlementChosen': _settlementChosen,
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
    final itemLines = widget.items;
    final canSave =
        !_saving && !_reviewRequired && !_persisting && _draftError == null;
    final customerName = _customerController.text.trim();
    final isNamedCustomer = _partyId != null || customerName.isNotEmpty;
    final displayCustomer = customerName.isEmpty
        ? l10n.walkInCash
        : customerName;
    final phoneDisplay = _checkoutPhone();
    final gstinDisplay = _gstinController.text.trim();
    final partyMeta = [
      if (phoneDisplay != null) _formatCheckoutCustomerPhoneInput(phoneDisplay),
      if (gstinDisplay.isNotEmpty) gstinDisplay,
    ].join(' · ');
    final invoiceLabel =
        (widget.invoiceNumber != null && widget.invoiceNumber!.isNotEmpty)
        ? widget.invoiceNumber!
        : l10n.bsInvoiceNumber;
    final paymentHint = switch (_paymentStatus) {
      Bill.statusPartial => (l10n.billPartCredit, AppColors.warningOf(context)),
      Bill.statusUnpaid => (l10n.billOnCredit, AppColors.dangerOf(context)),
      _ => null,
    };

    return PopScope(
      canPop: !_frozen && !_persisting && _draftError == null,
      onPopInvokedWithResult: (_, _) =>
          FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: AppColors.backgroundOf(context),
        appBar: AppBar(
          backgroundColor: AppColors.surfaceOf(context),
          foregroundColor: AppColors.labelOf(context),
          systemOverlayStyle: AppColors.isDark(context)
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          titleTextStyle: AppText.title.copyWith(
            color: AppColors.labelOf(context),
          ),
          leading: IconButton(
            key: const ValueKey('checkout-close'),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: _frozen || _persisting || _draftError != null
                ? null
                : () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
          title: Text(
            l10n.billReviewPayment,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IgnorePointer(
                ignoring: _frozen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── Card 1: Invoice # + Date + Customer ──
                    AppCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius: AppRadius.lgRadius,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.xs,
                                AppSpacing.sm,
                                AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softFillOf(context),
                                border: Border(
                                  bottom: BorderSide(
                                    color: AppColors.cardBorderOf(context),
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.receipt_long_outlined,
                                    size: 16,
                                    color: AppColors.secondaryLabelOf(context),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Text(
                                      invoiceLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.footnote.copyWith(
                                        color: AppColors.secondaryLabelOf(
                                          context,
                                        ),
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: AppText.tabular,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  _CheckoutDatePill(
                                    key: const ValueKey('checkout-bill-date'),
                                    label: _billDateLabel(),
                                    onTap: widget.canBackdate && !_frozen
                                        ? _pickBillDate
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      _CheckoutPartyAvatar(
                                        name: customerName,
                                        walkIn: !isNamedCustomer,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    displayCustomer,
                                                    key: const ValueKey(
                                                      'checkout-party-summary',
                                                    ),
                                                    style: AppText.subtitle
                                                        .copyWith(
                                                          color:
                                                              AppColors.labelOf(
                                                                context,
                                                              ),
                                                        ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (_billType ==
                                                    Bill.typeB2b) ...[
                                                  const SizedBox(
                                                    width: AppSpacing.xs,
                                                  ),
                                                  Container(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 6,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: AppColors.accentOf(
                                                        context,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      'B2B',
                                                      style: AppText.caption
                                                          .copyWith(
                                                            color:
                                                                AppColors.onAccentOf(
                                                                  context,
                                                                ),
                                                            fontWeight:
                                                                FontWeight.w700,
                                                          ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            if (partyMeta.isNotEmpty)
                                              Text(
                                                partyMeta,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppText.footnote.copyWith(
                                                  color:
                                                      AppColors.secondaryLabelOf(
                                                        context,
                                                      ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      if (isNamedCustomer) ...[
                                        const SizedBox(width: AppSpacing.xs),
                                        OutlinedButton(
                                          key: const ValueKey(
                                            'checkout-edit-party-details',
                                          ),
                                          onPressed: () => setState(
                                            () => _showPartyDetails =
                                                !_showPartyDetails,
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: AppSpacing.md,
                                            ),
                                            minimumSize: const Size(0, 40),
                                          ),
                                          child: Text(
                                            _showPartyDetails
                                                ? l10n.done
                                                : l10n.billEdit,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (_showPartyDetails) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    Divider(
                                      height: 1,
                                      color: AppColors.cardBorderOf(context),
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                    SegmentedButton<String>(
                                      segments: const [
                                        ButtonSegment(
                                          value: Bill.typeB2c,
                                          icon: Icon(
                                            Icons.person_outline_rounded,
                                          ),
                                          label: Text('B2C'),
                                        ),
                                        ButtonSegment(
                                          value: Bill.typeB2b,
                                          icon: Icon(Icons.business_outlined),
                                          label: Text('B2B'),
                                        ),
                                      ],
                                      selected: {_billType},
                                      onSelectionChanged: (value) => setState(
                                        () => _billType = value.first,
                                      ),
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
                                          prefixIcon: const Icon(
                                            Icons.badge_outlined,
                                          ),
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
                                          prefixIcon: const Icon(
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
                                          prefixIcon: const Icon(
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
                                          labelText:
                                              context.l10n.businessAddress,
                                          prefixIcon: const Icon(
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
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                          LengthLimitingTextInputFormatter(2),
                                        ],
                                        decoration: InputDecoration(
                                          labelText:
                                              context.l10n.placeOfSupplyCode,
                                          prefixIcon: const Icon(
                                            Icons.map_outlined,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Card 2: Items, Totals Breakdown & Bill Options ──
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n
                                      .billCheckoutItems(itemLines.length)
                                      .toUpperCase(),
                                  style: AppText.caption.copyWith(
                                    color: AppColors.secondaryLabelOf(context),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              if (widget.onAddItems case final onAddItems?)
                                TextButton.icon(
                                  key: const ValueKey('checkout-edit-items'),
                                  onPressed: _frozen || _persisting
                                      ? null
                                      : onAddItems,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: Text(l10n.addItems),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                ),
                            ],
                          ),
                          for (final line
                              in itemLines.length <= 5 || _showLines
                                  ? itemLines
                                  : itemLines.take(4))
                            _CheckoutLineRow(line: line),
                          if (itemLines.length > 5)
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton.icon(
                                onPressed: () =>
                                    setState(() => _showLines = !_showLines),
                                icon: Icon(
                                  _showLines
                                      ? Icons.expand_less
                                      : Icons.expand_more,
                                ),
                                label: Text(
                                  _showLines
                                      ? l10n.billCheckoutItems(itemLines.length)
                                      : '+${itemLines.length - 4} · ${l10n.billCheckoutItems(itemLines.length)}',
                                ),
                              ),
                            ),
                          const SizedBox(height: AppSpacing.xs),
                          Divider(
                            height: 1,
                            color: AppColors.cardBorderOf(context),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          _BillSummaryRow(
                            label: l10n.subtotal,
                            value: rupees(totals.subtotal),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.billFeeDiscount,
                                            style: AppText.subheadline.copyWith(
                                              color: AppColors.secondaryLabelOf(
                                                context,
                                              ),
                                            ),
                                          ),
                                          if (discount > 0 &&
                                              !discountExceedsSubtotal)
                                            Text(
                                              '- ${rupees(discount)}',
                                              style: AppText.caption.copyWith(
                                                color: AppColors.successOf(
                                                  context,
                                                ),
                                                fontWeight: FontWeight.w600,
                                                fontFeatures: AppText.tabular,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    SizedBox(
                                      width: 96,
                                      child: TextField(
                                        readOnly: _frozen,
                                        key: const ValueKey(
                                          'checkout-discount',
                                        ),
                                        controller: _discountController,
                                        textAlign: TextAlign.end,
                                        style: AppText.subheadline.copyWith(
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: AppText.tabular,
                                        ),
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
                                          hintText: '0',
                                          isDense: true,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: AppSpacing.sm,
                                                vertical: 10,
                                              ),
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
                                          enabledBorder: discountExceedsSubtotal
                                              ? OutlineInputBorder(
                                                  borderRadius:
                                                      AppRadius.smRadius,
                                                  borderSide: BorderSide(
                                                    color: AppColors.dangerOf(
                                                      context,
                                                    ),
                                                  ),
                                                )
                                              : null,
                                          focusedBorder: discountExceedsSubtotal
                                              ? OutlineInputBorder(
                                                  borderRadius:
                                                      AppRadius.smRadius,
                                                  borderSide: BorderSide(
                                                    color: AppColors.dangerOf(
                                                      context,
                                                    ),
                                                    width: 1.5,
                                                  ),
                                                )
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
                                    const SizedBox(width: AppSpacing.xs),
                                    SegmentedButton<String>(
                                      key: const ValueKey(
                                        'checkout-discount-mode',
                                      ),
                                      showSelectedIcon: false,
                                      style: SegmentedButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        minimumSize: const Size(0, 42),
                                        tapTargetSize:
                                            MaterialTapTargetSize.padded,
                                      ),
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
                                if (discountExceedsSubtotal)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.xs,
                                    ),
                                    child: Text(
                                      'Cannot exceed subtotal',
                                      textAlign: TextAlign.end,
                                      style: AppText.caption.copyWith(
                                        color: AppColors.dangerOf(context),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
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
                          const SizedBox(height: AppSpacing.xs),
                          Divider(
                            height: 1,
                            color: AppColors.cardBorderOf(context),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          // ── Inline Tax mode selector ──
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.billPriceMode,
                                    style: AppText.subheadline.copyWith(
                                      color: AppColors.secondaryLabelOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                PopupMenuButton<String>(
                                  key: const ValueKey('checkout-tax-mode'),
                                  enabled: !_frozen,
                                  initialValue: _taxMode,
                                  position: PopupMenuPosition.under,
                                  tooltip: l10n.billPriceMode,
                                  onSelected: (value) => setState(() {
                                    _taxMode = value;
                                    _allowUnassignedCredit = false;
                                  }),
                                  itemBuilder: (menuContext) => [
                                    PopupMenuItem<String>(
                                      key: const ValueKey(
                                        'checkout-tax-mode-inclusive',
                                      ),
                                      value: Bill.taxModeInclusive,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(l10n.bsTaxInclusive),
                                          ),
                                          if (_taxMode == Bill.taxModeInclusive)
                                            Icon(
                                              Icons.check_rounded,
                                              size: 18,
                                              color: AppColors.labelOf(
                                                menuContext,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuItem<String>(
                                      key: const ValueKey(
                                        'checkout-tax-mode-exclusive',
                                      ),
                                      value: Bill.taxModeExclusive,
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(l10n.bsTaxExclusive),
                                          ),
                                          if (_taxMode == Bill.taxModeExclusive)
                                            Icon(
                                              Icons.check_rounded,
                                              size: 18,
                                              color: AppColors.labelOf(
                                                menuContext,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 40,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: AppSpacing.sm,
                                      vertical: AppSpacing.xs,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.softFillOf(context),
                                      borderRadius: AppRadius.smRadius,
                                      border: Border.all(
                                        color: AppColors.cardBorderOf(context),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          _taxMode == Bill.taxModeInclusive
                                              ? l10n.bsTaxInclusive
                                              : l10n.bsTaxExclusive,
                                          style: AppText.footnote.copyWith(
                                            color: AppColors.labelOf(context),
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 18,
                                          color: AppColors.secondaryLabelOf(
                                            context,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // ── Invoice options (opens bottom sheet) ──
                          InkWell(
                            key: const ValueKey('checkout-invoice-options'),
                            borderRadius: AppRadius.smRadius,
                            onTap: _frozen ? null : _openInvoiceOptions,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 48),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.print_outlined,
                                    size: 18,
                                    color: AppColors.secondaryLabelOf(context),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    l10n.ioButton,
                                    style: AppText.subheadline.copyWith(
                                      color: AppColors.secondaryLabelOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      _invoiceOptions == null
                                          ? 'Default'
                                          : invoiceOptionsSummary(
                                              context,
                                              _invoiceOptions!,
                                            ),
                                      textAlign: TextAlign.end,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.footnote.copyWith(
                                        color: _invoiceOptions == null
                                            ? AppColors.secondaryLabelOf(
                                                context,
                                              )
                                            : AppColors.labelOf(context),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: AppColors.secondaryLabelOf(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Card 3: Payment ──
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.billPaymentSection.toUpperCase(),
                                  style: AppText.caption.copyWith(
                                    color: AppColors.secondaryLabelOf(context),
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              if (paymentHint case (
                                final statusLabel,
                                final statusColor,
                              ))
                                Text(
                                  statusLabel,
                                  style: AppText.footnote.copyWith(
                                    color: statusColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: Bill.statusPaid,
                                label: Text(l10n.paid),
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
                                _paymentStatus == null && _checkoutError != null
                                ? SegmentedButton.styleFrom(
                                    side: BorderSide(
                                      color: AppColors.dangerOf(context),
                                    ),
                                  )
                                : null,
                            onSelectionChanged: (value) => setState(() {
                              _settlementChosen = true;
                              _paymentStatus = value.firstOrNull;
                              _checkoutError = null;
                              _allowUnassignedCredit = false;
                              if (_paymentStatus == Bill.statusPaid) {
                                _setCheckoutControllerText(
                                  _paidAmountController,
                                  total.toStringAsFixed(2),
                                );
                              } else if (_paymentStatus == Bill.statusUnpaid) {
                                _setCheckoutControllerText(
                                  _paidAmountController,
                                  '',
                                );
                              }
                            }),
                          ),
                          if (_paymentStatus == Bill.statusPartial) ...[
                            const SizedBox(height: AppSpacing.md),
                            TextField(
                              readOnly: _frozen,
                              key: const ValueKey('checkout-partial-amount'),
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
                            if (paidAmount > 0) ...[
                              const SizedBox(height: AppSpacing.xs),
                              _BillSummaryRow(
                                label: l10n.balance,
                                value: rupees(total - paidAmount),
                                valueColor: AppColors.dangerOf(context),
                              ),
                            ],
                          ],
                          if (_paymentStatus == Bill.statusUnpaid &&
                              _hasCustomer) ...[
                            const SizedBox(height: AppSpacing.md),
                            Container(
                              key: const ValueKey('checkout-credit-notice'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warningOf(context).withValues(
                                  alpha: AppColors.isDark(context)
                                      ? 0.18
                                      : 0.12,
                                ),
                                borderRadius: AppRadius.smRadius,
                                border: Border.all(
                                  color: AppColors.warningOf(
                                    context,
                                  ).withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: AppColors.warningOf(context),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      l10n.billCreditNotice(
                                        rupees(total),
                                        displayCustomer,
                                      ),
                                      style: AppText.footnote.copyWith(
                                        color: AppColors.labelOf(context),
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_paymentStatus != null &&
                              _paymentStatus != Bill.statusUnpaid) ...[
                            const SizedBox(height: AppSpacing.md),
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final method in checkoutPaymentMethods)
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
                                                  _showPaymentDetails = true;
                                                }
                                                _allowUnassignedCredit = false;
                                              }),
                                      ),
                                ],
                              ),
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton.icon(
                                key: const ValueKey('checkout-payment-details'),
                                onPressed: () => setState(
                                  () => _showPaymentDetails =
                                      !_showPaymentDetails,
                                ),
                                icon: Icon(
                                  _showPaymentDetails
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 18,
                                ),
                                label: Text(l10n.billPaymentDetails),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                  minimumSize: const Size(0, 48),
                                ),
                              ),
                            ),
                            if (_showPaymentDetails &&
                                _paymentStatus == Bill.statusPaid &&
                                _paymentMethod == 'cash') ...[
                              const SizedBox(height: AppSpacing.xs),
                              TextField(
                                readOnly: _frozen,
                                key: const ValueKey('checkout-cash-received'),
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
                                    color: AppColors.softFillOf(context),
                                    borderRadius: AppRadius.smRadius,
                                    border: Border.all(
                                      color: AppColors.cardBorderOf(context),
                                    ),
                                  ),
                                  child: Text(
                                    'Change to return ${rupeesFromPaise(changePaise)}',
                                    key: const ValueKey('checkout-change-due'),
                                    style: AppText.subtitle.copyWith(
                                      color: AppColors.successOf(context),
                                      fontFeatures: AppText.tabular,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                            if (_showPaymentDetails &&
                                _paymentMethod != 'cash') ...[
                              const SizedBox(height: AppSpacing.xs),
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
                          if ((_paymentStatus == Bill.statusPartial ||
                                  _paymentStatus == Bill.statusUnpaid) &&
                              !_hasCustomer)
                            Material(
                              type: MaterialType.transparency,
                              child: CheckboxListTile(
                                key: const ValueKey(
                                  'checkout-unassigned-consent',
                                ),
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Keep this balance unassigned',
                                ),
                                subtitle: const Text(
                                  'Pick a saved customer or add a phone number to put this balance on their account. Unassigned balances can be collected from the invoice.',
                                ),
                                value: _allowUnassignedCredit,
                                onChanged: (value) => setState(
                                  () => _allowUnassignedCredit = value ?? false,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // ── Card 4: Notes (optional, moved below payment) ──
                    AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.billNotes.toUpperCase(),
                            style: AppText.caption.copyWith(
                              color: AppColors.secondaryLabelOf(context),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextField(
                            readOnly: _frozen,
                            key: const ValueKey('checkout-notes'),
                            controller: _notesController,
                            maxLength: 500,
                            minLines: 3,
                            maxLines: 5,
                            textAlignVertical: TextAlignVertical.top,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(
                              hintText: l10n.billNotesOptional,
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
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
                  child: const Text('Review latest settings and total'),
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
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surfaceOf(context),
            border: Border(
              top: BorderSide(color: AppColors.cardBorderOf(context)),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
          ),
        ),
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

/// A bill line on the checkout page: name, quantity × rate, line total.
class _CheckoutLineRow extends StatelessWidget {
  final BillItem line;

  const _CheckoutLineRow({required this.line});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body,
                ),
                Text(
                  '${line.quantityLabel} × ${rupees(line.sellingPriceSnapshot)}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          Text(rupees(line.subtotal), style: AppText.body),
        ],
      ),
    );
  }
}

/// Tappable date pill inside the top invoice-meta strip.
class _CheckoutDatePill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _CheckoutDatePill({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceOf(context),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.smRadius,
        side: BorderSide(color: AppColors.cardBorderOf(context)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: AppColors.secondaryLabelOf(context),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppText.footnote.copyWith(
                    color: AppColors.labelOf(context),
                    fontWeight: FontWeight.w600,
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

/// Compact 40 dp customer badge inside the Review & Payment header card.
class _CheckoutPartyAvatar extends StatelessWidget {
  final String name;
  final bool walkIn;

  const _CheckoutPartyAvatar({required this.name, required this.walkIn});

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final parts = trimmed.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final initials = parts.isEmpty
        ? '?'
        : parts
              .take(2)
              .map((p) => String.fromCharCode(p.runes.first).toUpperCase())
              .join();
    return Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: walkIn
            ? AppColors.fillOf(context)
            : AppColors.avatarTintOf(context, trimmed),
        borderRadius: BorderRadius.circular(12),
      ),
      child: walkIn
          ? Icon(
              Icons.storefront_outlined,
              size: 20,
              color: AppColors.secondaryLabelOf(context),
            )
          : Text(
              initials,
              textScaler: TextScaler.noScaling,
              style: AppText.callout.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.isDark(context)
                    ? AppColors.labelOf(context)
                    : AppColors.ink900,
              ),
            ),
    );
  }
}
