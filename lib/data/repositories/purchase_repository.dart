import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/database_helper.dart';
import 'package:inventory_management/data/models/purchase.dart';

class PurchaseRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> recordPurchase({
    required String date,
    required String notes,
    required List<PurchaseItem> items,
    required List<AdditionalCost> additionalCosts,
  }) async {
    final db = await _db;
    late int purchaseId;

    await db.transaction((txn) async {
      // Insert purchase
      purchaseId = await txn.insert('purchases', {
        'date': date,
        'notes': notes,
      });

      // Calculate cost distribution
      final itemsTotal = items.fold<double>(0, (sum, i) => sum + i.total);
      final extraTotal = additionalCosts.fold<double>(0, (sum, c) => sum + c.amount);

      // Insert items
      for (final item in items) {
        double? finalCost;
        if (extraTotal > 0 && itemsTotal > 0) {
          final share = (item.total / itemsTotal) * extraTotal;
          finalCost = item.pricePerUnit + (share / item.quantity);
        } else {
          finalCost = item.pricePerUnit;
        }

        await txn.insert('purchase_items', {
          'purchase_id': purchaseId,
          'product_id': item.productId,
          'unit_id': item.unitId,
          'quantity': item.quantity,
          'price_per_unit': item.pricePerUnit,
          'quantity_base': item.quantityBase,
          'final_cost_per_unit': finalCost,
        });

        // Update inventory
        await txn.rawInsert('''
          INSERT INTO inventory (product_id, quantity_base, last_updated)
          VALUES (?, ?, CURRENT_TIMESTAMP)
          ON CONFLICT(product_id) DO UPDATE SET
            quantity_base = quantity_base + ?,
            last_updated = CURRENT_TIMESTAMP
        ''', [item.productId, item.quantityBase, item.quantityBase]);
      }

      // Insert additional costs
      for (final cost in additionalCosts) {
        await txn.insert('purchase_additional_costs', {
          'purchase_id': purchaseId,
          'cost_name': cost.costName,
          'amount': cost.amount,
        });
      }
    });

    return purchaseId;
  }

  Future<List<Purchase>> getPurchaseHistory({int limit = 100, int offset = 0}) async {
    final db = await _db;
    final rows = await db.query('purchases',
      orderBy: 'date DESC, id DESC',
      limit: limit,
      offset: offset,
    );

    final purchases = <Purchase>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final items = await _getPurchaseItems(db, id);
      final costs = await _getAdditionalCosts(db, id);
      purchases.add(Purchase.fromMap(row, items: items, additionalCosts: costs));
    }
    return purchases;
  }

  Future<Purchase?> getPurchaseById(int id) async {
    final db = await _db;
    final rows = await db.query('purchases', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final items = await _getPurchaseItems(db, id);
    final costs = await _getAdditionalCosts(db, id);
    return Purchase.fromMap(rows.first, items: items, additionalCosts: costs);
  }

  Future<void> deletePurchase(int id) async {
    final db = await _db;
    await db.transaction((txn) async {
      // Reverse inventory changes
      final items = await txn.rawQuery('''
        SELECT product_id, quantity_base FROM purchase_items WHERE purchase_id = ?
      ''', [id]);
      for (final item in items) {
        final productId = item['product_id'] as int;
        final qtyBase = (item['quantity_base'] as num).toDouble();
        await txn.rawUpdate('''
          UPDATE inventory SET
            quantity_base = MAX(0, quantity_base - ?),
            last_updated = CURRENT_TIMESTAMP
          WHERE product_id = ?
        ''', [qtyBase, productId]);
      }
      // Delete purchase (cascades to items and costs)
      await txn.delete('purchases', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<PurchaseItem>> _getPurchaseItems(Database db, int purchaseId) async {
    final rows = await db.rawQuery('''
      SELECT pi.*, p.name as product_name, pu.unit_name
      FROM purchase_items pi
      JOIN products p ON p.id = pi.product_id
      JOIN product_units pu ON pu.id = pi.unit_id
      WHERE pi.purchase_id = ?
    ''', [purchaseId]);
    return rows.map((r) => PurchaseItem.fromMap(r)).toList();
  }

  Future<List<AdditionalCost>> _getAdditionalCosts(Database db, int purchaseId) async {
    final rows = await db.query('purchase_additional_costs',
      where: 'purchase_id = ?', whereArgs: [purchaseId]);
    return rows.map((r) => AdditionalCost.fromMap(r)).toList();
  }
}
