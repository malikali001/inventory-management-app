import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:inventory_management/data/models/product.dart';
import 'package:inventory_management/providers/database_provider.dart';
import 'package:inventory_management/providers/product_provider.dart';
import 'package:inventory_management/utils/constants.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int? productId;
  const ProductDetailScreen({super.key, this.productId});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _categoryCtrl = TextEditingController();
  final _thresholdCtrl = TextEditingController(text: '0');
  String _baseUnit = 'piece';
  String? _imagePath;
  bool _removeImage = false;
  Product? _product;
  List<ProductUnit> _units = [];
  bool _loading = true;
  List<String> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    _categories = await ref.read(pickerRepositoryProvider).getAllCategories();
    if (widget.productId != null) {
      _product = await ref.read(productRepositoryProvider).getProductById(widget.productId!);
      if (_product != null) {
        _nameCtrl.text = _product!.name;
        _categoryCtrl.text = _product!.category;
        _baseUnit = _product!.baseUnit;
        _thresholdCtrl.text = _product!.lowStockThreshold.toString();
        _units = _product!.units;
        if (_product!.imagePath.isNotEmpty) {
          _imagePath = await getProductImagePath(_product!.imagePath);
        }
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800);
    if (image != null) {
      setState(() {
        _imagePath = image.path;
        _removeImage = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameCtrl.text.trim();
    final category = _categoryCtrl.text.trim();
    final threshold = double.tryParse(_thresholdCtrl.text) ?? 0;

    try {
      if (widget.productId == null) {
        await ref.read(productsProvider.notifier).createProduct(
          name: name,
          category: category,
          baseUnit: _baseUnit,
          lowStockThreshold: threshold,
          imageSourcePath: _imagePath,
        );
      } else {
        await ref.read(productsProvider.notifier).updateProduct(
          id: widget.productId!,
          name: name,
          category: category,
          baseUnit: _baseUnit,
          lowStockThreshold: threshold,
          imageSourcePath: (_imagePath != null && !_imagePath!.startsWith('/'))
              ? null
              : _imagePath,
          removeImage: _removeImage,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showAddUnitDialog() async {
    if (widget.productId == null) return;
    final nameCtrl = TextEditingController();
    final convCtrl = TextEditingController(text: '1');
    bool defPurchase = false;
    bool defSale = false;

    // Get suggested units
    final suggested = AppConstants.suggestedUnits[_baseUnit] ?? [];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add Unit'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (suggested.isNotEmpty) ...[
                  Text('Suggested:', style: TextStyle(
                    fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: suggested.map((s) => ActionChip(
                      label: Text('${s.$1} (${s.$2})'),
                      onPressed: () {
                        nameCtrl.text = s.$1;
                        convCtrl.text = s.$2.toString();
                        setDialogState(() {});
                      },
                    )).toList(),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Unit Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: convCtrl,
                  decoration: InputDecoration(
                    labelText: 'Conversion to $_baseUnit',
                    helperText: '1 [unit] = ? $_baseUnit',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                ),
                const SizedBox(height: 12),
                CheckboxListTile(
                  title: const Text('Default Purchase Unit'),
                  value: defPurchase,
                  onChanged: (v) => setDialogState(() => defPurchase = v ?? false),
                  contentPadding: EdgeInsets.zero,
                ),
                CheckboxListTile(
                  title: const Text('Default Sale Unit'),
                  value: defSale,
                  onChanged: (v) => setDialogState(() => defSale = v ?? false),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final conv = double.tryParse(convCtrl.text) ?? 0;
                if (name.isEmpty || conv <= 0) return;
                await ref.read(productRepositoryProvider).addUnit(
                  productId: widget.productId!,
                  unitName: name,
                  conversionToBase: conv,
                  isDefaultPurchase: defPurchase,
                  isDefaultSale: defSale,
                );
                _units = await ref.read(productRepositoryProvider)
                    .getUnitsForProduct(widget.productId!);
                setState(() {});
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _categoryCtrl.dispose();
    _thresholdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isEdit = widget.productId != null;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: Text(isEdit ? 'Edit Product' : 'Add Product')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Product' : 'Add Product',
          style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (isEdit)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'delete') {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Delete Product'),
                      content: const Text('This will delete the product and all its purchase/sale records. This cannot be undone.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          child: Text('Delete', style: TextStyle(color: cs.error)),
                        ),
                      ],
                    ),
                  );
                  if (confirm == true && mounted) {
                    await ref.read(productsProvider.notifier).deleteProduct(widget.productId!);
                    if (mounted) Navigator.pop(context);
                  }
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(value: 'delete',
                  child: Text('Delete Product', style: TextStyle(color: cs.error))),
              ],
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Image
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: cs.outline),
                ),
                child: _imagePath != null && !_removeImage
                    ? Stack(
                        children: [
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(File(_imagePath!),
                                height: 120, fit: BoxFit.cover),
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: IconButton(
                              icon: Icon(Icons.close, color: cs.error),
                              onPressed: () => setState(() {
                                _imagePath = null;
                                _removeImage = true;
                              }),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate, size: 36, color: cs.onSurfaceVariant),
                          const SizedBox(height: 8),
                          Text('Tap to add image', style: TextStyle(color: cs.onSurfaceVariant)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Name
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Product Name'),
              validator: (v) => v == null || v.trim().isEmpty ? 'Name is required' : null,
            ),
            const SizedBox(height: 12),

            // Category
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _categoryCtrl.text),
              optionsBuilder: (textEditingValue) {
                if (textEditingValue.text.isEmpty) return _categories;
                return _categories.where((c) =>
                    c.toLowerCase().contains(textEditingValue.text.toLowerCase()));
              },
              onSelected: (v) => _categoryCtrl.text = v,
              fieldViewBuilder: (ctx, ctrl, focus, onSubmit) {
                ctrl.text = _categoryCtrl.text;
                ctrl.addListener(() => _categoryCtrl.text = ctrl.text);
                return TextField(
                  controller: ctrl,
                  focusNode: focus,
                  decoration: const InputDecoration(labelText: 'Category'),
                );
              },
            ),
            const SizedBox(height: 12),

            // Base unit
            DropdownButtonFormField<String>(
              value: _baseUnit,
              decoration: const InputDecoration(labelText: 'Base Unit'),
              items: ['piece', 'unit', 'kg', 'gram', 'lb', 'oz', 'litre', 'ml',
                      'gallon', 'meter', 'foot', 'inch', 'yard']
                  .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                  .toList(),
              onChanged: isEdit ? null : (v) => setState(() => _baseUnit = v ?? 'piece'),
            ),
            const SizedBox(height: 12),

            // Low stock threshold
            TextFormField(
              controller: _thresholdCtrl,
              decoration: InputDecoration(labelText: 'Low Stock Threshold ($_baseUnit)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 24),

            // Units section
            if (isEdit) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Units', style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold, color: cs.onSurface)),
                  TextButton.icon(
                    onPressed: _showAddUnitDialog,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Unit'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._units.map((u) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(u.unitName),
                  subtitle: Text('1 ${u.unitName} = ${u.conversionToBase} $_baseUnit'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (u.isDefaultPurchase)
                        Chip(label: const Text('Purchase', style: TextStyle(fontSize: 10)),
                          visualDensity: VisualDensity.compact),
                      if (u.isDefaultSale)
                        Chip(label: const Text('Sale', style: TextStyle(fontSize: 10)),
                          visualDensity: VisualDensity.compact),
                      if (u.unitName != _baseUnit)
                        IconButton(
                          icon: Icon(Icons.delete_outline, size: 20, color: cs.error),
                          onPressed: () async {
                            await ref.read(productRepositoryProvider).deleteUnit(u.id);
                            _units = await ref.read(productRepositoryProvider)
                                .getUnitsForProduct(widget.productId!);
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                ),
              )),
              const SizedBox(height: 16),
            ],

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(isEdit ? 'Save Changes' : 'Create Product',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
