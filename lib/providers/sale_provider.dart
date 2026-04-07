import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/data/models/sale.dart';
import 'package:inventory_management/providers/database_provider.dart';

final saleHistoryProvider = AsyncNotifierProvider<SaleHistoryNotifier, List<Sale>>(() {
  return SaleHistoryNotifier();
});

class SaleHistoryNotifier extends AsyncNotifier<List<Sale>> {
  @override
  Future<List<Sale>> build() async {
    return await ref.read(saleRepositoryProvider).getSaleHistory();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(
      await ref.read(saleRepositoryProvider).getSaleHistory(),
    );
  }

  Future<int> recordSale({
    required String date,
    required String notes,
    required List<SaleItem> items,
  }) async {
    final id = await ref.read(saleRepositoryProvider).recordSale(
      date: date,
      notes: notes,
      items: items,
    );
    await refresh();
    return id;
  }

  Future<void> deleteSale(int id) async {
    await ref.read(saleRepositoryProvider).deleteSale(id);
    await refresh();
  }
}
