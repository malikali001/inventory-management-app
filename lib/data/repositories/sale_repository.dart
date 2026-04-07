import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/database_helper.dart';
import 'package:inventory_management/data/models/sale.dart';

class SaleRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<int> recordSale({
    required String date,
    required String notes,
    required List<SaleItem> items,
  }) async {
    final db = await _db;

    // Aggregate quantity needed per product
    final needed = <int, double>{};
    for (final item in items) {
      needed[item.productId] = (needed[item.productId] ?? 0) + item.quantityBase;
    }

    // Validate stock
    for (final entry in needed.entries) {
      final rows = await db.query('inventory',
        columns: ['quantity_base'],
        where: 'product_id = ?',
        whereArgs: [entry.key],
      );
      final available = rows.isNotEmpty
          ? (rows.first['quantity_base'] as num).toDouble()
          : 0.0;
      if (available < entry.value) {
        // Get product name for error
        final pRows = await db.query('products',
          columns: ['name'], where: 'id = ?', whereArgs: [entry.key]);
        final name = pRows.isNotEmpty ? pRows.first['name'] : 'Unknown';
        throw Exception(
          'Not enough stock for $name. Available: $available, Needed: ${entry.value}',
        );
      }
    }

    late int saleId;
    await db.transaction((txn) async {
      saleId = await txn.insert('sales', {
        'date': date,
        'notes': notes,
      });

      for (final item in items) {
        await txn.insert('sale_items', {
          'sale_id': saleId,
          'product_id': item.productId,
          'unit_id': item.unitId,
          'quantity': item.quantity,
          'price_per_unit': item.pricePerUnit,
          'quantity_base': item.quantityBase,
        });

        // Deduct inventory
        await txn.rawUpdate('''
          UPDATE inventory SET
            quantity_base = quantity_base - ?,
            last_updated = CURRENT_TIMESTAMP
          WHERE product_id = ?
        ''', [item.quantityBase, item.productId]);
      }
    });

    return saleId;
  }

  Future<List<Sale>> getSaleHistory({int limit = 100, int offset = 0}) async {
    final db = await _db;
    final rows = await db.query('sales',
      orderBy: 'date DESC, id DESC',
      limit: limit,
      offset: offset,
    );

    final sales = <Sale>[];
    for (final row in rows) {
      final id = row['id'] as int;
      final items = await _getSaleItems(db, id);
      sales.add(Sale.fromMap(row, items: items));
    }
    return sales;
  }

  Future<Sale?> getSaleById(int id) async {
    final db = await _db;
    final rows = await db.query('sales', where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final items = await _getSaleItems(db, id);
    return Sale.fromMap(rows.first, items: items);
  }

  Future<void> deleteSale(int id) async {
    final db = await _db;
    await db.transaction((txn) async {
      // Restore inventory
      final items = await txn.rawQuery('''
        SELECT product_id, quantity_base FROM sale_items WHERE sale_id = ?
      ''', [id]);
      for (final item in items) {
        final productId = item['product_id'] as int;
        final qtyBase = (item['quantity_base'] as num).toDouble();
        await txn.rawInsert('''
          INSERT INTO inventory (product_id, quantity_base, last_updated)
          VALUES (?, ?, CURRENT_TIMESTAMP)
          ON CONFLICT(product_id) DO UPDATE SET
            quantity_base = quantity_base + ?,
            last_updated = CURRENT_TIMESTAMP
        ''', [productId, qtyBase, qtyBase]);
      }
      await txn.delete('sales', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<SaleItem>> _getSaleItems(Database db, int saleId) async {
    final rows = await db.rawQuery('''
      SELECT si.*, p.name as product_name, pu.unit_name
      FROM sale_items si
      JOIN products p ON p.id = si.product_id
      JOIN product_units pu ON pu.id = si.unit_id
      WHERE si.sale_id = ?
    ''', [saleId]);
    return rows.map((r) => SaleItem.fromMap(r)).toList();
  }
}
