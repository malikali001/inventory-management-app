import 'package:sqflite/sqflite.dart';
import 'package:inventory_management/data/database/database_helper.dart';

class ReportRepository {
  Future<Database> get _db => DatabaseHelper.instance.database;

  Future<Map<String, dynamic>> getDailySummary(String dateFrom, String dateTo) async {
    final db = await _db;

    // Revenue from sales
    final revenueRows = await db.rawQuery('''
      SELECT COALESCE(SUM(si.quantity * si.price_per_unit), 0) as revenue
      FROM sale_items si
      JOIN sales s ON s.id = si.sale_id
      WHERE s.date BETWEEN ? AND ?
    ''', [dateFrom, dateTo]);
    final revenue = (revenueRows.first['revenue'] as num).toDouble();

    // Cost from purchases
    final costRows = await db.rawQuery('''
      SELECT COALESCE(SUM(
        CASE WHEN pi.final_cost_per_unit IS NOT NULL
          THEN pi.quantity * pi.final_cost_per_unit
          ELSE pi.quantity * pi.price_per_unit
        END
      ), 0) as cost
      FROM purchase_items pi
      JOIN purchases p ON p.id = pi.purchase_id
      WHERE p.date BETWEEN ? AND ?
    ''', [dateFrom, dateTo]);
    final cost = (costRows.first['cost'] as num).toDouble();

    // Sales count
    final countRows = await db.rawQuery('''
      SELECT COUNT(*) as count FROM sales WHERE date BETWEEN ? AND ?
    ''', [dateFrom, dateTo]);
    final salesCount = countRows.first['count'] as int;

    return {
      'revenue': revenue,
      'cost': cost,
      'profit': revenue - cost,
      'sales_count': salesCount,
    };
  }

  Future<List<Map<String, dynamic>>> getSalesByDate(String dateFrom, String dateTo) async {
    final db = await _db;
    return await db.rawQuery('''
      SELECT
        s.date,
        COALESCE(SUM(si.quantity * si.price_per_unit), 0) as revenue,
        COUNT(DISTINCT s.id) as batch_count
      FROM sales s
      JOIN sale_items si ON si.sale_id = s.id
      WHERE s.date BETWEEN ? AND ?
      GROUP BY s.date
      ORDER BY s.date DESC
    ''', [dateFrom, dateTo]);
  }

  Future<List<Map<String, dynamic>>> getProfitPerProduct(String dateFrom, String dateTo) async {
    final db = await _db;
    return await db.rawQuery('''
      SELECT
        p.id, p.name, p.base_unit,
        COALESCE(SUM(si.quantity * si.price_per_unit), 0) as revenue,
        COALESCE(SUM(si.quantity_base), 0) as qty_sold_base,
        (SELECT
          CASE WHEN pi2.final_cost_per_unit IS NOT NULL
            THEN pi2.final_cost_per_unit / pu2.conversion_to_base
            ELSE pi2.price_per_unit / pu2.conversion_to_base
          END
         FROM purchase_items pi2
         JOIN purchases pr2 ON pr2.id = pi2.purchase_id
         JOIN product_units pu2 ON pu2.id = pi2.unit_id
         WHERE pi2.product_id = p.id
         ORDER BY pr2.date DESC, pr2.id DESC LIMIT 1
        ) as cost_per_base
      FROM products p
      JOIN sale_items si ON si.product_id = p.id
      JOIN sales s ON s.id = si.sale_id
      WHERE s.date BETWEEN ? AND ?
      GROUP BY p.id
      ORDER BY revenue DESC
    ''', [dateFrom, dateTo]);
  }

  Future<List<Map<String, dynamic>>> getLowStockItems() async {
    final db = await _db;
    return await db.rawQuery('''
      SELECT
        p.id, p.name, p.category, p.base_unit, p.low_stock_threshold,
        COALESCE(i.quantity_base, 0) as quantity_base
      FROM products p
      LEFT JOIN inventory i ON i.product_id = p.id
      WHERE p.is_active = 1
        AND p.low_stock_threshold > 0
        AND COALESCE(i.quantity_base, 0) <= p.low_stock_threshold
      ORDER BY (COALESCE(i.quantity_base, 0) - p.low_stock_threshold) ASC
    ''');
  }

  Future<List<Map<String, dynamic>>> getPurchaseHistorySummary({int limit = 50}) async {
    final db = await _db;
    return await db.rawQuery('''
      SELECT
        p.id, p.date, p.notes,
        COUNT(pi.id) as item_count,
        COALESCE(SUM(
          CASE WHEN pi.final_cost_per_unit IS NOT NULL
            THEN pi.quantity * pi.final_cost_per_unit
            ELSE pi.quantity * pi.price_per_unit
          END
        ), 0) as total
      FROM purchases p
      LEFT JOIN purchase_items pi ON pi.purchase_id = p.id
      GROUP BY p.id
      ORDER BY p.date DESC, p.id DESC
      LIMIT ?
    ''', [limit]);
  }
}
