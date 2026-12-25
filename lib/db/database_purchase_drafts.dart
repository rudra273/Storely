part of 'database_helper.dart';

mixin DatabasePurchaseDrafts {
  Future<Database> get database;

  /// Whether this file was already used, on this phone or, through its
  /// [fileKey], on the website.
  Future<bool> hasPurchaseImportFingerprint(
    String fingerprint, {
    String? fileKey,
  }) async {
    await _requirePurchaseDraftAccess();
    final db = await database;
    if (fileKey != null) {
      final documents = await db.query(
        'purchase_documents',
        columns: ['uuid'],
        where: 'shop_id = ? AND deleted_at IS NULL AND payload LIKE ?',
        whereArgs: [await _activeShopId(db), '%"$fileKey"%'],
        limit: 1,
      );
      if (documents.isNotEmpty) return true;
    }
    final rows = await db.query(
      'stock_movements',
      columns: ['uuid'],
      where: 'shop_id = ? AND import_batch_key = ? AND deleted_at IS NULL',
      whereArgs: [await _activeShopId(db), 'mobile-import-v1:$fingerprint'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  /// Unfinished purchases with something in them, newest first.
  Future<List<PurchaseComposerDraft>> getPurchaseDrafts() async {
    await _requirePurchaseDraftAccess();
    final db = await database;
    final rows = await db.query(
      'purchase_drafts',
      where: "shop_id = ? AND status = 'editing'",
      whereArgs: [await _activeShopId(db)],
      orderBy: 'updated_at DESC, rowid DESC',
    );
    return [
      for (final row in rows) _composerFromRow(row),
    ].where((draft) => !draft.isEmpty).toList();
  }

  /// The purchase edited last, or an empty one. With [another], always one with
  /// nothing in it, so a second bill can be entered before the first is done.
  Future<PurchaseComposerDraft> openPurchaseDraft({
    bool another = false,
  }) async {
    await _requirePurchaseDraftAccess();
    final db = await database;
    final today = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final date = DateTime(today.year, today.month, today.day);
    return db.transaction((txn) async {
      final shop = await _activeShopId(txn);
      final rows = await txn.query(
        'purchase_drafts',
        where: "shop_id = ? AND status = 'editing'",
        whereArgs: [shop],
        orderBy: 'updated_at DESC, rowid DESC',
      );
      for (final row in rows) {
        final draft = _composerFromRow(row);
        // Nothing was entered, so an old date is only left over.
        if (draft.isEmpty) return draft.copyWith(date: date);
        if (!another) return draft;
      }
      final draft = PurchaseComposerDraft(
        uuid: _newUuid(),
        shopId: shop,
        revision: 0,
        date: date,
      );
      await txn.insert('purchase_drafts', {
        'uuid': draft.uuid,
        'shop_id': shop,
        'revision': 0,
        'status': 'editing',
        'payload': jsonEncode(draft.toJson()),
        'updated_at': _nowIso(),
      });
      return draft;
    });
  }

  Future<PurchaseComposerDraft> savePurchaseDraft(
    PurchaseComposerDraft draft,
  ) async {
    await _requirePurchaseDraftAccess();
    if (draft.lines.length > 200) {
      throw ArgumentError('Use up to 200 purchase rows.');
    }
    final db = await database;
    return db.transaction((txn) async {
      if (draft.shopId != await _activeShopId(txn)) {
        throw StateError('The active shop changed. Your draft is preserved.');
      }
      final changed = await txn.update(
        'purchase_drafts',
        {
          'revision': draft.revision + 1,
          'payload': jsonEncode(draft.toJson()),
          'updated_at': _nowIso(),
        },
        where:
            "uuid = ? AND shop_id = ? AND revision = ? AND status = 'editing'",
        whereArgs: [draft.uuid, draft.shopId, draft.revision],
      );
      if (changed != 1) {
        throw StateError(
          'This draft changed or was already posted. Reopen Add purchase.',
        );
      }
      return draft.copyWith(revision: draft.revision + 1);
    });
  }

  Future<void> discardPurchaseDraft(PurchaseComposerDraft draft) async {
    await _requirePurchaseDraftAccess();
    final db = await database;
    if (draft.shopId != await _activeShopId(db)) {
      throw StateError('The active shop changed.');
    }
    final changed = await db.delete(
      'purchase_drafts',
      where: "uuid = ? AND shop_id = ? AND revision = ? AND status = 'editing'",
      whereArgs: [draft.uuid, draft.shopId, draft.revision],
    );
    if (changed != 1) {
      throw StateError('This draft changed. Reopen Add purchase.');
    }
  }
}

PurchaseComposerDraft _composerFromRow(Map<String, Object?> row) =>
    PurchaseComposerDraft.fromRow(
      Map<String, dynamic>.from(row),
      Map<String, dynamic>.from(jsonDecode(row['payload'] as String) as Map),
    );

Future<void> _requirePurchaseDraftAccess() async {
  await _requireJob(ShopJob.purchases);
  if (!DatabaseHelper.instance.allows(ShopJob.purchases)) {
    throw StateError(jobRefused);
  }
}
