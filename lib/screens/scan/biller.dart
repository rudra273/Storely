part of '../scan_screen.dart';

/// Lets Storely Biller change this bill, by the same rules as touch.
class _BillerBridge implements BillerHost {
  final _ScanScreenState _s;
  _BillerBridge(this._s);
  static final _db = DatabaseHelper.instance;

  /// Lines at today's price, for products that may need one.
  final _lines = <int, BillItem>{};

  @override
  Future<List<Product>> catalog() async =>
      _db.listCheckoutProducts(await _s._checkoutScope, limit: null);

  @override
  Future<void> prepare(Iterable<int> productIds) async {
    final ids = productIds.toSet();
    if (ids.isEmpty) return;
    ids.forEach(_lines.remove);
    final products = await _db.getCheckoutCartProducts(
      await _s._checkoutScope,
      ids,
    );
    for (final product in products) {
      _s._cartProducts[product.id!] = product;
      _lines[product.id!] = await _s._lineFor(product);
    }
  }

  @override
  bool change(int productId, int delta) {
    if (_s._checkoutState['pending'] != null) return false;
    final items = _s._items;
    final at = items.indexWhere((i) => i.productId == productId);
    final line = at < 0 ? _lines[productId] : items[at];
    if (at < 0 && delta <= 0) return true;
    if (line == null || line.draftQuantityInput != null) return false;
    final before = at < 0 ? 0 : lineQuantity(productId);
    if (before == null) return false;
    final next = before + delta;
    if (next <= 0) {
      // Kept, so Undo brings back the same price and discount.
      _lines[productId] = items.removeAt(at);
      return true;
    }
    final quantity = saleQuantityValue(aiQuantity(next / 1000));
    if (quantity == null) return false;
    line.quantity = quantity;
    if (at < 0) {
      items.add(line);
      _lines.remove(productId);
    }
    if (delta > 0 && _s.mounted) {
      final available = _s._availableStockForItem(line);
      if (available != null && exceedsStock(quantity, available)) {
        _s._showStockLimitMessage(line.productName, available);
      }
    }
    return true;
  }

  @override
  int? lineQuantity(int productId) {
    final line = _s._items.where((i) => i.productId == productId).firstOrNull;
    return line == null
        ? null
        : saleQuantityThousandths(line.quantity.toString())?.toInt();
  }

  @override
  Future<void> save() async {
    _s._draftTimer?.cancel();
    try {
      await _s._flushCart();
    } catch (_) {
      // The change is taken back, so the bill is again what was saved.
      _s._lastDraftError = null;
      rethrow;
    }
  }

  /// Fills the customer in when exactly one saved party fits the name.
  /// Otherwise lists the parties to choose from, or offers to make a new one.
  /// A customer already on the bill is never replaced.
  @override
  Future<void> customer(String name) async {
    final said = Party.cleanText(name);
    if (said == null) return;
    final current = (_s._partyFields['name'] as String? ?? '').trim();
    if (current.isNotEmpty &&
        (partyFits(said, current) || said == _s._settledParty)) {
      return;
    }
    final match = matchParty(
      said,
      await _db.getPartySummaries(
        type: PartyType.customer,
        search: partySearchWord(said),
      ),
      (p) => p.party.name,
    );
    if (!_s.mounted || _s._checkoutState['pending'] != null) return;
    void ask(List<PartySummary> options) => _s._refresh(
      () => _s._saidParty = _SaidParty(
        said,
        options: options,
        canCreate: !match.exact,
      ),
    );

    final only = match.only;
    if (only == null) return ask(match.options);
    // Taken back once with Undo: never added without asking again.
    if (current.isNotEmpty || said == _s._settledParty) return ask([only]);
    var prices = const <int, double>{};
    if ((await _db.getItemSettings()).partyWisePrice) {
      prices = await _db.getPartyPriceMap(only.party.id!);
      // Do not silently reprice what is already on the bill.
      if (_s._items.any((i) => prices.containsKey(i.productId))) {
        if (_s.mounted) ask([only]);
        return;
      }
    }
    if (!_s.mounted || _s._checkoutState['pending'] != null) return;
    // The merchant may have picked someone by touch meanwhile.
    if ((_s._partyFields['name'] as String? ?? '').trim().isNotEmpty) return;
    _s._refresh(() {
      _s._pendingParty = {...?_s._pendingParty, ..._customerPartyFields(only)};
      _s._partyPrices = prices;
      _s._partyPricesFor = _s._partyId;
      _s._settledParty = said;
      _s._saidParty = _SaidParty(said, options: [only], added: only);
    });
  }

  @override
  void added() {
    unawaited(PhoneMic.chime());
    if (_s.mounted) _s._showVoiceAdded();
  }

  @override
  void corrected(String callId, VoiceItem before, VoiceItem? after) {
    if (!_s.mounted) return;
    final l10n = _s.context.l10n;
    _s._voiceNote(
      after == null
          ? l10n.billerRemoved(before.name)
          : l10n.billerChanged(
              after.name,
              '${after.quantity} ${after.shownUnit}'.trim(),
            ),
      onUndo: () => _s._undoVoice(callId),
    );
  }

  @override
  void refused(VoiceRefusal why) {
    if (!_s.mounted) return;
    final l10n = _s.context.l10n;
    _s._voiceNote(switch (why) {
      VoiceRefusal.locked => l10n.billerLocked,
      VoiceRefusal.unknown => l10n.billerUnknown,
      VoiceRefusal.tooMuch => l10n.billerTooMuch,
    });
  }
}

extension _VoiceBilling on _ScanScreenState {
  String get _voiceState => jsonEncode(_voice.toJson());

  /// A message that leaves the mic and the Bill button free.
  void _voiceNote(String text, {VoidCallback? onUndo}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: _aboveMic,
          content: Text(text),
          persist: false,
          duration: Duration(seconds: onUndo == null ? 4 : 8),
          action: onUndo == null
              ? null
              : SnackBarAction(label: context.l10n.undo, onPressed: onUndo),
        ),
      );
  }

  EdgeInsets get _aboveMic => EdgeInsets.fromLTRB(
    12,
    0,
    12,
    (_showBillMic ? 160 : 80) + MediaQuery.paddingOf(context).bottom,
  );

  Future<void> _undoVoice(String callId) async {
    final failed = context.l10n.billerUnknown;
    try {
      if (await _voice.undo(callId) || !mounted) return;
      _voiceNote(failed);
    } catch (_) {
      // The failed save has already been shown.
    }
  }

  /// Opens the mic for the whole bill. It stays open until the merchant taps
  /// it, leaves, or the server ends the session.
  Future<void> _startBiller() async {
    if (_live != null ||
        _startingVoice ||
        !_draftReady ||
        _pendingCheckoutBlocksEdit() ||
        _isSavingBill ||
        _isOpeningBillSheet ||
        _isSendingHandoff ||
        _pickerOpen) {
      return;
    }
    final l10n = context.l10n;
    if (_amountCtrl.text.trim().isNotEmpty) {
      _voiceNote(l10n.billerCheckBill);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    _refresh(() => _startingVoice = true);
    BillerLive? live;
    try {
      final api = CloudService.instance.accountApi!;
      final client = AiClient(api, api.user!.id, (await _checkoutScope).shopId);
      final access = await client.access();
      if (!mounted) return;
      if (!access.biller) {
        _voiceNote(_voiceProblem(access.reason));
        return;
      }
      final agreed = await confirmAiNotice(
        context,
        actor: client.actor,
        version: access.noticeVersion,
      );
      if (!agreed || !mounted) return;
      var languages = await savedBillingLanguages(client.actor);
      if (!mounted) return;
      languages ??= await chooseBillingLanguages(context, actor: client.actor);
      if (languages == null ||
          !mounted ||
          _pickerOpen ||
          _isOpeningBillSheet ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final spoken = languages;
      _voiceActor = client.actor;
      live = _live = BillerLive(
        items: _voice,
        ticket: (key) async {
          // Every connection belongs to the shop and account of this bill.
          final now = await DatabaseHelper.instance.captureCheckoutScope();
          if (now.shopId != client.shop || api.user?.id != client.actor) {
            throw const FormatException('Checkout shop or account changed');
          }
          return client.startBiller(key, spoken);
        },
        connect: () => openBillerSocket(client),
        onWarning: (seconds) {
          if (mounted) _voiceNote(l10n.billerWarning(seconds));
        },
      );
    } on ApiException catch (error) {
      if (mounted) _voiceNote(_voiceProblem(error.code));
    } catch (error, stack) {
      AppLog.error('Start voice billing', error.runtimeType, stack);
      if (mounted) _voiceNote(l10n.billerUnavailable);
    } finally {
      if (mounted) _refresh(() => _startingVoice = false);
    }
    if (live == null) return;
    final run = _liveRun = live.run();
    final stop = await run;
    if (identical(_live, live)) _live = null;
    live.dispose();
    if (!mounted) return;
    _refresh();
    final message = switch (stop.end) {
      BillerEnd.user => null,
      BillerEnd.silence => l10n.billerEndedSilence,
      BillerEnd.limit => l10n.billerEndedLimit,
      BillerEnd.access => l10n.billerEndedAccess,
      BillerEnd.replaced => l10n.billerEndedReplaced,
      BillerEnd.offline => l10n.billerOffline,
      BillerEnd.permission => l10n.assistVoiceDenied,
      BillerEnd.interrupted => l10n.billerFailed,
      BillerEnd.failed when stop.code != null => _voiceProblem(stop.code),
      BillerEnd.failed => l10n.billerFailed,
    };
    if (message != null) _voiceNote(message);
  }

  /// Known error codes only. Never show what a provider said.
  String _voiceProblem(String? code) => switch (code) {
    'ai_daily_limit' => context.l10n.billerEndedLimit,
    'ai_capacity' => context.l10n.billerCapacity,
    'ai_throttled' || 'busy' => context.l10n.billerBusy,
    _ => context.l10n.billerUnavailable,
  };

  /// Turns the mic off and waits until everything already said is on the bill.
  Future<void> _endVoice() async {
    final live = _live;
    if (live == null) return;
    live.stop();
    await _liveRun;
  }

  /// True when nothing spoken is left out of the bill. Otherwise says so; the
  /// merchant has to choose or remove each item.
  Future<bool> _voiceSettled() async {
    await _endVoice();
    if (!mounted) return false;
    final count = _voice.unclear.length;
    if (count == 0) return true;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('voice-reminder'),
        content: Text(context.l10n.billerReminder(count)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.billerReview),
          ),
        ],
      ),
    );
    return false;
  }

  Future<void> _chooseVoiceItem(VoiceItem item) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      final matcher = ItemMatcher(await _voice.host.catalog());
      if (!mounted) return;
      final op = item.spoken;
      final product = (await chooseItems(context, matcher, [op]))[op];
      if (product == null || !mounted) return;
      if (await _voice.choose(item.ref, product)) {
        HapticFeedback.selectionClick();
      } else if (mounted) {
        _voiceNote(saleQuantityGuidance);
      }
    } catch (error, stack) {
      AppLog.error('Choose voice item', error.runtimeType, stack);
      if (mounted) _voiceNote(context.l10n.assistManual);
    }
  }

  Future<void> _removeVoiceItem(VoiceItem item) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      await _voice.remove(item.ref);
    } catch (_) {
      // The failed save has already been shown.
    }
  }

  /// Puts the items of a chat answer on this bill. They are ordinary lines:
  /// the live agent never hears of them.
  Future<void> _openAiDraft(AiDraft draft) async {
    final l10n = context.l10n;
    try {
      await _flushCart();
      final scope = await _checkoutScope;
      if (!mounted) return;
      if (draft.cart != _checkoutCart?.cart.uuid ||
          draft.revision != (_checkoutCart?.revision ?? 0) ||
          draft.actor != CloudService.instance.accountApi?.user?.id ||
          draft.shop != scope.shopId ||
          draft.device != scope.deviceId ||
          _pendingCheckoutBlocksEdit()) {
        _showCheckoutSnackBar(
          'The draft changed. Review the bill before adding items.',
        );
        return;
      }
      final host = _voice.host;
      if (draft.lines.keys.firstOrNull?.customerName case final name?) {
        await host.customer(name);
      }
      await host.prepare({for (final p in draft.lines.values) p.id!});
      if (!mounted) return;
      var missed = false;
      _refresh(() {
        for (final MapEntry(key: op, value: product) in draft.lines.entries) {
          final amount = saleQuantityThousandths(aiQuantity(op.quantity))!;
          if (!host.change(product.id!, amount.toInt())) missed = true;
        }
      });
      await host.save();
      if (missed && mounted) _voiceNote(l10n.assistManual);
    } catch (error, stack) {
      AppLog.error('Open AI draft', error.runtimeType, stack);
      if (mounted) _showCheckoutSnackBar(l10n.assistManual);
    }
  }

  /// The merchant tapped one of the parties offered for a spoken name.
  Future<void> _chooseSaidParty(PartySummary party) async {
    final said = _saidParty?.name;
    if (_pendingCheckoutBlocksEdit()) return;
    await _setParty(_customerPartyFields(party));
    _settledParty = said;
  }

  /// Takes back the party that was added without asking, and offers it with
  /// the choice to make a new one.
  Future<void> _undoSaidParty(_SaidParty said) async {
    if (_pendingCheckoutBlocksEdit()) return;
    await _setParty(_walkInPartyFields());
    if (!mounted) return;
    _settledParty = said.name;
    _refresh(
      () => _saidParty = _SaidParty(
        said.name,
        options: said.options,
        canCreate: true,
      ),
    );
  }

  Future<void> _createSaidParty(String name) async {
    if (_creatingParty || _pendingCheckoutBlocksEdit()) return;
    _refresh(() => _creatingParty = true);
    try {
      final fields = await _newPartyFields(name);
      if (!mounted || _pendingCheckoutBlocksEdit()) return;
      await _setParty(fields);
      _settledParty = name;
    } catch (error, stack) {
      AppLog.error('Create spoken party', error.runtimeType, stack);
      if (mounted) _voiceNote(context.l10n.partyCreateFailed);
    } finally {
      if (mounted) _refresh(() => _creatingParty = false);
    }
  }

  Widget _buildBillMic() {
    final live = _live;
    if (live == null && !_startingVoice) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: FloatingActionButton(
          key: const ValueKey('checkout-start-voice'),
          heroTag: null,
          shape: const CircleBorder(),
          backgroundColor: AppColors.aiViolet,
          foregroundColor: Colors.white,
          tooltip: context.l10n.billerStart,
          onPressed: _startBiller,
          child: const Icon(Icons.mic_rounded, size: 28),
        ),
      );
    }
    if (live == null) return const _BillMic(phase: BillerPhase.connecting);
    return ListenableBuilder(
      listenable: live,
      builder: (context, _) => _BillMic(
        phase: live.phase,
        level: live.level,
        added: _voiceAdded,
        onStop: live.stop,
      ),
    );
  }
}

/// The open microphone, with words only when the merchant should know more.
class _BillMic extends StatelessWidget {
  final BillerPhase phase;
  final ValueListenable<double>? level;
  final bool added;
  final VoidCallback? onStop;
  const _BillMic({
    required this.phase,
    this.level,
    this.added = false,
    this.onStop,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (phase == BillerPhase.reconnecting)
        Flexible(
          child: Container(
            key: const ValueKey('voice-reconnecting'),
            margin: const EdgeInsetsDirectional.only(end: AppSpacing.md),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevatedOf(context),
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: AppColors.cardBorderOf(context)),
            ),
            child: Text(
              context.l10n.billerReconnecting,
              style: AppText.footnote.copyWith(
                color: AppColors.labelOf(context),
              ),
            ),
          ),
        ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: LivingMic(
          mood: phase != BillerPhase.listening
              ? MicMood.waiting
              : added
              ? MicMood.adding
              : MicMood.listening,
          level: level,
          size: 56,
          spread: .8,
          tooltip: context.l10n.billerStop,
          onTap: onStop,
        ),
      ),
    ],
  );
}

/// Spoken items that are not on the bill yet. They are never in the total.
class _UnclearItems extends StatelessWidget {
  final List<VoiceItem> items;
  final bool enabled;
  final ValueChanged<VoiceItem> onChoose, onRemove;
  const _UnclearItems({
    required this.items,
    required this.enabled,
    required this.onChoose,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      key: const ValueKey('voice-unclear'),
      color: AppColors.surfaceOf(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.help_outline_rounded,
                  size: 20,
                  color: AppColors.aiViolet,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.billerUnclearCount(items.length),
                    style: AppText.subtitle.copyWith(
                      color: AppColors.labelOf(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final item in items)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: ValueKey('voice-choose-${item.ref}'),
                    onTap: enabled ? () => onChoose(item) : null,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.sm,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '“${item.mention}” · '
                                      '${item.quantity} ${item.shownUnit}'
                                  .trim(),
                              style: AppText.body.copyWith(
                                color: AppColors.labelOf(context),
                              ),
                            ),
                            Text(
                              item.status == VoiceStatus.notFound
                                  ? l10n.billerNotFound
                                  : l10n.billerChoose,
                              style: AppText.footnote.copyWith(
                                color: AppColors.secondaryLabelOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  key: ValueKey('voice-remove-${item.ref}'),
                  tooltip: l10n.billerRemove,
                  onPressed: enabled ? () => onRemove(item) : null,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ),
          Divider(height: 1, color: AppColors.cardBorderOf(context)),
        ],
      ),
    );
  }
}

/// A name the merchant spoke, and what became of it.
class _SaidParty {
  final String name;
  final List<PartySummary> options;
  final bool canCreate;

  /// Put on the bill without asking; can be undone.
  final PartySummary? added;

  const _SaidParty(
    this.name, {
    this.options = const [],
    this.canCreate = false,
    this.added,
  });
}

/// Under the party bar: the parties a spoken name may mean, or the one it was
/// matched with. Nothing here blocks the mic or the bill.
class _SaidPartyCard extends StatelessWidget {
  static const most = 5;

  final _SaidParty said;
  final bool enabled, canSave;
  final ValueChanged<PartySummary> onChoose;
  final VoidCallback onCreate, onUndo, onSearch, onClose;

  const _SaidPartyCard({
    required this.said,
    required this.enabled,
    required this.canSave,
    required this.onChoose,
    required this.onCreate,
    required this.onUndo,
    required this.onSearch,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final added = said.added;
    final title = Expanded(
      child: Text(
        added == null
            ? l10n.partySaid(said.name)
            : l10n.partyAdded(added.party.name),
        style: AppText.footnote.copyWith(color: AppColors.labelOf(context)),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: AppCard(
        key: const ValueKey('said-party'),
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  title,
                  if (added != null)
                    TextButton(
                      key: const ValueKey('said-party-undo'),
                      onPressed: enabled ? onUndo : null,
                      child: Text(l10n.undo),
                    )
                  else
                    IconButton(
                      key: const ValueKey('said-party-close'),
                      tooltip: l10n.billerRemove,
                      onPressed: onClose,
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                ],
              ),
              if (added == null) ...[
                for (final party in said.options.take(most))
                  _PartyTile(
                    key: ValueKey('said-party-${party.party.uuid}'),
                    party: party,
                    onTap: enabled ? () => onChoose(party) : null,
                  ),
                if (said.options.length > most)
                  ListTile(
                    key: const ValueKey('said-party-more'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.search_rounded),
                    title: Text(l10n.partySeeAll(said.options.length)),
                    onTap: enabled ? onSearch : null,
                  ),
                if (said.canCreate)
                  _CreatePartyTile(
                    key: const ValueKey('said-party-create'),
                    name: said.name,
                    canSave: canSave,
                    onTap: enabled ? onCreate : null,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
