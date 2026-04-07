import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/providers/database_provider.dart';

final dailySummaryProvider = FutureProvider.family<Map<String, dynamic>, (String, String)>((ref, dates) async {
  return await ref.read(reportRepositoryProvider).getDailySummary(dates.$1, dates.$2);
});

final salesByDateProvider = FutureProvider.family<List<Map<String, dynamic>>, (String, String)>((ref, dates) async {
  return await ref.read(reportRepositoryProvider).getSalesByDate(dates.$1, dates.$2);
});

final profitPerProductProvider = FutureProvider.family<List<Map<String, dynamic>>, (String, String)>((ref, dates) async {
  return await ref.read(reportRepositoryProvider).getProfitPerProduct(dates.$1, dates.$2);
});

final lowStockItemsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await ref.read(reportRepositoryProvider).getLowStockItems();
});

final purchaseHistorySummaryProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  return await ref.read(reportRepositoryProvider).getPurchaseHistorySummary();
});
