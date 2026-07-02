import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:file_picker/file_picker.dart';

// Theme
import '../../../theme/app_colors.dart';
import '../../../theme/app_typography.dart';
import '../../../theme/app_dimensions.dart';

// Models & Providers
import '../../../models/product.dart';
import '../../../models/product_variant.dart';
import '../../../providers/product_provider.dart';
import '../../../providers/category_provider.dart';
import '../../../providers/supplier_provider.dart';
import '../../../services/product_service.dart';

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
    'pcs',
    'kg',
    'g',
    'pack',
    'box',
    'bottle',
    'meter',
    'sack',
    'mL',
    'L',
  ];

  // ─── Category & Supplier ─────────────────────────────────────────
  String? _selectedCategoryId;
  String? _selectedSupplierId;

  // ─── Image ──────────────────────────────────────────────────────
  // ✅ Replaced File with bytes + filename for web compatibility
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

  // ─── Helper: are we editing an existing product? ──────────────
  bool get _isEditingExisting => widget.product != null && widget.product!.id.isNotEmpty;

  // ─── Lifecycle ──────────────────────────────────────────────────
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
    _hasVariants = _variants.isNotEmpty;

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
    _nameController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _reorderLevelController.dispose();
    super.dispose();
  }

  // ─── Image Handling ─────────────────────────────────────────────
  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // ✅ important for web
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

  // ─── Variant Dialogs with Image ──────────────────────────────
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

    // Variant image state – using bytes for web
    String? variantImageUrl = variant?.imageUrl;
    Uint8List? selectedVariantImageBytes;
    String? selectedVariantImageName;
    String? variantImageUrlInput;
    String variantImageSource = variantImageUrl != null ? 'existing' : 'none';

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setState) {
          // Determine what to display
          Widget? imageWidget;
          if (variantImageSource == 'file' && selectedVariantImageBytes != null) {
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
          } else if (variantImageSource == 'existing' && variantImageUrl != null) {
            imageWidget = Image.network(
              variantImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildVariantPlaceholder(),
            );
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
            ),
            title: Row(
              children: [
                Icon(
                  isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
                  color: AppColors.primary,
                  size: AppDimensions.iconMedium,
                ),
                const SizedBox(width: AppDimensions.sm),
                Text(
                  isEditing ? 'Edit Variant' : 'Add Variant',
                  style: AppTypography.headingMedium.copyWith(fontSize: 18),
                ),
              ],
            ),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ─── Variant Image (small) ───────────────────────
                    _buildVariantImageSection(
                      imageWidget,
                      onPickFile: () async {
                        try {
                          final result = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                            withData: true, // ✅ web
                          );
                          if (result != null && result.files.single.bytes != null) {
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
                                      Uri.tryParse(url)?.hasAbsolutePath == true) {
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
                                      const SnackBar(content: Text('Invalid URL')),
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
                    // ─── Rest of variant fields ──────────────────────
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
                        const SizedBox(width: AppDimensions.md),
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
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: TextFormField(
                            controller: barcodeController,
                            decoration: _variantInputDecoration(
                              'Barcode (optional)',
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
                            decoration: _variantInputDecoration('SKU (optional)'),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: TextFormField(
                            controller: reorderController,
                            decoration: _variantInputDecoration('Reorder Alert'),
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
                        Text('Default variant', style: AppTypography.bodyMedium),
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
                  final reorder = int.tryParse(reorderController.text.trim()) ?? 5;
                  if (name.isEmpty || price == null || stock == null) {
                    _showSnackbar('Please fill all required fields');
                    return;
                  }

                  // Determine final image source – bytes or URL
                  String? finalVariantImageUrl;
                  Uint8List? imageBytesToUpload;
                  String? imageNameToUpload;
                  if (variantImageSource == 'file' && selectedVariantImageBytes != null) {
                    imageBytesToUpload = selectedVariantImageBytes;
                    imageNameToUpload = selectedVariantImageName;
                    finalVariantImageUrl = null;
                  } else if (variantImageSource == 'url' && variantImageUrlInput != null) {
                    finalVariantImageUrl = variantImageUrlInput;
                  } else if (variantImageSource == 'existing' && variantImageUrl != null) {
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

                  // ─── Handle variant save via provider ──────────────
                  if (_isEditingExisting) {
                    try {
                      final provider = Provider.of<ProductProvider>(
                        context,
                        listen: false,
                      );
                      if (isEditing) {
                        // Pass bytes instead of File
                        await provider.updateVariant(
                          newVariant,
                          imageBytes: imageBytesToUpload,
                          imageName: imageNameToUpload,
                        );
                        // Update local list
                        final idx = _variants.indexWhere((v) => v.id == variant.id);
                        if (idx != -1) {
                          // Refresh from provider to get updated image URL
                          final updatedProduct = provider.products.firstWhere(
                            (p) => p.id == widget.product!.id,
                          );
                          setState(() {
                            _variants = updatedProduct.variants;
                            _hasVariants = _variants.isNotEmpty;
                          });
                        }
                      } else {
                        final created = await provider.addVariant(
                          newVariant,
                          imageBytes: imageBytesToUpload,
                          imageName: imageNameToUpload,
                        );
                        setState(() {
                          _variants.add(created);
                          _hasVariants = _variants.isNotEmpty;
                        });
                      }
                      Navigator.pop(context);
                    } catch (e) {
                      _showSnackbar('Error saving variant: $e');
                    }
                  } else {
                    // ─── New product – keep in local list ──────────────
                    if (imageBytesToUpload != null) {
                      _showSnackbar('Image will be uploaded after product creation. Please edit the variant later to add the image.');
                      // Store variant without image
                      final variantWithoutImage = newVariant.copyWith(imageUrl: null);
                      setState(() {
                        if (isEditing) {
                          final idx = _variants.indexWhere((v) => v.id == variant.id);
                          if (idx != -1) _variants[idx] = variantWithoutImage;
                        } else {
                          _variants.add(variantWithoutImage);
                        }
                        _hasVariants = _variants.isNotEmpty;
                      });
                    } else {
                      setState(() {
                        if (isEditing) {
                          final idx = _variants.indexWhere((v) => v.id == variant.id);
                          if (idx != -1) _variants[idx] = newVariant;
                        } else {
                          _variants.add(newVariant);
                        }
                        _hasVariants = _variants.isNotEmpty;
                      });
                    }
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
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

  // ─── Variant Image Section (now accepts Widget for preview) ──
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
          height: 80,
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
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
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
                    borderRadius: BorderRadius.circular(AppDimensions.radiusSmall),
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
          Icon(PhosphorIcons.image, size: 24, color: AppColors.textMuted),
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
      fillColor: AppColors.borderLight,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
      ),
      isDense: true,
    );
  }

  // ─── Toggle Variant Archive ──────────────────────────────────
  Future<void> _toggleVariantArchive(ProductVariant variant) async {
    try {
      final provider = Provider.of<ProductProvider>(context, listen: false);
      if (variant.isArchived) {
        await provider.unarchiveVariant(variant.id);
      } else {
        await provider.archiveVariant(variant.id);
      }
      // Refresh variants from the provider's product
      final updatedProduct = provider.products.firstWhere(
        (p) => p.id == widget.product!.id,
      );
      setState(() {
        _variants = updatedProduct.variants;
        _hasVariants = _variants.isNotEmpty;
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
        title: const Text('Delete Variant'),
        content: const Text('Are you sure you want to delete this variant?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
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
          final provider = Provider.of<ProductProvider>(
            context,
            listen: false,
          );
          final variant = _variants.firstWhere((v) => v.id == id);
          await provider.deleteVariant(id, variant.productId);
          setState(() {
            _variants.removeWhere((v) => v.id == id);
            _hasVariants = _variants.isNotEmpty;
          });
        } catch (e) {
          _showSnackbar('Error deleting variant: $e');
        }
      } else {
        setState(() {
          _variants.removeWhere((v) => v.id == id);
          _hasVariants = _variants.isNotEmpty;
        });
      }
    }
  }

  // ─── Helpers ─────────────────────────────────────────────────────
  void _showSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  // ─── Submit ──────────────────────────────────────────────────────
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
    barcode: _barcodeController.text.isNotEmpty ? _barcodeController.text : null,
    price: double.parse(_priceController.text),
    stock: int.parse(_stockController.text),
    unitType: _unitType,
    reorderLevel: int.parse(_reorderLevelController.text),
    category: selectedCategory.name,
    imageUrl: _existingImageUrl,
    supplierId: _selectedSupplierId,
    hasVariants: hasVariants,
    variants: _variants,
    createdAt: widget.product?.createdAt ?? DateTime.now(),
    updatedAt: DateTime.now(),
  );

  try {
    String? finalImageUrl;

    if (_imageSource == 'file' && _selectedFileBytes != null && _selectedFileName != null) {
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
        // Continue saving the product without image
      }
    } else if (_imageSource == 'url' && _urlInput != null && _urlInput!.isNotEmpty) {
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
      // ✅ FIX: Set recordMovement: true to record both stock and price changes
      await provider.updateProduct(updatedProduct, recordMovement: true);
      // No need for separate recordPriceChange – handled inside updateProduct
    } else {
      // New product: save all at once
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

  // ─── Build ──────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final isEditing = widget.product != null;

    // Determine what to display for the main product image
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
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
      actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        children: [
          Icon(
            isEditing ? PhosphorIcons.pencil : PhosphorIcons.plus,
            color: AppColors.primary,
            size: 26,
          ),
          const SizedBox(width: 12),
          Text(
            isEditing ? 'Edit Product' : 'Add Product',
            style: AppTypography.headingMedium.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 580,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Image ──────────────────────────────────────────
                _buildImageSection(imageWidget),
                const SizedBox(height: AppDimensions.md),

                // ─── Basic Info ──────────────────────────────────
                _buildSectionTitle('Basic Information'),
                const SizedBox(height: AppDimensions.sm),
                _buildTextField(
                  controller: _nameController,
                  label: 'Product Name',
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: AppDimensions.md),
                _buildTextField(
                  controller: _barcodeController,
                  label: 'Barcode / SKU',
                  hint: 'Optional',
                ),
                const SizedBox(height: AppDimensions.md),

                // ─── Pricing & Unit ──────────────────────────────
                _buildSectionTitle('Pricing & Unit'),
                const SizedBox(height: AppDimensions.sm),
                _buildPriceAndStockFields(),
                const SizedBox(height: AppDimensions.md),

                // ─── Classification ──────────────────────────────
                _buildSectionTitle('Classification'),
                const SizedBox(height: AppDimensions.sm),
                Consumer<CategoryProvider>(
                  builder: (context, catProvider, child) {
                    if (catProvider.isLoading &&
                        catProvider.categories.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedCategoryId,
                      decoration: _inputDecoration('Category'),
                      items: catProvider.categories.map((cat) {
                        return DropdownMenuItem<String>(
                          value: cat.id,
                          child: Text(cat.name),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedCategoryId = value),
                      validator: (v) =>
                          v == null ? 'Please select a category' : null,
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.md),
                Consumer<SupplierProvider>(
                  builder: (context, supProvider, child) {
                    if (supProvider.isLoading &&
                        supProvider.suppliers.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return DropdownButtonFormField<String>(
                      initialValue: _selectedSupplierId,
                      decoration: _inputDecoration(
                        'Supplier',
                        hint: 'Optional',
                      ),
                      items: supProvider.suppliers.map((sup) {
                        return DropdownMenuItem<String>(
                          value: sup.id,
                          child: Text(sup.name),
                        );
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedSupplierId = value),
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.md),

                // ─── Variants ────────────────────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.borderLight.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                    border: Border.all(color: AppColors.border),
                  ),
                  padding: const EdgeInsets.all(AppDimensions.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(PhosphorIcons.cube, color: AppColors.primary),
                          const SizedBox(width: AppDimensions.sm),
                          Text(
                            'Variants',
                            style: AppTypography.labelLarge.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          if (_variants.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppDimensions.sm,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(
                                  AppDimensions.radiusSmall,
                                ),
                              ),
                              child: Text(
                                '${_variants.length}',
                                style: AppTypography.labelSmall.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          // ─── Show Archived Toggle ──────────────────
                          Row(
                            children: [
                              const SizedBox(width: AppDimensions.sm),
                              Text(
                                'Show Archived',
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textSecondary,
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
                      const SizedBox(height: AppDimensions.sm),
                      Text(
                        'Add different versions of this product (size, flavor, color, etc.)',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppDimensions.md),
                      if (_variants.isNotEmpty)
                        Card(
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusSmall,
                            ),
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
                              final hasImage = v.imageUrl != null && v.imageUrl!.isNotEmpty;
                              return ListTile(
                                leading: hasImage
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(4),
                                        child: Image.network(
                                          v.imageUrl!,
                                          width: 36,
                                          height: 36,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Icon(
                                            PhosphorIcons.cube,
                                            color: isArchived
                                                ? Colors.grey.shade500
                                                : AppColors.primary,
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        PhosphorIcons.cube,
                                        color: isArchived
                                            ? Colors.grey.shade500
                                            : AppColors.primary,
                                      ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        v.variantName,
                                        style: AppTypography.bodyMedium.copyWith(
                                          fontWeight: FontWeight.w500,
                                          decoration: isArchived
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: isArchived
                                              ? Colors.grey.shade600
                                              : AppColors.textPrimary,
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
                                          style: AppTypography.labelSmall.copyWith(
                                            color: Colors.grey.shade700,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 10,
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
                                        size: 18,
                                      ),
                                      onPressed: () =>
                                          _toggleVariantArchive(v),
                                      tooltip: isArchived
                                          ? 'Unarchive'
                                          : 'Archive',
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        PhosphorIcons.pencil,
                                        size: 18,
                                        color: AppColors.primary,
                                      ),
                                      onPressed: () => _showVariantForm(v),
                                    ),
                                    IconButton(
                                      icon: Icon(
                                        PhosphorIcons.trash,
                                        size: 18,
                                        color: AppColors.error,
                                      ),
                                      onPressed: () => _deleteVariant(v.id),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      const SizedBox(height: AppDimensions.sm),
                      ElevatedButton.icon(
                        onPressed: () => _showVariantForm(),
                        icon: const Icon(PhosphorIcons.plus, size: 16),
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
                        ),
                      ),
                      if (_variants.isNotEmpty) ...[
                        const SizedBox(height: AppDimensions.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDimensions.md,
                            vertical: AppDimensions.sm,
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
                                size: AppDimensions.iconSmall,
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                child: Text(
                                  'Product price and stock are independent of variants. Variants have their own values.',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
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
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            textStyle: AppTypography.buttonText,
          ),
          child: _isUploading
              ? const SizedBox(
                  height: 20,
                  width: 20,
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

  // ─── Get filtered variants based on showArchived toggle ────
  List<ProductVariant> get _filteredVariants {
    if (_showArchivedVariants) {
      return _variants;
    } else {
      return _variants.where((v) => !v.isArchived).toList();
    }
  }

  // ─── Price & Stock Fields ──────────────────────────────────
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
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _unitType,
                decoration: _inputDecoration('Unit'),
                items: _unitTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type.toUpperCase()),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _unitType = value!),
                validator: (v) => v == null ? 'Required' : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.md),
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _stockController,
                label: 'Product Stock',
                keyboardType: TextInputType.number,
                validator: (v) {
                  if (v!.isEmpty) return 'Required';
                  if (int.tryParse(v) == null) return 'Enter a valid integer';
                  return null;
                },
              ),
            ),
            const SizedBox(width: AppDimensions.md),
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
          ],
        ),
        const SizedBox(height: AppDimensions.sm),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.info.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                PhosphorIcons.info,
                color: AppColors.info,
                size: AppDimensions.iconSmall,
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  'Product price and stock are independent of variants. Each variant has its own values.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Image Section (now accepts Widget for preview) ──────────
  Widget _buildImageSection(Widget? imageWidget) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Image',
          style: AppTypography.labelLarge.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: AppDimensions.sm),
        Container(
          height: 120,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.borderLight,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
            border: Border.all(color: AppColors.border),
          ),
          child: imageWidget ?? _buildPlaceholder(),
        ),
        const SizedBox(height: AppDimensions.sm),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(
                  PhosphorIcons.folderOpen,
                  size: AppDimensions.iconSmall,
                ),
                label: Text(
                  'Browse File',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showUrlDialog(),
                icon: const Icon(
                  PhosphorIcons.link,
                  size: AppDimensions.iconSmall,
                ),
                label: Text(
                  'Paste URL',
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 10),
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
                  size: AppDimensions.iconSmall,
                ),
                onPressed: _removeImage,
                color: AppColors.error,
                tooltip: 'Remove image',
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
          Icon(PhosphorIcons.image, size: 40, color: AppColors.textMuted),
          const SizedBox(height: 4),
          Text(
            'No image selected',
            style: AppTypography.caption.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ─── URL Input Dialog ──────────────────────────────────────────
  void _showUrlDialog() {
    final controller = TextEditingController(text: _urlInput ?? '');
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLarge),
        ),
        title: Row(
          children: [
            const Icon(PhosphorIcons.link, color: AppColors.primary),
            const SizedBox(width: AppDimensions.sm),
            Text(
              'Paste Image URL',
              style: AppTypography.headingMedium.copyWith(fontSize: 18),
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
            fillColor: AppColors.borderLight,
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
                  Uri.tryParse(url)?.hasAbsolutePath == true) {
                _setUrl(url);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a valid URL')),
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

  // ─── Form Helpers ──────────────────────────────────────────────
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.labelLarge.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        letterSpacing: 0.3,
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
      fillColor: AppColors.borderLight,
      labelStyle: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
      ),
      hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textMuted),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    String? prefix,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: prefix,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
          borderSide: BorderSide.none,
        ),
        filled: true,
        fillColor: AppColors.borderLight,
        labelStyle: AppTypography.labelMedium.copyWith(
          color: AppColors.textSecondary,
        ),
        hintStyle: AppTypography.bodyMedium.copyWith(
          color: AppColors.textMuted,
        ),
      ),
      validator: validator,
    );
  }
}