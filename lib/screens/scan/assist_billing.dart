part of '../scan_screen.dart';

extension _AssistBilling on _ScanScreenState {
  Future<void> _openAssist({
    ({AssistSession session, Map<AssistAdd, Product> lines})? preview,
  }) async {
    if (_startingVoice ||
        _voiceControl != null ||
        !_draftReady ||
        _pendingCheckoutBlocksEdit() ||
        _isProcessing ||
        _isSavingBill ||
        _isOpeningBillSheet ||
        _isSendingHandoff ||
        _pickerOpen) {
      return;
    }
    final unavailable = context.l10n.assistManual;
    _startingVoice = true;
    try {
      await _flushCart();
      final scope = await _checkoutScope;
      if (!mounted ||
          _pickerOpen ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (_amountCtrl.text.trim().isNotEmpty ||
          _checkoutState['reviewed_items'] != null ||
          _checkoutState['reviewed_context'] != null ||
          _items.any((i) => i.draftQuantityInput != null)) {
        _showCheckoutSnackBar(unavailable);
        return;
      }
      var cart = _checkoutCart;
      final revision = (cart?.revision ?? 0).toString();
      final actor = CloudService.instance.accountApi!.user!.id;
      final existing = preview?.session ?? _assistSession;
      if (preview != null &&
          (!preview.session.reusable(
                cart?.cart.uuid,
                actor,
                scope.shopId,
                scope.deviceId,
              ) ||
              preview.session.revision != revision)) {
        _showCheckoutSnackBar(
          'The draft changed. Review the bill before adding items.',
        );
        return;
      }
      // Touch edits between turns advance SQLite independently. The remote
      // revision remains the last acknowledged one until the next receipt.
      // Each review compares the captured local snapshot again before saving.
      final session =
          existing != null &&
              existing.reusable(
                cart?.cart.uuid,
                actor,
                scope.shopId,
                scope.deviceId,
              )
          ? existing
          : AssistSession(
              cart?.cart.uuid,
              revision,
              actor,
              scope.shopId,
              scope.deviceId,
            );
      session.revision = revision;
      _assistSession = session;
      var original = HeldBill.encodeItems(_items);
      var party = jsonEncode(_partyFields);
      Future<(String, String)> apply(Map<AssistAdd, Product> selected) async {
        final db = DatabaseHelper.instance;
        final name = selected.keys.first.customerName;
        final previousName = (_partyFields['name'] as String? ?? '').trim();
        Map<String, dynamic>? fields;
        var prices = _currentPartyPrices;
        if (name != null) {
          if (previousName.isNotEmpty &&
              previousName.toLowerCase() != name.toLowerCase()) {
            throw const ChooseCustomer();
          }
          if (previousName.isEmpty) {
            final matches = await db.getPartySummaries(
              type: PartyType.customer,
              search: name,
            );
            final exact = matches
                .where(
                  (p) =>
                      p.party.name.trim().toLowerCase() == name.toLowerCase(),
                )
                .toList();
            if (exact.length > 1 || (exact.isEmpty && matches.isNotEmpty)) {
              throw const ChooseCustomer();
            }
            if (exact.isEmpty) {
              fields = {..._walkInPartyFields(), 'name': name};
            } else {
              fields = _customerPartyFields(exact.single);
              if ((await db.getItemSettings()).partyWisePrice) {
                prices = await db.getPartyPriceMap(exact.single.party.id!);
                // Do not silently reprice a line the merchant already edited.
                if (_items.any((i) => prices.containsKey(i.productId))) {
                  throw const ChooseCustomer();
                }
              }
            }
          }
        }
        final current = await db.getCheckoutCartProducts(scope, {
          for (final product in selected.values) product.id!,
        });
        final items = HeldBill.decodeItems(original).toList();
        for (final entry in selected.entries) {
          final product = current.singleWhere((p) => p.id == entry.value.id);
          if (product.uuid != entry.value.uuid ||
              product.name != entry.value.name ||
              product.unit != entry.value.unit ||
              product.sellingPrice != entry.value.sellingPrice) {
            throw StateError('Changed product');
          }
          final line = await db.buildBillItemForProduct(
            product,
            partyPrice: prices[product.id],
          );
          final previous = items
              .where((i) => i.productId == product.id)
              .singleOrNull;
          if (items.where((i) => i.productId == product.id).length > 1) {
            throw StateError('Ambiguous lines');
          }
          final amount = saleQuantityThousandths(
            entry.key.quantity.toString(),
          )!;
          final total =
              amount +
              (previous == null
                  ? BigInt.zero
                  : saleQuantityThousandths(previous.quantity.toString())!);
          final qty = total.toDouble() / 1000;
          if (saleQuantityValue(qty.toString()) == null) {
            throw StateError('Invalid quantity');
          }
          if (previous == null) {
            items.add(line..quantity = qty);
          } else {
            if (previous.sellingPriceSnapshot != line.sellingPriceSnapshot ||
                previous.unit != line.unit) {
              throw StateError('Changed pricing');
            }
            previous.quantity = qty;
          }
        }
        if (!mounted ||
            (preview == null && _voiceControl == null) ||
            _assistSession != session ||
            ModalRoute.of(context)?.isCurrent != true ||
            CloudService.instance.accountApi?.user?.id != actor ||
            _checkoutCart != cart ||
            _draftWrite != null ||
            _isSavingBill ||
            _isSendingHandoff ||
            _isOpeningBillSheet ||
            _pickerOpen ||
            _amountCtrl.text.trim().isNotEmpty ||
            HeldBill.encodeItems(_items) != original ||
            jsonEncode(_partyFields) != party) {
          throw StateError('Stale cart');
        }
        _draftTimer?.cancel();
        final next = (await db.saveCartDraft(
          items,
          expectedScope: scope,
          expectedCart: cart,
          assistParty: fields,
          assistOps: selected.keys.map((op) => op.id).toList(),
        ))!;
        _checkoutCart = next;
        _checkoutState = next.state;
        if (fields != null) {
          _pendingParty = null;
          _partyPrices = prices;
          _partyPricesFor = _partyId;
        }
        _savedDraft = HeldBill.encodeItems(items);
        _items
          ..clear()
          ..addAll(items);
        for (final product in current) {
          _cartProducts[product.id!] = product;
        }
        if (mounted) {
          _refreshAssistCart();
          await _commitPendingParty();
        }
        cart = _checkoutCart;
        original = HeldBill.encodeItems(_items);
        party = jsonEncode(_partyFields);
        return (next.cart.uuid, _checkoutCart!.revision.toString());
      }

      if (preview != null) {
        final (id, rev) = await apply(preview.lines);
        if (session.started) {
          // A voice draft acknowledges the server session it came from.
          session.settle(id, rev, {
            for (final op in preview.lines.keys) op.id: 'applied',
          });
          final api = CloudService.instance.accountApi!;
          await session.flush(AssistClient(api, actor, scope.shopId));
        } else if (_assistSession == session) {
          // A chat draft (propose_bill) has no server session to settle.
          _assistSession = null;
        }
      } else {
        _setVoiceControl(
          AssistPanel(
            key: UniqueKey(),
            onDismiss: () => _setVoiceControl(null),
            session: session,
            scope: scope,
            apply: apply,
          ),
        );
      }
    } on ChooseCustomer {
      if (mounted) _showCheckoutSnackBar(context.l10n.assistChooseCustomer);
    } catch (_) {
      if (mounted) _showCheckoutSnackBar(unavailable);
    } finally {
      _startingVoice = false;
    }
  }
}
