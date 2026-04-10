import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventory_management/data/models/product.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/ui/common/empty_state.dart';
import 'package:inventory_management/ui/theme/colors.dart';
import 'package:inventory_management/utils/formatters.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _searchQuery = '';
  bool _showInactive = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final productsAsync = _showInactive
        ? ref.watch(allProductsProvider)
        : ref.watch(productsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(_showInactive ? Icons.visibility_off : Icons.visibility),
            tooltip: _showInactive ? 'Hide inactive' : 'Show inactive',
            onPressed: () => setState(() => _showInactive = !_showInactive),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search products...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => _searchQuery = ''),
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          Expanded(
            child: productsAsync.when(
              data: (products) {
                final filtered = products.where((p) {
                  if (_searchQuery.isEmpty) return true;
                  final q = _searchQuery.toLowerCase();
                  return p.name.toLowerCase().contains(q) ||
                      p.category.toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'No products found',
                    subtitle: 'Add your first product to get started',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    if (_showInactive) {
                      ref.invalidate(allProductsProvider);
                    } else {
                      ref.invalidate(productsProvider);
                    }
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) => _ProductCard(
                      product: filtered[index],
                      onTap: () => context.push('/products/edit/${filtered[index].id}'),
                      onDeactivate: () async {
                        if (filtered[index].isActive) {
                          await ref.read(productsProvider.notifier).deactivateProduct(filtered[index].id);
                        } else {
                          await ref.read(productsProvider.notifier).reactivateProduct(filtered[index].id);
                        }
                        if (_showInactive) ref.invalidate(allProductsProvider);
                      },
                    ),
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/products/add'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final VoidCallback onDeactivate;

  const _ProductCard({
    required this.product,
    required this.onTap,
    required this.onDeactivate,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Image or placeholder
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: product.imagePath.isNotEmpty
                    ? FutureBuilder<String?>(
                        future: getProductImagePath(product.imagePath),
                        builder: (ctx, snap) {
                          if (snap.data != null) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(File(snap.data!), fit: BoxFit.cover),
                            );
                          }
                          return Icon(Icons.inventory_2, color: cs.onSurfaceVariant);
                        },
                      )
                    : Icon(Icons.inventory_2, color: cs.onSurfaceVariant),
              ),
              const SizedBox(width: 12),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: product.isActive ? cs.onSurface : cs.outlineVariant,
                            ),
                          ),
                        ),
                        if (!product.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cs.error.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('Inactive',
                              style: TextStyle(fontSize: 10, color: cs.error)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      '${product.category.isNotEmpty ? product.category : 'No category'} · '
                      '${Formatters.quantity(product.currentStockBase)} ${product.baseUnit}',
                      style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              // Low stock badge
              if (product.isLowStock)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkLowStockBg : AppColors.lightLowStockBg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('Low',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppColors.darkLowStockFg : AppColors.lightLowStockFg,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
