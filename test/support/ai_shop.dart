import 'dart:convert';

import 'package:storely/db/database_helper.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';

import 'ai_contract.dart';

double _n(Object? v) => double.parse(v as String);

/// Loads the shop of the contract cases into the open test database. Returns
/// each product by the ID the cases use (p1, p2, …).
Future<Map<String, Product>> loadAiShop({bool withHistory = true}) async {
  final data = aiFixture('cases/tools.json')['data'] as Json;
  final db = DatabaseHelper.instance;
  final scope = await db.captureCheckoutScope();
  await db.saveLowStockThreshold(_n(data['low_stock_threshold']));
  final products = <String, Product>{};
  for (final p in (data['products'] as List).cast<Json>()) {
    final id = await db.insertProduct(
      Product(
        name: p['name'] as String,
        unit: p['unit'] as String,
        sellingPrice: _n(p['selling_price']),
        purchasePrice: _n(p['cost_price']),
        quantity: _n(p['quantity']),
        trackStock: p['track_stock'] as bool,
        reorderLevel: p['reorder_level'] == null
            ? null
            : _n(p['reorder_level']),
        barcode: p['barcode'] as String?,
      ),
    );
    products[p['uuid'] as String] = (await db.getProductById(id))!;
  }
  final parties = <String, Party>{};
  for (final (key, type) in [
    ('customers', PartyType.customer),
    ('suppliers', PartyType.supplier),
  ]) {
    for (final p in (data[key] as List).cast<Json>()) {
      final name = p['name'] as String;
      parties[name] = await db.saveParty(
        Party(name: name, type: type, openingBalance: _n(p['opening_balance'])),
      );
    }
  }
  if (!withHistory) return products;

  final sql = await db.database;
  final bills = <String, String>{};
  for (final b in (data['bills'] as List).cast<Json>()) {
    final number = b['number'] as String;
    final at = b['created_at'] as String;
    final gone = b['cancelled'] == true ? at : null;
    final lines = [
      for (final l in (b['lines'] as List).cast<Json>())
        (product: products[l['product']]!, quantity: _n(l['quantity'])),
    ];
    final total = lines.fold(
      0.0,
      (sum, l) => sum + l.product.sellingPrice * l.quantity,
    );
    final due = _n(b['balance_due']);
    final uuid = bills[number] = 'bill-$number';
    final billId = await sql.insert('bills', {
      'uuid': uuid,
      'shop_id': scope.shopId,
      'bill_number': number,
      'document_type': b['type'],
      'customer_id': parties[b['customer']]?.id,
      'customer_uuid': parties[b['customer']]?.uuid,
      'customer_name': b['customer'],
      'subtotal_amount': total,
      'taxable_amount': total,
      'total_amount': total,
      'item_count': lines.length,
      'paid_amount': total - due,
      'balance_due': due,
      'payment_status': due == 0
          ? 'paid'
          : due == total
          ? 'unpaid'
          : 'partial',
      'is_paid': due == 0 ? 1 : 0,
      'lifecycle_status': gone == null ? 'finalized' : 'cancelled',
      'cancelled_at': gone,
      'created_at': at,
      'updated_at': at,
      'deleted_at': gone,
    });
    for (final (i, l) in lines.indexed) {
      final p = l.product;
      await sql.insert('bill_items', {
        'uuid': '$uuid-$i',
        'shop_id': scope.shopId,
        'bill_id': billId,
        'bill_uuid': uuid,
        'product_id': p.id,
        'product_uuid': p.uuid,
        'product_name': p.name,
        'unit_name': p.unit,
        'purchase_price_snapshot': p.purchasePrice,
        'selling_price_snapshot': p.sellingPrice,
        'cost_snapshot': p.purchasePrice,
        'taxable_value_snapshot': p.sellingPrice,
        'quantity': l.quantity,
        'subtotal': p.sellingPrice * l.quantity,
        'created_at': at,
        'updated_at': at,
        'deleted_at': gone,
      });
    }
  }
  for (final (i, p) in (data['payments'] as List).cast<Json>().indexed) {
    final at = '${p['received_at']}T12:00:00';
    await sql.insert('bill_payments', {
      'uuid': 'payment-$i',
      'shop_id': scope.shopId,
      'bill_uuid': bills[p['bill']],
      'amount': _n(p['amount']),
      'payment_method': p['method'],
      'received_at': at,
      'created_at': at,
      'updated_at': at,
    });
  }
  for (final (i, p) in (data['purchases'] as List).cast<Json>().indexed) {
    final supplier = parties[p['supplier']]!;
    final receipt = {
      'uuid': '00000000-0000-4000-8000-00000000000$i',
      'supplier_uuid': supplier.uuid,
      'supplier_name': supplier.name,
      'purchase_date': p['date'],
      'created_at': '${p['date']}T12:00:00Z',
      'subtotal': p['total'],
      'total': p['total'],
      'paid_amount': p['paid'],
      'balance_due': p['due'],
      'payment_status': 'partial',
      'items': [
        {
          'uuid': '00000000-0000-4000-8000-00000000001$i',
          'movement_uuid': '00000000-0000-4000-8000-00000000002$i',
          'product_uuid': products['p3']!.uuid,
          'product_name': 'Potato',
          'quantity': '1',
          'unit_cost': p['total'],
          'amount': p['total'],
        },
      ],
    };
    await sql.insert('purchase_documents', {
      'uuid': receipt['uuid'],
      'shop_id': scope.shopId,
      'payload': jsonEncode(receipt),
      'origin': 'web',
      'sync_state': 'synced',
      'created_at': receipt['created_at'],
      'purchase_date': p['date'],
    });
  }
  for (final e in (data['expenses'] as List).cast<Json>()) {
    await db.saveExpense(
      Expense(
        category: e['category'] as String,
        amount: _n(e['amount']),
        date: DateTime.parse(e['date'] as String),
      ),
    );
  }
  return products;
}
