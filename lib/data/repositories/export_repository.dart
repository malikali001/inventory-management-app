import 'dart:io';
import 'package:csv/csv.dart';
import 'package:inventory_management/data/repositories/report_repository.dart';
import 'package:inventory_management/data/repositories/inventory_repository.dart';

class ExportRepository {
  final ReportRepository _reportRepo = ReportRepository();
  final InventoryRepository _inventoryRepo = InventoryRepository();

  Future<String> exportDailySummary(String destPath, String dateFrom, String dateTo) async {
    final summary = await _reportRepo.getDailySummary(dateFrom, dateTo);
    final salesByDate = await _reportRepo.getSalesByDate(dateFrom, dateTo);

    final rows = <List<dynamic>>[
      ['Daily Summary Report', '', ''],
      ['Period', '$dateFrom to $dateTo', ''],
      ['Total Revenue', summary['revenue'], ''],
      ['Total Cost', summary['cost'], ''],
      ['Gross Profit', summary['profit'], ''],
      ['', '', ''],
      ['Date', 'Revenue', 'Batches'],
      ...salesByDate.map((r) => [r['date'], r['revenue'], r['batch_count']]),
    ];

    final csv = const ListToCsvConverter().convert(rows);
    await File(destPath).writeAsString(csv);
    return destPath;
  }

  Future<String> exportProfitPerProduct(String destPath, String dateFrom, String dateTo) async {
    final data = await _reportRepo.getProfitPerProduct(dateFrom, dateTo);

    final rows = <List<dynamic>>[
      ['Product', 'Revenue', 'Est. Cost', 'Profit'],
      ...data.map((r) {
        final revenue = (r['revenue'] as num).toDouble();
        final qtySold = (r['qty_sold_base'] as num).toDouble();
        final costPerBase = (r['cost_per_base'] as num?)?.toDouble() ?? 0;
        final cost = qtySold * costPerBase;
        return [r['name'], revenue, cost, revenue - cost];
      }),
    ];

    final csv = const ListToCsvConverter().convert(rows);
    await File(destPath).writeAsString(csv);
    return destPath;
  }

  Future<String> exportLowStock(String destPath) async {
    final data = await _reportRepo.getLowStockItems();

    final rows = <List<dynamic>>[
      ['Product', 'Category', 'Current Stock', 'Unit', 'Threshold'],
      ...data.map((r) => [
        r['name'], r['category'], r['quantity_base'], r['base_unit'], r['low_stock_threshold'],
      ]),
    ];

    final csv = const ListToCsvConverter().convert(rows);
    await File(destPath).writeAsString(csv);
    return destPath;
  }

  Future<String> exportPurchaseHistory(String destPath) async {
    final data = await _reportRepo.getPurchaseHistorySummary();

    final rows = <List<dynamic>>[
      ['Date', 'Items', 'Total', 'Notes'],
      ...data.map((r) => [r['date'], r['item_count'], r['total'], r['notes'] ?? '']),
    ];

    final csv = const ListToCsvConverter().convert(rows);
    await File(destPath).writeAsString(csv);
    return destPath;
  }

  Future<String> exportInventory(String destPath) async {
    final data = await _inventoryRepo.getInventorySummary();

    final rows = <List<dynamic>>[
      ['Product', 'Category', 'Quantity', 'Unit', 'Status'],
      ...data.map((r) {
        final qty = (r['quantity_base'] as num?)?.toDouble() ?? 0;
        final threshold = (r['low_stock_threshold'] as num?)?.toDouble() ?? 0;
        final status = (threshold > 0 && qty <= threshold) ? 'Low Stock' : 'OK';
        return [r['name'], r['category'], qty, r['base_unit'], status];
      }),
    ];

    final csv = const ListToCsvConverter().convert(rows);
    await File(destPath).writeAsString(csv);
    return destPath;
  }
}
