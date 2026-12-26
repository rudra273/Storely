import '../l10n/l10n.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/app_theme.dart';
import '../utils/test_keys.dart';
import '../config/features.dart';
import '../db/database_helper.dart';
import '../services/app_settings_service.dart';
import '../services/app_log.dart';
import '../services/ai/ai_messages.dart';
import '../services/ai/biller.dart';
import '../services/ai/biller_live.dart';
import '../services/ai/biller_memory.dart';
import '../services/ai/biller_timing.dart';
import '../services/ai/item_match.dart';
import '../services/ai/party_match.dart';
import '../services/api/api_client.dart';
import 'ai/ai_notice.dart';
import 'ai/billing_languages.dart';
import 'ai/item_picker.dart';
import 'ai/avatar_sheet.dart';
import 'ai/biller_avatar.dart';
import 'ai/billing_manual.dart';
import '../services/cloud_service.dart';
import '../models/bill.dart';
import '../models/checkout_settlement.dart';
import '../models/invoice_options.dart';
import '../utils/decimal_text.dart';
import 'package:uuid/uuid.dart';
import '../models/bill_totals.dart';
import '../models/party.dart';
import '../models/pricing.dart';
import '../models/held_bill.dart';
import '../models/product.dart';
import '../models/sale_quantity.dart';
import '../utils/money.dart';
import '../utils/checkout_code.dart';

import 'billing/bill_ready_page.dart';
import 'billing/invoice_options_sheet.dart';
import 'products_screen.dart' show BillingSettingsScreen;
import 'job_gate.dart';
import '../models/shop_job.dart';

part 'scan/manual_product_widgets.dart';
part 'scan/quick_bill_item_sheet.dart';
part 'scan/bill_summary_widgets.dart';
part 'scan/bill_draft.dart';
part 'scan/bill_checkout_sheet.dart';
part 'scan/quantity_input.dart';
part 'scan/party_bar.dart';
part 'scan/item_picker.dart';
part 'scan/biller.dart';

enum BillingEntryMode { scan, manual }

class ScanScreen extends StatefulWidget {
  /// Whether the item picker starts with the camera (Scan) or the search
  /// list; null uses the shop's last choice.
  final BillingEntryMode? initialMode;
  final Bill? duplicateFromBill;

  /// Items of a chat answer to put on the open bill.
  final AiDraft? aiDraft;
  final bool startVoice;
  final bool focusSearchOnOpen;

  const ScanScreen({
    super.key,
    this.initialMode,
    this.duplicateFromBill,
    this.aiDraft,
    this.startVoice = false,
    this.focusSearchOnOpen = false,
  });
  @override
  State<ScanScreen> createState() =>
      // Without the job nothing of a bill may start: no draft, camera or mic.
      // ignore: no_logic_in_create_state
      canDo(ShopJob.billing) ? _ScanScreenState() : _NoBillingState();
}

/// New Bill for a staff member who may not make bills.
class _NoBillingState extends State<ScanScreen> {
  @override
  Widget build(BuildContext context) =>
      AskOwnerPage(title: context.l10n.createBill);
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver {
  static const _scanCooldown = Duration(seconds: 1);
  static const _invalidScanCooldown = Duration(seconds: 2);
  // The scanner reports a code ~every 250ms while it stays in frame. The same
  // code only counts again once it has been out of view for this long, so a
  // product held under the camera is added once, not once per cooldown.
  static const _sameCodeHoldWindow = Duration(milliseconds: 1500);

  /// What voice added to this bill. Kept with the draft, mic on or off.
  late final _bridge = _BillerBridge(this);
  late final _voice = BillerItems(
    _bridge,
    memory: BillerMemory(() async => (await _checkoutScope).shopId),
  );
  BillerLive? _live;
  Future<void>? _liveRun;
  String? _voiceActor;
  bool _startingVoice = false;

  /// The merchant went on, and the last spoken items are still coming.
  bool _awaitingVoice = false;

  /// What the bubble beside the mic says, for a few seconds.
  _Pop? _pop;
  Timer? _popTimer;

  void _refresh([VoidCallback? change]) {
    if (mounted) setState(change ?? () {});
  }

  /// This bill is over or moved away; the next one starts without voice items.
  void _forgetVoice() {
    _voice.load(null);
    _savedVoice = '{}';
    _saidParty = null;
    _settledParty = null;
    _popTimer?.cancel();
    _pop = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _live?.abort();
    }
  }

  final _productSearchCtrl = TextEditingController();

  /// The bill total typed on an empty bill (an amount-only sale).
  final _amountCtrl = TextEditingController();
  final _amountFieldKey = GlobalKey<_AmountFieldState>();
  final List<BillItem> _items = [];
  late final Future<CheckoutScope> _checkoutScope;
  CheckoutCart? _checkoutCart;
  Map<String, dynamic> _checkoutState = const {};
  Future<void> _checkoutWrites = Future<void>.value();

  final _cartProducts = <int, Product>{};
  int _productSearchRevision = 0;
  bool _productSearchFailed = false;
  String? _invoiceNumber;
  int _invoicePreviewRevision = 0;

  bool get _canAddCustomLines =>
      DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true;

  DateTime? get _billDate =>
      DateTime.tryParse(_partyFields['billDate']?.toString() ?? '');

  /// The picked customer's own item prices (product id → price), when
  /// party-wise prices are on in Item Settings, and whose they are.
  Map<int, double> _partyPrices = const {};
  int? _partyPricesFor;

  int? get _partyId => (_partyFields['partyId'] as num?)?.toInt();

  /// [_partyPrices] if they still belong to the bill's party: a finished
  /// bill or a changed party never carries them over.
  Map<int, double> get _currentPartyPrices =>
      _partyPricesFor != null && _partyPricesFor == _partyId
      ? _partyPrices
      : const {};
  List<Product> _filteredProducts = [];

  /// Every shop item, shown by the picker before anything is typed.
  List<Product>? _allProducts;
  double _lowStockThreshold = 5;

  /// The full-screen "Add items" picker is showing instead of the bill.
  late bool _pickerOpen;
  late BillingEntryMode _entryMode;
  bool _isProcessing = false;
  bool _isSavingBill = false;
  bool _isOpeningBillSheet = false;
  bool _isSendingHandoff = false;
  bool _isLoadingProducts = false;
  bool _showAddedStatus = false;
  bool _duplicateConsumed = false;
  late bool _lastCanAddCustomLines;
  bool _canUseCloudHandoff =
      CloudService.instance.state.value.canUseDraftHandoff;
  int _cloudHandoffCount = 0;
  String? _lastScanned;
  DateTime? _lastScannedSeenAt;

  Bill? get _effectiveDuplicateFromBill =>
      _duplicateConsumed ? null : widget.duplicateFromBill;

  double get _subtotal => _items.fold(0, (sum, i) => sum + i.subtotal);
  int get _itemCount =>
      _items.fold<double>(0, (sum, i) => sum + i.quantity).round();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _voice.addListener(_refresh);
    if (storelyAiEnabled) unawaited(BillerAvatar.load());
    _checkoutScope = DatabaseHelper.instance.captureCheckoutScope();
    _lastCanAddCustomLines = _canAddCustomLines;
    _entryMode = widget.duplicateFromBill != null
        ? BillingEntryMode.manual
        : widget.initialMode ??
              (AppSettingsService.instance.billingSearchFirst
                  ? BillingEntryMode.manual
                  : BillingEntryMode.scan);
    // Billing always opens on the bill page; items are added in the picker.
    _pickerOpen = false;
    if (widget.duplicateFromBill != null) {
      _items.addAll(widget.duplicateFromBill!.items.map(_copyItemForNewBill));
      _draftReady = true;
    } else {
      _restoreDraft();
    }
    _productSearchCtrl.addListener(_applyProductSearch);
    CloudService.instance.state.addListener(_onCloudStateChanged);
    unawaited(_refreshCartProducts());
    unawaited(_refreshInvoiceNumber());
    _loadHeldCount();
    if (_canUseCloudHandoff) {
      unawaited(_loadCloudHandoffCount());
    }
  }

  void _onCloudStateChanged() {
    if (_voiceActor != CloudService.instance.accountApi?.user?.id) {
      _live?.abort();
    }
    final enabled = CloudService.instance.state.value.canUseDraftHandoff;
    final handoffChanged = enabled != _canUseCloudHandoff;
    final canAddCustomLines = _canAddCustomLines;
    if (!mounted ||
        (!handoffChanged && canAddCustomLines == _lastCanAddCustomLines)) {
      return;
    }
    setState(() {
      _lastCanAddCustomLines = canAddCustomLines;
      _canUseCloudHandoff = enabled;
      if (!enabled) _cloudHandoffCount = 0;
    });
    if (enabled && handoffChanged) unawaited(_loadCloudHandoffCount());
  }

  ScaffoldMessengerState? _messenger;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    // Billing snackbars (e.g. "Restored your unsaved bill") belong to this
    // screen; the app-wide messenger would otherwise keep showing them.
    final messenger = _messenger;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (messenger?.mounted ?? false) messenger!.removeCurrentSnackBar();
    });
    WidgetsBinding.instance.removeObserver(this);
    _popTimer?.cancel();
    _live?.abort();
    _draftTimer?.cancel();
    _scanCooldownTimer?.cancel();
    if (_draftReady) _saveDraftNow();
    _voice.dispose();
    _productSearchCtrl.removeListener(_applyProductSearch);
    CloudService.instance.state.removeListener(_onCloudStateChanged);
    _productSearchCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  // ── Auto-saved cart and held bills ──
  //
  // Every rebuild checks whether the cart changed and, if so, saves it
  // (debounced) so an app kill or a call mid-bill never loses the cart.

  Timer? _draftTimer;
  Timer? _scanCooldownTimer;
  bool _draftReady = false;

  /// A saved bill is being loaded; it may fill the page in a moment.
  bool _restoringDraft = false;
  String _savedDraft = HeldBill.encodeItems(const []);
  String _savedVoice = '{}';
  int _heldCount = 0;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    if (!_draftReady) return;
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 400), _saveDraftNow);
  }

  Future<void>? _draftWrite;
  Object? _lastDraftError;

  Future<void> _saveDraftNow() async {
    final pending = _draftWrite;
    if (pending != null) await pending;
    final write = _writeDraftNow();
    _draftWrite = write;
    try {
      await write;
    } finally {
      if (identical(_draftWrite, write)) _draftWrite = null;
    }
    await _commitPendingParty();
  }

  // ── Customer / party bar ──
  //
  // The party is kept in the checkout raw fields (the same durable draft the
  // checkout sheet edits), so held carts, restores and checkout review see it.
  // A party picked before the cart has a durable row waits in [_pendingParty]
  // and is written as soon as the cart is saved.

  Map<String, dynamic>? _pendingParty;

  Map<String, dynamic> get _partyFields {
    final raw = _checkoutState['raw'];
    final original = _effectiveDuplicateFromBill;
    return {
      if (raw is! Map && original != null) ...{
        'partyId': original.customerId,
        'name': original.customerName,
        'phone': original.customerPhone,
        'gstin': original.customerGstin,
        'legal': original.customerGstLegalName,
        'trade': original.customerGstTradeName,
        'address': original.customerAddressSnapshot,
        'state': original.placeOfSupplyStateCode,
        'billType': original.billType,
      },
      if (raw is Map) ...Map<String, dynamic>.from(raw),
      ...?_pendingParty,
    };
  }

  Map<String, dynamic> _stateWithParty(Map<String, dynamic> fields) {
    final raw = _checkoutState['raw'];
    return {
      ..._checkoutState,
      'version': 1,
      'raw': {...(raw is Map ? Map<String, dynamic>.from(raw) : {}), ...fields},
    };
  }

  Future<void> _commitPendingParty() async {
    final fields = _pendingParty;
    if (fields == null ||
        _checkoutCart == null ||
        _checkoutState['pending'] != null) {
      return;
    }
    try {
      await _persistCheckoutState(_stateWithParty(fields));
      if (identical(_pendingParty, fields)) _pendingParty = null;
    } catch (error, stack) {
      AppLog.error('Save bill party', error, stack);
    }
  }

  Future<List<PartySummary>> _checkoutCustomers(String query) => DatabaseHelper
      .instance
      .getPartySummaries(type: PartyType.customer, search: query, limit: 30);

  /// A name spoken for this bill that still needs a tap, or can be undone.
  _SaidParty? _saidParty;

  /// The spoken name the merchant has already decided on: its party is on the
  /// bill, or was taken back.
  String? _settledParty;
  bool _creatingParty = false;

  /// Saves a new party called [name]. Staff may not, so for them the name
  /// goes on this bill only, as before.
  Future<Map<String, dynamic>> _newPartyFields(String name) async {
    if (!_canAddCustomLines) return {..._walkInPartyFields(), 'name': name};
    final party = await DatabaseHelper.instance.saveParty(Party(name: name));
    return _customerPartyFields(PartySummary(party: party, balance: 0));
  }

  /// Puts a party chosen by touch on the bill, with its prices.
  Future<void> _setParty(Map<String, dynamic> fields) async {
    final previousPrices = _currentPartyPrices;
    setState(() {
      _pendingParty = {...?_pendingParty, ...fields};
      _saidParty = null;
      _settledParty = null;
    });
    await _commitPendingParty();
    if (!mounted) return;
    setState(() {});
    await _applyPartyPrices(previousPrices);
  }

  Future<void> _pickParty({String search = ''}) async {
    if (_pendingCheckoutBlocksEdit()) return;
    final fields = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PartyPickerSheet(
        searchCustomers: _checkoutCustomers,
        currentName: _partyFields['name']?.toString() ?? '',
        createParty: _newPartyFields,
        canSave: _canAddCustomLines,
        initialSearch: search,
      ),
    );
    if (fields == null || !mounted) return;
    if (_pendingCheckoutBlocksEdit()) return;
    await _setParty(fields);
  }

  Future<Map<int, double>> _loadPartyPrices() async {
    final partyId = _partyId;
    if (partyId == null) return const {};
    final db = DatabaseHelper.instance;
    if (!(await db.getItemSettings()).partyWisePrice) return const {};
    return db.getPartyPriceMap(partyId);
  }

  /// Switches cart lines to the picked customer's prices, and lines that
  /// had the previous customer's price back to the normal price.
  Future<void> _applyPartyPrices(Map<int, double> previous) async {
    final partyId = _partyId;
    final next = await _loadPartyPrices();
    if (!mounted) return;
    _partyPrices = next;
    _partyPricesFor = partyId;
    var changed = 0;
    for (var i = 0; i < _items.length; i++) {
      final line = _items[i];
      final id = line.productId;
      if (id == null || previous[id] == next[id]) continue;
      final product = _cartProducts[id];
      if (product == null) continue;
      final repriced = await _lineFor(product);
      if (!mounted) return;
      repriced
        ..quantity = line.quantity
        ..draftQuantityInput = line.draftQuantityInput
        ..unit = line.unit
        ..discountMode = line.discountMode
        ..discountValue = line.discountValue
        ..taxMode = line.taxMode;
      _items[i] = repriced;
      changed++;
    }
    if (changed == 0) return;
    setState(() {});
    _showCheckoutSnackBar(
      next.isEmpty
          ? 'Normal prices restored for $changed item${changed == 1 ? '' : 's'}.'
          : "Customer's prices applied to $changed item${changed == 1 ? '' : 's'}.",
    );
    await _saveDraftNow();
  }

  /// A cart line for [product], at the picked customer's price if any.
  Future<BillItem> _lineFor(Product product) =>
      DatabaseHelper.instance.buildBillItemForProduct(
        product,
        partyPrice: _currentPartyPrices[product.id],
      );

  Future<void> _writeDraftNow() async {
    final encoded = HeldBill.encodeItems(_items);
    final voice = _voiceState;
    if (encoded == _savedDraft && voice == _savedVoice) return;
    final previous = _savedDraft, previousVoice = _savedVoice;
    _savedDraft = encoded;
    _savedVoice = voice;
    try {
      _checkoutCart = await DatabaseHelper.instance.saveCartDraft(
        HeldBill.decodeItems(encoded),
        expectedScope: await _checkoutScope,
        expectedCart: _checkoutCart,
        biller: jsonDecode(voice) as Map<String, dynamic>,
      );
      if (_checkoutCart == null && _checkoutState.isNotEmpty) {
        // Emptying the cart drops its durable checkout row; keep the chosen
        // party for the next item instead of silently reverting to walk-in.
        final raw = _checkoutState['raw'];
        if (raw is Map &&
            (raw['name']?.toString().trim().isNotEmpty ?? false)) {
          _pendingParty ??= {
            for (final key in _walkInPartyFields().keys)
              if (raw.containsKey(key)) key: raw[key],
          };
        }
        _checkoutState = const {};
      }
      _lastDraftError = null;
    } catch (error, stack) {
      _lastDraftError = error;
      if (_savedDraft == encoded) _savedDraft = previous;
      if (_savedVoice == voice) _savedVoice = previousVoice;
      AppLog.error('Save cart draft', error, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save your draft: ${friendlyError(error)}'),
        ),
      );
    }
  }

  Future<void> _flushCart() async {
    await _saveDraftNow();
    if (_lastDraftError != null) {
      throw StateError(
        'Could not keep the cart: ${friendlyError(_lastDraftError!)}',
      );
    }
    await _checkoutWrites;
  }

  void _showCheckoutSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  bool _pendingCheckoutBlocksEdit() {
    if (_checkoutState['pending'] == null) return false;
    _showCheckoutSnackBar(
      'Recover the pending checkout before changing, holding or discarding its cart.',
    );
    return true;
  }

  Future<void> _restoreDraft() async {
    _restoringDraft = true;
    try {
      final cart = await DatabaseHelper.instance.loadCheckoutCart(
        await _checkoutScope,
      );
      _checkoutCart = cart;
      _checkoutState = cart?.state ?? const {};
      final draft = cart?.cart.items ?? const <BillItem>[];
      final voice = await DatabaseHelper.instance.loadBillerDraft(
        await _checkoutScope,
      );
      if (!mounted) return;
      _voice.load(voice);
      _savedVoice = _voiceState;
      _savedDraft = HeldBill.encodeItems(draft);
      _draftReady = true;
      if (widget.startVoice || widget.aiDraft != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
          if (widget.aiDraft case final draft?) {
            unawaited(_openAiDraft(draft));
          } else {
            unawaited(_startBiller());
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
      if (_partyId case final partyId?) {
        unawaited(
          _loadPartyPrices().then((prices) {
            _partyPrices = prices;
            _partyPricesFor = partyId;
          }),
        );
      }
      if (draft.isEmpty || _items.isNotEmpty) return;
      // Do not mutate the saved revision used for the next compare-and-save.
      setState(() => _items.addAll(HeldBill.decodeItems(_savedDraft)));
      unawaited(_refreshCartProducts());
      unawaited(_refreshInvoiceNumber());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          // Keep checkout and the floating mic accessible on restored drafts.
          behavior: SnackBarBehavior.floating,
          margin: _aboveMic,
          content: Text(
            'Restored your unsaved bill (${draft.length} '
            'item${draft.length == 1 ? '' : 's'})',
          ),
          // An action keeps a snackbar up until tapped; close it by itself
          // and let it be swiped away.
          persist: false,
          duration: const Duration(seconds: 4),
          dismissDirection: DismissDirection.horizontal,
          action: SnackBarAction(
            label: context.l10n.discard,
            onPressed: () {
              if (mounted && !_pendingCheckoutBlocksEdit()) {
                _voice.clear();
                setState(() => _items.clear());
              }
            },
          ),
        ),
      );
    } catch (error) {
      _lastDraftError = error;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not restore checkout: ${friendlyError(error)}'),
        ),
      );
    } finally {
      // Nothing in the cart changed, so skip the auto-save in [setState].
      if (mounted) super.setState(() => _restoringDraft = false);
    }
  }

  Future<void> _persistCheckoutState(Map<String, dynamic> state) {
    final snapshot = jsonDecode(jsonEncode(state)) as Map<String, dynamic>;
    final identity = _checkoutCart?.cart.uuid;
    final previous = _checkoutWrites;
    final next = () async {
      await previous;
      final cart = _checkoutCart;
      if (cart == null || cart.cart.uuid != identity) {
        throw StateError('Checkout cart is no longer active.');
      }
      final updated = await DatabaseHelper.instance.writeCheckoutState(
        cart,
        snapshot,
      );
      _checkoutCart = updated;
      _checkoutState = snapshot;
    }();
    // Keep the sequencing chain usable after an observed failure; callers still receive it.
    _checkoutWrites = next.catchError((Object _) {});
    return next;
  }

  Future<void> _loadHeldCount() async {
    final held = await DatabaseHelper.instance.getHeldBills();
    if (mounted) setState(() => _heldCount = held.length);
  }

  Future<void> _loadCloudHandoffCount() async {
    if (!_canUseCloudHandoff) return;
    try {
      final list = await CloudService.instance.listDraftHandoffs();
      if (mounted) setState(() => _cloudHandoffCount = list.length);
    } on Object {
      // Offline or unavailable: keep local billing unaffected.
    }
  }

  Future<void> _sendDraftHandoff() async {
    if (_items.isEmpty || _isSendingHandoff || !_canUseCloudHandoff) return;
    if (_pendingCheckoutBlocksEdit()) return;
    // What voice left open stays on this phone, so it is settled first.
    if (!await _voiceSettled() || !mounted || _items.isEmpty) return;
    setState(() => _isSendingHandoff = true);
    try {
      await _flushCart();
      final items = List<BillItem>.of(_items);
      final first = items.first.productName;
      final label =
          '${DateFormat('hh:mm a').format(DateTime.now())} · $first'
          '${items.length > 1 ? ' +${items.length - 1}' : ''}';
      final serializedItems = [
        for (final item in items)
          {
            ...item.toMap(0),
            // Normalized aliases so web can read Android draft handoffs directly.
            'name': item.productName,
            'selling_price': item.sellingPriceSnapshot,
            if (item.gstPercentSnapshot != null)
              'gst_percent': item.gstPercentSnapshot,
            if (item.hsnCodeSnapshot != null) 'hsn_code': item.hsnCodeSnapshot,
            'cost': item.costSnapshot,
            'mrp_price': item.mrp,
            'item_type': item.itemTypeSnapshot,
            'tax_type': item.taxTypeSnapshot,
            if (item.cessPercentSnapshot > 0)
              'cess_percent': item.cessPercentSnapshot,
            if (item.draftQuantityInput != null)
              'draft_quantity_input': item.draftQuantityInput,
          },
      ];
      final metadata = Map<String, dynamic>.from(_checkoutState)
        ..remove('pending');
      final raw = metadata['raw'];
      if (raw is Map) {
        metadata.putIfAbsent(
          'customer',
          () => {
            'customer_name': raw['name'] ?? '',
            'customer_phone': raw['phone'] ?? '',
            'customer_gstin': raw['gstin'] ?? '',
            'customer_gst_legal_name': raw['legal'] ?? '',
            'customer_gst_trade_name': raw['trade'] ?? '',
            'customer_address': raw['address'] ?? '',
            'place_of_supply_state_code': raw['state'] ?? '',
          },
        );
        if (raw['billType'] != null) {
          metadata.putIfAbsent('billType', () => raw['billType']);
        }
        if (raw['discount'] != null) {
          metadata.putIfAbsent('discount', () => raw['discount']);
        }
        if (raw['discountMode'] != null) {
          metadata.putIfAbsent('discountMode', () => raw['discountMode']);
        }
        if (raw['taxMode'] != null) {
          metadata.putIfAbsent('taxMode', () => raw['taxMode']);
        }
        if (raw['billDate'] != null) {
          metadata.putIfAbsent('billDate', () => raw['billDate']);
        }
        if (raw['notes'] != null) {
          metadata.putIfAbsent('notes', () => raw['notes']);
        }
      }
      await CloudService.instance.publishDraftHandoff(
        items: serializedItems,
        label: label,
        metadata: metadata,
      );
      await DatabaseHelper.instance.saveCartDraft(
        const [],
        expectedScope: await _checkoutScope,
        expectedCart: _checkoutCart,
      );
      _forgetVoice();
      _checkoutCart = null;
      _checkoutState = const {};
      _pendingParty = null;
      _savedDraft = HeldBill.encodeItems(const []);
      if (!mounted) return;
      setState(() {
        _items.clear();
        _cloudHandoffCount++;
      });
      _showCheckoutSnackBar('Sent to another device: $label');
    } catch (error) {
      if (!mounted) return;
      _showCheckoutSnackBar(friendlyError(error));
    } finally {
      if (mounted) setState(() => _isSendingHandoff = false);
    }
  }

  Future<void> _hydrateClaimedHandoff(DraftHandoff claimed) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      await _flushCart();
      final scope = await _checkoutScope;
      if (_items.isNotEmpty && _checkoutCart != null) {
        final first = _items.first.productName;
        final parkLabel =
            '${DateFormat('hh:mm a').format(DateTime.now())} · $first'
            '${_items.length > 1 ? ' +${_items.length - 1}' : ''}';
        await DatabaseHelper.instance.parkCheckoutCart(
          _checkoutCart!,
          parkLabel,
        );
        _checkoutCart = null;
        _checkoutState = const {};
        _pendingParty = null;
      }
      _forgetVoice();
      final lines = claimed.toBillItems();
      final products = await DatabaseHelper.instance.getCheckoutCartProducts(
        scope,
        {for (final item in lines) ?item.productUuid},
      );
      final byUuid = {for (final product in products) product.uuid: product};
      for (final product in products) {
        if (product.id case final id?) _cartProducts[id] = product;
      }
      final hydratedItems = [
        for (final item in lines)
          if (item.productUuid != null && byUuid.containsKey(item.productUuid))
            BillItem.fromMap({
              ...item.toMap(0),
              'product_id': byUuid[item.productUuid]!.id,
            })..draftQuantityInput = item.draftQuantityInput
          else
            item,
      ];
      var nextCart = await DatabaseHelper.instance.saveCartDraft(
        hydratedItems,
        expectedScope: scope,
        expectedCart: _checkoutCart,
        biller: const {},
      );
      final sanitizedMetadata = Map<String, dynamic>.from(claimed.metadata)
        ..remove('pending');
      if (sanitizedMetadata.isNotEmpty && nextCart != null) {
        nextCart = await DatabaseHelper.instance.writeCheckoutState(
          nextCart,
          sanitizedMetadata,
        );
      }
      if (!mounted) return;
      _checkoutCart = nextCart;
      _checkoutState = nextCart?.state ?? sanitizedMetadata;
      _savedDraft = HeldBill.encodeItems(hydratedItems);
      setState(() {
        _items
          ..clear()
          ..addAll(hydratedItems);
      });
      await _loadHeldCount();
      await _loadCloudHandoffCount();
      if (!mounted) return;
      _showCheckoutSnackBar('Took over cart from ${claimed.sourceDeviceLabel}');
    } catch (error) {
      if (!mounted) return;
      _showCheckoutSnackBar(friendlyError(error));
    }
  }

  /// Parks the cart so the next customer can be billed.
  Future<void> _holdCart() async {
    if (_items.isEmpty) return;
    await _endVoice();
    if (!mounted || _items.isEmpty) return;
    final items = List<BillItem>.of(_items);
    final first = items.first.productName;
    final label =
        '${DateFormat('hh:mm a').format(DateTime.now())} · $first'
        '${items.length > 1 ? ' +${items.length - 1}' : ''}';
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      await _flushCart();
      final cart = _checkoutCart;
      if (cart == null) {
        throw StateError('The current cart is no longer available.');
      }
      await DatabaseHelper.instance.parkCheckoutCart(cart, label);
      _forgetVoice();
      _checkoutCart = null;
      _checkoutState = const {};
      _pendingParty = null;
      _savedDraft = HeldBill.encodeItems(const []);
      if (!mounted) return;
      setState(() {
        _items.clear();
        _heldCount++;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text('Held: $label')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    }
  }

  Future<void> _openBillingSettings() async {
    await _endVoice();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const BillingSettingsScreen()),
    );
    // Party-wise prices may have been switched on or off. A bill whose
    // checkout has started keeps its prices.
    if (!mounted || _partyId == null) return;
    if (_checkoutState['pending'] != null) return;
    await _applyPartyPrices(_currentPartyPrices);
  }

  Future<void> _openManual() async {
    await _endVoice();
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const BillingManualScreen()),
    );
  }

  Future<void> _openHeldBills() async {
    await _endVoice();
    // Without a line there is no bill to hold, so they would be lost.
    if (_items.isEmpty && !await _voiceSettled()) return;
    final held = await DatabaseHelper.instance.getHeldBills();
    if (!mounted) return;
    final selection = await showModalBottomSheet<_HeldSheetSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surfaceElevatedOf(context),
      builder: (_) => _HeldBillsSheet(
        held: held,
        onDelete: (bill) async {
          await DatabaseHelper.instance.deleteHeldBill(bill.id);
          await _loadHeldCount();
        },
        showCloudHandoffs: _canUseCloudHandoff,
        onLoadCloudHandoffs: _canUseCloudHandoff
            ? () async {
                final list = await CloudService.instance.listDraftHandoffs();
                if (mounted) setState(() => _cloudHandoffCount = list.length);
                return list;
              }
            : null,
        onClaimCloudHandoff: _canUseCloudHandoff
            ? (handoff) => CloudService.instance.claimDraftHandoff(handoff.uuid)
            : null,
        onDiscardCloudHandoff: _canUseCloudHandoff
            ? (handoff) async {
                await CloudService.instance.discardDraftHandoff(handoff.uuid);
                if (mounted && _cloudHandoffCount > 0) {
                  setState(() => _cloudHandoffCount--);
                }
              }
            : null,
      ),
    );
    if (selection == null || !mounted) return;
    if (selection is _ClaimedDraftHandoff) {
      await _hydrateClaimedHandoff(selection.handoff);
      return;
    }
    final chosen = (selection as _ResumeHeldBill).bill;
    // Swap: the cart being billed is held, so nothing is lost.
    if (_pendingCheckoutBlocksEdit()) return;
    CheckoutCart resumed;
    Map<String, dynamic>? voice;
    try {
      await _flushCart();
      final active = _checkoutCart;
      resumed = await DatabaseHelper.instance.resumeCheckoutCart(
        await _checkoutScope,
        chosen.id,
        active: active,
      );
      voice = await DatabaseHelper.instance.loadBillerDraft(
        await _checkoutScope,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
      return;
    }
    if (!mounted) return;
    _checkoutCart = resumed;
    _checkoutState = resumed.state;
    _savedDraft = HeldBill.encodeItems(resumed.cart.items);
    _voice.load(voice);
    _savedVoice = _voiceState;
    setState(() {
      _items.clear();
      _items.addAll(
        HeldBill.decodeItems(HeldBill.encodeItems(resumed.cart.items)),
      );
    });
    await _loadHeldCount();
    unawaited(_refreshCartProducts());
    unawaited(_refreshInvoiceNumber());
  }

  Future<void> _refreshCartProducts() async {
    try {
      final scope = await _checkoutScope;
      final products = await DatabaseHelper.instance.getCheckoutCartProducts(
        scope,
        {for (final item in _items) ?item.productId},
      );
      if (!mounted) return;
      for (final product in products) {
        if (product.id case final id?) _cartProducts[id] = product;
      }
    } catch (error, stack) {
      AppLog.error('Load checkout stock', error, stack);
    }
  }

  Future<void> _refreshInvoiceNumber() async {
    final revision = ++_invoicePreviewRevision;
    try {
      final number = await DatabaseHelper.instance.previewNextBillNumber(
        date: _billDate,
      );
      if (!mounted || revision != _invoicePreviewRevision) return;
      setState(() => _invoiceNumber = number);
    } catch (error, stack) {
      AppLog.error('Preview invoice number', error, stack);
      if (!mounted || revision != _invoicePreviewRevision) return;
      setState(() => _invoiceNumber = null);
    }
  }

  Future<void> _editBillDate() async {
    if (!_canAddCustomLines || _pendingCheckoutBlocksEdit()) return;
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _billDate ?? today,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(
      () => _pendingParty = {
        ...?_pendingParty,
        'billDate': picked.toIso8601String(),
      },
    );
    try {
      await _flushCart();
      if (mounted) await _refreshInvoiceNumber();
    } catch (error) {
      if (mounted) _showCheckoutSnackBar(friendlyError(error));
    }
  }

  void _applyProductSearch() => unawaited(_searchProducts());

  Future<void> _loadPickerProducts() async {
    final revision = ++_productSearchRevision;
    setState(() {
      _productSearchFailed = false;
      _isLoadingProducts = true;
    });
    try {
      final db = DatabaseHelper.instance;
      final products = await db.listCheckoutProducts(await _checkoutScope);
      final threshold = await db.getLowStockThreshold();
      if (!mounted) return;
      _allProducts = products;
      _lowStockThreshold = threshold.toDouble();
      if (revision != _productSearchRevision) return;
      setState(() => _isLoadingProducts = false);
    } catch (error, stack) {
      AppLog.error('Load checkout products', error, stack);
      if (!mounted || revision != _productSearchRevision) return;
      setState(() {
        _isLoadingProducts = false;
        _productSearchFailed = true;
      });
    }
  }

  void _openPicker({bool? scan}) {
    if (_pendingCheckoutBlocksEdit()) return;
    // The picker has no mic to show, so it must not go on listening.
    _live?.stop();
    setState(() {
      _pickerOpen = true;
      if (scan != null) {
        _entryMode = scan ? BillingEntryMode.scan : BillingEntryMode.manual;
      }
      _showAddedStatus = false;
    });
    unawaited(_loadPickerProducts());
  }

  void _closePicker() {
    FocusScope.of(context).unfocus();
    _scanCooldownTimer?.cancel();
    _productSearchCtrl.clear();
    setState(() {
      _pickerOpen = false;
      _isProcessing = false;
      _showAddedStatus = false;
    });
  }

  void _togglePickerScan() {
    final scan = _entryMode != BillingEntryMode.scan;
    if (scan) FocusScope.of(context).unfocus();
    setState(() {
      _entryMode = scan ? BillingEntryMode.scan : BillingEntryMode.manual;
      _showAddedStatus = false;
    });
    AppSettingsService.instance.setBillingSearchFirst(!scan);
  }

  /// What the picker lists: every item, or the matches for the query.
  List<Product> get _pickerProducts => _productSearchCtrl.text.trim().isEmpty
      ? (_allProducts ?? const [])
      : _filteredProducts;

  Future<void> _searchProducts() async {
    final search = _productSearchCtrl.text.trim();
    final revision = ++_productSearchRevision;
    setState(() {
      _productSearchFailed = false;
      _isLoadingProducts = search.isNotEmpty;
      _filteredProducts = const [];
    });
    if (search.isEmpty) {
      if (_pickerOpen && _allProducts == null) {
        unawaited(_loadPickerProducts());
      }
      return;
    }
    try {
      final scope = await _checkoutScope;
      final products = await DatabaseHelper.instance.searchCheckoutProducts(
        scope,
        search,
      );
      if (!mounted || revision != _productSearchRevision) return;
      setState(() {
        _isLoadingProducts = false;
        _filteredProducts = products;
      });
    } catch (error, stack) {
      AppLog.error('Search checkout products', error, stack);
      if (!mounted || revision != _productSearchRevision) return;
      setState(() {
        _isLoadingProducts = false;
        _productSearchFailed = true;
      });
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null || barcode.rawValue == null) return;

    final raw = barcode.rawValue!;
    final now = DateTime.now();
    final lastSeenAt = _lastScannedSeenAt;
    final sameCodeStillInView =
        raw == _lastScanned &&
        lastSeenAt != null &&
        now.difference(lastSeenAt) < _sameCodeHoldWindow;
    if (raw == _lastScanned) _lastScannedSeenAt = now;
    if (sameCodeStillInView || _isProcessing) return;

    setState(() => _isProcessing = true);
    _lastScanned = raw;
    _lastScannedSeenAt = now;

    try {
      await _handleScannedCode(raw);
    } catch (_) {
      if (!mounted) return;
      setState(() => _showAddedStatus = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Could not read this code. Try again.'),
            duration: _invalidScanCooldown,
          ),
        );
      _allowNextScanAfter(_invalidScanCooldown);
    }
  }

  bool _recoveringCode = false;

  void _scheduleScanCooldown(bool fromManualSearch, Duration duration) {
    if (!fromManualSearch) _allowNextScanAfter(duration);
  }

  Future<void> _submitExactCode(String raw, {bool exactOnly = false}) async {
    if (_isProcessing ||
        _recoveringCode ||
        _isSavingBill ||
        _isOpeningBillSheet) {
      return;
    }
    _scanCooldownTimer?.cancel();
    setState(() => _isProcessing = true);
    try {
      await _handleScannedCode(
        raw,
        fromManualSearch: true,
        exactOnly: exactOnly,
      );
    } catch (error) {
      if (!mounted) return;
      final message = error is FormatException
          ? 'Item not found. Search the catalog for this label.'
          : friendlyError(error);
      _showCheckoutSnackBar(message);
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleScannedCode(
    String raw, {
    bool fromManualSearch = false,
    bool exactOnly = false,
  }) async {
    if (_pendingCheckoutBlocksEdit()) {
      _scheduleScanCooldown(fromManualSearch, _invalidScanCooldown);
      return;
    }
    final scope = await _checkoutScope;
    final db = DatabaseHelper.instance;
    final Product? product;
    try {
      product = await db.resolveCheckoutProduct(raw, scope);
    } on FormatException {
      if (!mounted) return;
      _showCheckoutSnackBar(
        'Item not found. Search the catalog for this label.',
      );
      _scheduleScanCooldown(fromManualSearch, _invalidScanCooldown);
      return;
    }
    if (!mounted) return;
    if (product != null) {
      final item = await _lineFor(product);
      await db.captureCheckoutScope().then((current) {
        if (current.shopId != scope.shopId ||
            current.owner != scope.owner ||
            current.deviceId != scope.deviceId) {
          throw StateError('Checkout shop or account changed.');
        }
      });
      if (!mounted) return;
      if (product.id case final id?) _cartProducts[id] = product;
      _addBillItem(item);
      HapticFeedback.mediumImpact();
      _scheduleScanCooldown(fromManualSearch, _scanCooldown);
      return;
    }
    if (fromManualSearch && !exactOnly) {
      final trimmed = raw.trim();
      final matches = await db.searchCheckoutProducts(scope, trimmed);
      if (!mounted) return;
      if (matches.isNotEmpty) {
        _showCheckoutSnackBar(
          '${matches.length} products match "$trimmed". Choose one from the list.',
        );
        _scheduleScanCooldown(fromManualSearch, _invalidScanCooldown);
        return;
      }
    }
    final code = checkoutBarcodeCandidate(raw);
    if (code == null) {
      _showCheckoutSnackBar(
        'Item not found. Search the catalog for this label.',
      );
      _scheduleScanCooldown(fromManualSearch, _invalidScanCooldown);
      return;
    }
    if (!_canAddCustomLines) {
      _showCheckoutSnackBar(context.l10n.billNoItemAccess);
      _scheduleScanCooldown(fromManualSearch, _invalidScanCooldown);
      return;
    }
    try {
      await _openQuickBillItem(query: code, barcode: code);
    } finally {
      _scheduleScanCooldown(fromManualSearch, _scanCooldown);
    }
  }

  Future<void> _openQuickBillItem({
    String query = '',
    String? barcode,
    bool amountOnly = false,
    VoiceItem? spoken,
  }) async {
    if (!_canAddCustomLines ||
        _recoveringCode ||
        _pendingCheckoutBlocksEdit()) {
      return;
    }
    _recoveringCode = true;
    try {
      await _flushCart();
      final db = DatabaseHelper.instance;
      final scope = await _checkoutScope;
      final pricing = await db.getGlobalPricingSettings();
      if (!mounted) return;
      final item = await showModalBottomSheet<BillItem>(
        context: context,
        isScrollControlled: true,
        enableDrag: false,
        isDismissible: false,
        useSafeArea: true,
        builder: (_) => _QuickBillItemSheet(
          query: query,
          barcode: barcode,
          spoken: spoken == null ? null : _spokenLabel(spoken),
          unit: switch (spoken?.unit) {
            null || 'catalog' || 'pc' => null,
            'pack' => 'pkt',
            final unit => unit,
          },
          amountOnly: amountOnly,
          gstRegistered: pricing.gstRegistered,
          defaultGst: pricing.defaultGstPercent,
          onSave: (input) async {
            final current = await db.captureCheckoutScope();
            if (!mounted ||
                !_canAddCustomLines ||
                current.shopId != scope.shopId ||
                current.owner != scope.owner ||
                current.deviceId != scope.deviceId) {
              throw StateError(
                'Checkout shop, account or permissions changed.',
              );
            }
            if (input.saveToCatalog) {
              final product = await db.insertProductForCheckout(
                Product(
                  name: input.name,
                  sellingPrice: input.price,
                  purchasePrice: input.cost,
                  quantity: input.stock,
                  trackStock: input.stock > 0,
                  unit: input.unit,
                  hsnCode: input.hsn,
                  gstPercent: input.gstRate,
                  barcode: input.barcode,
                ),
                scope,
              );
              if (product.id case final id?) _cartProducts[id] = product;
              return _lineFor(product);
            }
            return BillItem(
              uuid: const Uuid().v4(),
              productName: input.name,
              sellingPriceSnapshot: input.price,
              costSnapshot: input.cost,
              purchasePriceSnapshot: input.cost,
              gstPercentSnapshot: input.gstRate,
              taxMode: amountOnly ? Bill.taxModeInclusive : null,
              hsnCodeSnapshot: input.hsn,
              unit: input.unit,
            );
          },
        ),
      );
      if (item == null || !mounted || !_canAddCustomLines) return;
      if (spoken != null) return await _placeSpoken(spoken, item);
      _addBillItem(item);
      if (barcode != null) _productSearchCtrl.clear();
      await _flushCart();
      if (mounted && _pickerOpen) await _loadPickerProducts();
      if (mounted && _productSearchCtrl.text.isNotEmpty) _applyProductSearch();
    } catch (error, stack) {
      AppLog.error('Quick bill item', error, stack);
      if (mounted) _showCheckoutSnackBar(context.l10n.billItemCreationError);
    } finally {
      _recoveringCode = false;
    }
  }

  Future<void> _addProductToBill(Product product) async {
    final item = await _lineFor(product);
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (product.id case final id?) _cartProducts[id] = product;
    _addBillItem(item);
    HapticFeedback.selectionClick();
  }

  BillItem _copyItemForNewBill(BillItem item) {
    return BillItem(
      productId: item.productId,
      productUuid: item.productUuid,
      productName: item.productName,
      hsnCodeSnapshot: item.hsnCodeSnapshot,
      hsnTypeSnapshot: item.hsnTypeSnapshot,
      mrp: item.mrp,
      unit: item.unit,
      purchasePriceSnapshot: item.purchasePriceSnapshot,
      sellingPriceSnapshot: item.sellingPriceSnapshot,
      costSnapshot: item.costSnapshot,
      profitSnapshot: item.profitSnapshot,
      commissionSnapshot: item.commissionSnapshot,
      gstSnapshot: item.gstSnapshot,
      gstPercentSnapshot: item.gstPercentSnapshot,
      taxableValueSnapshot: item.taxableValueSnapshot,
      cgstAmountSnapshot: item.cgstAmountSnapshot,
      sgstAmountSnapshot: item.sgstAmountSnapshot,
      igstAmountSnapshot: item.igstAmountSnapshot,
      itemTypeSnapshot: item.itemTypeSnapshot,
      taxTypeSnapshot: item.taxTypeSnapshot,
      cessPercentSnapshot: item.cessPercentSnapshot,
      cessAmountSnapshot: item.cessAmountSnapshot,
      quantity: item.quantity,
      discountMode: item.discountMode,
      discountValue: item.discountValue,
      discountAmount: item.discountAmount,
      taxMode: item.taxMode,
      mrpSnapshot: item.mrpSnapshot,
    );
  }

  void _addBillItem(BillItem item) {
    if (_pendingCheckoutBlocksEdit()) return;
    final existing = _items.indexWhere(
      (existingItem) =>
          item.productId != null && existingItem.productId == item.productId,
    );
    final quantity = existing < 0
        ? saleQuantityValue(item.quantity.toString())
        : _items[existing].draftQuantityInput == null
        ? adjustSaleQuantity(_items[existing].quantity, 1)
        : null;
    if (quantity == null) {
      _showCheckoutSnackBar(saleQuantityGuidance);
      return;
    }
    final available = _availableStockForItem(item);
    if (available != null && exceedsStock(quantity, available)) {
      _showStockLimitMessage(item.productName, available);
    }

    setState(() {
      if (existing >= 0) {
        _items[existing].quantity = quantity;
        _items[existing].unit ??= item.unit;
      } else {
        _items.add(item);
      }
      _showAddedStatus = _entryMode == BillingEntryMode.scan;
    });
  }

  double? _availableStockForItem(BillItem item) {
    final productId = item.productId;
    if (productId == null) return null;
    final product = _cartProducts[productId];
    return product != null && product.trackStock ? product.quantity : null;
  }

  /// Selling past the recorded stock is allowed (counts often lag the
  /// shelf); this only warns, and stock goes negative.
  void _showStockLimitMessage(String productName, double available) {
    // The picker shows stock on every row, so it needs no warning.
    if (_pickerOpen) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(_stockLimitText(productName, available))),
      );
  }

  String _stockLimitText(String productName, double available) =>
      available <= stockQuantityEpsilon
      ? '"$productName" shows no stock. Added anyway.'
      : 'Only ${_formatQuantityInput(available)} in stock for '
            '"$productName". Added anyway.';

  void _allowNextScanAfter(Duration duration) {
    if (!mounted) return;
    _scanCooldownTimer?.cancel();
    _scanCooldownTimer = Timer(duration, () {
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _showAddedStatus = false;
      });
    });
  }

  Future<void> _openBillSheet() async {
    if (_items.isEmpty || _isOpeningBillSheet || _isSavingBill) return;
    _isOpeningBillSheet = true;
    try {
      if (_checkoutState['pending'] == null && !await _voiceSettled()) return;
      if (!mounted || _items.isEmpty) return;
      await _runBillCheckout();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    } finally {
      _isOpeningBillSheet = false;
    }
  }

  Future<void> _runBillCheckout() async {
    _draftTimer?.cancel();
    await _flushCart();
    if (_checkoutCart == null) {
      throw StateError('Checkout cart is no longer available.');
    }
    _checkoutState = _checkoutCart!.state;
    if (_checkoutState['pending'] == null &&
        !_canAddCustomLines &&
        _items.any((item) => (item.productUuid ?? '').isEmpty)) {
      if (mounted) _showCheckoutSnackBar(context.l10n.billCustomAdminOnly);
      return;
    }
    if (_checkoutState['pending'] == null &&
        _items.any(
          (item) =>
              item.draftQuantityInput != null ||
              saleQuantityThousandths(item.quantity.toString()) == null,
        )) {
      _showCheckoutSnackBar(saleQuantityGuidance);
      return;
    }
    final device = (await _checkoutScope).deviceId;
    var baseline = await DatabaseHelper.instance.captureSettingsEditBaseline();
    final owner = await DatabaseHelper.instance.getCloudSyncState(
      'preference_owner',
    );
    var shop = await DatabaseHelper.instance.getShopProfile();
    var settings = await DatabaseHelper.instance.getBillSettings();
    if (!mounted) return;
    final cartItems = List<BillItem>.of(_items);
    if (_checkoutState['pending'] == null &&
        _checkoutState['raw'] is Map &&
        (_checkoutState['reviewed_context'] != null ||
            _checkoutState['reviewed_items'] != null) &&
        (jsonEncode(_checkoutState['reviewed_context']) !=
                jsonEncode(baseline.toLocalMap()) ||
            _checkoutState['reviewed_items'] !=
                HeldBill.encodeItems(cartItems))) {
      _checkoutState = {
        ..._checkoutState,
        'raw': {
          ...Map<String, dynamic>.from(_checkoutState['raw'] as Map),
          'settlement': null,
          'consent': false,
        },
      };
    }
    final maxFixedDiscount = BillTotals.calculate(
      cartItems,
      gstRegistered: false,
      interState: false,
    ).totals.netAmount;

    BillTotals totalsFor({
      required String discountMode,
      required double discountValue,
      required String taxMode,
      String? placeOfSupplyStateCode,
      String? customerGstin,
    }) {
      final gstRegistered = shop?.gstRegistered ?? false;
      final shopStateCode = _stateCodeFromGstin(shop?.gstin);
      final supplyStateCode =
          _cleanStateCode(placeOfSupplyStateCode) ??
          _stateCodeFromGstin(customerGstin);
      final interState =
          gstRegistered &&
          shopStateCode != null &&
          supplyStateCode != null &&
          shopStateCode != supplyStateCode;
      return BillTotals.forCart(
        cartItems,
        discountMode: discountMode,
        discountValue: discountValue,
        taxMode: taxMode,
        gstRegistered: gstRegistered,
        interState: interState,
      );
    }

    var attemptId = const Uuid().v4();
    Bill? frozenBill;
    List<BillItem>? frozenItems;
    BillTotals? frozenTotals;
    final pending = _checkoutState['pending'];
    if (pending != null) {
      final saved = Map<String, dynamic>.from(pending as Map);
      attemptId = saved['attempt_id'] as String;
      baseline = SettingsEditBaseline.fromLocalMap(
        Map<String, dynamic>.from(saved['baseline'] as Map),
      );
      frozenItems = [
        for (final item in saved['items'] as List)
          BillItem.fromMap(Map<String, dynamic>.from(item as Map)),
      ];
      frozenBill = Bill.fromMap({
        ...Map<String, dynamic>.from(saved['bill'] as Map),
        'transaction_reference': saved['reference'],
      }, frozenItems);
      frozenTotals = BillTotals.fromTaxedItems(
        frozenItems,
        billTaxMode: saved['tax_mode'] as String? ?? frozenBill.taxMode,
      );
      if (attemptId.isEmpty ||
          frozenBill.uuid.isEmpty ||
          frozenBill.shopId != baseline.shopId ||
          baseline.shopId != (await _checkoutScope).shopId) {
        throw const FormatException(
          'Unreadable pending checkout identity. Keep a backup before recovery.',
        );
      }
    }
    Future<({int id, BillTotals totals})> save(_BillDraft draft) async {
      if (!_canAddCustomLines &&
          cartItems.any((item) => (item.productUuid ?? '').isEmpty)) {
        throw StateError(
          mounted
              ? context.l10n.billCustomAdminOnly
              : 'Only owners and admins can bill custom items.',
        );
      }
      if (_isSavingBill) throw StateError('Checkout save already in progress.');
      if (mounted) setState(() => _isSavingBill = true);
      try {
        if (frozenBill == null) {
          final customerName = draft.customerName;
          final customerPhone = draft.customerPhone;
          final billType = draft.billType;
          final customerGstin = draft.customerGstin;
          final customerGstLegalName = draft.customerGstLegalName;
          final customerGstTradeName = draft.customerGstTradeName;
          final customerAddress = draft.customerAddress;
          final placeOfSupplyStateCode = draft.placeOfSupplyStateCode;
          final discountPercent = draft.discountPercent;
          final discountMode = draft.discountMode;
          final discountValue = draft.discountValue;
          final taxMode = draft.taxMode;
          final paidAmount = draft.paidAmount;
          final paymentMethod = draft.paymentMethod;
          final transactionReference = draft.transactionReference;
          final gstRegistered = shop?.gstRegistered ?? false;
          final shopStateCode = _stateCodeFromGstin(shop?.gstin);
          final supplyStateCode =
              _cleanStateCode(placeOfSupplyStateCode) ??
              _stateCodeFromGstin(customerGstin);
          final interState =
              gstRegistered &&
              shopStateCode != null &&
              supplyStateCode != null &&
              shopStateCode != supplyStateCode;
          final calculated = BillTotals.calculate(
            cartItems,
            discountMode: discountMode,
            discountValue: discountValue,
            taxMode: taxMode,
            gstRegistered: gstRegistered,
            interState: interState,
          );
          final itemCopies = calculated.items;
          final totals = calculated.totals;
          final total = totals.grandTotal;
          final received = paidAmount;

          final bill = Bill(
            uuid: const Uuid().v4(),
            shopId: baseline.shopId,
            customerId: draft.partyId,
            billType: billType,
            customerName: customerName.trim().isEmpty
                ? 'Walk-in Customer'
                : customerName.trim(),
            customerPhone: _cleanOptionalText(customerPhone),
            customerGstin: _cleanOptionalText(customerGstin)?.toUpperCase(),
            customerGstLegalName: _cleanOptionalText(customerGstLegalName),
            customerGstTradeName: _cleanOptionalText(customerGstTradeName),
            customerAddressSnapshot: _cleanOptionalText(customerAddress),
            placeOfSupplyStateCode: supplyStateCode,
            subtotalAmount: totals.subtotal,
            discountPercent: discountMode == Bill.discountModePercent
                ? discountPercent
                : 0,
            discountMode: discountMode,
            discountValue: discountValue,
            discountAmount: totals.discountAmount,
            taxMode: taxMode,
            taxableAmount: totals.taxableAmount,
            cgstAmount: totals.cgstAmount,
            sgstAmount: totals.sgstAmount,
            igstAmount: totals.igstAmount,
            cessAmount: totals.cessAmount,
            totalAmount: total,
            itemCount: _itemCount,
            isPaid: received >= total - 0.005,
            paymentMethod: paymentMethod,
            paidAmount: received,
            transactionReference: transactionReference,
            notes: _cleanOptionalText(draft.notes),
            createdAt: draft.billDate,
            duplicatedFromBillUuid:
                _checkoutState['source_bill_uuid'] as String? ??
                _effectiveDuplicateFromBill?.uuid,
          );

          final previewTotals = totalsFor(
            discountMode: discountMode,
            discountValue: discountValue,
            taxMode: taxMode,
            placeOfSupplyStateCode: placeOfSupplyStateCode,
            customerGstin: customerGstin,
          );
          if (decimalScaledInteger(total.toStringAsFixed(2), scale: 2) !=
              decimalScaledInteger(
                previewTotals.grandTotal.toStringAsFixed(2),
                scale: 2,
              )) {
            throw StateError(
              'Reviewed total changed. Return to the cart and review checkout again.',
            );
          }
          frozenBill = bill;
          frozenItems = itemCopies;
          frozenTotals = totals;
        }
        await _checkoutWrites;
        if (_checkoutState['pending'] == null) {
          await _persistCheckoutState({
            ..._checkoutState,
            'version': 1,
            'pending': {
              'attempt_id': attemptId,
              'baseline': baseline.toLocalMap(),
              'bill': frozenBill!.toMap(),
              'reference': frozenBill!.transactionReference,
              'items': frozenItems!.map((item) => item.toMap(0)).toList(),
              'tax_mode': frozenBill!.taxMode,
              'draft': draft.toMap(),
            },
          });
        }
        final id = await DatabaseHelper.instance.insertReviewedCheckout(
          attemptId: attemptId,
          expectedShopId: baseline.shopId,
          expectedOwner: owner,
          baseline: baseline,
          cartSnapshot: HeldBill.encodeItems(cartItems),
          originDeviceId: device,
          bill: frozenBill!,
          items: frozenItems!,
          expectedCart: _checkoutCart,
        );
        return (id: id, totals: frozenTotals!);
      } finally {
        if (mounted) setState(() => _isSavingBill = false);
      }
    }

    if (!mounted) return;
    try {
      await _persistCheckoutState({
        ..._checkoutState,
        'version': 1,
        'source_bill_uuid':
            _checkoutState['source_bill_uuid'] ??
            _effectiveDuplicateFromBill?.uuid,
        'step': 'checkout',
      });
      if (!mounted) return;
      var addItemsAfter = false;
      final completed = await Navigator.of(context)
          .push<
            ({
              _BillDraft draft,
              int id,
              BillTotals totals,
              InvoiceOptions? invoiceOptions,
              bool startNew,
            })
          >(
            MaterialPageRoute(
              builder: (_) => _BillCheckoutSheet(
                onAddItems: () {
                  addItemsAfter = true;
                  Navigator.of(context).pop();
                },
                items: cartItems,
                initialState: _checkoutState,
                onRawChanged: (raw) => _persistCheckoutState({
                  ..._checkoutState,
                  'version': 1,
                  'step': 'checkout',
                  'source_bill_uuid':
                      _checkoutState['source_bill_uuid'] ??
                      _effectiveDuplicateFromBill?.uuid,
                  'raw': raw,
                  'reviewed_items': HeldBill.encodeItems(cartItems),
                  'reviewed_context': baseline.toLocalMap(),
                }),
                onSave: save,
                onReview: () async {
                  final next = await DatabaseHelper.instance
                      .captureSettingsEditBaseline();
                  if (next.shopId != baseline.shopId ||
                      await DatabaseHelper.instance.getCloudSyncState(
                            'preference_owner',
                          ) !=
                          owner) {
                    throw StateError(
                      'Return to the original shop and account before reviewing.',
                    );
                  }
                  final nextShop = await DatabaseHelper.instance
                      .getShopProfile();
                  final nextSettings = await DatabaseHelper.instance
                      .getBillSettings();
                  baseline = next;
                  shop = nextShop;
                  settings = nextSettings;
                  await _persistCheckoutState({
                    ..._checkoutState,
                    'pending': null,
                  });
                  frozenBill = null;
                  frozenItems = null;
                  frozenTotals = null;
                  attemptId = const Uuid().v4();
                },
                totalsFor: totalsFor,
                defaultTaxMode: settings.defaultTaxMode,
                maxFixedDiscount: maxFixedDiscount,
                canBackdate:
                    DatabaseHelper.instance.isAdminMutationAllowed == null ||
                    DatabaseHelper.instance.isAdminMutationAllowed!(),
                invoiceNumber: _invoiceNumber,
                initialBill: _effectiveDuplicateFromBill,
              ),
            ),
          );
      if (completed == null) {
        await _checkoutWrites;
        if (mounted && _checkoutCart != null) {
          await _persistCheckoutState({
            ..._checkoutState,
            'version': 1,
            'step': 'items',
          });
        }
        if (mounted && addItemsAfter) _openPicker(scan: false);
        return;
      }
      if (!mounted) return;
      final saved = completed;
      // The bill is saved: empty the cart and consume duplicate lineage now so
      // no path back to this screen (or New Bill) can carry it forward.
      _forgetVoice();
      _checkoutCart = null;
      _checkoutState = const {};
      _pendingParty = null;
      _savedDraft = HeldBill.encodeItems(const []);
      _cartProducts.clear();
      _duplicateConsumed = true;
      setState(() => _items.clear());
      _productSearchCtrl.clear();
      unawaited(_refreshInvoiceNumber());
      if (completed.startNew) {
        _showCheckoutSnackBar(context.l10n.billSaveAnotherSuccess);
        return;
      }
      final next = await _showBillReady(
        billId: saved.id,
        expectedBillUuid: frozenBill!.uuid,
        expectedScope: await _checkoutScope,
        invoiceOptions: saved.invoiceOptions,
      );
      if (!mounted) return;
      if (next case BillReadyEditItems(:final cancelledBill)) {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => ScanScreen(
              initialMode: BillingEntryMode.manual,
              duplicateFromBill: cancelledBill,
            ),
          ),
        );
        if (!mounted) return;
      }
      if (next is BillReadyNewBill) {
        _duplicateConsumed = true;
        _applyProductSearch();
      } else if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        _applyProductSearch();
      }
    } catch (e) {
      if (!mounted) return;
      final message = friendlyError(e);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Shows the saved invoice full screen and returns what to do next.
  Future<BillReadyResult> _showBillReady({
    required int billId,
    required String expectedBillUuid,
    required CheckoutScope expectedScope,
    InvoiceOptions? invoiceOptions,
  }) async {
    Future<void> assertCompletionOwnership() async {
      final current = await DatabaseHelper.instance.captureCheckoutScope();
      if (current.shopId != expectedScope.shopId ||
          current.owner != expectedScope.owner ||
          current.deviceId != expectedScope.deviceId) {
        throw StateError(
          'Invoice saved. Return to the original shop and account to view it.',
        );
      }
    }

    await assertCompletionOwnership();
    final db = DatabaseHelper.instance;
    final bill = await db.getBillById(billId);
    final shop = await db.getShopProfile();
    final settings = await db.getBillSettings();
    await assertCompletionOwnership();
    if (bill == null ||
        bill.uuid != expectedBillUuid ||
        bill.shopId != expectedScope.shopId) {
      throw StateError(
        'The saved invoice identity changed. Reopen it from the original shop history.',
      );
    }
    if (!mounted) return const BillReadyDone();
    return await Navigator.of(context).push<BillReadyResult>(
          MaterialPageRoute(
            builder: (_) => BillReadyPage(
              bill: bill,
              shop: shop,
              settings: invoiceOptions?.applyTo(settings) ?? settings,
            ),
          ),
        ) ??
        const BillReadyDone();
  }

  void _updateQty(int index, int delta) {
    if (_pendingCheckoutBlocksEdit()) return;
    if (_items[index].draftQuantityInput != null) {
      _showCheckoutSnackBar(saleQuantityGuidance);
      return;
    }
    final productId = _items[index].productId;
    final next = adjustSaleQuantity(_items[index].quantity, delta);
    if (next == null) {
      _showCheckoutSnackBar(saleQuantityGuidance);
      return;
    }
    if (delta > 0) {
      final available = _availableStockForItem(_items[index]);
      if (available != null && exceedsStock(next, available)) {
        _showStockLimitMessage(_items[index].productName, available);
      }
    }
    setState(() {
      _items[index].quantity = next;
      if (_items[index].quantity <= 0) _items.removeAt(index);
    });
    _voice.lineEdited(productId);
  }

  void _setQty(int index, String input) {
    if (_pendingCheckoutBlocksEdit()) return;
    final item = _items[index];
    final quantity = saleQuantityValue(input);
    if (quantity == null) {
      setState(() => item.draftQuantityInput = input);
      return;
    }
    final available = _availableStockForItem(_items[index]);
    if (available != null && exceedsStock(quantity, available)) {
      _showStockLimitMessage(_items[index].productName, available);
    }
    final edited = item.quantity != quantity;
    setState(() {
      item.draftQuantityInput = null;
      item.quantity = quantity;
    });
    if (edited) _voice.lineEdited(item.productId);
  }

  String? _cleanOptionalText(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (trimmed == null || trimmed.isEmpty || trimmed == '+91') return null;
    return trimmed;
  }

  String? _stateCodeFromGstin(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.length < 2) return null;
    final code = trimmed.substring(0, 2);
    return RegExp(r'^\d{2}$').hasMatch(code) ? code : null;
  }

  String? _cleanStateCode(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits == null || digits.isEmpty) return null;
    return digits.padLeft(2, '0').substring(0, 2);
  }

  Widget _buildScanPanel(double height) {
    return Container(
      height: height,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: AppRadius.xlRadius,
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.6),
          width: 2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          MobileScanner(
            onDetect: _onDetect,
            errorBuilder: (context, error, _) => _ScannerUnavailable(
              message:
                  error.errorCode == MobileScannerErrorCode.permissionDenied
                  ? 'Camera permission is off. Allow it in Settings, or add '
                        'items by search.'
                  : 'Camera is not available. Add items by search.',
              onUseSearch: _togglePickerScan,
            ),
          ),
          Center(
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.8),
                  width: 2,
                ),
                borderRadius: AppRadius.lgRadius,
              ),
            ),
          ),
          if (_showAddedStatus)
            Positioned(
              bottom: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    // Fixed dark green: white text stays readable in both
                    // modes over the camera.
                    color: AppColors.successLight,
                    borderRadius: AppRadius.pillRadius,
                  ),
                  child: Text(
                    context.l10n.itemAdded,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInvoiceSummary() {
    final l10n = context.l10n;
    final date = _billDate;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              [
                ?_invoiceNumber,
                if (date == null || DateUtils.isSameDay(date, DateTime.now()))
                  l10n.billToday
                else
                  DateFormat.yMMMd(context.dateLocale).format(date),
              ].join(' · '),
              key: const ValueKey('checkout-invoice-preview'),
              style: AppText.footnote.copyWith(
                color: AppColors.secondaryLabelOf(context),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (_canAddCustomLines)
            TextButton(
              key: const ValueKey('checkout-invoice-date-edit'),
              onPressed: _editBillDate,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.labelOf(context),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(l10n.billEdit),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_pickerOpen && _items.isEmpty && _voice.unclear.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_pickerOpen) {
          _closePicker();
          return;
        }
        final action = await _confirmExit();
        if (action == null || !context.mounted) return;
        try {
          if (action == 'discard') {
            _live?.abort();
          }
          await _endVoice();
          if (!context.mounted) return;
          if (action == 'discard') {
            if (_pendingCheckoutBlocksEdit()) return;
            await _flushCart();
            await DatabaseHelper.instance.saveCartDraft(
              const [],
              expectedScope: await _checkoutScope,
              expectedCart: _checkoutCart,
            );
            _forgetVoice();
            _checkoutCart = null;
            _checkoutState = const {};
            _pendingParty = null;
            _savedDraft = HeldBill.encodeItems(const []);
            if (!mounted) return;
            setState(() => _items.clear());
          } else {
            await _flushCart();
          }
          if (!context.mounted) return;
          Navigator.pop(context);
        } catch (error) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
        }
      },
      child: _pickerOpen ? _buildPicker() : _buildBillPage(),
    );
  }

  Widget _buildPicker() {
    return _ItemPickerView(
      searchCtrl: _productSearchCtrl,
      products: _pickerProducts,
      loading: _isLoadingProducts,
      failed: _productSearchFailed,
      items: _items,
      subtotal: _subtotal,
      canAddCustomLines: _canAddCustomLines,
      enabled: _checkoutState['pending'] == null,
      busy: _isProcessing || _recoveringCode,
      scanOpen: _entryMode == BillingEntryMode.scan,
      lowStockThreshold: _lowStockThreshold,
      scanner: _buildScanPanel(220),
      onBack: _closePicker,
      onToggleScan: _togglePickerScan,
      onSubmit: _submitExactCode,
      onQuickAdd: (query) => _openQuickBillItem(query: query),
      onAdd: _addProductToBill,
      onAdjust: _updateQty,
      onQuantity: _setQty,
      onEditLine: _showLineControlsSheet,
      onDone: _closePicker,
    );
  }

  bool get _showBillMic =>
      storelyAiEnabled &&
      (_live != null ||
          (CloudService.instance.accountApi?.user != null &&
              _checkoutState['pending'] == null));

  /// The voice controls float over the item list, never over the Bill button.
  Widget _withMic(Widget panel) => Stack(
    children: [
      Positioned.fill(child: panel),
      if (_showBillMic)
        Positioned.fill(
          child: SafeArea(
            top: false,
            bottom: _items.isEmpty && !_canAddCustomLines,
            minimum: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Align(
              alignment: AlignmentDirectional.bottomEnd,
              child: _buildBillMic(),
            ),
          ),
        ),
    ],
  );

  Widget _buildBillPage() {
    return Scaffold(
      backgroundColor: AppColors.backgroundOf(context),
      appBar: AppBar(
        title: Text(
          _effectiveDuplicateFromBill != null
              ? context.l10n.duplicateBill
              : context.l10n.createBillInvoice,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_heldCount > 0 || _canUseCloudHandoff)
            IconButton(
              key: const ValueKey('checkout-held-list'),
              tooltip: _heldCount + _cloudHandoffCount > 0
                  ? context.l10n.heldCount(_heldCount + _cloudHandoffCount)
                  : context.l10n.heldBills,
              onPressed: _openHeldBills,
              icon: Badge(
                isLabelVisible: _heldCount + _cloudHandoffCount > 0,
                label: Text('${_heldCount + _cloudHandoffCount}'),
                backgroundColor: AppColors.accentOf(context),
                textColor: AppColors.onAccentOf(context),
                child: const Icon(Icons.inventory_2_outlined),
              ),
            ),
          PopupMenuButton<String>(
            key: const ValueKey('checkout-more-menu'),
            onSelected: (value) {
              if (value == 'hold') unawaited(_holdCart());
              if (value == 'clear') _clearWithUndo();
              if (value == 'settings') unawaited(_openBillingSettings());
              if (value == 'avatar') unawaited(showAvatarSheet(context));
              if (value == 'manual') unawaited(_openManual());
            },
            itemBuilder: (_) => [
              if (_items.isNotEmpty) ...[
                PopupMenuItem(
                  key: const ValueKey('checkout-hold'),
                  value: 'hold',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pause_circle_outline_rounded),
                    title: Text(context.l10n.holdBill),
                  ),
                ),
                PopupMenuItem(
                  key: const ValueKey('checkout-clear'),
                  value: 'clear',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.clear_all_rounded),
                    title: Text(context.l10n.clear),
                  ),
                ),
              ],
              PopupMenuItem(
                key: const ValueKey('checkout-settings'),
                value: 'settings',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(context.l10n.billingSettings),
                ),
              ),
              if (storelyAiEnabled)
                PopupMenuItem(
                  key: const ValueKey('checkout-avatar'),
                  value: 'avatar',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.face_rounded),
                    title: Text(context.l10n.avatar),
                  ),
                ),
              const PopupMenuDivider(),
              PopupMenuItem(
                key: const ValueKey('checkout-manual'),
                value: 'manual',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.help_outline_rounded),
                  title: Text(context.l10n.manual),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _items.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => Column(
                children: [
                  // Scrolls, so the fields still fit with the keypad open.
                  // The mic floats above the scrolling part, so a long list of
                  // unclear items never pushes it off the page.
                  Expanded(
                    child: _withMic(
                      CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(child: _buildBillHeader()),
                          if (_voice.unclear.isNotEmpty)
                            SliverPadding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: _unclearItems(),
                              ),
                            ),
                          if (_canAddCustomLines)
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                0,
                                AppSpacing.lg,
                                AppSpacing.md,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: _AmountField(
                                  key: _amountFieldKey,
                                  controller: _amountCtrl,
                                  onBill: _billTypedAmount,
                                ),
                              ),
                            ),
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: EdgeInsets.only(
                                bottom: _showBillMic ? 96 : 0,
                              ),
                              child: _buildBillItemsPanel(),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Kept inside body so it stays above the keypad; constrained
                  // so tight landscape viewports with the keypad open never
                  // overflow.
                  if (_canAddCustomLines)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: constraints.maxHeight,
                      ),
                      child: SingleChildScrollView(
                        child: ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _amountCtrl,
                          builder: (context, value, _) => _PickerFooter(
                            summary: rupees(double.tryParse(value.text) ?? 0),
                            billLabel: context.l10n.bill,
                            billKey: const ValueKey('checkout-amount-bill'),
                            summaryKey: const ValueKey(
                              'checkout-amount-summary',
                            ),
                            // Off while a saved bill may still be loading.
                            onBill: _restoringDraft
                                ? null
                                : () => _amountFieldKey.currentState?.submit(),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
          : Column(
              children: [
                _buildBillHeader(),
                Expanded(child: _withMic(_buildBillItemsPanel())),
              ],
            ),
      // Kept in bottomNavigationBar when items exist so SnackBars float above
      // the Bill button instead of covering it.
      bottomNavigationBar: _items.isEmpty
          ? null
          : _PickerFooter(
              summary:
                  '${context.l10n.billFooterItemCount(_items.length)} · ${rupees(_subtotal)}',
              billLabel: _checkoutState['pending'] != null
                  ? 'Recover pending checkout'
                  : context.l10n.bill,
              onBill: _openBillSheet,
            ),
    );
  }

  Future<String?> _confirmExit() async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keep this bill for later?'),
        content: Text(
          'Keep the cart and checkout entries on this device, or discard them explicitly.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('checkout-keep-exit'),
            onPressed: () => Navigator.pop(ctx, 'keep'),
            child: const Text('Keep and exit'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.keepBilling),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'discard'),
            style: StorelyTheme.destructiveButton(context),
            child: Text(context.l10n.discard),
          ),
        ],
      ),
    );
    return action;
  }

  void _clearWithUndo() {
    if (_pendingCheckoutBlocksEdit()) return;
    final removed = List<BillItem>.of(_items);
    final spoken = _voice.clear();
    setState(() => _items.clear());
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Cleared ${removed.length} item${removed.length == 1 ? '' : 's'}',
          ),
          // An action keeps a snackbar up until tapped; close it by itself
          // and let it be swiped away.
          persist: false,
          duration: const Duration(seconds: 4),
          dismissDirection: DismissDirection.horizontal,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () {
              if (!mounted || _items.isNotEmpty) return;
              setState(() => _items.addAll(removed));
              _voice.restore(spoken);
            },
          ),
        ),
      );
  }

  Future<void> _showLineControlsSheet(int index) async {
    if (_pendingCheckoutBlocksEdit()) return;
    final item = _items[index];
    final customerPrice = await _customerPriceFor(item);
    final db = DatabaseHelper.instance;
    final settings = await db.getBillSettings();
    final shop = await db.getShopProfile();
    if (!mounted) return;
    final billTaxMode =
        _partyFields['taxMode']?.toString() ?? settings.defaultTaxMode;
    final shopState = _stateCodeFromGstin(shop?.gstin);
    final partyState =
        _cleanStateCode(_partyFields['state']?.toString()) ??
        _stateCodeFromGstin(_partyFields['gstin']?.toString());
    final result = await showModalBottomSheet<_LineChanges>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _LineControlsSheet(
        item: item,
        billTaxMode: billTaxMode,
        gstRegistered: shop?.gstRegistered ?? false,
        interState:
            shopState != null && partyState != null && shopState != partyState,
        customerPrice: customerPrice,
      ),
    );
    if (result == null || !mounted || _pendingCheckoutBlocksEdit()) return;
    final currentIndex = _items.indexOf(item);
    if (currentIndex < 0) return;
    final edited = result.applyTo(item);
    final available = _availableStockForItem(edited);
    if (available != null && exceedsStock(edited.quantity, available)) {
      _showStockLimitMessage(edited.productName, available);
    }
    setState(() => _items[currentIndex] = edited);
    if (edited.quantity != item.quantity) _voice.lineEdited(item.productId);
    if (customerPrice != null && result.customerPrice != customerPrice.price) {
      await _saveCustomerPrice(edited, result.customerPrice);
    }
  }

  /// What the line sheet needs to set the picked customer's price for
  /// [item], or null when that is not offered.
  Future<({String customer, double? price, double regularPrice})?>
  _customerPriceFor(BillItem item) async {
    final partyId = _partyId;
    final product = _cartProducts[item.productId];
    if (partyId == null ||
        product == null ||
        !(DatabaseHelper.instance.isAdminMutationAllowed?.call() ?? true) ||
        !(await DatabaseHelper.instance.getItemSettings()).partyWisePrice) {
      return null;
    }
    return (
      customer: _partyFields['name']?.toString() ?? 'this customer',
      price: _currentPartyPrices[product.id],
      regularPrice: product.sellingPrice,
    );
  }

  /// Saves [price] as the picked customer's price for [item] (null removes
  /// it) and reprices the line.
  Future<void> _saveCustomerPrice(BillItem item, double? price) async {
    final partyId = _partyId;
    final productId = item.productId;
    if (partyId == null || productId == null) return;
    try {
      await DatabaseHelper.instance.setPartyItemPrice(
        partyId,
        productId,
        price,
      );
    } catch (error) {
      if (mounted) {
        _showCheckoutSnackBar(
          'Could not save the price: ${friendlyError(error)}',
        );
      }
      return;
    }
    if (!mounted) return;
    await _applyPartyPrices(_currentPartyPrices);
  }

  String? _lineControlsBadge(BillItem item) {
    final parts = <String>[];
    if (item.discountValue > 0) {
      final val = item.discountValue
          .toStringAsFixed(2)
          .replaceFirst(RegExp(r'\.?0+$'), '');
      parts.add(
        item.discountMode == Bill.discountModeAmount
            ? '₹$val off'
            : '$val% off',
      );
    }
    if (item.taxMode == Bill.taxModeInclusive) {
      parts.add('Incl.');
    } else if (item.taxMode == Bill.taxModeExclusive) {
      parts.add('Excl.');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// Bills the amount typed on an empty bill as one "Sale" line, tax
  /// included at the shop's default GST, then opens checkout.
  Future<void> _billTypedAmount() async {
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > _AmountField.maxAmount ||
        !_canAddCustomLines ||
        _items.isNotEmpty ||
        _pendingCheckoutBlocksEdit()) {
      return;
    }
    final l10n = context.l10n;
    if (!await _voiceSettled() || !mounted || _items.isNotEmpty) return;
    final pricing = await DatabaseHelper.instance.getGlobalPricingSettings();
    if (!mounted || _items.isNotEmpty) return;
    FocusScope.of(context).unfocus();
    _addBillItem(
      BillItem(
        uuid: const Uuid().v4(),
        productName: l10n.billSaleDescription,
        sellingPriceSnapshot: double.parse(amount.toStringAsFixed(2)),
        costSnapshot: 0,
        purchasePriceSnapshot: 0,
        gstPercentSnapshot: pricing.gstRegistered
            ? pricing.defaultGstPercent
            : 0,
        taxMode: Bill.taxModeInclusive,
      ),
    );
    _amountCtrl.clear();
    await _openBillSheet();
  }

  void _removeLine(BillItem item) {
    if (_pendingCheckoutBlocksEdit()) return;
    final index = _items.indexOf(item);
    if (index < 0) return;
    setState(() => _items.removeAt(index));
    _voice.lineEdited(item.productId);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Removed ${item.productName}'),
          // An action keeps a snackbar up until tapped; close it by itself
          // and let it be swiped away.
          persist: false,
          duration: const Duration(seconds: 4),
          dismissDirection: DismissDirection.horizontal,
          action: SnackBarAction(
            label: context.l10n.undo,
            onPressed: () {
              if (!mounted || _items.contains(item)) return;
              setState(
                () => _items.insert(index.clamp(0, _items.length), item),
              );
            },
          ),
        ),
      );
  }

  /// Invoice number, party and the "Add item" box.
  Widget _buildBillHeader() => Column(
    children: [
      _buildInvoiceSummary(),
      _PartyBar(
        name: _partyFields['name']?.toString() ?? '',
        phone: _partyFields['phone']?.toString() ?? '',
        onTap: _pickParty,
      ),
      if (_saidParty case final said?)
        _SaidPartyCard(
          said: said,
          enabled: !_creatingParty && _checkoutState['pending'] == null,
          canSave: _canAddCustomLines,
          onChoose: _chooseSaidParty,
          onCreate: () => _createSaidParty(said.name),
          onSearch: () => _pickParty(search: said.name),
          onClose: () => setState(() => _saidParty = null),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          10,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: _BillSearchField(
          onSearch: () => _openPicker(scan: false),
          onScan: () => _openPicker(scan: true),
        ),
      ),
    ],
  );

  Widget _unclearItems() => _UnclearItems(
    items: _voice.unclear,
    enabled: _checkoutState['pending'] == null,
    onChoose: _chooseVoiceItem,
    onPick: _pickVoiceItem,
    onCreate: _canAddCustomLines ? _createVoiceItem : null,
    onRemove: _removeVoiceItem,
  );

  Widget _buildBillItemsPanel() {
    final l10n = context.l10n;
    if (_items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surfaceOf(context),
                  borderRadius: AppRadius.lgRadius,
                  border: Border.all(color: AppColors.cardBorderOf(context)),
                ),
                child: Icon(
                  Icons.shopping_basket_outlined,
                  size: 24,
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.noItemsYet,
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
            ],
          ),
        ),
      );
    }
    final enabled = _checkoutState['pending'] == null;
    final top = _voice.unclear.isEmpty ? 0 : 1;
    return Material(
      color: AppColors.surfaceOf(context),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.xs,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.billCheckoutItems(_items.length),
                    style: AppText.label.copyWith(
                      color: AppColors.secondaryLabelOf(context),
                    ),
                  ),
                ),
                if (_canUseCloudHandoff)
                  IconButton(
                    key: const ValueKey('checkout-send-handoff'),
                    tooltip: 'Send to another device',
                    onPressed: _isSendingHandoff ? null : _sendDraftHandoff,
                    icon: _isSendingHandoff
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.devices_rounded, size: 20),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: AppColors.cardBorderOf(context)),
          Expanded(
            child: ListView.separated(
              // Leave room to scroll the last quantity controls above the mic.
              padding: EdgeInsets.only(
                bottom: _showBillMic ? 96 : AppSpacing.lg,
              ),
              itemCount: _items.length + top,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: AppColors.cardBorderOf(context)),
              itemBuilder: (_, row) {
                if (row < top) return _unclearItems();
                final i = row - top;
                final item = _items[i];
                final check = item.productId == null
                    ? null
                    : _voice.toCheck
                          .where((v) => v.productId == item.productId)
                          .firstOrNull;
                return _BillLineRow(
                  check: check == null
                      ? null
                      : _CheckStrip(
                          item: check,
                          enabled: enabled,
                          onChange: () => _chooseVoiceItem(check),
                          onRight: () => _confirmVoiceItem(check),
                        ),
                  index: i,
                  item: item,
                  badge: _lineControlsBadge(item),
                  enabled: enabled,
                  onEdit: () => _showLineControlsSheet(i),
                  onRemove: () => _removeLine(item),
                  onAdjust: (delta) {
                    final next = adjustSaleQuantity(item.quantity, delta);
                    if (delta < 0 && next != null && next <= 0) {
                      _removeLine(item);
                    } else {
                      _updateQty(i, delta);
                    }
                  },
                  onQuantity: (value) => _setQty(i, value),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChanges {
  final double price;
  final double quantity;
  final String? unit;
  final double? gstRate;
  final String discountMode;
  final double discount;
  final String? taxMode;
  final double? customerPrice;

  const _LineChanges({
    required this.price,
    required this.quantity,
    required this.unit,
    required this.gstRate,
    required this.discountMode,
    required this.discount,
    required this.taxMode,
    required this.customerPrice,
  });

  BillItem applyTo(BillItem item) => BillItem.fromMap({
    ...item.toMap(item.billId ?? 0),
    'selling_price_snapshot': price,
    'quantity': quantity,
    'unit_name': unit,
    'gst_percent_snapshot': gstRate,
    'discount_mode': discountMode,
    'discount_value': discount,
    'tax_mode': taxMode,
  });
}

class _LineControlsSheet extends StatefulWidget {
  final BillItem item;
  final String billTaxMode;
  final bool gstRegistered;
  final bool interState;
  final ({String customer, double? price, double regularPrice})? customerPrice;

  const _LineControlsSheet({
    required this.item,
    required this.billTaxMode,
    required this.gstRegistered,
    required this.interState,
    required this.customerPrice,
  });

  @override
  State<_LineControlsSheet> createState() => _LineControlsSheetState();
}

class _LineControlsSheetState extends State<_LineControlsSheet> {
  late String _discountMode = widget.item.discountMode;
  late String? _taxMode = widget.item.taxMode;
  late double? _gstRate = widget.item.gstPercentSnapshot;
  late final _price = TextEditingController(
    text: _plainAmount(widget.item.sellingPriceSnapshot, decimals: 4),
  );
  late final _quantity = TextEditingController(
    text:
        widget.item.draftQuantityInput ??
        _formatQuantityInput(widget.item.quantity),
  );
  late final _unit = TextEditingController(text: widget.item.unit);
  late final _discount = TextEditingController(
    text: widget.item.discountValue > 0
        ? _plainAmount(widget.item.discountValue)
        : '',
  );
  late final _partyPrice = TextEditingController(
    text: widget.customerPrice?.price == null
        ? ''
        : _plainAmount(widget.customerPrice!.price!),
  );
  bool _invalid = false;

  @override
  void dispose() {
    for (final controller in [
      _price,
      _quantity,
      _unit,
      _discount,
      _partyPrice,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  _LineChanges? _input() {
    final price = double.tryParse(_price.text);
    final quantity = saleQuantityValue(_quantity.text);
    final discount = _discount.text.isEmpty
        ? 0.0
        : double.tryParse(_discount.text);
    final partyPrice = double.tryParse(_partyPrice.text);
    if (price == null ||
        !price.isFinite ||
        price > 999999999 ||
        quantity == null ||
        discount == null ||
        !discount.isFinite ||
        (_partyPrice.text.isNotEmpty &&
            (partyPrice == null ||
                !partyPrice.isFinite ||
                partyPrice > 999999999))) {
      return null;
    }
    final unit = _unit.text.trim();
    final result = _LineChanges(
      price: price,
      quantity: quantity,
      unit: unit.isEmpty ? null : unit,
      gstRate: _gstRate,
      discountMode: _discountMode,
      discount: discount,
      taxMode: _taxMode,
      customerPrice: partyPrice,
    );
    final limit = _discountMode == Bill.discountModePercent
        ? 100
        : result.applyTo(widget.item).subtotal;
    return discount <= limit + 1e-6 ? result : null;
  }

  void _update(String value) => setState(() => _invalid = false);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final input = _input();
    final preview = input == null
        ? null
        : BillTotals.forCart(
            [input.applyTo(widget.item)],
            taxMode: widget.billTaxMode,
            gstRegistered: widget.gstRegistered,
            interState: widget.interState,
          );
    final rates = {...billEntryGstRates, ?_gstRate}.toList()..sort();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.item.productName, style: AppText.title),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _numericField(
                  'line-unit-price',
                  _price,
                  l10n.billUnitPrice,
                  decimals: 4,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _numericField(
                  'line-quantity',
                  _quantity,
                  l10n.billQuantity,
                  decimals: 3,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  key: const ValueKey('line-unit'),
                  controller: _unit,
                  maxLength: 30,
                  decoration: InputDecoration(
                    labelText: l10n.billUnit,
                    counterText: '',
                  ),
                  onChanged: _update,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _numericField(
                  'line-discount-value',
                  _discount,
                  l10n.billFeeDiscount,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SegmentedButton<String>(
                key: const ValueKey('line-discount-mode'),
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
                onSelectionChanged: (selected) => setState(() {
                  _discountMode = selected.single;
                  _invalid = false;
                }),
              ),
            ],
          ),
          if (widget.gstRegistered &&
              widget.item.taxTypeSnapshot == TaxType.taxable) ...[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<double>(
              key: const ValueKey('line-gst-rate'),
              initialValue: _gstRate ?? 0,
              decoration: InputDecoration(labelText: l10n.billGstRate),
              items: [
                for (final rate in rates)
                  DropdownMenuItem(
                    value: rate,
                    child: Text('${_plainAmount(rate)}%'),
                  ),
              ],
              onChanged: (rate) => setState(() => _gstRate = rate),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(l10n.billPriceMode, style: AppText.caption),
          SegmentedButton<String>(
            key: const ValueKey('line-tax-mode'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'default',
                label: Text(l10n.billLineTaxDefault),
              ),
              ButtonSegment(
                value: Bill.taxModeInclusive,
                label: Text(l10n.billLineInclusive),
              ),
              ButtonSegment(
                value: Bill.taxModeExclusive,
                label: Text(l10n.billLineExclusive),
              ),
            ],
            selected: {_taxMode ?? 'default'},
            onSelectionChanged: (selected) => setState(() {
              _taxMode = selected.single == 'default' ? null : selected.single;
            }),
          ),
          if (widget.customerPrice case final customer?) ...[
            const SizedBox(height: AppSpacing.sm),
            _numericField(
              'line-customer-price',
              _partyPrice,
              l10n.billLineCustomerPrice(customer.customer),
              hint: l10n.billLineRegularPrice(rupees(customer.regularPrice)),
            ),
          ],
          if (preview != null) ...[
            const SizedBox(height: AppSpacing.sm),
            _BillSummaryRow(
              label: l10n.subtotal,
              value: rupees(preview.subtotal),
            ),
            if (preview.discountAmount > 0)
              _BillSummaryRow(
                label: l10n.billFeeDiscount,
                value: '- ${rupees(preview.discountAmount)}',
              ),
            if (preview.gstAmount > 0)
              _BillSummaryRow(
                label: l10n.billGstTaxPreview,
                value: rupees(preview.gstAmount),
              ),
            _BillSummaryRow(
              label: l10n.total,
              value: rupees(preview.grandTotal),
              isTotal: true,
            ),
          ],
          if (_invalid) _CheckoutError(message: l10n.billCheckoutInvalidItem),
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            key: const ValueKey('line-controls-apply'),
            onPressed: () {
              if (input == null) {
                setState(() => _invalid = true);
                return;
              }
              Navigator.pop(context, input);
            },
            child: Text(l10n.billApply),
          ),
        ],
      ),
    );
  }

  Widget _numericField(
    String key,
    TextEditingController controller,
    String label, {
    int decimals = 2,
    String? hint,
  }) => TextField(
    key: ValueKey(key),
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [_BillDecimalInput(decimals)],
    decoration: InputDecoration(labelText: label, helperText: hint),
    onChanged: _update,
  );
}

/// [value] for an input field without trailing zeroes.
String _plainAmount(double value, {int decimals = 2}) =>
    value.toStringAsFixed(decimals).replaceFirst(RegExp(r'\.?0+$'), '');
