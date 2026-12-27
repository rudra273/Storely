part of '../scan_screen.dart';

/// Lets Storely Biller change this bill, by the same rules as touch.
class _BillerBridge implements BillerHost {
  final _ScanScreenState _s;
  _BillerBridge(this._s);
  static final _db = DatabaseHelper.instance;

  /// Lines at today's price, for products that may need one.
  final _lines = <int, BillItem>{};

  /// Set when a change sells more than the stock; the next message says it.
  String? _shortStock;
  String? takeShortStock() {
    final text = _shortStock;
    _shortStock = null;
    return text;
  }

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
        _shortStock = _s._stockLimitText(line.productName, available);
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
    final added = _SaidParty(said, options: [only]);
    _s._refresh(() {
      _s._pendingParty = {...?_s._pendingParty, ..._customerPartyFields(only)};
      _s._partyPrices = prices;
      _s._partyPricesFor = _s._partyId;
      _s._settledParty = said;
      _s._saidParty = null;
    });
    _s._showPop(
      _Pop(
        _PopKind.party,
        only.party.name,
        detail: _s.context.l10n.billerPartyAdded,
        undo: () => _s._undoSaidParty(added),
      ),
    );
  }

  @override
  void added(List<VoiceItem> items) {
    unawaited(PhoneMic.chime());
    _showAdded(items);
  }

  void _showAdded(List<VoiceItem> items) {
    final short = takeShortStock();
    if (!_s.mounted) return;
    final l10n = _s.context.l10n;
    final one = items.length == 1 ? items.single : null;
    final what = one == null
        ? l10n.billerAddedCount(items.length)
        : l10n.billerAdded(one.name);
    // Items said together with a party must not take its Undo away.
    if (_s._pop case _Pop(kind: _PopKind.party, :final title, :final undo)) {
      final both = [l10n.billerPartyAdded, short ?? what].join(' · ');
      return _s._showPop(_Pop(_PopKind.party, title, detail: both, undo: undo));
    }
    _s._showPop(
      _Pop(
        _PopKind.added,
        what,
        detail:
            short ??
            [
              one == null
                  ? items.map((i) => i.name).toSet().join(', ')
                  : '${one.quantity} ${one.shownUnit}'.trim(),
              if (items.any((i) => i.check)) l10n.billerCheckIt,
            ].join(' · '),
      ),
    );
  }

  @override
  void corrected(String callId, VoiceItem before, VoiceItem? after) {
    final short = takeShortStock();
    if (!_s.mounted) return;
    final l10n = _s.context.l10n;
    void undo() => _s._undoVoice(callId);
    // The merchant sees bill lines, and one line may hold several additions.
    final id = before.unclear ? null : before.productId;
    final now = id == null ? after?.thousandths : lineQuantity(id);
    if (now == null) {
      _s._showPop(
        _Pop(_PopKind.removed, l10n.billerRemoved(before.name), undo: undo),
      );
      return;
    }
    final was = now - (after?.thousandths ?? 0) + before.thousandths;
    String amount(int thousandths) => aiQuantity(thousandths / 1000);
    _s._showPop(
      _Pop(
        _PopKind.updated,
        l10n.billerUpdated(before.name),
        detail:
            short ??
            '${amount(was)} → ${amount(now)} ${before.shownUnit}'.trim(),
        undo: undo,
      ),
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

  /// Shows what happened, next to the mic. A page without the mic gets a
  /// snackbar instead.
  void _showPop(_Pop pop) {
    _popTimer?.cancel();
    final seconds = Duration(seconds: pop.undo == null ? 4 : 8);
    if (_showBillMic && !_pickerOpen) {
      _refresh(() => _pop = pop);
      _popTimer = Timer(seconds, _closePop);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: _aboveMic,
          content: Text([pop.title, ?pop.detail].join(' · ')),
          persist: false,
          duration: seconds,
          action: pop.undo == null
              ? null
              : SnackBarAction(label: context.l10n.undo, onPressed: pop.undo!),
        ),
      );
  }

  void _closePop() {
    _popTimer?.cancel();
    _refresh(() => _pop = null);
  }

  void _voiceNote(String text) => _showPop(_Pop(_PopKind.note, text));

  EdgeInsets get _aboveMic => EdgeInsets.fromLTRB(
    12,
    0,
    12,
    (_showBillMic ? 160 : 80) + MediaQuery.paddingOf(context).bottom,
  );

  Future<void> _undoVoice(String callId) async {
    final failed = context.l10n.billerUnknown;
    try {
      final done = await _voice.undo(callId);
      final note = done ? _bridge.takeShortStock() : failed;
      if (mounted && note != null) _voiceNote(note);
    } catch (_) {
      // The failed save has already been shown.
    }
  }

  /// Opens the mic for the whole bill. It stays open until the merchant taps
  /// it, leaves, or the server ends the session.
  Future<void> _startBiller() async {
    if (_live?.phase == BillerPhase.stopping && !_startingVoice) {
      // Tapped on again while the last items of the session before still come.
      _refresh(() => _startingVoice = true);
      await _liveRun;
      if (!mounted) return;
      _refresh(() => _startingVoice = false);
      if (ModalRoute.of(context)?.isCurrent != true) return;
    }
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
    final timing = BillerTiming();
    try {
      final api = CloudService.instance.accountApi!;
      final client = AiClient(api, api.user!.id, (await _checkoutScope).shopId);
      final access = await client.access();
      timing
        ..step('access')
        ..log('start');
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
    _refresh(() => _awaitingVoice = true);
    await _liveRun;
    _refresh(() => _awaitingVoice = false);
  }

  /// True when nothing spoken is left out of the bill. Otherwise says so; the
  /// merchant has to choose or remove each item.
  Future<bool> _voiceSettled() async {
    await _endVoice();
    if (!mounted) return false;
    final count = _voice.unclear.length;
    if (count == 0) return _voiceChecked();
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

  /// Items to check never block the bill; the merchant is reminded once here.
  Future<bool> _voiceChecked() async {
    final count = _voice.toCheck.length;
    if (count == 0) return true;
    final right = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('voice-check-reminder'),
        content: Text(context.l10n.billerCheckReminder(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.billerReview),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.billerContinue),
          ),
        ],
      ),
    );
    return right == true && mounted;
  }

  Future<void> _confirmVoiceItem(VoiceItem item) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      await _voice.confirm(item.ref);
      unawaited(HapticFeedback.selectionClick());
    } catch (_) {
      // The failed save has already been shown.
    }
  }

  String _spokenLabel(VoiceItem item) =>
      '“${item.asked}” · ${item.quantity} ${item.unit == 'catalog' ? '' : item.unit}'
          .trim();

  void _createVoiceItem(VoiceItem item, [String? name]) =>
      unawaited(_openQuickBillItem(query: name ?? item.asked, spoken: item));

  /// Puts an item made in the quick form on the bill, in place of [spoken].
  Future<void> _placeSpoken(VoiceItem spoken, BillItem line) async {
    // Voice may have changed the quantity while the form was open.
    final now = _voice.items.where((i) => i.ref == spoken.ref).firstOrNull;
    if (now == null) return;
    if (_cartProducts[line.productId] case final product?) {
      return _pickVoiceItem(now, product);
    }
    if (_pendingCheckoutBlocksEdit()) return;
    line.quantity = now.thousandths / 1000;
    _refresh(() => _items.add(line));
    await _voice.remove(now.ref);
  }

  Future<void> _chooseVoiceItem(VoiceItem item) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      final matcher = ItemMatcher(await _voice.host.catalog());
      if (!mounted) return;
      final op = item.spoken;
      final product = await chooseSpokenItem(
        context,
        matcher,
        op,
        avatar: _sheetAvatar(),
        onCreate: _canAddCustomLines
            ? (name) => _createVoiceItem(item, name)
            : null,
      );
      if (product == null || !mounted) return;
      await _pickVoiceItem(item, product);
    } catch (error, stack) {
      AppLog.error('Choose voice item', error.runtimeType, stack);
      if (mounted) _voiceNote(context.l10n.assistManual);
    }
  }

  Future<void> _pickVoiceItem(VoiceItem item, Product product) async {
    if (_pendingCheckoutBlocksEdit()) return;
    try {
      if (await _voice.choose(item.ref, product)) {
        unawaited(HapticFeedback.selectionClick());
        _bridge._showAdded([
          for (final i in _voice.items)
            if (i.ref == item.ref) i,
        ]);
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
      final note = missed ? l10n.assistManual : _bridge.takeShortStock();
      if (note != null && mounted) _voiceNote(note);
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
  /// the choice to make a new one. A party chosen since then stays.
  Future<void> _undoSaidParty(_SaidParty said) async {
    if (_partyId != said.options.single.party.id) return;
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

  /// The avatar in the sheet that asks which item was said. It still listens.
  Widget? _sheetAvatar() {
    final live = _live;
    if (live == null) return null;
    return ListenableBuilder(
      listenable: Listenable.merge([live, BillerAvatar.current]),
      builder: (context, _) => _AvatarButton(
        avatar: BillerAvatar.current.value,
        mood: switch (live.phase) {
          BillerPhase.off || BillerPhase.stopping => BillerMood.off,
          BillerPhase.reconnecting => BillerMood.offline,
          _ when live.working => BillerMood.working,
          _ => BillerMood.asking,
        },
        level: live.level,
        size: AppSpacing.minTouch,
        plain: true,
        onTap: live.stop,
      ),
    );
  }

  Widget _buildBillMic() {
    final live = _live;
    return ListenableBuilder(
      listenable: Listenable.merge([live, BillerAvatar.current]),
      builder: (context, _) {
        final l10n = context.l10n;
        final phase = live?.phase;
        final offline = phase == BillerPhase.reconnecting;
        final unclear = phase == BillerPhase.listening
            ? _voice.unclear.lastOrNull
            : null;
        // Undo is only offered for a moment, so nothing covers it.
        final pop = _pop?.undo != null
            ? _pop
            : offline
            ? _Pop(
                _PopKind.offline,
                l10n.billerStateOffline,
                detail: l10n.billerItemsSafe,
              )
            : _pop ??
                  (unclear == null
                      ? null
                      : _Pop(
                          _PopKind.asking,
                          unclear.status == VoiceStatus.notFound
                              ? '“${unclear.asked}”'
                              : l10n.billerWhich(unclear.asked),
                          detail: switch (unclear.matches) {
                            _ when unclear.status == VoiceStatus.notFound =>
                              l10n.billerNotFound,
                            null => l10n.billerChoose,
                            final n => l10n.billerMatches(
                              n < 20 ? '$n' : '$n+',
                            ),
                          },
                          onTap: () => _chooseVoiceItem(unclear),
                        ));
        final mood = switch (phase) {
          null => _startingVoice ? BillerMood.working : BillerMood.off,
          BillerPhase.off => BillerMood.off,
          BillerPhase.reconnecting => BillerMood.offline,
          BillerPhase.connecting => BillerMood.working,
          // The mic is off at once. The last items may still come, which only
          // matters when something waits for them.
          BillerPhase.stopping =>
            _startingVoice || _awaitingVoice
                ? BillerMood.working
                : BillerMood.off,
          BillerPhase.listening when live!.working => BillerMood.working,
          BillerPhase.listening => switch (pop?.kind) {
            _PopKind.asking => BillerMood.asking,
            _PopKind.added ||
            _PopKind.updated ||
            _PopKind.party => BillerMood.happy,
            _ => BillerMood.listening,
          },
        };
        final avatar = BillerAvatar.current.value;
        final button = _AvatarButton(
          key: ValueKey(
            mood == BillerMood.off ? 'checkout-start-voice' : 'voice-bill-mic',
          ),
          avatar: avatar,
          mood: mood,
          level: live?.level,
          size: avatar.size,
          onTap: switch (phase) {
            null || BillerPhase.off || BillerPhase.stopping =>
              _startingVoice || _awaitingVoice ? null : _startBiller,
            _ => live!.stop,
          },
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: LayoutBuilder(
            builder: (context, box) {
              final large = AppText.isLarge(context) && box.maxHeight >= 180;
              return Flex(
                // Large text gets the whole width, above the avatar, if there is
                // room for both.
                direction: large ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: large
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.center,
                children: [
                  if (pop != null) ...[
                    Flexible(
                      child: _PopView(
                        key: identical(pop, _pop)
                            ? ObjectKey(pop)
                            : ValueKey((pop.kind, pop.title)),
                        pop: pop,
                        onUndo: () {
                          _closePop();
                          pop.undo!();
                        },
                      ),
                    ),
                    const SizedBox(width: 10, height: 10),
                  ],
                  button,
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// The mic: one of the five avatars.
class _AvatarButton extends StatelessWidget {
  final BillerAvatar avatar;
  final BillerMood mood;
  final ValueListenable<double>? level;
  final double size;
  final bool plain;
  final VoidCallback? onTap;
  const _AvatarButton({
    super.key,
    required this.avatar,
    required this.mood,
    required this.size,
    this.level,
    this.plain = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final off = mood == BillerMood.off;
    return Semantics(
      container: true,
      liveRegion: true,
      button: true,
      // Only on, off and offline are read out, not every pause.
      label: switch (mood) {
        BillerMood.off => l10n.billerStateOff,
        BillerMood.offline => l10n.billerStateOffline,
        _ when onTap == null => l10n.billerStateWorking,
        _ => l10n.billerStateListening,
      },
      child: Tooltip(
        message: off ? l10n.billerStart : l10n.billerStop,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            onTap: onTap,
            radius: size / 2,
            child: BillerAvatarView(
              avatar: avatar,
              mood: mood,
              level: level,
              size: size,
              plain: plain,
            ),
          ),
        ),
      ),
    );
  }
}

enum _PopKind { added, updated, removed, party, asking, offline, note }

/// What voice just did, or needs.
class _Pop {
  final _PopKind kind;
  final String title;
  final String? detail;
  final VoidCallback? undo, onTap;
  const _Pop(this.kind, this.title, {this.detail, this.undo, this.onTap});
}

/// The dark bubble beside the avatar.
class _PopView extends StatelessWidget {
  final _Pop pop;
  final VoidCallback onUndo;
  const _PopView({super.key, required this.pop, required this.onUndo});

  static const _lilac = Color(0xFFC9BEFF);

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.onAccentOf(context);
    final dark = AppColors.isDark(context);
    final (icon, color) = switch (pop.kind) {
      _PopKind.added => (Icons.check_rounded, AppColors.successDark),
      _PopKind.updated => (Icons.edit_rounded, AppColors.brandGold),
      _PopKind.removed => (Icons.remove_rounded, AppColors.dangerDark),
      _PopKind.party => (Icons.person_outline_rounded, AppColors.successDark),
      _PopKind.asking => (Icons.help_outline_rounded, _lilac),
      _PopKind.offline => (Icons.wifi_off_rounded, _lilac),
      _PopKind.note => (Icons.info_outline_rounded, _lilac),
    };
    // Beside large text the button would leave no room for the name.
    final large = AppText.isLarge(context);
    final undo = pop.undo == null
        ? null
        : TextButton(
            key: const ValueKey('biller-undo'),
            style: TextButton.styleFrom(
              foregroundColor: dark ? AppColors.aiViolet : _lilac,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            ),
            onPressed: onUndo,
            child: Text(context.l10n.undo),
          );
    final view = Semantics(
      container: true,
      liveRegion: true,
      child: Material(
        key: const ValueKey('biller-pop'),
        color: AppColors.accentOf(context),
        borderRadius: AppRadius.heroInsetRadius,
        elevation: 3,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: pop.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56, maxWidth: 420),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 10),
                CircleAvatar(
                  radius: 16,
                  backgroundColor: color,
                  child: Icon(icon, size: 20, color: AppColors.ink900),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pop.title,
                          style:
                              (pop.kind == _PopKind.note
                                      ? AppText.callout
                                      : AppText.headline)
                                  .copyWith(color: ink),
                        ),
                        if (pop.detail case final detail?)
                          Text(
                            detail,
                            style: AppText.subheadline.copyWith(
                              color: dark ? AppColors.ink700 : AppColors.ink300,
                            ),
                          ),
                        if (undo != null && large) undo,
                      ],
                    ),
                  ),
                ),
                if (undo != null && !large)
                  undo
                else if (pop.onTap != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(Icons.chevron_right_rounded, color: ink),
                  )
                else
                  const SizedBox(width: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return view;
    // Slides out of the avatar.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (_, away, child) => Transform.translate(
        offset: Offset(24 * away, 0),
        child: Opacity(opacity: 1 - away, child: child),
      ),
      child: view,
    );
  }
}

/// Under a bill line that voice added without being fully sure.
class _CheckStrip extends StatelessWidget {
  final VoiceItem item;
  final bool enabled;
  final VoidCallback onChange, onRight;
  const _CheckStrip({
    required this.item,
    required this.enabled,
    required this.onChange,
    required this.onRight,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = AppColors.warningOf(context);
    final words = Text(
      l10n.billerCheck(item.asked),
      style: AppText.footnote.copyWith(color: color),
    );
    final large = AppText.isLarge(context);
    return Container(
      key: ValueKey('voice-check-${item.ref}'),
      margin: const EdgeInsetsDirectional.only(
        end: AppSpacing.md,
        bottom: AppSpacing.xs,
      ),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningSoftOf(context),
        borderRadius: AppRadius.mdRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (large)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: words,
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!large) Expanded(child: words),
              Flexible(
                flex: 0,
                child: TextButton(
                  key: ValueKey('voice-change-${item.ref}'),
                  style: TextButton.styleFrom(
                    foregroundColor: color,
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: enabled ? onChange : null,
                  child: Text(l10n.billerChange),
                ),
              ),
              IconButton(
                key: ValueKey('voice-right-${item.ref}'),
                tooltip: l10n.billerRight,
                onPressed: enabled ? onRight : null,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(Icons.check_rounded, size: 20, color: color),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Spoken items that are not on the bill yet. They are never in the total.
class _UnclearItems extends StatelessWidget {
  final List<VoiceItem> items;
  final bool enabled;
  final ValueChanged<VoiceItem> onChoose, onRemove;
  final void Function(VoiceItem, Product) onPick;

  /// Null when this person may not add items.
  final ValueChanged<VoiceItem>? onCreate;
  const _UnclearItems({
    required this.items,
    required this.enabled,
    required this.onChoose,
    required this.onPick,
    required this.onCreate,
    required this.onRemove,
  });

  /// More buttons than this are slower than the search.
  static const _most = 4;

  Widget _actions(BuildContext context, VoiceItem item) {
    final l10n = context.l10n;
    final missing = item.status == VoiceStatus.notFound;
    Widget button(
      String key,
      String label,
      VoidCallback onTap, [
      IconData? icon,
    ]) => OutlinedButton.icon(
      key: ValueKey('$key-${item.ref}'),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      ),
      onPressed: enabled ? onTap : null,
      icon: icon == null ? null : Icon(icon, size: 18),
      label: Text(label),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        children: [
          for (final p in item.close.take(_most))
            button(
              'voice-pick-${p.id}',
              '${p.name} · ${rupees(p.sellingPrice)}',
              () => onPick(item, p),
            ),
          button(
            'voice-search',
            l10n.billerSearch,
            () => onChoose(item),
            Icons.search_rounded,
          ),
          if (onCreate case final create? when missing)
            button(
              'voice-create',
              l10n.billerNewItem,
              () => create(item),
              Icons.add_rounded,
            ),
        ],
      ),
    );
  }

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
                Icon(
                  Icons.help_outline_rounded,
                  size: 20,
                  color: AppColors.aiVioletOf(context),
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
          for (final item in items) ...[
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
                              '“${item.asked}” · '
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
            _actions(context, item),
          ],
          Divider(height: 1, color: AppColors.cardBorderOf(context)),
        ],
      ),
    );
  }
}

/// A name the merchant spoke, and the parties it may mean.
class _SaidParty {
  final String name;
  final List<PartySummary> options;
  final bool canCreate;

  const _SaidParty(
    this.name, {
    this.options = const [],
    this.canCreate = false,
  });
}

/// Under the party bar: the parties a spoken name may mean. Nothing here
/// blocks the mic or the bill.
class _SaidPartyCard extends StatelessWidget {
  static const most = 5;

  final _SaidParty said;
  final bool enabled, canSave;
  final ValueChanged<PartySummary> onChoose;
  final VoidCallback onCreate, onSearch, onClose;

  const _SaidPartyCard({
    required this.said,
    required this.enabled,
    required this.canSave,
    required this.onChoose,
    required this.onCreate,
    required this.onSearch,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = Expanded(
      child: Text(
        l10n.partySaid(said.name),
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
          ),
        ),
      ),
    );
  }
}
