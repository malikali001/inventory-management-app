import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/data/repositories/product_repository.dart';
import 'package:inventory_management/data/repositories/purchase_repository.dart';
import 'package:inventory_management/data/repositories/sale_repository.dart';
import 'package:inventory_management/data/repositories/inventory_repository.dart';
import 'package:inventory_management/data/repositories/report_repository.dart';
import 'package:inventory_management/data/repositories/picker_repository.dart';
import 'package:inventory_management/data/repositories/backup_repository.dart';
import 'package:inventory_management/data/repositories/export_repository.dart';

final productRepositoryProvider = Provider((ref) => ProductRepository());
final purchaseRepositoryProvider = Provider((ref) => PurchaseRepository());
final saleRepositoryProvider = Provider((ref) => SaleRepository());
final inventoryRepositoryProvider = Provider((ref) => InventoryRepository());
final reportRepositoryProvider = Provider((ref) => ReportRepository());
final pickerRepositoryProvider = Provider((ref) => PickerRepository());
final backupRepositoryProvider = Provider((ref) => BackupRepository());
final exportRepositoryProvider = Provider((ref) => ExportRepository());
