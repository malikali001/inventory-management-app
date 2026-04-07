import 'dart:io';
import 'package:sqflite/sqflite.dart';
import 'package:path_provider/path_provider.dart';
import 'package:inventory_management/data/database/database_helper.dart';
import 'package:inventory_management/data/models/product.dart';

class ProductRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<List<Product>> getAllProducts({bool activeOnly = true}) async {
    final db = await _db;
    final where = activeOnly ? 'WHERE p.is_active = 1' : '';
    final rows = await db.rawQuery('''
      SELECT p.*, COALESCE(i.quantity_base, 0) as stock
      FROM products p
      LEFT JOIN inventory i ON i.product_id = p.id
      $where
      ORDER BY p.name
    ''');

    final products = <Product>[];
    for (final row in rows) {
      final units = await getUnitsForProduct(row['id'] as int);
      products.add(Product.fromMap(row,
        units: units,
        currentStockBase: (row['stock'] as num).toDouble(),
      ));
    }
    return products;
  }

  Future<Product?> getProductById(int id) async {
    final db = await _db;
    final rows = await db.rawQuery('''
      SELECT p.*, COALESCE(i.quantity_base, 0) as stock
      FROM products p
      LEFT JOIN inventory i ON i.product_id = p.id
      WHERE p.id = ?
    ''', [id]);
    if (rows.isEmpty) return null;
    final units = await getUnitsForProduct(id);
    return Product.fromMap(rows.first,
      units: units,
      currentStockBase: (rows.first['stock'] as num).toDouble(),
    );
  }

  Future<int> createProduct({
    required String name,
    required String category,
    required String baseUnit,
    required double lowStockThreshold,
    String imagePath = '',
  }) async {
    final db = await _db;
    final productId = await db.insert('products', {
      'name': name,
      'category': category,
      'base_unit': baseUnit,
      'low_stock_threshold': lowStockThreshold,
      'image_path': imagePath,
    });
    // Create base unit entry
    await db.insert('product_units', {
      'product_id': productId,
      'unit_name': baseUnit,
      'conversion_to_base': 1.0,
      'is_default_purchase': 1,
      'is_default_sale': 1,
    });
    // Create inventory row
    await db.insert('inventory', {
      'product_id': productId,
      'quantity_base': 0,
    });
    return productId;
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required String category,
    required String baseUnit,
    required double lowStockThreshold,
    String? imagePath,
  }) async {
    final db = await _db;
    final values = <String, dynamic>{
      'name': name,
      'category': category,
      'base_unit': baseUnit,
      'low_stock_threshold': lowStockThreshold,
    };
    if (imagePath != null) {
      values['image_path'] = imagePath;
    }
    await db.update('products', values, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deactivateProduct(int id) async {
    final db = await _db;
    await db.update('products', {'is_active': 0}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> reactivateProduct(int id) async {
    final db = await _db;
    await db.update('products', {'is_active': 1}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteProduct(int id) async {
    final db = await _db;
    // Get image path for cleanup
    final rows = await db.query('products', columns: ['image_path'],
      where: 'id = ?', whereArgs: [id]);
    final imagePath = rows.isNotEmpty ? (rows.first['image_path'] as String?) : null;

    // Delete all related records (cascade)
    await db.delete('sale_items', where: 'product_id = ?', whereArgs: [id]);
    await db.delete('purchase_items', where: 'product_id = ?', whereArgs: [id]);
    await db.delete('product_units', where: 'product_id = ?', whereArgs: [id]);
    await db.delete('inventory', where: 'product_id = ?', whereArgs: [id]);
    await db.delete('products', where: 'id = ?', whereArgs: [id]);

    // Clean up image file
    if (imagePath != null && imagePath.isNotEmpty) {
      await _deleteProductImage(imagePath);
    }
  }

  Future<void> _deleteProductImage(String filename) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/InventoryManager/product_images/$filename';
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  // Unit management
  Future<List<ProductUnit>> getUnitsForProduct(int productId) async {
    final db = await _db;
    final rows = await db.query('product_units',
      where: 'product_id = ?', whereArgs: [productId]);
    return rows.map((r) => ProductUnit.fromMap(r)).toList();
  }

  Future<int> addUnit({
    required int productId,
    required String unitName,
    required double conversionToBase,
    bool isDefaultPurchase = false,
    bool isDefaultSale = false,
  }) async {
    final db = await _db;
    if (isDefaultPurchase) {
      await db.rawUpdate(
        'UPDATE product_units SET is_default_purchase = 0 WHERE product_id = ?',
        [productId],
      );
    }
    if (isDefaultSale) {
      await db.rawUpdate(
        'UPDATE product_units SET is_default_sale = 0 WHERE product_id = ?',
        [productId],
      );
    }
    return await db.insert('product_units', {
      'product_id': productId,
      'unit_name': unitName,
      'conversion_to_base': conversionToBase,
      'is_default_purchase': isDefaultPurchase ? 1 : 0,
      'is_default_sale': isDefaultSale ? 1 : 0,
    });
  }

  Future<void> updateUnit({
    required int unitId,
    required String unitName,
    required double conversionToBase,
    required bool isDefaultPurchase,
    required bool isDefaultSale,
    required int productId,
  }) async {
    final db = await _db;
    if (isDefaultPurchase) {
      await db.rawUpdate(
        'UPDATE product_units SET is_default_purchase = 0 WHERE product_id = ?',
        [productId],
      );
    }
    if (isDefaultSale) {
      await db.rawUpdate(
        'UPDATE product_units SET is_default_sale = 0 WHERE product_id = ?',
        [productId],
      );
    }
    await db.update('product_units', {
      'unit_name': unitName,
      'conversion_to_base': conversionToBase,
      'is_default_purchase': isDefaultPurchase ? 1 : 0,
      'is_default_sale': isDefaultSale ? 1 : 0,
    }, where: 'id = ?', whereArgs: [unitId]);
  }

  Future<void> deleteUnit(int unitId) async {
    final db = await _db;
    await db.delete('product_units', where: 'id = ?', whereArgs: [unitId]);
  }
}
