import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/data/models/purchase.dart';
import 'package:inventory_management/providers/database_provider.dart';

final purchaseHistoryProvider = AsyncNotifierProvider<PurchaseHistoryNotifier, List<Purchase>>(() {
  return PurchaseHistoryNotifier();
});

class PurchaseHistoryNotifier extends AsyncNotifier<List<Purchase>> {
  @override
  Future<List<Purchase>> build() async {
    return await ref.read(purchaseRepositoryProvider).getPurchaseHistory();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(
      await ref.read(purchaseRepositoryProvider).getPurchaseHistory(),
    );
  }

  Future<int> recordPurchase({
    required String date,
    required String notes,
    required List<PurchaseItem> items,
    required List<AdditionalCost> additionalCosts,
  }) async {
    final id = await ref.read(purchaseRepositoryProvider).recordPurchase(
      date: date,
      notes: notes,
      items: items,
      additionalCosts: additionalCosts,
    );
    await refresh();
    return id;
  }

  Future<void> deletePurchase(int id) async {
    await ref.read(purchaseRepositoryProvider).deletePurchase(id);
    await refresh();
  }
}
