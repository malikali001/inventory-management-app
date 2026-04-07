import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_management/providers/sale_provider.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/ui/common/empty_state.dart';
import 'package:inventory_management/utils/formatters.dart';

class SalesHistoryScreen extends ConsumerWidget {
  const SalesHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final historyAsync = ref.watch(saleHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales History', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: historyAsync.when(
        data: (sales) {
          if (sales.isEmpty) {
            return const EmptyState(
              icon: Icons.point_of_sale_outlined,
              title: 'No sales recorded',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sales.length,
            itemBuilder: (context, index) {
              final s = sales[index];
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
                            Text(Formatters.displayDate(s.date),
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text('${s.items.length} items · Total: ${Formatters.currency(s.total)}',
                              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                            if (s.notes.isNotEmpty)
                              Text(s.notes,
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
                              title: const Text('Delete Sale'),
                              content: const Text('This will restore the inventory. Continue?'),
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
                            await ref.read(saleHistoryProvider.notifier).deleteSale(s.id);
                            ref.invalidate(productsProvider);
                          }
                        },
                      ),
                    ],
                  ),
                  children: [
                    ...s.items.map((item) => ListTile(
                      dense: true,
                      title: Text(item.productName),
                      subtitle: Text('${Formatters.quantity(item.quantity)} ${item.unitName} @ ${Formatters.currency(item.pricePerUnit)}'),
                      trailing: Text(Formatters.currency(item.total)),
                    )),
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
