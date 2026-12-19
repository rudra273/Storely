part of '../scan_screen.dart';

extension _AssistBilling on _ScanScreenState {
  Future<void> _openAssist() async {
    if (!_draftReady ||
        _pendingCheckoutBlocksEdit() ||
        _isProcessing ||
        _isSavingBill ||
        _isOpeningBillSheet ||
        _isSendingHandoff ||
        _pickerOpen) {
      return;
    }
    final unavailable = context.l10n.assistManual;
    try {
      await _flushCart();
      final scope = await _checkoutScope;
      if (!mounted) return;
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
      final existing = _assistSession;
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
      await showAssist(
        context,
        session: session,
        scope: scope,
        apply: (selected) async {
          final db = DatabaseHelper.instance;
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
            final line = await _lineFor(product);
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
            assistOps: selected.keys.map((op) => op.id).toList(),
          ))!;
          _checkoutCart = next;
          _checkoutState = next.state;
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
        },
      );
    } catch (_) {
      if (mounted) _showCheckoutSnackBar(unavailable);
    }
  }
}
