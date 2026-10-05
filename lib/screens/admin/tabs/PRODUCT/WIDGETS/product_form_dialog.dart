// lib/screens/admin/tabs/PRODUCT/WIDGETS/product_form_dialog.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:retail_pos/models/category.dart';
import 'package:retail_pos/models/supplier.dart';

// Theme
import '../../../../../theme/app_colors.dart';
import '../../../../../theme/app_typography.dart';
import '../../../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../../../models/product.dart';
import '../../../../../models/product_variant.dart';
import '../../../../../providers/product_provider.dart';
import '../../../../../providers/category_provider.dart';
import '../../../../../providers/supplier_provider.dart';
import '../../../../../services/product_service.dart';

// ─── ⚡ Scanner Service (PLACEHOLDER – replace with your actual scanner) ───
class BarcodeScanner {
  static Future<String?> scan() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return '4801234567890';
  }
}
// ────────────────────────────────────────────────────────────────────────────

class ProductFormDialog extends StatefulWidget {
  final Product? product;
  final VoidCallback onSave;

  const ProductFormDialog({super.key, this.product, required this.onSave});

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();

  // ─── Controllers ──────────────────────────────────────────────────
  late TextEditingController _nameController;
  late TextEditingController _barcodeController;
  late TextEditingController _priceController;
  late TextEditingController _stockController;
  late TextEditingController _reorderLevelController;
  late String _unitType;
  final List<String> _unitTypes = [
    'pcs', 'kg', 'g', 'pack', 'box', 'bottle', 'meter', 'sack', 'mL', 'L',
  ];

  // ─── Category & Supplier ─────────────────────────────────────────
  String? _selectedCategoryId;
  String? _selectedSupplierId;

  // ─── Image ──────────────────────────────────────────────────────
  Uint8List? _selectedFileBytes;
  String? _selectedFileName;
  String? _existingImageUrl;
  String? _urlInput;
  String _imageSource = 'none';
  bool _isUploading = false;

  // ─── Variants ──────────────────────────────────────────────────
  List<ProductVariant> _variants = [];
  bool _hasVariants = false;
  bool _showArchivedVariants = false;

  // ─── Total stock ──────────────────────────────────────────────
  int _totalStock = 0;

  bool get _isEditingExisting =>
      widget.product != null && widget.product!.id.isNotEmpty;

  List<ProductVariant> _deduplicateVariants(List<ProductVariant> variants) {
    final unique = <ProductVariant>[];
    final seenIds = <String>{};
    for (final v in variants) {
      if (seenIds.add(v.id)) {
        unique.add(v);
      }
    }
    return unique;
  }

  void _updateTotalStock() {
    final baseStock = int.tryParse(_stockController.text) ?? 0;
    final variantSum = _variants
        .where((v) => !v.isArchived)
        .fold(0, (sum, v) => sum + v.stock);
    setState(() {
      _totalStock = baseStock + variantSum;
    });
  }

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _nameController = TextEditingController(text: p?.name ?? '');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');
    _priceController = TextEditingController(text: p?.price.toString() ?? '');
    _stockController = TextEditingController(text: p?.stock.toString() ?? '');
    _reorderLevelController = TextEditingController(
      text: p?.reorderLevel.toString() ?? '5',
    );
    _unitType = p?.unitType ?? 'pcs';
    _selectedSupplierId = p?.supplierId;
    _existingImageUrl = p?.imageUrl;
    if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) {
      _imageSource = 'existing';
    }
    _variants =
        p?.variants
            .map(
              (v) => ProductVariant(
                id: v.id,
                productId: v.productId,
                variantName: v.variantName,
                price: v.price,
                stock: v.stock,
                unitType: v.unitType,
                barcode: v.barcode,
                sku: v.sku,
                reorderLevel: v.reorderLevel,
                isDefault: v.isDefault,
                isArchived: v.isArchived,
                imageUrl: v.imageUrl,
                createdAt: v.createdAt,
                updatedAt: v.updatedAt,
              ),
            )
            .toList() ??
        [];
    _variants = _deduplicateVariants(_variants);
    _hasVariants = _variants.isNotEmpty;
    _updateTotalStock();

    _stockController.addListener(_updateTotalStock);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final catProvider = Provider.of<CategoryProvider>(
          context,
          listen: false,
        );
        if (catProvider.categories.isEmpty && !catProvider.isLoading) {
          catProvider.loadCategories().then((_) {
            _setCategoryIdFromProduct();
          });
        } else {
          _setCategoryIdFromProduct();
        }
        final supProvider = Provider.of<SupplierProvider>(
          context,
          listen: false,
        );
        if (supProvider.suppliers.isEmpty && !supProvider.isLoading) {
          supProvider.loadSuppliers();
        }
      }
    });
  }

  void _setCategoryIdFromProduct() {
    final p = widget.product;
    if (p?.category != null && p!.category!.isNotEmpty) {
      final catProvider = Provider.of<CategoryProvider>(context, listen: false);
      final matching = catProvider.categories.firstWhere(
        (cat) => cat.name == p.category,
        orElse: () => catProvider.categories.first,
      );
      setState(() {
        _selectedCategoryId = matching.id;
      });
    }
  }

  @override
  void dispose() {
    _stockController.removeListener(_updateTotalStock);
    _nameController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _reorderLevelController.dispose();
    super.dispose();
  }

  // ─── 📷 Image Handling ─────────────────────────────────────────────
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result != null && result.files.single.bytes != null) {
        final file = result.files.single;
        if (mounted) {
          setState(() {
            _selectedFileBytes = file.bytes;
            _selectedFileName = file.name;
            _existingImageUrl = null;
            _urlInput = null;
            _imageSource = 'file';
          });
        }
      }
    } catch (e) {
      debugPrint('File pick error: $e');
      if (mounted) {
        _showSnackbar('Failed to pick image. Try again.');
      }
    }
  }

  void _setUrl(String url) {
    setState(() {
      _urlInput = url.trim();
      _selectedFileBytes = null;
      _selectedFileName = null;
      _existingImageUrl = null;
      _imageSource = 'url';
    });
  }

  void _removeImage() {
    setState(() {
      _selectedFileBytes = null;
      _selectedFileName = null;
      _existingImageUrl = null;
      _urlInput = null;
      _imageSource = 'none';
    });
  }

  // ─── 📦 Variant Dialogs with Image ──────────────────────────────
  void _showVariantForm([ProductVariant? variant]) {
    final isEditing = variant != null;
    final nameController = TextEditingController(
      text: variant?.variantName ?? '',
    );
    final priceController = TextEditingController(
      text: variant?.price.toString() ?? '',
    );
    final stockController = TextEditingController(
      text: variant?.stock.toString() ?? '',
    );
    final barcodeController = TextEditingController(
      text: variant?.barcode ?? '',
    );
    final skuController = TextEditingController(text: variant?.sku ?? '');
    final reorderController = TextEditingController(
      text: variant?.reorderLevel.toString() ?? '5',
    );
    String selectedUnit = variant?.unitType ?? 'pcs';
    bool isDefault = variant?.isDefault ?? false;

    String? variantImageUrl = variant?.imageUrl;
    Uint8List? selectedVariantImageBytes;
    String? selectedVariantImageName;
    String? variantImageUrlInput;
    String variantImageSource = variantImageUrl != null ? 'existing' : 'none';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          Widget? imageWidget;
          if (variantImageSource == 'file' &&
              selectedVariantImageBytes != null) {
            imageWidget = Image.memory(
              selectedVariantImageBytes!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildVariantPlaceholder(),
            );
          } else if (variantImageSource == 'url' &&
              variantImageUrlInput != null &&
              variantImageUrlInput!.isNotEmpty) {
            imageWidget = Image.network(
              variantImageUrlInput!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildVariantPlaceholder(),
            );
          } else if (variantImageSource == 'existing' &&
              variantImageUrl != null) {
            imageWidget = Image.network(
              variantImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildVariantPlaceholder(),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
            ),
            elevation: AppDimensions.elevationHigh,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Icon(
                    isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
                    color: AppColors.primary,
                    size: AppDimensions.iconSmall,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isEditing ? 'Edit Variant' : 'Add Variant',
                  style: AppTypography.headingMedium.copyWith(fontSize: 16),
                ),
              ],
            ),
            content: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildVariantImageSection(
                      imageWidget,
                      onPickFile: () async {
                        try {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                            withData: true,
                          );
                          if (result != null &&
                              result.files.single.bytes != null) {
                            final file = result.files.single;
                            setState(() {
                              selectedVariantImageBytes = file.bytes;
                              selectedVariantImageName = file.name;
                              variantImageUrl = null;
                              variantImageUrlInput = null;
                              variantImageSource = 'file';
                            });
                          }
                        } catch (e) {
                          debugPrint('Variant image pick error: $e');
                        }
                      },
                      onPasteUrl: () {
                        final controller = TextEditingController(
                          text: variantImageUrlInput ?? '',
                        );
                        showDialog(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Paste Image URL'),
                            content: TextField(
                              controller: controller,
                              decoration: const InputDecoration(
                                hintText: 'https://example.com/image.jpg',
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel'),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  final url = controller.text.trim();
                                  if (url.isNotEmpty &&
                                      Uri.tryParse(url)?.hasAbsolutePath ==
                                          true) {
                                    setState(() {
                                      variantImageUrlInput = url;
                                      selectedVariantImageBytes = null;
                                      selectedVariantImageName = null;
                                      variantImageUrl = null;
                                      variantImageSource = 'url';
                                    });
                                    Navigator.pop(context);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Invalid URL'),
                                      ),
                                    );
                                  }
                                },
                                child: const Text('Apply'),
                              ),
                            ],
                          ),
                        );
                      },
                      onRemove: () {
                        setState(() {
                          selectedVariantImageBytes = null;
                          selectedVariantImageName = null;
                          variantImageUrlInput = null;
                          variantImageUrl = null;
                          variantImageSource = 'none';
                        });
                      },
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    TextFormField(
                      controller: nameController,
                      decoration: _variantInputDecoration(
                        'Variant Name (e.g., 500g, Red, 1kg Sack)',
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: priceController,
                            decoration: _variantInputDecoration(
                              'Price (₱)',
                              prefix: '₱ ',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: TextFormField(
                            controller: stockController,
                            decoration: _variantInputDecoration('Stock'),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedUnit,
                            decoration: _variantInputDecoration('Unit'),
                            items: _unitTypes.map((u) {
                              return DropdownMenuItem(
                                value: u,
                                child: Text(u.toUpperCase()),
                              );
                            }).toList(),
                            onChanged: (val) => selectedUnit = val!,
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: barcodeController,
                            decoration: _variantInputDecoration(
                              'Barcode / QR',
                            ).copyWith(
                              suffixIcon: IconButton(
                                icon: const Icon(PhosphorIcons.barcode, size: 16),
                                onPressed: () => _scanBarcodeForController(
                                  barcodeController,
                                ),
                                tooltip: 'Scan barcode/QR',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: skuController,
                            decoration: _variantInputDecoration(
                              'SKU (optional)',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        Expanded(
                          child: TextFormField(
                            controller: reorderController,
                            decoration: _variantInputDecoration(
                              'Reorder Alert',
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      children: [
                        Checkbox(
                          value: isDefault,
                          onChanged: (val) => isDefault = val!,
                          activeColor: AppColors.primary,
                        ),
                        Text(
                          'Default variant',
                          style: AppTypography.bodyMedium,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                ),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final name = nameController.text.trim();
                  final price = double.tryParse(priceController.text.trim());
                  final stock = int.tryParse(stockController.text.trim());
                  final reorder =
                      int.tryParse(reorderController.text.trim()) ?? 5;
                  if (name.isEmpty || price == null || stock == null) {
                    _showSnackbar('Please fill all required fields');
                    return;
                  }

                  String? finalVariantImageUrl;
                  Uint8List? imageBytesToUpload;
                  String? imageNameToUpload;
                  if (variantImageSource == 'file' &&
                      selectedVariantImageBytes != null) {
                    imageBytesToUpload = selectedVariantImageBytes;
                    imageNameToUpload = selectedVariantImageName;
                    finalVariantImageUrl = null;
                  } else if (variantImageSource == 'url' &&
                      variantImageUrlInput != null) {
                    finalVariantImageUrl = variantImageUrlInput;
                  } else if (variantImageSource == 'existing' &&
                      variantImageUrl != null) {
                    finalVariantImageUrl = variantImageUrl;
                  }

                  final newVariant = ProductVariant(
                    id: variant?.id ?? '',
                    productId: widget.product?.id ?? '',
                    variantName: name,
                    price: price,
                    stock: stock,
                    unitType: selectedUnit,
                    barcode: barcodeController.text.trim().isNotEmpty
                        ? barcodeController.text.trim()
                        : null,
                    sku: skuController.text.trim().isNotEmpty
                        ? skuController.text.trim()
                        : null,
                    reorderLevel: reorder,
                    isDefault: isDefault,
                    isArchived: variant?.isArchived ?? false,
                    imageUrl: finalVariantImageUrl,
                    createdAt: variant?.createdAt ?? DateTime.now(),
                    updatedAt: DateTime.now(),
                  );

                  if (_isEditingExisting) {
                    try {
                      final provider = Provider.of<ProductProvider>(
                        context,
                        listen: false,
                      );
                      if (isEditing) {
                        await provider.updateVariant(
                          newVariant,
                          imageBytes: imageBytesToUpload,
                          imageName: imageNameToUpload,
                        );
                        final idx = _variants.indexWhere(
                          (v) => v.id == variant.id,
                        );
                        if (idx != -1) {
                          final updatedProduct = provider.products.firstWhere(
                            (p) => p.id == widget.product!.id,
                          );
                          setState(() {
                            _variants = _deduplicateVariants(updatedProduct.variants);
                            _hasVariants = _variants.isNotEmpty;
                            _updateTotalStock();
                          });
                        }
                      } else {
                        final created = await provider.addVariant(
                          newVariant,
                          imageBytes: imageBytesToUpload,
                          imageName: imageNameToUpload,
                        );
                        setState(() {
                          _variants = _deduplicateVariants([..._variants, created]);
                          _hasVariants = _variants.isNotEmpty;
                          _updateTotalStock();
                        });
                      }
                      Navigator.pop(context);
                    } catch (e) {
                      _showSnackbar('Error saving variant: $e');
                    }
                  } else {
                    if (imageBytesToUpload != null) {
                      _showSnackbar(
                        'Image will be uploaded after product creation. Please edit the variant later to add the image.',
                      );
                      final variantWithoutImage = newVariant.copyWith(
                        imageUrl: null,
                      );
                      setState(() {
                        if (isEditing) {
                          final idx = _variants.indexWhere(
                            (v) => v.id == variant.id,
                          );
                          if (idx != -1) _variants[idx] = variantWithoutImage;
                        } else {
                          _variants.add(variantWithoutImage);
                        }
                        _variants = _deduplicateVariants(_variants);
                        _hasVariants = _variants.isNotEmpty;
                        _updateTotalStock();
                      });
                    } else {
                      setState(() {
                        if (isEditing) {
                          final idx = _variants.indexWhere(
                            (v) => v.id == variant.id,
                          );
                          if (idx != -1) _variants[idx] = newVariant;
                        } else {
                          _variants.add(newVariant);
                        }
                        _variants = _deduplicateVariants(_variants);
                        _hasVariants = _variants.isNotEmpty;
                        _updateTotalStock();
                      });
                    }
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                ),
                child: Text(isEditing ? 'Update' : 'Add'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _scanBarcodeForController(TextEditingController controller) async {
    try {
      final result = await BarcodeScanner.scan();
      if (result != null && result.isNotEmpty && mounted) {
        controller.text = result;
      }
    } catch (e) {
      debugPrint('Scanner error: $e');
      if (mounted) {
        _showSnackbar('Scan failed: $e');
      }
    }
  }

  Widget _buildVariantImageSection(
    Widget? imageWidget, {
    required VoidCallback onPickFile,
    required VoidCallback onPasteUrl,
    required VoidCallback onRemove,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Variant Image (optional)',
          style: AppTypography.caption.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 60,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            border: Border.all(color: AppColors.border),
          ),
          child: imageWidget ?? _buildVariantPlaceholder(),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPickFile,
                icon: const Icon(PhosphorIcons.folderOpen, size: 12),
                label: const Text('File', style: TextStyle(fontSize: 10)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusSmall,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onPasteUrl,
                icon: const Icon(PhosphorIcons.link, size: 12),
                label: const Text('URL', style: TextStyle(fontSize: 10)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusSmall,
                    ),
                  ),
                ),
              ),
            ),
            if (imageWidget != null)
              IconButton(
                icon: const Icon(PhosphorIcons.x, size: 12),
                onPressed: onRemove,
                color: AppColors.error,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildVariantPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(PhosphorIcons.image, size: 20, color: AppColors.textMuted),
          const SizedBox(height: 2),
          Text(
            'No image',
            style: AppTypography.caption.copyWith(
              fontSize: 9,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _variantInputDecoration(String label, {String? prefix}) {
    return InputDecoration(
      labelText: label,
      prefixText: prefix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: AppColors.surfaceVariant,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
        fontSize: 12,
      ),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    );
  }

  Future<void> _toggleVariantArchive(ProductVariant variant) async {
    try {
      final provider = Provider.of<ProductProvider>(context, listen: false);
      if (variant.isArchived) {
        await provider.unarchiveVariant(variant.id);
      } else {
        await provider.archiveVariant(variant.id);
      }
      final updatedProduct = provider.products.firstWhere(
        (p) => p.id == widget.product!.id,
      );
      setState(() {
        _variants = _deduplicateVariants(updatedProduct.variants);
        _hasVariants = _variants.isNotEmpty;
        _updateTotalStock();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            variant.isArchived ? 'Variant unarchived' : 'Variant archived',
          ),
          backgroundColor: AppColors.success,
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (e) {
      _showSnackbar('Error: $e');
    }
  }

  void _deleteVariant(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.trash, color: AppColors.error),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Delete Variant',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
            ),
          ],
        ),
        content: const Text('Are you sure you want to delete this variant?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      if (_isEditingExisting) {
        try {
          final provider = Provider.of<ProductProvider>(context, listen: false);
          final variant = _variants.firstWhere((v) => v.id == id);
          await provider.deleteVariant(id, variant.productId);
          setState(() {
            _variants.removeWhere((v) => v.id == id);
            _variants = _deduplicateVariants(_variants);
            _hasVariants = _variants.isNotEmpty;
            _updateTotalStock();
          });
        } catch (e) {
          _showSnackbar('Error deleting variant: $e');
        }
      } else {
        setState(() {
          _variants.removeWhere((v) => v.id == id);
          _variants = _deduplicateVariants(_variants);
          _hasVariants = _variants.isNotEmpty;
          _updateTotalStock();
        });
      }
    }
  }

  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;
    if (mounted) setState(() => _isUploading = true);

    final catProvider = Provider.of<CategoryProvider>(context, listen: false);
    final selectedCategory = catProvider.categories.firstWhere(
      (cat) => cat.id == _selectedCategoryId,
      orElse: () => catProvider.categories.first,
    );

    final hasVariants = _variants.isNotEmpty;

    final product = Product(
      id: widget.product?.id ?? '',
      name: _nameController.text,
      barcode: _barcodeController.text.isNotEmpty
          ? _barcodeController.text
          : null,
      price: double.parse(_priceController.text),
      stock: int.parse(_stockController.text),
      unitType: _unitType,
      reorderLevel: int.parse(_reorderLevelController.text),
      category: selectedCategory.name,
      imageUrl: _existingImageUrl,
      supplierId: _selectedSupplierId,
      hasVariants: hasVariants,
      variants: _isEditingExisting ? [] : _deduplicateVariants(_variants),
      createdAt: widget.product?.createdAt ?? DateTime.now(),
      updatedAt: DateTime.now(),
    );

    try {
      String? finalImageUrl;

      if (_imageSource == 'file' &&
          _selectedFileBytes != null &&
          _selectedFileName != null) {
        final productService = ProductService();
        try {
          final uploadedUrl = await productService.uploadImage(
            bytes: _selectedFileBytes!,
            filename: _selectedFileName!,
            productId: product.id.isNotEmpty ? product.id : 'temp',
          );
          finalImageUrl = uploadedUrl;
        } catch (e) {
          _showSnackbar('Image upload failed: $e');
        }
      } else if (_imageSource == 'url' &&
          _urlInput != null &&
          _urlInput!.isNotEmpty) {
        finalImageUrl = _urlInput;
      } else if (_imageSource == 'existing') {
        finalImageUrl = _existingImageUrl;
      }

      final updatedProduct = Product(
        id: product.id,
        name: product.name,
        barcode: product.barcode,
        price: product.price,
        stock: product.stock,
        unitType: product.unitType,
        reorderLevel: product.reorderLevel,
        category: product.category,
        imageUrl: finalImageUrl,
        supplierId: product.supplierId,
        hasVariants: product.hasVariants,
        variants: product.variants,
        createdAt: product.createdAt,
        updatedAt: product.updatedAt,
      );

      final provider = Provider.of<ProductProvider>(context, listen: false);

      if (_isEditingExisting) {
        await provider.updateProduct(updatedProduct, recordMovement: true);
      } else {
        await provider.addProduct(updatedProduct);
      }

      if (mounted) {
        setState(() => _isUploading = false);
        Navigator.pop(context);
        widget.onSave();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploading = false);
        _showSnackbar('Error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    Widget? imageWidget;
    if (_imageSource == 'file' && _selectedFileBytes != null) {
      imageWidget = Image.memory(
        _selectedFileBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    } else if (_imageSource == 'url' &&
        _urlInput != null &&
        _urlInput!.isNotEmpty) {
      imageWidget = Image.network(
        _urlInput!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    } else if (_imageSource == 'existing' && _existingImageUrl != null) {
      imageWidget = Image.network(
        _existingImageUrl!,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _buildPlaceholder(),
      );
    }

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      actionsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
      ),
      elevation: AppDimensions.elevationHigh,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
            ),
            child: Icon(
              isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
              color: AppColors.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Text(
            isEditing ? 'Edit Product' : 'Add Product',
            style: AppTypography.headingMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520, // slightly narrower
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildImageSection(imageWidget),
                const SizedBox(height: AppDimensions.sm),

                _buildSectionTitle('Basic Information'),
                const SizedBox(height: AppDimensions.xs),
                _buildTextField(
                  controller: _nameController,
                  label: 'Product Name',
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: AppDimensions.sm),
                _buildTextField(
                  controller: _barcodeController,
                  label: 'Barcode / QR',
                  hint: 'Optional – scan or type',
                  suffixIcon: IconButton(
                    icon: const Icon(PhosphorIcons.barcode, size: 18),
                    onPressed: () => _scanBarcodeForController(_barcodeController),
                    tooltip: 'Scan barcode/QR',
                  ),
                ),
                const SizedBox(height: AppDimensions.sm),

                _buildSectionTitle('Pricing & Unit'),
                const SizedBox(height: AppDimensions.xs),
                _buildPriceAndStockFields(),
                const SizedBox(height: AppDimensions.sm),

                _buildSectionTitle('Classification'),
                const SizedBox(height: AppDimensions.xs),
                Consumer<CategoryProvider>(
                  builder: (context, catProvider, child) {
                    if (catProvider.isLoading &&
                        catProvider.categories.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final uniqueCategories = <Category>[];
                    final seenIds = <String>{};
                    for (var cat in catProvider.categories) {
                      if (seenIds.add(cat.id)) {
                        uniqueCategories.add(cat);
                      }
                    }

                    uniqueCategories.sort((a, b) {
                      if (a.isArchived == b.isArchived) {
                        return a.name.compareTo(b.name);
                      }
                      return a.isArchived ? 1 : -1;
                    });

                    final validSelectedId = uniqueCategories.any(
                      (cat) => cat.id == _selectedCategoryId,
                    ) ? _selectedCategoryId : null;

                    if (_selectedCategoryId != validSelectedId) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() {
                            _selectedCategoryId = validSelectedId;
                          });
                        }
                      });
                    }

                    return DropdownButtonFormField<String>(
                      initialValue: validSelectedId,
                      decoration: _inputDecoration('Category'),
                      items: uniqueCategories.map((cat) {
                        String displayName = cat.name;
                        if (cat.isArchived) {
                          displayName += ' (Archived)';
                        }
                        return DropdownMenuItem<String>(
                          value: cat.id,
                          child: Text(displayName),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedCategoryId = value),
                      validator: (v) =>
                          v == null ? 'Please select a category' : null,
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.sm),
                Consumer<SupplierProvider>(
                  builder: (context, supProvider, child) {
                    if (supProvider.isLoading &&
                        supProvider.suppliers.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final uniqueSuppliers = <Supplier>[];
                    final seenIds = <String>{};
                    for (var sup in supProvider.suppliers) {
                      if (seenIds.add(sup.id)) {
                        uniqueSuppliers.add(sup);
                      }
                    }

                    uniqueSuppliers.sort((a, b) {
                      if (a.isArchived == b.isArchived) {
                        return a.name.compareTo(b.name);
                      }
                      return a.isArchived ? 1 : -1;
                    });

                    final validSelectedId = uniqueSuppliers.any(
                      (sup) => sup.id == _selectedSupplierId,
                    ) ? _selectedSupplierId : null;

                    if (_selectedSupplierId != validSelectedId) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() {
                            _selectedSupplierId = validSelectedId;
                          });
                        }
                      });
                    }

                    return DropdownButtonFormField<String>(
                      initialValue: validSelectedId,
                      decoration: _inputDecoration('Supplier', hint: 'Optional'),
                      items: uniqueSuppliers.map((sup) {
                        String displayName = sup.name;
                        if (sup.isArchived) {
                          displayName += ' (Archived)';
                        }
                        return DropdownMenuItem<String>(
                          value: sup.id,
                          child: Text(displayName),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedSupplierId = value),
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.sm),

                _buildVariantsSection(),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isUploading ? null : _submitForm,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            ),
            textStyle: AppTypography.buttonText,
          ),
          child: _isUploading
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(isEditing ? 'Update Product' : 'Create Product'),
        ),
      ],
    );
  }

  // ─── Variants Section ──────────────────────────────────────────────
  Widget _buildVariantsSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppDimensions.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIcons.cube, color: AppColors.primary, size: 18),
              const SizedBox(width: AppDimensions.xs),
              Text(
                'Variants',
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              if (_variants.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.xs,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                  ),
                  child: Text(
                    '${_variants.length}',
                    style: AppTypography.labelSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                  ),
                ),
              Row(
                children: [
                  const SizedBox(width: AppDimensions.xs),
                  Text(
                    'Show Archived',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  Switch(
                    value: _showArchivedVariants,
                    onChanged: (value) {
                      setState(() => _showArchivedVariants = value);
                    },
                    activeThumbColor: AppColors.primary,
                    materialTapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xxs),
          Text(
            'Add different versions of this product (size, flavor, color, etc.)',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: AppDimensions.sm),
          if (_variants.isNotEmpty)
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
                side: BorderSide(color: AppColors.border),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _filteredVariants.length,
                separatorBuilder: (_, _) => const Divider(
                  height: 1,
                  color: AppColors.border,
                ),
                itemBuilder: (context, index) {
                  final v = _filteredVariants[index];
                  final isArchived = v.isArchived;
                  final hasImage =
                      v.imageUrl != null && v.imageUrl!.isNotEmpty;
                  return ListTile(
                    dense: true,
                    leading: hasImage
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Image.network(
                              v.imageUrl!,
                              width: 32,
                              height: 32,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                PhosphorIcons.cube,
                                color: isArchived
                                    ? Colors.grey.shade500
                                    : AppColors.primary,
                                size: 16,
                              ),
                            ),
                          )
                        : Icon(
                            PhosphorIcons.cube,
                            color: isArchived
                                ? Colors.grey.shade500
                                : AppColors.primary,
                            size: 16,
                          ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            v.variantName,
                            style: AppTypography.bodyMedium
                                .copyWith(
                                  fontWeight: FontWeight.w500,
                                  decoration: isArchived
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isArchived
                                      ? Colors.grey.shade600
                                      : AppColors.textPrimary,
                                  fontSize: 12,
                                ),
                          ),
                        ),
                        if (isArchived)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.radiusSmall,
                              ),
                            ),
                            child: Text(
                              'Archived',
                              style: AppTypography.labelSmall
                                  .copyWith(
                                    color: Colors.grey.shade700,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 9,
                                  ),
                            ),
                          ),
                      ],
                    ),
                    subtitle: Text(
                      '₱${v.price.toStringAsFixed(2)}  |  Stock: ${v.stock}  |  Unit: ${v.unitType.toUpperCase()}',
                      style: AppTypography.bodySmall.copyWith(
                        color: isArchived
                            ? Colors.grey.shade500
                            : AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            isArchived
                                ? PhosphorIcons.archive
                                : PhosphorIcons.archive,
                            color: isArchived
                                ? AppColors.success
                                : AppColors.textSecondary,
                            size: 16,
                          ),
                          onPressed: () => _toggleVariantArchive(v),
                          tooltip: isArchived
                              ? 'Unarchive'
                              : 'Archive',
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        ),
                        IconButton(
                          icon: Icon(
                            PhosphorIcons.pencil,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          onPressed: () => _showVariantForm(v),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        ),
                        IconButton(
                          icon: Icon(
                            PhosphorIcons.trash,
                            size: 16,
                            color: AppColors.error,
                          ),
                          onPressed: () => _deleteVariant(v.id),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          const SizedBox(height: AppDimensions.xs),
          ElevatedButton.icon(
            onPressed: () => _showVariantForm(),
            icon: const Icon(PhosphorIcons.plus, size: 14),
            label: const Text('Add Variant'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              side: BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  AppDimensions.radiusMedium,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              textStyle: AppTypography.buttonText.copyWith(fontSize: 12),
            ),
          ),
          if (_variants.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.sm,
                vertical: AppDimensions.xs,
              ),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(
                  AppDimensions.radiusSmall,
                ),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIcons.info,
                    color: AppColors.warning,
                    size: 14,
                  ),
                  const SizedBox(width: AppDimensions.xs),
                  Expanded(
                    child: Text(
                      'Product price and stock are independent of variants.',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<ProductVariant> get _filteredVariants {
    if (_showArchivedVariants) {
      return _variants;
    } else {
      return _variants.where((v) => !v.isArchived).toList();
    }
  }

  Widget _buildPriceAndStockFields() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _buildTextField(
                controller: _priceController,
                label: 'Product Price (₱)',
                prefix: '₱ ',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) {
                  if (v!.isEmpty) return 'Required';
                  if (double.tryParse(v) == null) return 'Invalid number';
                  return null;
                },
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _unitType,
                decoration: _inputDecoration('Unit'),
                items: _unitTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.toUpperCase(), style: const TextStyle(fontSize: 12)),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _unitType = value!),
                validator: (v) => v == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _stockController,
                label: 'Base Stock',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v!.isEmpty) return 'Required';
                  if (int.tryParse(v) == null) return 'Enter a valid integer';
                  return null;
                },
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Stock',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$_totalStock',
                      style: AppTypography.headingMedium.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _reorderLevelController,
                label: 'Reorder Alert',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v!.isEmpty) return 'Required';
                  if (int.tryParse(v) == null) return 'Enter a valid integer';
                  return null;
                },
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Variants',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${_variants.where((v) => !v.isArchived).length} active',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.xs),
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                PhosphorIcons.info,
                color: AppColors.info,
                size: 14,
              ),
              const SizedBox(width: AppDimensions.xs),
              Expanded(
                child: Text(
                  'Base stock is separate from variant stocks. Total stock is the sum of base + all active variant stocks.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImageSection(Widget? imageWidget) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Image',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: AppDimensions.xs),
        Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border.all(color: AppColors.border),
          ),
          child: imageWidget ?? _buildPlaceholder(),
        ),
        const SizedBox(height: AppDimensions.xs),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(
                  PhosphorIcons.folderOpen,
                  size: 14,
                ),
                label: Text(
                  'Browse File',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showUrlDialog(),
                icon: const Icon(
                  PhosphorIcons.link,
                  size: 14,
                ),
                label: Text(
                  'Paste URL',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                ),
              ),
            ),
            if (imageWidget != null)
              IconButton(
                icon: const Icon(
                  PhosphorIcons.x,
                  size: 14,
                ),
                onPressed: _removeImage,
                color: AppColors.error,
                tooltip: 'Remove image',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(PhosphorIcons.image, size: 32, color: AppColors.textMuted),
          const SizedBox(height: 2),
          Text(
            'No image selected',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
          ),
        ],
      ),
    );
  }

  void _showUrlDialog() {
    final controller = TextEditingController(text: _urlInput ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusXLarge),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
              ),
              child: const Icon(PhosphorIcons.link, color: AppColors.primary, size: 18),
            ),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Paste Image URL',
              style: AppTypography.headingMedium.copyWith(fontSize: 16),
            ),
          ],
        ),
        content: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'https://example.com/image.jpg',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              borderSide: BorderSide.none,
            ),
            filled: true,
            fillColor: AppColors.surfaceVariant,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.textSecondary),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final url = controller.text.trim();
              if (url.isNotEmpty &&
                  Uri.tryParse(url)?.hasAbsolutePath == true) {
                _setUrl(url);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid URL'), backgroundColor: AppColors.error),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.labelLarge.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.2,
        fontSize: 13,
      ),
    );
  }

  InputDecoration _inputDecoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
        borderSide: BorderSide.none,
      ),
      filled: true,
      fillColor: AppColors.surfaceVariant,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
        fontSize: 12,
      ),
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? prefix,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    Widget? suffixIcon,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: AppColors.surfaceVariant,
        labelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.textMuted,
          fontSize: 12,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      ),
      validator: validator,
      style: AppTypography.bodyMedium.copyWith(fontSize: 13),
    );
  }
}