import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/providers/database_provider.dart';

final inventorySummaryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await ref.read(inventoryRepositoryProvider).getInventorySummary();
});

final inventoryValueProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return await ref.read(inventoryRepositoryProvider).getTotalInventoryValue();
});
