import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/custom_request.dart';
import '../../providers/custom_request_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';

class _UploadedRequestImage {
  final Uint8List bytes;
  final String serverPath;

  const _UploadedRequestImage({required this.bytes, required this.serverPath});
}

class CustomRequestScreen extends StatefulWidget {
  const CustomRequestScreen({super.key});

  @override
  State<CustomRequestScreen> createState() => _CustomRequestScreenState();
}

class _CustomRequestScreenState extends State<CustomRequestScreen> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  String? _selectedCategory;
  String? _selectedSubcategory;
  final List<_UploadedRequestImage> _uploadedImages = [];
  bool _isUploadingImage = false;
  bool _isSubmitting = false;

  static const List<String> _fallbackCategories = [
    'Furniture',
    'Electronics',
    'Fashion',
    'Industrial',
    'Groceries',
    'Home Decor',
  ];

  static const Map<String, List<String>> _fallbackSubcategories = {
    'Furniture': ['Dining Room', 'Living Room', 'Bedroom', 'Office'],
    'Electronics': ['Kitchen Appliances', 'Audio', 'Gadgets'],
    'Fashion': ['Occasion Wear', 'Casual', 'Footwear'],
    'Industrial': ['Packaging', 'Hardware', 'Raw Material'],
    'Groceries': ['Bulk Grains', 'Spices', 'Organic Produce'],
    'Home Decor': ['Lighting', 'Rugs', 'Wall Art'],
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final user = context.read<UserProvider>();
      final email = user.email.trim();
      if (email.isNotEmpty || user.isLoggedIn) {
        unawaited(context.read<CustomRequestProvider>().syncWithApi(email));
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isUploadingImage ||
        _isSubmitting ||
        !(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final category = _selectedCategory;
    if (category == null) return;

    final budget = double.parse(_budgetController.text.trim());
    final qty = int.parse(_quantityController.text.trim());
    final user = context.read<UserProvider>();
    final requestProvider = context.read<CustomRequestProvider>();

    setState(() => _isSubmitting = true);
    try {
      final req = await requestProvider.submitRequest(
        productName: _nameController.text.trim(),
        category: category,
        subcategory: _selectedSubcategory ?? '',
        expectedBudget: budget,
        quantity: qty,
        specifications: _notesController.text.trim(),
        images: _uploadedImages.map((image) => image.serverPath).toList(),
        fullName: user.userName,
        email: user.email,
        mobile: user.phone,
        location: user.city.isNotEmpty ? '${user.city}, ${user.state}' : '',
      );

      if (!mounted) return;

      if (req != null) {
        _clearForm();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              requestProvider.lastMessage ??
                  'Custom Request ${req.referenceCode} submitted successfully! Sourcing team alerted.',
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              requestProvider.errorMessage ??
                  'Failed to submit custom request. Please try again.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _budgetController.clear();
    _quantityController.clear();
    _notesController.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedCategory = null;
      _selectedSubcategory = null;
      _uploadedImages.clear();
      _formKey = GlobalKey<FormState>();
    });
  }

  Future<void> _showImageSourcePicker() async {
    if (_isUploadingImage) return;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source != null && mounted) await _pickAndUploadImage(source);
  }

  Future<void> _pickAndUploadImage(ImageSource source) async {
    setState(() => _isUploadingImage = true);
    try {
      final file = await _imagePicker.pickImage(
        source: source,
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 90,
      );
      if (file == null || !mounted) return;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        _showImageError('The selected image could not be read.');
        return;
      }

      final response = await ApiService.instance.uploadFileBytes(
        bytes,
        fileName: file.name.isEmpty ? 'reference-photo.jpg' : file.name,
        folder: 'requests',
      );

      if (!response.isOk || response.data == null) {
        _showImageError('Image upload failed: ${response.message}');
        return;
      }

      final uploadedPath = _findUploadedImagePath(response.data!);
      if (uploadedPath == null) {
        _showImageError(
          'The upload succeeded, but the server did not return an image path.',
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _uploadedImages.add(
          _UploadedRequestImage(bytes: bytes, serverPath: uploadedPath),
        );
      });
    } on PlatformException catch (error) {
      _showImageError(
        error.message ?? 'Could not access the selected image source.',
      );
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  /// Extracts uploaded relative/absolute path from `POST api/website/upload.php`
  /// (`{ path: "./uploads/requests/...", paths: [...] }`).
  String? _findUploadedImagePath(Object? value) {
    const pathKeys = [
      'path',
      'url',
      'imageUrl',
      'image_url',
      'fileUrl',
      'file_url',
      'filePath',
      'file_path',
      'imagePath',
      'image_path',
      'image',
    ];

    if (value is String && value.trim().isNotEmpty) {
      final trimmed = value.trim();
      // Preserve portable `./uploads/...` path or absolute URL cleanly
      if (trimmed.startsWith('./') ||
          trimmed.startsWith('http://') ||
          trimmed.startsWith('https://')) {
        return trimmed;
      }
      return ApiEndpoints.resolveImageUrl(trimmed);
    }

    if (value is Map) {
      for (final key in pathKeys) {
        final found = _findUploadedImagePath(value[key]);
        if (found != null) return found;
      }
      for (final key in [
        'paths',
        'data',
        'file',
        'files',
        'uploaded',
        'uploadedFiles',
        'uploaded_files',
        'raw',
      ]) {
        final found = _findUploadedImagePath(value[key]);
        if (found != null) return found;
      }
    }

    if (value is List) {
      for (final item in value) {
        final found = _findUploadedImagePath(item);
        if (found != null) return found;
      }
    }

    return null;
  }

  void _showImageError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showRequestDetails(
    BuildContext context,
    CustomProductRequest request,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(request.productName),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _requestDetailRow('Request ID', request.referenceCode),
                _requestDetailRow('Status', request.status),
                _requestDetailRow(
                  'Submitted',
                  request.dateDisplay.isNotEmpty
                      ? request.dateDisplay
                      : request.createdAt.toLocal().toString().split('.').first,
                ),
                _requestDetailRow('Category', request.category),
                if (request.subcategory.isNotEmpty)
                  _requestDetailRow('Subcategory', request.subcategory),
                if (request.brand.isNotEmpty)
                  _requestDetailRow('Brand', request.brand),
                _requestDetailRow(
                  'Budget',
                  CurrencyFormatter.format(request.expectedBudget),
                ),
                _requestDetailRow('Quantity', '${request.quantity}'),
                _requestDetailRow('Specifications', request.specifications),
                if (request.location?.isNotEmpty ?? false)
                  _requestDetailRow('Location', request.location!),
                if (request.deliveryDate?.isNotEmpty ?? false)
                  _requestDetailRow('Delivery Date', request.deliveryDate!),
                if (request.fullName?.isNotEmpty ?? false)
                  _requestDetailRow('Name', request.fullName!),
                if (request.email?.isNotEmpty ?? false)
                  _requestDetailRow('Email', request.email!),
                if (request.mobile?.isNotEmpty ?? false)
                  _requestDetailRow('Phone', request.mobile!),
                if (request.quotation != null)
                  _requestDetailRow(
                    'Quotation',
                    CurrencyFormatter.format(request.quotation!),
                  ),
                if (request.images.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Reference photos',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: request.images.map((imageUrl) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          ApiEndpoints.resolveImageUrl(imageUrl),
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 76,
                            height: 76,
                            color: AppColors.inputBg,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _requestDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  (List<String>, Map<String, List<String>>) _resolveCategoryOptions(
    BuildContext context,
  ) {
    ProductProvider? productProvider;
    try {
      productProvider = Provider.of<ProductProvider>(context);
    } on ProviderNotFoundException {
      productProvider = null;
    }

    if (productProvider != null && productProvider.homeCategories.isNotEmpty) {
      final cats = <String>[];
      final subsMap = <String, List<String>>{};
      for (final cat in productProvider.homeCategories) {
        if (!cats.contains(cat.name)) {
          cats.add(cat.name);
        }
        final subNames = cat.subcategories
            .map((s) => s.name.replaceAll('\n', ' ').trim())
            .where((s) => s.isNotEmpty)
            .toSet()
            .toList();
        subsMap[cat.name] = subNames.isNotEmpty ? subNames : ['General'];
      }
      if (!cats.contains('Other')) {
        cats.add('Other');
        subsMap['Other'] = ['General'];
      }
      return (cats, subsMap);
    }

    return (_fallbackCategories, _fallbackSubcategories);
  }

  @override
  Widget build(BuildContext context) {
    final customProvider = context.watch<CustomRequestProvider>();
    final userProvider = context.watch<UserProvider>();
    final requests = customProvider.requests;

    final (categoriesList, subcategoriesMap) = _resolveCategoryOptions(context);

    final selectedCategory =
        _selectedCategory != null && categoriesList.contains(_selectedCategory)
        ? _selectedCategory
        : null;
    final availableSubcategories = selectedCategory == null
        ? const <String>[]
        : (subcategoriesMap[selectedCategory] ?? const ['General']);
    final selectedSubcategory =
        _selectedSubcategory != null &&
            availableSubcategories.contains(_selectedSubcategory)
        ? _selectedSubcategory
        : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Custom Product Request'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => customProvider.syncWithApi(userProvider.email.trim()),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primaryBorder),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Can't Find What You're Looking For?",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Upload a sample image and tell us your requirements. Our team will source it directly from verified manufacturers for you.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 3-Step Process Indicator
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStepItem('1', 'Upload Photo', true),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: AppColors.textMuted,
                      ),
                      _buildStepItem('2', 'Specify Details', true),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: AppColors.textMuted,
                      ),
                      _buildStepItem('3', 'We Source It', false),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Product Details & Upload Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Product Details & Upload',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Image Upload Section
                      const Text(
                        'Reference Photos',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ...List.generate(_uploadedImages.length, (index) {
                              return Stack(
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(right: 10),
                                    width: 68,
                                    height: 68,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        _uploadedImages[index].bytes,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 12,
                                    child: GestureDetector(
                                      onTap: () {
                                        setState(() {
                                          _uploadedImages.removeAt(index);
                                        });
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }),
                            InkWell(
                              onTap: _isUploadingImage
                                  ? null
                                  : _showImageSourcePicker,
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: AppColors.inputBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: AppColors.primaryBorder,
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: _isUploadingImage
                                    ? const Center(
                                        child: SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      )
                                    : const Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.add_photo_alternate_outlined,
                                            color: AppColors.primary,
                                            size: 24,
                                          ),
                                          SizedBox(height: 4),
                                          Text(
                                            '+ Add',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Product Name Field
                      const Text(
                        'Product Name *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter a product name'
                            : null,
                        decoration: const InputDecoration(
                          hintText: 'e.g. 6-Seater Solid Teak Table',
                        ),
                      ),

                      const SizedBox(height: 14),

                      // Category & Subcategory dropdowns (backed by live API)
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Category *',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  value: selectedCategory,
                                  isExpanded: true,
                                  hint: const Text(
                                    'Select category',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  items: categoriesList.map((c) {
                                    return DropdownMenuItem(
                                      value: c,
                                      child: Text(
                                        c,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setState(() {
                                        _selectedCategory = val;
                                        _selectedSubcategory = null;
                                      });
                                    }
                                  },
                                  validator: (value) => value == null
                                      ? 'Select a category'
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Subcategory',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                DropdownButtonFormField<String>(
                                  value: selectedSubcategory,
                                  isExpanded: true,
                                  hint: const Text(
                                    'Select subcategory',
                                    style: TextStyle(
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                  items: availableSubcategories.map((s) {
                                    return DropdownMenuItem(
                                      value: s,
                                      child: Text(
                                        s,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: selectedCategory == null
                                      ? null
                                      : (val) {
                                          if (val != null) {
                                            setState(() {
                                              _selectedSubcategory = val;
                                            });
                                          }
                                        },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Expected Budget & Quantity
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Expected Budget (₹) *',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _budgetController,
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    final budget = double.tryParse(
                                      value?.trim() ?? '',
                                    );
                                    if (budget == null || budget <= 0) {
                                      return 'Enter a valid budget';
                                    }
                                    return null;
                                  },
                                  decoration: const InputDecoration(
                                    prefixText: '₹ ',
                                    hintText: '15,000',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Required Quantity *',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _quantityController,
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    final quantity = int.tryParse(
                                      value?.trim() ?? '',
                                    );
                                    if (quantity == null || quantity <= 0) {
                                      return 'Enter a valid quantity';
                                    }
                                    return null;
                                  },
                                  decoration: const InputDecoration(
                                    hintText: '1',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Custom Notes & Specs
                      const Text(
                        'Product Specifications & Custom Notes *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 4,
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Enter product specifications'
                            : null,
                        decoration: const InputDecoration(
                          hintText:
                              'Mention material preferences, dimensions, color tones, special packaging or certifications...',
                        ),
                      ),

                      const SizedBox(height: 20),

                      CustomButton(
                        text: 'Submit Product Request',
                        suffixIcon: Icons.arrow_forward_rounded,
                        onPressed: _handleSubmit,
                        isLoading: _isSubmitting || _isUploadingImage,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Active Request Status List
                if (requests.isNotEmpty || customProvider.isLoading) ...[
                  const Text(
                    'My Custom Requests',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (customProvider.isLoading && requests.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else
                    ...requests.map((request) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _showRequestDetails(context, request),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: AppColors.borderLight,
                                ),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.assignment_outlined,
                                    color: AppColors.primary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          request.referenceCode,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          request.productName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.primarySurface,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      request.status,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: AppColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                ] else ...[
                  const Text(
                    'My Custom Requests',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No custom requests yet.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ],

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepItem(String number, String label, bool isDone) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: isDone ? AppColors.primary : AppColors.inputBg,
            shape: BoxShape.circle,
            border: Border.all(
              color: isDone ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              number,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isDone ? Colors.white : AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isDone ? FontWeight.w700 : FontWeight.w500,
            color: isDone ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
