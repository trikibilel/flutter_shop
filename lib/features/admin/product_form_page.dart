/// Product form page for the Computer Shop app.
///
/// Handles both creating new products and editing existing ones.
/// Includes fields for name, brand, category, price, stock, image picker with Cloudinary upload,
/// and five optional specs. Validates required fields and numeric inputs, saves via ProductRepository, and navigates back.
library;

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/services/cloudinary_service.dart';
import '../../core/widgets/app_button.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/repositories/product_repository.dart' show ProductRepositoryInterface;
import '../../data/models/product.dart' show Product, ProductSpecs;

/// Product form page for adding or editing products.
class ProductFormPage extends StatefulWidget {
  /// Creates a [ProductFormPage].
  ///
  /// [productId] is optional — if provided, the page is in edit mode.
  const ProductFormPage({
    super.key,
    this.productId,
  });

  /// The product ID to edit, or null for a new product.
  final String? productId;

  /// Whether this page is in edit mode.
  bool get isEditMode => productId != null;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _categoryController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _cpuController = TextEditingController();
  final _ramController = TextEditingController();
  final _storageController = TextEditingController();
  final _gpuController = TextEditingController();
  final _batteryController = TextEditingController();

  // Image handling
  final ImagePicker _imagePicker = ImagePicker();
  File? _selectedImageFile;
  String? _existingImageUrl;
  bool _isUploadingImage = false;
  String? _imageUploadError;

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.isEditMode) {
      _loadProduct();
    }
    // Initialize Cloudinary service
    _initializeCloudinary();
  }

  Future<void> _initializeCloudinary() async {
    try {
      await CloudinaryService.instance.initialize();
    } catch (e) {
      if (mounted) {
        setState(() {
          _imageUploadError = 'Cloudinary not configured: $e';
        });
      }
    }
  }

  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repository = context.read<ProductRepositoryInterface>();
      // Fetch single product by ID from Firestore (O(1) instead of O(N))
      final product = await repository.getProductByIdFromFirestore(widget.productId!);

      if (!mounted) return;

      if (product == null) {
        setState(() {
          _errorMessage = 'Product not found';
          _isLoading = false;
        });
        // Navigate back after showing error briefly
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              final router = GoRouter.of(context);
              if (router.canPop()) {
                router.pop();
              } else {
                context.go('/admin/products');
              }
            }
          });
        }
        return;
      }

      // Populate controllers with product data
      _nameController.text = product.name;
      _brandController.text = product.brand;
      _categoryController.text = product.category;
      _priceController.text = product.price.toString();
      _stockController.text = product.stock.toString();
      _existingImageUrl = product.imageUrl;
      _cpuController.text = product.specs.cpu ?? '';
      _ramController.text = product.specs.ram ?? '';
      _storageController.text = product.specs.storage ?? '';
      _gpuController.text = product.specs.gpu ?? '';
      _batteryController.text = product.specs.battery ?? '';

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Failed to load product: ${e.toString().replaceFirst('Exception: ', '')}';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (pickedFile != null && mounted) {
        setState(() {
          _selectedImageFile = File(pickedFile.path);
          _imageUploadError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _imageUploadError = 'Failed to pick image: $e';
        });
      }
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImageFile = null;
      _existingImageUrl = null;
      _imageUploadError = null;
    });
  }

  Future<String?> _uploadImage() async {
    if (_selectedImageFile == null) return _existingImageUrl;

    setState(() {
      _isUploadingImage = true;
      _imageUploadError = null;
    });

    try {
      final url = await CloudinaryService.instance.uploadImage(
        file: _selectedImageFile!,
        folder: 'products',
      );
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
        });
      }
      return url;
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploadingImage = false;
          _imageUploadError = 'Failed to upload image: $e';
        });
      }
      return null;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _cpuController.dispose();
    _ramController.dispose();
    _storageController.dispose();
    _gpuController.dispose();
    _batteryController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repository = context.read<ProductRepositoryInterface>();

      // Upload image if a new one was selected
      String? imageUrl;
      if (_selectedImageFile != null) {
        imageUrl = await _uploadImage();
        if (imageUrl == null) {
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _errorMessage = _imageUploadError ?? 'Failed to upload image';
          });
          return;
        }
      } else {
        imageUrl = _existingImageUrl;
      }

      final product = Product(
        id: widget.productId ?? '', // Will be replaced by Firestore for new products
        name: _nameController.text.trim(),
        brand: _brandController.text.trim(),
        category: _categoryController.text.trim(),
        price: num.parse(_priceController.text.trim()),
        imageUrl: imageUrl?.isEmpty == true ? null : imageUrl,
        stock: int.parse(_stockController.text.trim()),
        specs: ProductSpecs(
          cpu: _cpuController.text.trim().isEmpty ? null : _cpuController.text.trim(),
          ram: _ramController.text.trim().isEmpty ? null : _ramController.text.trim(),
          storage: _storageController.text.trim().isEmpty
              ? null
              : _storageController.text.trim(),
          gpu: _gpuController.text.trim().isEmpty ? null : _gpuController.text.trim(),
          battery: _batteryController.text.trim().isEmpty
              ? null
              : _batteryController.text.trim(),
        ),
        createdAt: Timestamp.now(),
      );

      if (widget.isEditMode) {
        await repository.updateProduct(product);
      } else {
        await repository.addProduct(product);
      }

      if (!mounted) return;

      // Show success snackbar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isEditMode
              ? 'Product updated'
              : 'Product added'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // Navigate back to admin products list (pop to preserve history)
      if (context.mounted) {
        final router = GoRouter.of(context);
        if (router.canPop()) {
          router.pop();
        } else {
          // Fallback if no history (e.g., direct deep link to form page)
          context.go('/admin/products');
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to ${widget.isEditMode ? 'update' : 'add'} product: $_errorMessage'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Price is required';
    }
    final parsed = num.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      return 'Price must be a positive number';
    }
    return null;
  }

  String? _validateStock(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Stock is required';
    }
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed < 0) {
      return 'Stock must be a non-negative integer';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Show loading state while fetching product in edit mode
    if (_isLoading && widget.isEditMode) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Edit Product'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              final router = GoRouter.of(context);
              if (router.canPop()) {
                router.pop();
              } else {
                context.pop();
              }
            },
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Product' : 'Add Product'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Error message
                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    margin: const EdgeInsets.only(bottom: AppTokens.spaceMd),
                    decoration: BoxDecoration(
                      color: colors.errorContainer,
                      borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: colors.onErrorContainer,
                          size: 20,
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Required fields section
                Text(
                  'Required Information',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Name
                TextFormField(
                  key: const Key('product_form_name'),
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    hintText: 'Enter product name',
                  ),
                  validator: _validateName,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Brand
                TextFormField(
                  key: const Key('product_form_brand'),
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: 'Brand',
                    hintText: 'Enter brand name',
                  ),
                  validator: _validateRequired,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Category
                TextFormField(
                  key: const Key('product_form_category'),
                  controller: _categoryController,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    hintText: 'Enter category (e.g., Laptop, Desktop)',
                  ),
                  validator: _validateRequired,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Price
                TextFormField(
                  key: const Key('product_form_price'),
                  controller: _priceController,
                  decoration: const InputDecoration(
                    labelText: 'Price (TND)',
                    hintText: 'Enter price',
                    prefixIcon: Icon(Icons.attach_money_outlined),
                  ),
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  validator: _validatePrice,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Stock
                TextFormField(
                  key: const Key('product_form_stock'),
                  controller: _stockController,
                  decoration: const InputDecoration(
                    labelText: 'Stock',
                    hintText: 'Enter stock quantity',
                    prefixIcon: Icon(Icons.inventory_2_outlined),
                  ),
                  keyboardType: TextInputType.number,
                  validator: _validateStock,
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceXl),

                // Optional fields section
                Text(
                  'Optional Information',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Image Picker
                _buildImagePickerSection(theme, colors),
                const SizedBox(height: AppTokens.spaceMd),

                // Specifications
                Text(
                  'Specifications (Optional)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppTokens.spaceSm),

                // CPU
                TextFormField(
                  key: const Key('product_form_cpu'),
                  controller: _cpuController,
                  decoration: const InputDecoration(
                    labelText: 'CPU',
                    hintText: 'e.g., Intel Core i7-13700H',
                  ),
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // RAM
                TextFormField(
                  key: const Key('product_form_ram'),
                  controller: _ramController,
                  decoration: const InputDecoration(
                    labelText: 'RAM',
                    hintText: 'e.g., 16GB DDR5',
                  ),
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Storage
                TextFormField(
                  key: const Key('product_form_storage'),
                  controller: _storageController,
                  decoration: const InputDecoration(
                    labelText: 'Storage',
                    hintText: 'e.g., 512GB SSD',
                  ),
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // GPU
                TextFormField(
                  key: const Key('product_form_gpu'),
                  controller: _gpuController,
                  decoration: const InputDecoration(
                    labelText: 'GPU',
                    hintText: 'e.g., NVIDIA RTX 4060',
                  ),
                  textInputAction: TextInputAction.next,
                  enabled: !_isLoading,
                ),
                const SizedBox(height: AppTokens.spaceMd),

                // Battery
                TextFormField(
                  key: const Key('product_form_battery'),
                  controller: _batteryController,
                  decoration: const InputDecoration(
                    labelText: 'Battery',
                    hintText: 'e.g., 90Wh, 8 hours',
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _handleSave(),
                  enabled: !_isLoading,
                ),

                const SizedBox(height: AppTokens.spaceXl),

                // Save button
                AppButton(
                  label: widget.isEditMode ? 'Update Product' : 'Save Product',
                  style: AppButtonStyle.primary,
                  isFullWidth: true,
                  isLoading: _isLoading || _isUploadingImage,
                  onPressed: (_isLoading || _isUploadingImage) ? null : _handleSave,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePickerSection(ThemeData theme, ColorScheme colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Product Image',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w500,
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppTokens.spaceSm),
        // Image preview area
        Container(
          height: 200,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: _buildImagePreview(theme, colors),
        ),
        const SizedBox(height: AppTokens.spaceMd),
        // Action buttons
        Row(
          children: [
            if (_selectedImageFile != null || _existingImageUrl != null) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : _removeImage,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    side: BorderSide(color: colors.error),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
            ],
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _pickImage,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_selectedImageFile != null ? 'Change Image' : 'Select from Gallery'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
        // Upload progress/error
        if (_isUploadingImage) ...[
          const SizedBox(height: AppTokens.spaceMd),
          Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Text(
                'Uploading image...',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
        if (_imageUploadError != null) ...[
          const SizedBox(height: AppTokens.spaceMd),
          Container(
            padding: const EdgeInsets.all(AppTokens.spaceSm),
            decoration: BoxDecoration(
              color: colors.errorContainer,
              borderRadius: BorderRadius.circular(AppTokens.radiusControl),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.error_outline,
                  color: colors.onErrorContainer,
                  size: 18,
                ),
                const SizedBox(width: AppTokens.spaceSm),
                Expanded(
                  child: Text(
                    _imageUploadError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildImagePreview(ThemeData theme, ColorScheme colors) {
    // Show selected image file
    if (_selectedImageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: Image.file(
          _selectedImageFile!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    }

    // Show existing image URL
    if (_existingImageUrl != null && _existingImageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: Image.network(
          _existingImageUrl!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: CircularProgressIndicator(
                color: colors.primary,
                strokeWidth: 2,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return _buildPlaceholder(theme, colors);
          },
        ),
      );
    }

    // Show placeholder
    return _buildPlaceholder(theme, colors);
  }

  Widget _buildPlaceholder(ThemeData theme, ColorScheme colors) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_outlined,
            size: 48,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Text(
            'No image selected',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Text(
            'Tap "Select from Gallery" to add an image',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}