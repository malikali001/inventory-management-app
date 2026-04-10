import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventory_management/data/models/product.dart';
import 'package:inventory_management/data/models/sale.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/providers/sale_provider.dart';
import 'package:inventory_management/providers/inventory_provider.dart';
import 'package:inventory_management/utils/formatters.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
  DateTime _date = DateTime.now();
  final _notesCtrl = TextEditingController();
  final List<_SaleItemEntry> _items = [];
  bool _saving = false;

  void _addItem() => setState(() => _items.add(_SaleItemEntry()));

  double get _total => _items.fold(0, (s, i) => s + i.total);

  Future<void> _submit() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one item')),
      );
      return;
    }
    for (final item in _items) {
      if (item.product == null || item.unit == null || item.quantity <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please fill all item fields')),
        );
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final saleItems = _items.map((i) => SaleItem(
        productId: i.product!.id,
        unitId: i.unit!.id,
        quantity: i.quantity,
        pricePerUnit: i.price,
        quantityBase: i.quantity * i.unit!.conversionToBase,
      )).toList();

      await ref.read(saleHistoryProvider.notifier).recordSale(
        date: Formatters.dateForDb(_date),
        notes: _notesCtrl.text.trim(),
        items: saleItems,
      );

      ref.invalidate(productsProvider);
      ref.invalidate(inventorySummaryProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sale recorded'), backgroundColor: Colors.green),
        );
        setState(() {
          _items.clear();
          _notesCtrl.clear();
          _date = DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Enter Sales', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          TextButton(
            onPressed: () => context.push('/sales/history'),
            child: const Text('History'),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Date & Notes
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now().add(const Duration(days: 1)),
                          );
                          if (d != null) setState(() => _date = d);
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date',
                            prefixIcon: Icon(Icons.calendar_today, size: 18),
                          ),
                          child: Text(Formatters.dateForDb(_date)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(labelText: 'Notes (optional)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Items', style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
                    TextButton.icon(
                      onPressed: _addItem,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add Item'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...List.generate(_items.length, (i) {
                  return productsAsync.when(
                    data: (products) => _SaleItemCard(
                      entry: _items[i],
                      products: products,
                      onChanged: () => setState(() {}),
                      onRemove: () => setState(() => _items.removeAt(i)),
                    ),
                    loading: () => const Card(child: Padding(
                      padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
                    error: (_, __) => const SizedBox(),
                  );
                }),

                if (_items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    alignment: Alignment.center,
                    child: Text('Tap "Add Item" to add products',
                      style: TextStyle(color: cs.onSurfaceVariant)),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),

          // Bottom summary bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              border: Border(top: BorderSide(color: cs.outline.withValues(alpha: 0.3))),
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('${_items.length} items',
                          style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                        Text('Total: ${Formatters.currency(_total)}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: cs.onSurface)),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.secondary,
                      foregroundColor: cs.onSecondary,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    ),
                    child: _saving
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Submit', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleItemEntry {
  Product? product;
  ProductUnit? unit;
  double quantity = 0;
  double price = 0;
  double get total => quantity * price;
}

class _SaleItemCard extends StatelessWidget {
  final _SaleItemEntry entry;
  final List<Product> products;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _SaleItemCard({
    required this.entry,
    required this.products,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final units = entry.product?.units ?? [];

    // Show available stock
    String? stockInfo;
    if (entry.product != null && entry.unit != null) {
      final available = entry.product!.stockInUnit(entry.unit!);
      stockInfo = 'Available: ${Formatters.quantity(available)} ${entry.unit!.unitName}';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: entry.product?.id,
                    decoration: const InputDecoration(labelText: 'Product', isDense: true),
                    isExpanded: true,
                    items: products.map((p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.name, overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (id) {
                      entry.product = products.firstWhere((p) => p.id == id);
                      entry.unit = entry.product?.defaultSaleUnit;
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: Icon(Icons.close, size: 18, color: cs.error),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<int>(
                    value: entry.unit?.id,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Unit', isDense: true),
                    items: units.map((u) => DropdownMenuItem(
                      value: u.id, child: Text(u.unitName),
                    )).toList(),
                    onChanged: (id) {
                      entry.unit = units.firstWhere((u) => u.id == id);
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Qty', isDense: true),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (v) {
                      entry.quantity = double.tryParse(v) ?? 0;
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(labelText: 'Price/Unit', isDense: true),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (v) {
                      entry.price = double.tryParse(v) ?? 0;
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
            if (stockInfo != null || entry.total > 0)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (stockInfo != null)
                      Text(stockInfo, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                    if (entry.total > 0)
                      Text('Subtotal: ${Formatters.currency(entry.total)}',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: cs.primary)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
