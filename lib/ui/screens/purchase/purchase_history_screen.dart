import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/providers/purchase_provider.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/ui/common/empty_state.dart';
import 'package:inventory_management/utils/formatters.dart';

class PurchaseHistoryScreen extends ConsumerWidget {
  const PurchaseHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final historyAsync = ref.watch(purchaseHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchase History', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: historyAsync.when(
        data: (purchases) {
          if (purchases.isEmpty) {
            return const EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'No purchases recorded',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: purchases.length,
            itemBuilder: (context, index) {
              final p = purchases[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                  title: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(Formatters.displayDate(p.date),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${p.items.length} items · Total: ${Formatters.currency(p.finalTotal)}',
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            if (p.notes.isNotEmpty)
                              Text(p.notes,
                                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, size: 20, color: cs.error),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Delete Purchase'),
                              content: const Text('This will reverse the inventory changes. Continue?'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: Text('Delete', style: TextStyle(color: cs.error)),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await ref.read(purchaseHistoryProvider.notifier).deletePurchase(p.id);
                            ref.invalidate(productsProvider);
                          }
                        },
                      ),
                    ],
                  ),
                  children: [
                    ...p.items.map((item) => ListTile(
                      dense: true,
                      title: Text(item.productName),
                      subtitle: Text('${Formatters.quantity(item.quantity)} ${item.unitName} @ ${Formatters.currency(item.pricePerUnit)}'),
                      trailing: Text(Formatters.currency(item.total)),
                    )),
                    if (p.additionalCosts.isNotEmpty) ...[
                      const Divider(),
                      ...p.additionalCosts.map((c) => ListTile(
                        dense: true,
                        title: Text(c.costName, style: TextStyle(color: cs.onSurfaceVariant)),
                        trailing: Text(Formatters.currency(c.amount),
                          style: TextStyle(color: cs.onSurfaceVariant)),
                      )),
                    ],
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
