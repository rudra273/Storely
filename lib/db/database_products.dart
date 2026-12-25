part of 'database_helper.dart';

mixin DatabaseProducts {
  Future<List<Party>> getParties({String? type});
  Future<Database> get database;
  Future<String> _defaultGodownUuid(DatabaseExecutor executor);
  Future<GlobalPricingSettings> getGlobalPricingSettings();

  Future<List<Product>> searchCheckoutProducts(
    CheckoutScope scope,
    String query, {
    int limit = 30,
  }) async {
    final search = query.trim();
    if (search.isEmpty) return const [];
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      final rows = await _queryProducts(
        txn,
        where: '''
          p.shop_id = ? AND (
            instr(lower(p.name), lower(?)) > 0 OR
            instr(lower(p.product_code), lower(?)) > 0 OR
            instr(lower(p.barcode), lower(?)) > 0 OR
            instr(lower(p.hsn_code), lower(?)) > 0 OR
            instr(lower(c.name), lower(?)) > 0
          )
        ''',
        whereArgs: [
          scope.shopId,
          for (var field = 0; field < 5; field++) search,
        ],
        orderBy: 'p.name COLLATE NOCASE, p.id',
        scopedRelations: true,
        limit: limit,
      );
      return rows.map(Product.fromMap).toList();
    });
  }

  /// Every item of the checkout shop by name, for the bill item picker
  /// before anything is typed.
  Future<List<Product>> listCheckoutProducts(
    CheckoutScope scope, {
    int? limit = 500,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      final rows = await _queryProducts(
        txn,
        where: 'p.shop_id = ?',
        whereArgs: [scope.shopId],
        orderBy: 'p.name COLLATE NOCASE, p.id',
        scopedRelations: true,
        limit: limit,
      );
      return rows.map(Product.fromMap).toList();
    });
  }

  Future<List<Product>> getCheckoutCartProducts(
    CheckoutScope scope,
    Set<Object> references,
  ) async {
    if (references.isEmpty) return const [];
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      final result = <Product>[];
      const batchSize = 100;
      final allIds = references.toList();
      for (var start = 0; start < allIds.length; start += batchSize) {
        final batch = allIds.skip(start).take(batchSize).toList();
        final rows = await _queryProducts(
          txn,
          where:
              'p.shop_id = ? AND (${batch.map((id) => id is int ? 'p.id = ?' : 'p.uuid = ?').join(' OR ')})',
          whereArgs: [scope.shopId, ...batch],
          scopedRelations: true,
        );
        result.addAll(rows.map(Product.fromMap));
      }
      return result;
    });
  }

  /// Saves a new item; its opening stock goes into [godownUuid] (the
  /// default godown when null) dated [purchaseDate].
  Future<int> insertProduct(
    Product product, {
    DateTime? purchaseDate,
    String? godownUuid,
  }) async {
    await _requireJob(ShopJob.items, ShopJob.purchases);
    final db = await database;
    return db.transaction((txn) async {
      final id = await _insertProductInTransaction(
        txn,
        product,
        purchaseDate: purchaseDate,
        godownUuid: godownUuid,
      );
      notifyDatabaseChanged();
      return id;
    });
  }

  Future<Product?> resolveCheckoutProduct(
    String raw,
    CheckoutScope scope,
  ) async {
    final value = raw.trim();
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      String? uuid;
      String? barcode;
      String? code;
      int? id;
      var name = value;
      final structured = value.startsWith('{') || value.startsWith('[');
      if (structured) {
        final Object? label;
        try {
          label = jsonDecode(value);
        } on FormatException {
          return null;
        }
        if (label is! Map<String, dynamic>) {
          throw const FormatException('This is not a product label.');
        }
        uuid = label['uuid'] is String
            ? (label['uuid'] as String).trim()
            : null;
        code = label['code'] is String
            ? (label['code'] as String).trim()
            : null;
        barcode = label['barcode'] is String
            ? (label['barcode'] as String).trim()
            : null;
        name = label['name'] is String ? (label['name'] as String).trim() : '';
        if ((uuid == null || uuid.isEmpty) &&
            (code == null || code.isEmpty) &&
            (barcode == null || barcode.isEmpty)) {
          id = label['id'] is int ? label['id'] as int : null;
        }
      }
      final clauses = <String>[];
      final values = <Object?>[scope.shopId];
      void match(String field, Object? input, {bool caseInsensitive = false}) {
        if (input == null || input == '') return;
        clauses.add(
          caseInsensitive ? 'LOWER(p.$field) = LOWER(?)' : 'p.$field = ?',
        );
        values.add(input);
      }

      if (structured) {
        match('uuid', uuid);
        match('barcode', barcode, caseInsensitive: true);
        match('product_code', code, caseInsensitive: true);
        match('id', id);
      } else {
        match('uuid', value);
        match('barcode', value, caseInsensitive: true);
        match('product_code', value, caseInsensitive: true);
      }
      final rows = clauses.isEmpty
          ? <Map<String, dynamic>>[]
          : await _queryProducts(
              txn,
              where: 'p.shop_id = ? AND (${clauses.join(' OR ')})',
              whereArgs: values,
            );
      if (rows.length > 1) {
        throw StateError(
          'This code matches more than one product. Choose the product from search.',
        );
      }
      if (rows.isNotEmpty) return Product.fromMap(rows.single);
      if (structured && uuid != null && uuid.isNotEmpty) return null;
      if (name.isEmpty) return null;
      final names = await _queryProducts(
        txn,
        where: 'p.shop_id = ? AND LOWER(p.name) = LOWER(?)',
        whereArgs: [scope.shopId, name],
      );
      if (names.length > 1) {
        throw StateError(
          'More than one product has this name. Choose the product from search.',
        );
      }
      return names.isEmpty ? null : Product.fromMap(names.single);
    });
  }

  Future<Product> insertProductForCheckout(
    Product product,
    CheckoutScope scope,
  ) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      if (!DatabaseHelper.instance.allows(ShopJob.items)) {
        throw StateError(jobRefused);
      }
      if (product.shopId.isNotEmpty && product.shopId != scope.shopId) {
        throw StateError('Product belongs to another shop.');
      }
      final id = await _insertProductInTransaction(
        txn,
        product.copyWith(shopId: scope.shopId),
      );
      final rows = await _queryProducts(
        txn,
        where: 'p.shop_id = ? AND p.id = ?',
        whereArgs: [scope.shopId, id],
      );
      notifyDatabaseChanged();
      return Product.fromMap(rows.single);
    });
  }

  Future<Product> productForCheckoutReturn(
    String uuid,
    CheckoutScope scope,
  ) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    return db.transaction((txn) async {
      await _assertCheckoutScope(txn, scope);
      if (!DatabaseHelper.instance.allows(ShopJob.items)) {
        throw StateError(jobRefused);
      }
      final rows = await _queryProducts(
        txn,
        where: 'p.shop_id = ? AND p.uuid = ?',
        whereArgs: [scope.shopId, uuid],
      );
      if (rows.isEmpty) {
        throw StateError(
          'The saved product is no longer available in the original shop.',
        );
      }
      return Product.fromMap(rows.single);
    });
  }

  /// Search never inherits names from retired or another shop's relations.
  Future<List<Product>> getProductsForHomeSearch(String shopId) async {
    final db = await database;
    final rows = await _queryProducts(
      db,
      where: 'p.shop_id = ?',
      whereArgs: [shopId],
      scopedRelations: true,
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<List<Product>> getAllProducts() async {
    final db = await database;
    final maps = await _queryProducts(db, orderBy: 'p.created_at ASC');
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<int> getProductCount({required String shopId}) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM products WHERE shop_id = ? AND deleted_at IS NULL',
      [shopId],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  // Match Product.isLowStock's tolerance for SQLite REAL rounding.
  static const _reorderLevel = 'COALESCE(p.reorder_level, ?)';
  static const _lowStockCondition =
      'p.shop_id = ? AND COALESCE(p.track_stock, 1) <> 0 AND p.quantity_cache <= '
      '$_reorderLevel + 4.440892098500626e-16 * '
      'MAX(1.0, ABS(p.quantity_cache), ABS($_reorderLevel))';

  Future<int> getLowStockCount({
    required String shopId,
    required double threshold,
  }) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) FROM products p WHERE p.deleted_at IS NULL AND $_lowStockCondition',
      [shopId, threshold, threshold],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<List<Product>> getLowStockProducts({
    required String shopId,
    required double threshold,
    required int limit,
  }) async {
    final db = await database;
    final rows = await _queryProducts(
      db,
      where: _lowStockCondition,
      whereArgs: [shopId, threshold, threshold],
      orderBy: 'p.created_at ASC, p.id ASC',
      limit: limit,
      scopedRelations: true,
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<Map<int, ProductPurchaseSummary>> getProductPurchaseSummaries() async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final rows = await db.rawQuery(
      '''
      SELECT s.product_id,
             substr(s.created_at, 1, 10) AS purchase_date,
             s.unit_cost AS purchase_price,
             totals.total_purchased
      FROM stock_movements s
      JOIN (
        SELECT product_id, MAX(created_at) AS latest_created_at,
               COALESCE(SUM(quantity_delta), 0) AS total_purchased
        FROM stock_movements
        WHERE shop_id = ? AND deleted_at IS NULL AND movement_type = ?
        GROUP BY product_id
      ) totals
        ON totals.product_id = s.product_id
       AND totals.latest_created_at = s.created_at
      WHERE s.shop_id = ? AND s.deleted_at IS NULL AND s.movement_type = ?
    ''',
      [shopId, StockMovementType.purchase, shopId, StockMovementType.purchase],
    );
    return {
      for (final row in rows)
        row['product_id'] as int: ProductPurchaseSummary(
          productId: row['product_id'] as int,
          lastPurchaseDate: DateTime.tryParse(row['purchase_date'] as String),
          lastPurchasePrice: (row['purchase_price'] as num?)?.toDouble(),
          totalPurchased: (row['total_purchased'] as num?)?.toDouble() ?? 0,
        ),
    };
  }

  Future<List<StockMovement>> getStockMovementsForProduct(int productId) async {
    final db = await database;
    final rows = await db.query(
      'stock_movements',
      where: 'deleted_at IS NULL AND product_id = ?',
      whereArgs: [productId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map((row) => StockMovement.fromMap(row)).toList();
  }

  Future<Set<int>> getProductIdsPurchasedOn(DateTime date) async {
    final db = await database;
    final rows = await db.query(
      'stock_movements',
      distinct: true,
      columns: ['product_id'],
      where:
          "shop_id = ? AND deleted_at IS NULL AND movement_type = ? AND substr(created_at, 1, 10) = ?",
      whereArgs: [
        await _activeShopId(db),
        StockMovementType.purchase,
        _dateOnly(date),
      ],
    );
    return rows.map((row) => row['product_id'] as int).toSet();
  }

  Future<bool> isNameUnique(String name, {int? excludeId}) async {
    final db = await database;
    final result = await db.query(
      'products',
      where: excludeId != null
          ? 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?) AND id != ?'
          : 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
      whereArgs: [await _activeShopId(db), name, ?excludeId],
    );
    return result.isEmpty;
  }

  /// True when no item (live or deleted) uses [code] as its item code or
  /// barcode (case-insensitive), apart from [excludeId].
  /// Deleted items count too, so a generated code never collides with a
  /// code the cloud still remembers.
  Future<bool> isItemCodeAvailable(String code, {int? excludeId}) async {
    final value = _normaliseName(code);
    if (value == null) return true;
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT id FROM products '
      'WHERE shop_id = ? AND (LOWER(product_code) = LOWER(?) OR LOWER(barcode) = LOWER(?))'
      '${excludeId == null ? '' : ' AND id != ?'} LIMIT 1',
      [await _activeShopId(db), value, value, ?excludeId],
    );
    return rows.isEmpty;
  }

  /// A new shop-unique numeric item code: an EAN-13 in the in-store range
  /// (prefix 2) so it prints as a scannable label. Checked against every
  /// live item's code and barcode in this shop.
  Future<String> generateUniqueItemCode({Random? random}) async {
    final rng = random ?? Random.secure();
    for (var attempt = 0; attempt < 50; attempt++) {
      final body = StringBuffer('2');
      for (var i = 0; i < 11; i++) {
        body.write(rng.nextInt(10));
      }
      final code = '$body${ean13CheckDigit(body.toString())}';
      if (await isItemCodeAvailable(code)) return code;
    }
    throw StateError('Could not generate a unique item code. Try again.');
  }

  /// Sets GST taxability, GST % and cess % on [productIds] in one batch.
  /// Only catalog rows change (and sync like any item edit); issued bills
  /// keep their snapshots. Returns how many items changed.
  Future<int> bulkSetProductTax(
    Iterable<int> productIds, {
    required String taxType,
    required double gstPercent,
    required double cessPercent,
  }) async {
    await _requireJob(ShopJob.items);
    final ids = productIds.toSet();
    if (ids.isEmpty) return 0;
    final cleanType = TaxType.clean(taxType);
    final taxable = cleanType == TaxType.taxable;
    final db = await database;
    final changed = await db.transaction((txn) async {
      var count = 0;
      for (final id in ids) {
        final rows = await _queryProducts(
          txn,
          where: 'p.id = ?',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final current = Product.fromMap(rows.single);
        final next = await _prepareProductForWrite(
          txn,
          current.copyWith(
            taxType: cleanType,
            gstPercent: taxable ? gstPercent : 0,
            cessPercent: taxable ? cessPercent : 0,
          ),
        );
        if (next.taxType == current.taxType &&
            next.gstPercent == current.gstPercent &&
            next.cessPercent == current.cessPercent) {
          continue;
        }
        final map = next.toMap()
          ..remove('id')
          ..remove('quantity_cache');
        await txn.update('products', map, where: 'id = ?', whereArgs: [id]);
        await _logAuditEvent(
          txn,
          entityType: 'product',
          entityUuid: next.uuid,
          action: AuditAction.updated,
          details:
              '${next.name} · Tax: ${taxLabel(current.taxType, current.gstPercent, current.cessPercent)} → ${taxLabel(next.taxType, next.gstPercent, next.cessPercent)}',
        );
        count++;
      }
      return count;
    });
    if (changed > 0) notifyDatabaseChanged();
    return changed;
  }

  /// IDs of live items in [category] (case-insensitive).
  Future<List<int>> getProductIdsInCategory(String category) async {
    final db = await database;
    final rows = await _queryProducts(
      db,
      where: 'LOWER(c.name) = LOWER(?)',
      whereArgs: [category],
    );
    return [for (final row in rows) row['id'] as int];
  }

  Future<int> updateProduct(
    Product product, {
    DateTime? expectedUpdatedAt,
  }) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    return db.transaction((txn) async {
      final existing = product.id == null
          ? const <Map<String, dynamic>>[]
          : await _queryProducts(
              txn,
              where: 'p.id = ?',
              whereArgs: [product.id],
              limit: 1,
            );
      final current = existing.isEmpty
          ? null
          : Product.fromMap(existing.single);
      if (expectedUpdatedAt != null &&
          (current == null ||
              current.uuid != product.uuid ||
              current.shopId != await _activeShopId(txn) ||
              !current.updatedAt.isAtSameMomentAs(expectedUpdatedAt))) {
        throw StateError(
          'This product changed while you were editing. Your entries are kept; reopen the product before saving.',
        );
      }
      final productToUpdate = await _prepareProductForWrite(
        txn,
        product.copyWith(
          updatedAt: DateTime.now().toUtc(),
          // Whoever cannot see the cost can never change it.
          purchasePrice: current == null || DatabaseHelper.instance.seesCost
              ? null
              : current.purchasePrice,
        ),
      );
      await _assertProductCodeAndBarcodeUnique(
        txn,
        productToUpdate,
        excludeId: product.id,
      );
      final count = await txn.update(
        'products',
        // Stock is the ledger's sum, changed only through stock movements.
        productToUpdate.toMap()..remove('quantity_cache'),
        where: 'id = ?',
        whereArgs: [product.id],
      );
      if (count > 0 && current != null) {
        final productChanges = <String>[];
        if (current.name != productToUpdate.name) {
          productChanges.add('Name: ${current.name} → ${productToUpdate.name}');
        }
        if ((current.sellingPrice - productToUpdate.sellingPrice).abs() >
            0.005) {
          productChanges.add(
            'Selling price: ${rupees(current.sellingPrice)} → ${rupees(productToUpdate.sellingPrice)}',
          );
        }
        if ((current.purchasePrice - productToUpdate.purchasePrice).abs() >
            0.005) {
          productChanges.add(
            'Purchase price: ${rupees(current.purchasePrice)} → ${rupees(productToUpdate.purchasePrice)}',
          );
        }
        if (current.gstPercent != productToUpdate.gstPercent) {
          productChanges.add(
            'GST: ${current.gstPercent ?? 'default'}% → ${productToUpdate.gstPercent ?? 'default'}%',
          );
        }
        if (current.reorderLevel != productToUpdate.reorderLevel) {
          productChanges.add(
            'Reorder level: ${current.reorderLevel ?? '—'} → ${productToUpdate.reorderLevel ?? '—'}',
          );
        }
        if (productChanges.isNotEmpty) {
          await _logAuditEvent(
            txn,
            entityType: 'product',
            entityUuid: productToUpdate.uuid,
            action: AuditAction.updated,
            details: '${productToUpdate.name} · ${productChanges.join(', ')}',
          );
        }
      }
      notifyDatabaseChanged();
      return count;
    });
  }

  Future<int> restockProduct(
    Product product, {
    required num quantityAdded,
    required DateTime purchaseDate,
    String source = ProductSource.mobile,
  }) async {
    await _requireJob(ShopJob.purchases);
    if (product.id == null) throw ArgumentError('Product id is required');
    final db = await database;
    return db.transaction((txn) async {
      final count = await _restockProductInTransaction(
        txn,
        product,
        quantityAdded: quantityAdded,
        purchaseDate: purchaseDate,
        source: source,
      );
      notifyDatabaseChanged();
      return count;
    });
  }

  /// [importedRows] are the rows parsed from import files in this purchase
  /// (as previewed with [wouldImportDuplicate]). Their stock movements are
  /// tagged with the import batch key so re-importing the same file is caught.
  Future<int> commitProductPurchaseBatch(
    List<ProductPurchaseCommit> commits, {
    required DateTime purchaseDate,
    List<Product> importedRows = const [],
    bool usePurchaseSupplier = false,
    String? purchaseSupplier,
    PurchaseComposerDraft? composerDraft,
  }) async {
    await _requireJob(ShopJob.purchases);
    if (composerDraft != null) {
      await _requirePurchaseDraftAccess();
      commits = [
        for (final line in composerDraft.lines)
          ProductPurchaseCommit(
            product: line.product,
            quantityAdded: line.quantityAdded,
            restockTarget: line.restockTarget,
            importKey: line.importKey,
            importRowNumber: line.importRowNumber,
            newProductKey: line.newProductKey,
            duplicateApproved: line.duplicateApproved,
            bill: line.bill,
          ),
      ];
      final problem = composerDraft.problem;
      if (problem != null) throw StateError(problem);
      purchaseDate = composerDraft.date;
      importedRows = composerDraft.importedRows;
      purchaseSupplier = composerDraft.supplier;
      usePurchaseSupplier = true;
    }
    if (commits.isEmpty) return 0;
    if (commits.length > 200) {
      throw ArgumentError('Use up to 200 purchase rows.');
    }
    final effectiveDate = DateTime(
      purchaseDate.year,
      purchaseDate.month,
      purchaseDate.day,
    );
    final hasTrackedStock = commits.any(
      (c) =>
          (composerDraft != null && c.restockTarget != null
              ? c.restockTarget!.trackStock
              : c.product.trackStock) &&
          c.quantityAdded > 0,
    );
    final today = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    if (hasTrackedStock &&
        _dateOnly(effectiveDate).compareTo(_dateOnly(today)) > 0) {
      throw ArgumentError('Choose a receipt date up to today.');
    }
    for (final commit in commits) {
      if (commit.quantityAdded < 0) {
        throw ArgumentError('Purchase quantities cannot be negative.');
      }
      purchaseDecimal(commit.quantityAdded);
      purchaseDecimal(commit.product.purchasePrice);
      if ((commit.importKey == null) != (commit.importRowNumber == null) ||
          (commit.importKey != null &&
              (!RegExp(r'^[a-f0-9]{64}$').hasMatch(commit.importKey!) ||
                  commit.importRowNumber! < 1 ||
                  commit.importRowNumber! > 2020))) {
        throw ArgumentError('Invalid import source or row number.');
      }
    }
    final receiptUuid = composerDraft?.uuid ?? _newUuid();
    final batchKey = importedRows.isEmpty
        ? null
        : _importBatchKey(
            importedRows.map(_asImportedProduct).toList(),
            purchaseDate,
          );
    String? keyFor(Product product) =>
        product.source == ProductSource.imported ? batchKey : null;
    final db = await database;
    return db.transaction((txn) async {
      if (composerDraft != null) {
        final shop = await _activeShopId(txn);
        if (shop != composerDraft.shopId) {
          throw StateError('The active shop changed. Your draft is preserved.');
        }
        final rows = await txn.query(
          'purchase_drafts',
          where: 'uuid = ? AND shop_id = ?',
          whereArgs: [composerDraft.uuid, shop],
        );
        if (rows.isEmpty) {
          throw StateError('This draft was discarded. Reopen Add purchase.');
        }
        if (rows.single['status'] == 'posted') {
          return _composerFromRow(rows.single).lines.length;
        }
        if (rows.single['revision'] != composerDraft.revision ||
            rows.single['payload'] != jsonEncode(composerDraft.toJson())) {
          throw StateError(
            'This draft changed. Reopen Add purchase before confirming.',
          );
        }
      }
      if (composerDraft != null) {
        final shop = await _activeShopId(txn);
        for (final commit in commits.where(
          (c) => c.importKey != null && !c.duplicateApproved,
        )) {
          final previous = await txn.query(
            'stock_movements',
            columns: ['uuid'],
            where:
                'shop_id = ? AND import_batch_key = ? AND deleted_at IS NULL',
            whereArgs: [shop, 'mobile-import-v1:${commit.importKey}'],
            limit: 1,
          );
          if (previous.isNotEmpty) {
            throw StateError(
              'This file may already be recorded. Review it and confirm an intentional repeat.',
            );
          }
        }
      }
      final createdProducts = <String, Product>{};
      final newMetadata = <String, String>{};
      final headerSupplierId =
          usePurchaseSupplier && _normaliseName(purchaseSupplier) != null
          ? await _ensureSupplier(txn, purchaseSupplier!)
          : null;
      if (composerDraft?.details.invoiceNumber != null &&
          headerSupplierId != null) {
        final existing = await _findPurchaseInvoice(
          txn,
          shop: composerDraft!.shopId,
          supplierUuid: await _uuidForId(txn, 'parties', headerSupplierId),
          supplierName: purchaseSupplier,
          invoiceNumber: composerDraft.details.invoiceNumber!,
          date: effectiveDate,
        );
        if (existing != null) throw StateError(_duplicateInvoice(existing));
      }
      // The bill behind each stock movement, in the order they are written.
      final billed = <({PurchaseLineBill? bill, bool costIncludesTax})>[];
      var committed = 0;
      for (final commit in commits) {
        var normalized = commit.product.copyWith(
          quantity: double.parse(purchaseDecimal(commit.quantityAdded)),
          purchasePrice: double.parse(
            purchaseDecimal(commit.product.purchasePrice),
          ),
        );
        final key = commit.newProductKey;
        if (key != null) {
          if (commit.restockTarget != null) {
            throw ArgumentError(
              'A staged new item cannot also target an existing product.',
            );
          }
          final metadata = PurchaseDraftLine.productJson(commit.product)
            ..removeWhere(
              (name, _) => {
                'quantity_cache',
                'purchase_price',
                'purchase_batch_no',
                'purchase_expiry',
                'created_at',
                'updated_at',
              }.contains(name),
            );
          final signature = jsonEncode(metadata);
          if (newMetadata.containsKey(key) && newMetadata[key] != signature) {
            throw StateError(
              'Rows linked to a new product have different product details. Review the draft.',
            );
          }
          newMetadata[key] = signature;
        }
        final target =
            commit.restockTarget ?? (key == null ? null : createdProducts[key]);
        final sourceKey = commit.importKey == null
            ? keyFor(commit.product)
            : 'mobile-import-v1:${commit.importKey}';
        if (target != null) {
          if (target.id == null) {
            throw ArgumentError('Restock target id is required');
          }
          if (composerDraft != null) {
            final currentRows = await _queryProducts(
              txn,
              where: 'p.uuid = ? AND p.shop_id = ?',
              whereArgs: [target.uuid, composerDraft.shopId],
              limit: 1,
            );
            if (currentRows.isEmpty) {
              throw StateError(
                'Product "${target.name}" was removed. Remove this line and choose another product.',
              );
            }
            final current = Product.fromMap(currentRows.single);
            if (!current.trackStock || current.unit != target.unit) {
              throw StateError(
                'Stock tracking or unit changed for "${target.name}". Remove this line and select it again.',
              );
            }
            normalized = current.copyWith(
              quantity: normalized.quantity,
              purchasePrice: normalized.purchasePrice,
              purchaseBatchNo: normalized.purchaseBatchNo,
              purchaseExpiry: normalized.purchaseExpiry,
              sellingPrice: double.tryParse(commit.bill?.newSellingPrice ?? ''),
              printedMrp: double.tryParse(commit.bill?.newMrp ?? ''),
            );
          }
          final restockProduct = normalized.copyWith(
            id: composerDraft == null ? target.id : normalized.id,
            uuid: target.uuid,
            shopId: target.shopId,
            createdAt: composerDraft == null
                ? target.createdAt
                : normalized.createdAt,
          );
          final count = await _restockProductInTransaction(
            txn,
            restockProduct,
            quantityAdded: normalized.quantity,
            purchaseDate: effectiveDate,
            source: commit.product.source,
            importBatchKey: sourceKey,
            importRowNumber: commit.importRowNumber,
            purchaseDocumentUuid:
                normalized.trackStock && normalized.quantity > 0
                ? receiptUuid
                : null,
            usePurchaseSupplier: usePurchaseSupplier,
            purchaseSupplierId: headerSupplierId,
          );
          if (count == 0) {
            throw StateError('Product "${target.name}" no longer exists');
          }
        } else {
          final createdId = await _insertProductInTransaction(
            txn,
            normalized,
            purchaseDate: effectiveDate,
            importBatchKey: sourceKey,
            importRowNumber: commit.importRowNumber,
            purchaseDocumentUuid:
                normalized.trackStock && normalized.quantity > 0
                ? receiptUuid
                : null,
            usePurchaseSupplier: usePurchaseSupplier,
            purchaseSupplierId: headerSupplierId,
          );
          if (key != null) {
            final inserted = await _queryProducts(
              txn,
              where: 'p.id = ?',
              whereArgs: [createdId],
              limit: 1,
            );
            createdProducts[key] = Product.fromMap(inserted.single);
          }
        }
        if (normalized.trackStock && normalized.quantity > 0) {
          billed.add((
            bill: commit.bill,
            costIncludesTax: costIncludesTax(normalized),
          ));
        }
        committed++;
      }
      if (hasTrackedStock) {
        await _captureNativePurchase(
          txn,
          receiptUuid,
          effectiveDate,
          billed: billed,
          draft: composerDraft,
        );
      }
      if (composerDraft != null) {
        await txn.update(
          'purchase_drafts',
          {'status': 'posted', 'updated_at': _nowIso()},
          where: 'uuid = ? AND shop_id = ?',
          whereArgs: [composerDraft.uuid, composerDraft.shopId],
        );
      }
      notifyDatabaseChanged();
      return committed;
    });
  }

  /// Adds ([delta] > 0) or reduces stock of [productId] in [godownUuid]
  /// (the default godown when null), dated [date] (now when null). The
  /// item's cost is unchanged.
  Future<void> adjustStock(
    int productId, {
    required double delta,
    String? godownUuid,
    DateTime? date,
    String? note,
    CheckoutScope? expectedScope,
  }) async {
    await _requireJob(ShopJob.items);
    if (delta.abs() < stockQuantityEpsilon) return;
    final db = await database;
    await db.transaction((txn) async {
      if (expectedScope != null) await _assertCheckoutScope(txn, expectedScope);
      final rows = await _queryProducts(
        txn,
        where: 'p.id = ?',
        whereArgs: [productId],
        limit: 1,
      );
      if (rows.isEmpty) throw StateError('Product no longer exists');
      final product = Product.fromMap(rows.single);
      if (expectedScope != null && product.shopId != expectedScope.shopId) {
        throw StateError('Product belongs to another workspace.');
      }
      final trimmedNote = _normaliseName(note);
      await _insertStockMovement(
        txn,
        productId: productId,
        productUuid: product.uuid,
        movementType: StockMovementType.adjustment,
        quantityDelta: delta,
        unitCost: product.purchasePrice,
        godownUuid: godownUuid,
        notes: trimmedNote,
        createdAt: date,
      );
      await _logAuditEvent(
        txn,
        entityType: 'stock',
        entityUuid: product.uuid,
        action: AuditAction.stockAdjusted,
        details: [
          '${product.name}: ${delta >= 0 ? '+' : ''}${_formatDbQuantity(delta)}',
          ?trimmedNote,
        ].join(' · '),
      );
      await txn.update(
        'products',
        {'updated_at': DateTime.now().toUtc().toIso8601String()},
        where: 'id = ?',
        whereArgs: [productId],
      );
      await _syncProductQuantityCache(txn, productId);
    });
    notifyDatabaseChanged();
  }

  /// Gives products that have neither a barcode nor a product code a short
  /// code (e.g. P3F9A2C1) so barcode labels stay small and scannable.
  /// Returns how many were assigned.
  Future<int> assignShortCodes(Iterable<int> productIds) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    var assigned = 0;
    await db.transaction((txn) async {
      for (final id in productIds) {
        final rows = await txn.query(
          'products',
          columns: ['uuid', 'shop_id', 'barcode', 'product_code'],
          where: 'id = ? AND deleted_at IS NULL',
          whereArgs: [id],
          limit: 1,
        );
        if (rows.isEmpty) continue;
        final row = rows.single;
        if (_normaliseName(row['barcode'] as String?) != null ||
            _normaliseName(row['product_code'] as String?) != null) {
          continue;
        }
        final hex = (row['uuid'] as String).replaceAll('-', '').toUpperCase();
        String? code;
        for (var length = 7; length <= hex.length; length++) {
          final candidate = 'P${hex.substring(0, length)}';
          final taken = await txn.query(
            'products',
            columns: ['id'],
            where:
                'shop_id = ? AND deleted_at IS NULL AND '
                '(LOWER(product_code) = LOWER(?) OR LOWER(barcode) = LOWER(?))',
            whereArgs: [row['shop_id'], candidate, candidate],
            limit: 1,
          );
          if (taken.isEmpty) {
            code = candidate;
            break;
          }
        }
        if (code == null) continue;
        await txn.update(
          'products',
          {'product_code': code, 'updated_at': _nowIso()},
          where: 'id = ?',
          whereArgs: [id],
        );
        assigned++;
      }
    });
    if (assigned > 0) notifyDatabaseChanged();
    return assigned;
  }

  Future<int> deleteProduct(int id) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    final now = _nowIso();
    final count = await db.update(
      'products',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (count > 0) notifyDatabaseChanged();
    return count;
  }

  Future<List<String>> getCategories() async {
    final db = await database;
    return _getNames(db, 'categories');
  }

  Future<CategoryPricingSettings?> getCategoryPricing(String name) async {
    final db = await database;
    return _getCategoryPricing(db, name);
  }

  Future<void> saveCategoryPricing(CategoryPricingSettings settings) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    final name = _normaliseName(settings.name);
    if (name == null) throw ArgumentError('Category name is required');
    await db.transaction((txn) async {
      final id = await _ensureCategory(txn, name);
      await txn.update(
        'categories',
        {...settings.toPricingMap(), 'updated_at': _nowIso()},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  /// Names of the shop's supplier parties, for item and purchase pickers.
  Future<List<String>> getSupplierNames() async => [
    for (final party in await getParties(type: PartyType.supplier)) party.name,
  ];

  Future<void> addCategoryOption(String name) async {
    await _requireJob(ShopJob.items, ShopJob.purchases);
    final db = await database;
    await _ensureCategory(db, name);
  }

  Future<void> updateCategoryOption(String oldName, String newName) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    await _updateNameOption(db, 'categories', oldName, newName);
  }

  /// Deletes a category; its items stay and move to no category. Returns
  /// what [restoreCategory] needs to undo it, or null if there was none.
  Future<CategoryDeletion?> deleteCategoryOption(String name) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    final value = _normaliseName(name);
    if (value == null) return null;
    final deletion = await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final rows = await txn.query(
        'categories',
        columns: ['id', 'name'],
        where: 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
        whereArgs: [shopId, value],
      );
      if (rows.isEmpty) return null;
      final now = _nowIso();
      final itemIds = <int>[];
      for (final row in rows) {
        final id = row['id'] as int;
        final items = await txn.query(
          'products',
          columns: ['id'],
          where: 'shop_id = ? AND category_id = ? AND deleted_at IS NULL',
          whereArgs: [shopId, id],
        );
        itemIds.addAll([for (final item in items) item['id'] as int]);
        // Items keep everything else; only the link goes, and updated_at
        // moves so the change syncs.
        await txn.update(
          'products',
          {'category_id': null, 'updated_at': now},
          where: 'shop_id = ? AND category_id = ? AND deleted_at IS NULL',
          whereArgs: [shopId, id],
        );
        await txn.update(
          'categories',
          {'deleted_at': now, 'updated_at': now},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      return CategoryDeletion(
        categoryId: rows.first['id'] as int,
        name: rows.first['name'] as String,
        itemIds: itemIds,
      );
    });
    notifyDatabaseChanged();
    return deletion;
  }

  /// Undoes [deleteCategoryOption]: brings the category back (or joins a
  /// live one of the same name added since) and puts back the items that
  /// still have no category.
  Future<void> restoreCategory(CategoryDeletion deletion) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    await db.transaction((txn) async {
      final shopId = await _activeShopId(txn);
      final now = _nowIso();
      final live = await txn.query(
        'categories',
        columns: ['id'],
        where: 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
        whereArgs: [shopId, deletion.name],
        limit: 1,
      );
      final int target;
      if (live.isNotEmpty) {
        target = live.single['id'] as int;
      } else {
        await txn.update(
          'categories',
          {'deleted_at': null, 'updated_at': now},
          where: 'id = ? AND shop_id = ?',
          whereArgs: [deletion.categoryId, shopId],
        );
        target = deletion.categoryId;
      }
      for (final id in deletion.itemIds) {
        await txn.update(
          'products',
          {'category_id': target, 'updated_at': now},
          where:
              'id = ? AND shop_id = ? AND category_id IS NULL AND '
              'deleted_at IS NULL',
          whereArgs: [id, shopId],
        );
      }
    });
    notifyDatabaseChanged();
  }

  /// Live item count per category name, plus `''` for items with no
  /// category (or one that no longer exists).
  Future<Map<String, int>> getCategoryItemCounts() async {
    final db = await database;
    final shopId = await _activeShopId(db);
    final rows = await db.rawQuery(
      '''
      SELECT c.name AS name, COUNT(p.id) AS items
      FROM categories c
      LEFT JOIN products p ON p.category_id = c.id
        AND p.shop_id = c.shop_id AND p.deleted_at IS NULL
      WHERE c.shop_id = ? AND c.deleted_at IS NULL
      GROUP BY c.id
      ''',
      [shopId],
    );
    final none = await db.rawQuery(
      '''
      SELECT COUNT(*) AS items FROM products p
      LEFT JOIN categories c ON c.id = p.category_id
        AND c.shop_id = p.shop_id AND c.deleted_at IS NULL
      WHERE p.shop_id = ? AND p.deleted_at IS NULL AND c.id IS NULL
      ''',
      [shopId],
    );
    return {
      for (final row in rows) row['name'] as String: row['items'] as int,
      '': none.single['items'] as int,
    };
  }

  /// Adds a supplier party by name (or finds the existing one).
  Future<void> addSupplier(String name) async {
    await _requireJob(ShopJob.purchases);
    final db = await database;
    await _ensureSupplier(db, name);
    notifyDatabaseChanged();
  }

  Future<PriceBreakdown> resolveProductPrice(Product product) async =>
      PricingCalculator.resolveProductPrice(
        product,
        await getGlobalPricingSettings(),
      );

  Future<Product?> getProductById(int id) async {
    final db = await database;
    final rows = await _queryProducts(
      db,
      where: 'p.id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  Future<Product?> findProductForBilling({
    int? id,
    String? productUuid,
    String? itemCode,
    String? barcode,
    required String name,
  }) async {
    final db = await database;
    final uuid = _normaliseName(productUuid);
    if (uuid != null) {
      final rows = await _queryProducts(
        db,
        where: 'p.uuid = ?',
        whereArgs: [uuid],
        limit: 1,
      );
      if (rows.isNotEmpty) return Product.fromMap(rows.first);
    }
    if (id != null) {
      final rows = await _queryProducts(
        db,
        where: 'p.id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (rows.isNotEmpty) return Product.fromMap(rows.first);
    }
    final code = _normaliseName(itemCode);
    if (code != null) {
      final rows = await _queryProducts(
        db,
        where: 'p.product_code = ?',
        whereArgs: [code],
        limit: 1,
      );
      if (rows.isNotEmpty) return Product.fromMap(rows.first);
    }
    final barcodeValue = _normaliseName(barcode);
    if (barcodeValue != null) {
      final rows = await _queryProducts(
        db,
        where: 'p.barcode = ?',
        whereArgs: [barcodeValue],
        limit: 1,
      );
      if (rows.isNotEmpty) return Product.fromMap(rows.first);
    }
    final rows = await _queryProducts(
      db,
      where: 'LOWER(p.name) = LOWER(?)',
      whereArgs: [name],
      limit: 1,
    );
    return rows.isEmpty ? null : Product.fromMap(rows.first);
  }

  /// A bill line for [product] at its selling price, or at [partyPrice] (a
  /// customer's own price for it) when given.
  Future<BillItem> buildBillItemForProduct(
    Product product, {
    double? partyPrice,
  }) async {
    final db = await database;
    final category = product.category == null
        ? null
        : await _getCategoryPricing(db, product.category!);
    final breakdown = await resolveProductPrice(
      partyPrice == null ? product : product.copyWith(sellingPrice: partyPrice),
    );
    final outputGst = breakdown.outputGstAmount;
    return BillItem(
      uuid: _newUuid(),
      shopId: product.shopId,
      productId: product.id,
      productUuid: product.uuid,
      productName: product.name,
      hsnCodeSnapshot: product.hsnCode ?? category?.hsnCode,
      hsnTypeSnapshot: product.hsnType ?? category?.hsnType,
      unit: product.unit,
      purchasePriceSnapshot: breakdown.purchasePrice,
      sellingPriceSnapshot: breakdown.sellingPrice,
      costSnapshot: breakdown.totalCost,
      profitSnapshot: breakdown.profitAmount,
      commissionSnapshot: 0,
      gstSnapshot: outputGst,
      gstPercentSnapshot: breakdown.gstPercent,
      itemTypeSnapshot: product.itemType,
      taxTypeSnapshot: product.taxType,
      cessPercentSnapshot: product.taxType == TaxType.taxable
          ? product.cessPercent
          : 0,
      taxableValueSnapshot: breakdown.preGstSellingPrice,
      cgstAmountSnapshot: breakdown.gstRegistered ? outputGst / 2 : 0,
      sgstAmountSnapshot: breakdown.gstRegistered ? outputGst / 2 : 0,
      // The item's own "With Tax / Without Tax" price setting becomes this
      // line's tax mode; null keeps following the bill's tax mode.
      taxMode: product.salesTaxMode,
      mrpSnapshot:
          product.printedMrp != null &&
              product.printedMrp! > breakdown.sellingPrice + 0.004
          ? product.printedMrp
          : null,
    );
  }

  Future<int> replaceAllProducts(
    List<Product> products, {
    DateTime? purchaseDate,
  }) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    final date = purchaseDate ?? DateTime.now();
    final cleanProducts = _productsGroupedByIdentity(
      products,
    ).map(_asImportedProduct).toList();
    final batchKey = _importBatchKey(cleanProducts, date);

    return db.transaction((txn) async {
      int count = 0;
      for (final p in cleanProducts) {
        final existing = await _findExistingProductRows(txn, p);
        final int id;
        final Product writeProduct;
        if (existing.isNotEmpty) {
          id = existing.first['id'] as int;
          final current = Product.fromMap(existing.first);
          writeProduct = await _prepareProductForWrite(
            txn,
            p.copyWith(
              id: id,
              uuid: current.uuid,
              createdAt: current.createdAt,
            ),
          );
          await txn.update(
            'products',
            writeProduct.toMap(),
            where: 'id = ?',
            whereArgs: [id],
          );
        } else {
          writeProduct = await _prepareProductForWrite(txn, p);
          id = await txn.insert(
            'products',
            writeProduct.toMap()..remove('id'),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        final ledgerQuantity = await _ledgerQuantityForProduct(txn, id);
        final stocktakeDelta = p.quantity - ledgerQuantity;
        await _insertStockMovement(
          txn,
          productId: id,
          productUuid: writeProduct.uuid,
          movementType: StockMovementType.stocktake,
          quantityDelta: stocktakeDelta,
          unitCost: writeProduct.purchasePrice,
          sourceType: 'import',
          supplierId: writeProduct.supplierId,
          importBatchKey: batchKey,
          notes: 'Import replacement stocktake',
          createdAt: date,
        );
        await _syncProductQuantityCache(txn, id);
        count++;
      }
      notifyDatabaseChanged();
      return count;
    });
  }

  /// Adds an item list: stock the shop already has, so not a purchase, as on
  /// the website. Existing items get the added stock and an average cost, and
  /// keep every setting the file does not give.
  ///
  /// [unpriced] holds the positions of rows without a selling price. A price of
  /// 0 is one the file does not give: it never replaces or lowers a known one.
  /// [fileKey] is the file's SHA-256, which also recognises an import on the
  /// website. [targets] holds the UUID of the item the owner chose for a row.
  /// [changeUnit] is the owner's answer for each row of [importUnitChanges].
  /// Without one nothing is saved: 40 pieces must never become 40 kilos.
  Future<ProductImportResult> mergeProducts(
    List<Product> products, {
    DateTime? purchaseDate,
    Set<int> unpriced = const {},
    String? fileKey,
    Map<int, String> targets = const {},
    Map<int, bool> changeUnit = const {},
  }) async {
    await _requireJob(ShopJob.items);
    final db = await database;
    final date = purchaseDate ?? DateTime.now();
    final seesCost = DatabaseHelper.instance.seesCost;
    final cleanProducts = [
      for (final product in products.map(_asImportedProduct))
        // Whoever cannot see the cost can never change it.
        seesCost ? product : product.copyWith(purchasePrice: 0),
    ];
    final batchKey = fileKey == null
        ? _importBatchKey(cleanProducts, date)
        : _itemFileKey(fileKey);
    final rowSetKey = _importRowSetKey(cleanProducts);

    return db.transaction((txn) async {
      int added = 0, updated = 0;
      final possibleDuplicate = await _hasImportBatch(txn, batchKey);
      final duplicateOnDifferentDate = !possibleDuplicate
          ? await _hasImportRowSet(txn, rowSetKey)
          : false;
      for (var rowNumber = 0; rowNumber < cleanProducts.length; rowNumber++) {
        final p = cleanProducts[rowNumber];
        final target = targets[rowNumber];
        final existing = target == null
            ? await _findExistingProductRows(txn, p)
            : await _queryProducts(
                txn,
                where: 'p.uuid = ?',
                whereArgs: [target],
                limit: 1,
              );
        if (target != null && existing.isEmpty) {
          throw StateError(
            'Item "${p.name}" was removed. Choose another item for this row.',
          );
        }

        if (existing.isNotEmpty) {
          final existingId = existing.first['id'] as int;
          final current = Product.fromMap(existing.first);
          final newUnit = _otherUnit(current, p);
          if (newUnit && !changeUnit.containsKey(rowNumber)) {
            throw StateError(
              '"${p.name}" is counted in ${current.unit ?? 'pcs'}, but the list '
              'also has it in ${p.unit}. Nothing was imported. Use one unit for '
              'it and try again.',
            );
          }
          final merged = await _prepareProductForWrite(
            txn,
            current.copyWith(
              category: p.category,
              unit: newUnit
                  ? (changeUnit[rowNumber]! ? p.unit : null)
                  : current.unit == null
                  ? p.unit
                  : null,
              hsnCode: p.hsnCode,
              gstPercent: p.gstPercent,
              reorderLevel: p.reorderLevel,
              printedMrp: p.printedMrp,
              sellingPrice: unpriced.contains(rowNumber) || p.sellingPrice <= 0
                  ? null
                  : p.sellingPrice,
              quantity: current.quantity + p.quantity,
              purchasePrice: importedCost(
                onHand: current.quantity,
                currentCost: current.purchasePrice,
                added: p.quantity,
                addedCost: p.purchasePrice,
              ),
            ),
          );
          await txn.update(
            'products',
            merged.toMap(),
            where: 'id = ?',
            whereArgs: [existingId],
          );
          // A service has no stock to add.
          if (current.trackStock) {
            await _insertStockMovement(
              txn,
              productId: existingId,
              productUuid: merged.uuid,
              movementType: StockMovementType.adjustment,
              reason: 'count',
              notes: 'Item import',
              quantityDelta: p.quantity,
              unitCost: p.purchasePrice > 0
                  ? p.purchasePrice
                  : current.purchasePrice,
              sourceType: 'import',
              supplierId: merged.supplierId,
              importBatchKey: batchKey,
              importRowNumber: rowNumber + 1,
              batchNo: p.purchaseBatchNo,
              expiryDate: p.purchaseExpiry,
              createdAt: date,
            );
          }
          await _syncProductQuantityCache(txn, existingId);
          updated++;
        } else {
          final writeProduct = await _prepareProductForWrite(txn, p);
          final id = await txn.insert(
            'products',
            writeProduct.toMap()..remove('id'),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          await _insertStockMovement(
            txn,
            productId: id,
            productUuid: writeProduct.uuid,
            movementType: StockMovementType.adjustment,
            reason: 'count',
            notes: 'Item import',
            quantityDelta: p.quantity,
            unitCost: writeProduct.purchasePrice,
            sourceType: 'import',
            supplierId: writeProduct.supplierId,
            importBatchKey: batchKey,
            importRowNumber: rowNumber + 1,
            batchNo: writeProduct.purchaseBatchNo,
            expiryDate: writeProduct.purchaseExpiry,
            createdAt: date,
          );
          await _syncProductQuantityCache(txn, id);
          added++;
        }
      }
      notifyDatabaseChanged();
      return ProductImportResult(
        added: added,
        updated: updated,
        possibleDuplicate: possibleDuplicate,
        duplicateOnDifferentDate: duplicateOnDifferentDate,
      );
    });
  }

  static bool _otherUnit(Product item, Product row) =>
      row.unit != null && !sameUnitName(row.unit, item.unit);

  /// The rows of an item list that count an existing item in another unit, by
  /// position, with that item. The owner answers each before [mergeProducts].
  Future<Map<int, Product>> importUnitChanges(List<Product> products) async {
    final db = await database;
    final changes = <int, Product>{};
    for (final (i, row) in products.indexed) {
      if (row.unit == null) continue;
      final rows = await _findExistingProductRows(db, row);
      if (rows.isEmpty) continue;
      final item = Product.fromMap(rows.first);
      if (_otherUnit(item, row)) changes[i] = item;
    }
    return changes;
  }

  /// The website's key for the same item file.
  String _itemFileKey(String fileKey) => 'web:${fileKey.substring(0, 24)}';

  /// Whether this item file was already imported, here or on the website.
  Future<bool> hasItemImport(String fileKey) async {
    final db = await database;
    final rows = await db.query(
      'stock_movements',
      columns: ['id'],
      where:
          'shop_id = ? AND deleted_at IS NULL '
          'AND (import_batch_key = ? OR import_batch_key LIKE ?)',
      whereArgs: [
        await _activeShopId(db),
        _itemFileKey(fileKey),
        '${_itemFileKey(fileKey)}:%',
      ],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<ProductImportResult> previewImportDuplicate(
    List<Product> products, {
    DateTime? purchaseDate,
  }) async {
    final db = await database;
    final cleanProducts = products;
    final sameDateDuplicate = purchaseDate != null
        ? await _hasImportBatch(
            db,
            _importBatchKey(cleanProducts, purchaseDate),
          )
        : false;
    final differentDateDuplicate = !sameDateDuplicate
        ? await _hasImportRowSet(db, _importRowSetKey(cleanProducts))
        : false;
    return ProductImportResult(
      added: 0,
      updated: 0,
      possibleDuplicate: sameDateDuplicate,
      duplicateOnDifferentDate: differentDateDuplicate,
    );
  }

  Future<bool> wouldImportDuplicate(
    List<Product> products, {
    required DateTime purchaseDate,
  }) async {
    final result = await previewImportDuplicate(
      products,
      purchaseDate: purchaseDate,
    );
    return result.possibleDuplicate || result.duplicateOnDifferentDate;
  }

  List<Product> _productsGroupedByIdentity(List<Product> products) {
    final byIdentity = <String, Product>{};
    for (final product in products) {
      final identity = _productIdentity(product);
      final existing = byIdentity[identity];
      byIdentity[identity] = existing == null
          ? product
          : product.copyWith(quantity: existing.quantity + product.quantity);
    }
    return byIdentity.values.toList();
  }

  Product _asImportedProduct(Product product) =>
      product.copyWith(source: ProductSource.imported);

  Future<List<Map<String, dynamic>>> _findExistingProductRows(
    DatabaseExecutor executor,
    Product product,
  ) async {
    final code = _normaliseName(product.productCode);
    if (code != null) {
      final rows = await _queryProducts(
        executor,
        where: 'LOWER(p.product_code) = LOWER(?)',
        whereArgs: [code],
        limit: 1,
      );
      if (rows.isNotEmpty) return rows;
    }

    final barcode = _normaliseName(product.barcode);
    if (barcode != null) {
      final rows = await _queryProducts(
        executor,
        where: 'LOWER(p.barcode) = LOWER(?)',
        whereArgs: [barcode],
        limit: 1,
      );
      if (rows.isNotEmpty) return rows;
    }

    return _queryProducts(
      executor,
      where: 'LOWER(p.name) = LOWER(?)',
      whereArgs: [product.name],
      limit: 1,
    );
  }

  Future<void> _assertProductCodeAndBarcodeUnique(
    DatabaseExecutor executor,
    Product product, {
    int? excludeId,
  }) async {
    Future<void> checkField(
      String column,
      String label,
      String? rawValue,
    ) async {
      final value = _normaliseName(rawValue);
      if (value == null) return;
      final rows = await _queryProducts(
        executor,
        where: excludeId == null
            ? 'LOWER(p.$column) = LOWER(?)'
            : 'LOWER(p.$column) = LOWER(?) AND p.id != ?',
        whereArgs: excludeId == null ? [value] : [value, excludeId],
        limit: 1,
      );
      if (rows.isNotEmpty) {
        throw ArgumentError('$label "$value" already exists');
      }
    }

    await checkField('product_code', 'Product code', product.productCode);
    await checkField('barcode', 'Barcode', product.barcode);
  }

  Future<int> _insertProductInTransaction(
    DatabaseExecutor executor,
    Product product, {
    DateTime? purchaseDate,
    String? godownUuid,
    String? importBatchKey,
    int? importRowNumber,
    String? purchaseDocumentUuid,
    bool usePurchaseSupplier = false,
    int? purchaseSupplierId,
  }) async {
    final productToInsert = await _prepareProductForWrite(executor, product);
    await _assertProductCodeAndBarcodeUnique(executor, productToInsert);
    final id = await executor.insert(
      'products',
      productToInsert.toMap()..remove('id'),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
    if (productToInsert.quantity > 0) {
      // Stock the shop already had is not a purchase. The website records it
      // the same way, so both show the same purchases.
      final opening = purchaseDocumentUuid == null && importBatchKey == null;
      await _insertStockMovement(
        executor,
        productId: id,
        productUuid: productToInsert.uuid,
        movementType: opening
            ? StockMovementType.adjustment
            : StockMovementType.purchase,
        reason: opening ? 'count' : null,
        notes: opening ? 'Opening stock' : null,
        quantityDelta: productToInsert.quantity,
        unitCost: productToInsert.purchasePrice,
        godownUuid: godownUuid,
        sourceType: productToInsert.source == ProductSource.imported
            ? 'import'
            : 'manual',
        supplierId: usePurchaseSupplier
            ? purchaseSupplierId
            : productToInsert.supplierId,
        importBatchKey: importBatchKey,
        importRowNumber: importRowNumber,
        sourceDocumentType: purchaseDocumentUuid == null
            ? null
            : 'native_purchase',
        sourceDocumentUuid: purchaseDocumentUuid,
        batchNo: product.purchaseBatchNo,
        expiryDate: product.purchaseExpiry,
        createdAt: purchaseDate ?? productToInsert.createdAt,
      );
      await _syncProductQuantityCache(executor, id);
    }
    return id;
  }

  Future<int> _restockProductInTransaction(
    DatabaseExecutor executor,
    Product product, {
    required num quantityAdded,
    required DateTime purchaseDate,
    String source = ProductSource.mobile,
    String? importBatchKey,
    int? importRowNumber,
    String? purchaseDocumentUuid,
    bool usePurchaseSupplier = false,
    int? purchaseSupplierId,
  }) async {
    if (product.id == null) throw ArgumentError('Product id is required');
    final existing = await _queryProducts(
      executor,
      where: 'p.id = ?',
      whereArgs: [product.id],
      limit: 1,
    );
    if (existing.isEmpty) return 0;
    final current = Product.fromMap(existing.single);
    final unitCost = product.purchasePrice;
    final updatedProduct = await _prepareProductForWrite(
      executor,
      product.copyWith(
        quantity: current.quantity + quantityAdded,
        purchasePrice: weightedAverageCost(
          onHand: current.quantity,
          currentCost: current.purchasePrice,
          added: quantityAdded.toDouble(),
          addedCost: unitCost,
        ),
        source: source,
        updatedAt: DateTime.now().toUtc(),
      ),
    );
    await _assertProductCodeAndBarcodeUnique(
      executor,
      updatedProduct,
      excludeId: product.id,
    );
    final count = await executor.update(
      'products',
      updatedProduct.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
    await _insertStockMovement(
      executor,
      productId: product.id!,
      productUuid: updatedProduct.uuid,
      movementType: StockMovementType.purchase,
      quantityDelta: quantityAdded.toDouble(),
      unitCost: unitCost,
      sourceType: source == ProductSource.imported ? 'import' : 'manual',
      supplierId: usePurchaseSupplier
          ? purchaseSupplierId
          : updatedProduct.supplierId,
      importBatchKey: importBatchKey,
      importRowNumber: importRowNumber,
      sourceDocumentType: purchaseDocumentUuid == null
          ? null
          : 'native_purchase',
      sourceDocumentUuid: purchaseDocumentUuid,
      batchNo: product.purchaseBatchNo,
      expiryDate: product.purchaseExpiry,
      createdAt: purchaseDate,
    );
    await _syncProductQuantityCache(executor, product.id!);
    return count;
  }

  Future<Product> _prepareProductForWrite(
    DatabaseExecutor executor,
    Product product,
  ) async {
    final now = DateTime.now().toUtc();
    final shopId = await _activeShopId(executor);
    final categoryId = product.category == null
        ? product.categoryId
        : await _ensureCategory(executor, product.category!);
    final supplierId = product.supplier == null
        ? product.supplierId
        : await _ensureSupplier(executor, product.supplier!);
    final unitId = product.unit == null
        ? product.unitId
        : await _ensureUnit(executor, product.unit!);
    final taxable = product.taxType == TaxType.taxable;
    return product.copyWith(
      // Exempt / non-GST items store GST 0% and cess 0% (API contract).
      gstPercent: taxable ? null : 0,
      cessPercent: taxable ? null : 0,
      uuid: product.uuid.isEmpty ? _newUuid() : product.uuid,
      shopId: product.shopId.isEmpty || product.shopId == _legacyShopId
          ? shopId
          : product.shopId,
      categoryId: categoryId,
      supplierId: supplierId,
      unitId: unitId,
      createdAt: product.createdAt,
      updatedAt: now,
    );
  }

  Future<void> _insertStockMovement(
    DatabaseExecutor executor, {
    required int productId,
    required String productUuid,
    required String movementType,
    required double quantityDelta,
    double? unitCost,
    String? godownUuid,
    String? sourceType,
    int? supplierId,
    String? supplierUuid,
    String? sourceDocumentType,
    int? sourceDocumentId,
    String? sourceDocumentUuid,
    String? importBatchKey,
    int? importRowNumber,
    String? reason,
    String? notes,
    String? batchNo,
    DateTime? expiryDate,
    DateTime? createdAt,
  }) async {
    if (quantityDelta == 0) return;
    final now = DateTime.now().toUtc();
    final shopId = await _activeShopId(executor);
    final resolvedSupplierUuid =
        supplierUuid ??
        (supplierId == null
            ? null
            : await _uuidForId(executor, 'parties', supplierId));
    await executor.insert('stock_movements', {
      'uuid': _newUuid(),
      'shop_id': shopId,
      'product_id': productId,
      'product_uuid': productUuid,
      'movement_type': movementType,
      'quantity_delta': quantityDelta,
      'unit_cost': unitCost,
      'godown_uuid': godownUuid ?? await _defaultGodownUuid(executor),
      'source_type': sourceType,
      'supplier_id': supplierId,
      'supplier_uuid': resolvedSupplierUuid,
      'source_document_type': sourceDocumentType,
      'source_document_id': sourceDocumentId,
      'source_document_uuid': sourceDocumentUuid,
      'import_batch_key': importBatchKey,
      'import_row_number': importRowNumber,
      'reason': reason,
      'notes': notes,
      'batch_no': _normaliseName(batchNo),
      'expiry_date': expiryDate == null ? null : _dateOnly(expiryDate),
      'created_at': _localIso(createdAt),
      'updated_at': now.toIso8601String(),
    });
  }

  Future<bool> _hasImportBatch(
    DatabaseExecutor executor,
    String batchKey,
  ) async {
    final rows = await executor.query(
      'stock_movements',
      columns: ['id'],
      where: 'shop_id = ? AND deleted_at IS NULL AND import_batch_key = ?',
      whereArgs: [await _activeShopId(executor), batchKey],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> _hasImportRowSet(
    DatabaseExecutor executor,
    String rowSetKey,
  ) async {
    final rows = await executor.query(
      'stock_movements',
      columns: ['id'],
      where: 'shop_id = ? AND deleted_at IS NULL AND import_batch_key LIKE ?',
      whereArgs: [await _activeShopId(executor), '%::$rowSetKey'],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  String _importBatchKey(List<Product> products, DateTime purchaseDate) {
    return '${_dateOnly(purchaseDate)}::${_importRowSetKey(products)}';
  }

  String _importRowSetKey(List<Product> products) {
    final rowKeys = products.map((product) {
      return [
        _productIdentity(product),
        product.quantity.toStringAsFixed(3),
        product.purchasePrice.toStringAsFixed(2),
        (product.supplier ?? '').trim().toLowerCase(),
      ].join('|');
    }).toList()..sort();
    return rowKeys.join(';;');
  }

  String _productIdentity(Product product) {
    final code = _normaliseName(product.productCode);
    if (code != null) return 'code:${code.toLowerCase()}';
    final barcode = _normaliseName(product.barcode);
    if (barcode != null) return 'barcode:${barcode.toLowerCase()}';
    return 'name:${product.name.trim().toLowerCase()}';
  }

  Future<double> _ledgerQuantityForProduct(
    DatabaseExecutor executor,
    int productId,
  ) async {
    final rows = await executor.rawQuery(
      '''
      SELECT COALESCE(SUM(quantity_delta), 0) AS quantity
      FROM stock_movements
      WHERE deleted_at IS NULL AND product_id = ?
      ''',
      [productId],
    );
    return (rows.single['quantity'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> _syncProductQuantityCache(
    DatabaseExecutor executor,
    int productId,
  ) async {
    final quantity = await _ledgerQuantityForProduct(executor, productId);
    await executor.update(
      'products',
      // Derived from the stock ledger: not an edit, so updated_at (the sync
      // conflict clock) is left alone and the row is not queued for upload.
      {'quantity_cache': quantity},
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<void> rebuildAllProductQuantityCaches(
    DatabaseExecutor executor,
  ) async {
    await executor.rawUpdate('''
      UPDATE products
      SET quantity_cache = COALESCE((
            SELECT SUM(quantity_delta)
            FROM stock_movements
            WHERE stock_movements.deleted_at IS NULL
              AND stock_movements.product_id = products.id
          ), 0)
      WHERE deleted_at IS NULL
      ''');
  }
}

Future<List<Map<String, dynamic>>> _queryProducts(
  DatabaseExecutor executor, {
  String? where,
  List<Object?>? whereArgs,
  String? orderBy,
  int? limit,
  bool scopedRelations = false,
}) async {
  // Always the active business's items, whatever the caller filters on.
  final conditions = ['p.deleted_at IS NULL${await _shopScope(executor, 'p')}'];
  if (where != null && where.trim().isNotEmpty) {
    conditions.add('($where)');
  }
  return executor.rawQuery('''
    SELECT p.*,
           c.name AS category_name,
           s.name AS supplier_name,
           u.name AS unit_name
    FROM products p
    LEFT JOIN categories c ON c.id = p.category_id
      ${scopedRelations ? 'AND c.shop_id = p.shop_id AND c.deleted_at IS NULL' : ''}
    LEFT JOIN parties s ON s.id = p.supplier_id
      ${scopedRelations ? 'AND s.shop_id = p.shop_id AND s.deleted_at IS NULL' : ''}
    LEFT JOIN units u ON u.id = p.unit_id
      ${scopedRelations ? 'AND u.shop_id = p.shop_id AND u.deleted_at IS NULL' : ''}
    WHERE ${conditions.join(' AND ')}
    ${orderBy == null ? '' : 'ORDER BY $orderBy'}
    ${limit == null ? '' : 'LIMIT $limit'}
  ''', whereArgs);
}

Future<CategoryPricingSettings?> _getCategoryPricing(
  DatabaseExecutor executor,
  String name,
) async {
  final value = _normaliseName(name);
  if (value == null) return null;
  final rows = await executor.query(
    'categories',
    where: 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
    whereArgs: [await _activeShopId(executor), value],
    limit: 1,
  );
  return rows.isEmpty ? null : CategoryPricingSettings.fromMap(rows.first);
}

Future<GlobalPricingSettings> _getGlobalPricingSettingsFromExecutor(
  DatabaseExecutor executor,
) async {
  final shopId = await _activeShopId(executor);
  final rows = await executor.query(
    'app_settings',
    where: 'shop_id = ? AND deleted_at IS NULL',
    whereArgs: [shopId],
  );
  final values = {
    for (final row in rows) row['key'] as String: row['value']?.toString(),
  };
  return GlobalPricingSettings.fromStoredValues(values);
}

Future<List<String>> _getNames(DatabaseExecutor executor, String table) async {
  final rows = await executor.query(
    table,
    columns: ['name'],
    where: 'shop_id = ? AND deleted_at IS NULL',
    whereArgs: [await _activeShopId(executor)],
    orderBy: 'name ASC',
  );
  return rows
      .map((row) => _normaliseName(row['name']?.toString()))
      .whereType<String>()
      .toList();
}

Future<int> _ensureCategory(DatabaseExecutor executor, String name) {
  return _ensureNameRecord(executor, 'categories', name);
}

Future<int> _ensureSupplier(DatabaseExecutor executor, String name) =>
    _ensureParty(executor, type: PartyType.supplier, name: name);

Future<int> _ensureUnit(DatabaseExecutor executor, String name) {
  return _ensureNameRecord(executor, 'units', name);
}

Future<int> _ensureNameRecord(
  DatabaseExecutor executor,
  String table,
  String name,
) async {
  final value = _normaliseName(name);
  if (value == null) throw ArgumentError('Name is required');
  final rows = await executor.query(
    table,
    columns: ['id'],
    where: 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
    whereArgs: [await _activeShopId(executor), value],
    limit: 1,
  );
  if (rows.isNotEmpty) return rows.single['id'] as int;
  final now = _nowIso();
  final shopId = await _activeShopId(executor);
  return executor.insert(table, {
    'uuid': _newUuid(),
    'shop_id': shopId,
    'name': value,
    'created_at': now,
    'updated_at': now,
  }, conflictAlgorithm: ConflictAlgorithm.ignore);
}

Future<void> _updateNameOption(
  Database db,
  String table,
  String oldName,
  String newName,
) async {
  final oldValue = _normaliseName(oldName);
  final newValue = _normaliseName(newName);
  if (oldValue == null || newValue == null) {
    throw ArgumentError('Name is required');
  }
  await db.transaction((txn) async {
    final existing = await txn.query(
      table,
      columns: ['id'],
      where: 'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?)',
      whereArgs: [await _activeShopId(txn), oldValue],
      limit: 1,
    );
    if (existing.isEmpty) {
      await _ensureNameRecord(txn, table, newValue);
      return;
    }
    final clash = await txn.query(
      table,
      columns: ['id'],
      where:
          'shop_id = ? AND deleted_at IS NULL AND LOWER(name) = LOWER(?) '
          'AND id <> ?',
      whereArgs: [await _activeShopId(txn), newValue, existing.single['id']],
      limit: 1,
    );
    if (clash.isNotEmpty) throw DuplicateNameException(newValue);
    await txn.update(
      table,
      {'name': newValue, 'updated_at': _nowIso()},
      where: 'id = ?',
      whereArgs: [existing.single['id']],
    );
  });
}

/// What [DatabaseHelper.deleteCategoryOption] removed, so Undo can put it
/// back.
class CategoryDeletion {
  final int categoryId;
  final String name;
  final List<int> itemIds;

  const CategoryDeletion({
    required this.categoryId,
    required this.name,
    required this.itemIds,
  });
}

/// A rename would give two live records the same name (case ignored).
class DuplicateNameException implements Exception {
  final String name;

  const DuplicateNameException(this.name);

  @override
  String toString() => '"$name" already exists';
}
