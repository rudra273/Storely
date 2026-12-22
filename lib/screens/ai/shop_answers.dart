part of 'storely_ai.dart';

String _qty(num value) => NumberFormat('0.###', 'en_IN').format(value);

final _purchaseLine = RegExp(
  r'^(.+?)\s+(\d{1,6}(?:\.\d{1,3})?)\s+₹?(\d{1,8}(?:\.\d{1,2})?)$',
);

/// Parse only explicit name / quantity / unit price rows. A receipt's
/// printed totals and headers must never become stock lines.
Json paperBillPreview(String text) {
  final rows = <Json>[];
  double subtotal = 0;
  for (final line
      in const LineSplitter()
          .convert(text)
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)) {
    final match = _purchaseLine.firstMatch(line);
    if (match == null || double.parse(match[2]!) == 0) {
      rows.add({'name': line, 'value': 'Check text', 'warn': true});
      continue;
    }
    final amount = double.parse(match[2]!) * double.parse(match[3]!);
    subtotal += amount;
    rows.add({
      'name': match[1],
      'detail': '${match[2]} × ₹${match[3]}',
      'value': rupees(amount),
    });
  }
  return {
    'title': 'Paper bill · Review required',
    'ocr': text,
    'rows': rows,
    if (subtotal > 0) 'total': rupees(subtotal),
  };
}

extension _PaperBills on _Chat {
  Future<void> purchase(Json m) async {
    try {
      await check();
      final catalog = await db.getAllProducts();
      var text = m['ocr'] as String;
      if (!mounted) return;
      final review = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Check purchase lines'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Use one line per item with the exact name, quantity and unit price. Example: Rice 2 45. Remove totals and headings.',
                ),
                TextFormField(
                  initialValue: text,
                  onChanged: (v) => text = v,
                  minLines: 3,
                  maxLines: 8,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, text),
              child: const Text('Review'),
            ),
          ],
        ),
      );
      if (review == null || !mounted) return;
      final lines = <PurchaseDraftLine>[];
      for (final row
          in const LineSplitter()
              .convert(review)
              .where((r) => r.trim().isNotEmpty)) {
        final match = _purchaseLine.firstMatch(row.trim());
        final p = catalog
            .where(
              (p) => p.name.trim().toLowerCase() == match?[1]?.toLowerCase(),
            )
            .singleOrNull;
        if (match == null ||
            p == null ||
            lines.any((l) => l.product.uuid == p.uuid) ||
            !(double.parse(match[2]!) > 0)) {
          toast('Check the name, quantity and price in “$row”.');
          return;
        }
        lines.add(
          PurchaseDraftLine(
            product: p.copyWith(purchasePrice: double.parse(match[3]!)),
            quantityAdded: double.parse(match[2]!),
            restockTarget: p,
          ),
        );
      }
      if (lines.isEmpty) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Open purchase draft?'),
          content: SingleChildScrollView(
            child: Text(
              '${lines.map((l) => "${l.name} × ${_qty(l.quantityAdded)} · ${rupees(l.product.purchasePrice * l.quantityAdded)}").join('\n')}\n\nStock and balances stay unchanged until you save the purchase.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Open draft'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await check();
      final draft = await db.openPurchaseDraft();
      if (draft.shopId != scope.shopId ||
          draft.lines.isNotEmpty ||
          draft.importedRows.isNotEmpty) {
        toast('Finish your existing purchase draft first.');
        return;
      }
      await db.savePurchaseDraft(draft.copyWith(lines: lines));
      if (mounted) await openNewPurchaseFlow(context);
    } catch (_) {
      toast('Purchase draft unavailable. Check the items and try again.');
    }
  }
}
