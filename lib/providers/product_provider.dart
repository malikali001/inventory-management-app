import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:inventory_management/data/models/product.dart';
import 'package:inventory_management/providers/database_provider.dart';

final productsProvider = AsyncNotifierProvider<ProductsNotifier, List<Product>>(() {
  return ProductsNotifier();
});

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() async {
    return await ref.read(productRepositoryProvider).getAllProducts();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(
      await ref.read(productRepositoryProvider).getAllProducts(),
    );
  }

  Future<int> createProduct({
    required String name,
    required String category,
    required String baseUnit,
    required double lowStockThreshold,
    String? imageSourcePath,
  }) async {
    String imagePath = '';
    if (imageSourcePath != null && imageSourcePath.isNotEmpty) {
      imagePath = await _saveProductImage(imageSourcePath);
    }
    final id = await ref.read(productRepositoryProvider).createProduct(
      name: name,
      category: category,
      baseUnit: baseUnit,
      lowStockThreshold: lowStockThreshold,
      imagePath: imagePath,
    );
    await refresh();
    return id;
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required String category,
    required String baseUnit,
    required double lowStockThreshold,
    String? imageSourcePath,
    bool removeImage = false,
  }) async {
    String? imagePath;
    if (removeImage) {
      imagePath = '';
    } else if (imageSourcePath != null && imageSourcePath.isNotEmpty) {
      imagePath = await _saveProductImage(imageSourcePath);
    }
    await ref.read(productRepositoryProvider).updateProduct(
      id: id,
      name: name,
      category: category,
      baseUnit: baseUnit,
      lowStockThreshold: lowStockThreshold,
      imagePath: imagePath,
    );
    await refresh();
  }

  Future<void> deactivateProduct(int id) async {
    await ref.read(productRepositoryProvider).deactivateProduct(id);
    await refresh();
  }

  Future<void> reactivateProduct(int id) async {
    await ref.read(productRepositoryProvider).reactivateProduct(id);
    await refresh();
  }

  Future<void> deleteProduct(int id) async {
    await ref.read(productRepositoryProvider).deleteProduct(id);
    await refresh();
  }

  Future<String> _saveProductImage(String sourcePath) async {
    final dir = await getApplicationDocumentsDirectory();
    final imagesDir = Directory(p.join(dir.path, 'InventoryManager', 'product_images'));
    if (!imagesDir.existsSync()) imagesDir.createSync(recursive: true);

    final ext = p.extension(sourcePath);
    final filename = '${const Uuid().v4()}$ext';
    final dest = p.join(imagesDir.path, filename);
    await File(sourcePath).copy(dest);
    return filename;
  }
}

Future<String?> getProductImagePath(String filename) async {
  if (filename.isEmpty) return null;
  final dir = await getApplicationDocumentsDirectory();
  final path = p.join(dir.path, 'InventoryManager', 'product_images', filename);
  if (File(path).existsSync()) return path;
  return null;
}

final allProductsProvider = AsyncNotifierProvider<AllProductsNotifier, List<Product>>(() {
  return AllProductsNotifier();
});

class AllProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  Future<List<Product>> build() async {
    return await ref.read(productRepositoryProvider).getAllProducts(activeOnly: false);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = AsyncValue.data(
      await ref.read(productRepositoryProvider).getAllProducts(activeOnly: false),
    );
  }
}
