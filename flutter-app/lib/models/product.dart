import '../core/constants/api_endpoints.dart';
import 'review.dart';

class Product {
  final String id;
  final String title;
  final String categoryId;
  final String category;
  final String subcategoryId;
  final String subcategory;
  final String brand;
  final String sku;
  final double price;
  final double? originalPrice;
  final int discountPercent;
  final String discountLabel;
  final double rating;
  final int reviewCount;
  final int customerReviewsCount;
  final bool inStock;
  final List<String> images;
  final List<String> colors;
  final Map<String, String> colorImages;
  final List<String> materials;
  final List<String> sizes;
  final List<String> configurations;
  final String description;
  final List<String> features;
  final Map<String, String> specifications;
  final bool isTrending;
  final bool isBestSeller;
  final String unit;
  final List<ProductReview> reviews;

  const Product({
    required this.id,
    required this.title,
    this.categoryId = '',
    required this.category,
    this.subcategoryId = '',
    required this.subcategory,
    this.brand = '',
    this.sku = '',
    required this.price,
    this.originalPrice,
    this.discountPercent = 0,
    this.discountLabel = '',
    required this.rating,
    required this.reviewCount,
    this.customerReviewsCount = 0,
    this.inStock = true,
    required this.images,
    this.colors = const [],
    this.colorImages = const {},
    this.materials = const [],
    this.sizes = const [],
    this.configurations = const [],
    required this.description,
    this.features = const [],
    this.specifications = const {},
    this.isTrending = false,
    this.isBestSeller = false,
    this.unit = '',
    this.reviews = const [],
  });

  double get savings => (originalPrice != null && originalPrice! > price)
      ? (originalPrice! - price)
      : 0;

  Product copyWith({
    double? rating,
    int? reviewCount,
    int? customerReviewsCount,
    bool? inStock,
    List<ProductReview>? reviews,
  }) {
    return Product(
      id: id,
      title: title,
      categoryId: categoryId,
      category: category,
      subcategoryId: subcategoryId,
      subcategory: subcategory,
      brand: brand,
      sku: sku,
      price: price,
      originalPrice: originalPrice,
      discountPercent: discountPercent,
      discountLabel: discountLabel,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      customerReviewsCount: customerReviewsCount ?? this.customerReviewsCount,
      inStock: inStock ?? this.inStock,
      images: images,
      colors: colors,
      colorImages: colorImages,
      materials: materials,
      sizes: sizes,
      configurations: configurations,
      description: description,
      features: features,
      specifications: specifications,
      isTrending: isTrending,
      isBestSeller: isBestSeller,
      unit: unit,
      reviews: reviews ?? this.reviews,
    );
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final title =
        json['name']?.toString() ??
        json['title']?.toString() ??
        json['productName']?.toString() ??
        '';
    final categoryId = json['category']?.toString() ?? '';
    final category =
        (json['categoryName']?.toString().trim().isNotEmpty ?? false)
        ? json['categoryName'].toString().trim()
        : (categoryId.isNotEmpty ? categoryId : 'General');

    final subcategoryId = json['subcategory']?.toString().trim() ?? '';
    final subcategoryName = json['subcategoryName']?.toString().trim() ?? '';
    final subcategory = subcategoryName.isNotEmpty
        ? subcategoryName
        : subcategoryId;

    final brand = json['brand']?.toString().trim() ?? '';
    final sku = json['sku']?.toString().trim() ?? '';

    final price = (json['price'] as num?)?.toDouble() ?? 0.0;
    final originalPrice = (json['originalPrice'] as num?)?.toDouble();
    final discountLabel = json['discount']?.toString().trim() ?? '';

    // Discount percentage calculation or extraction
    int discount = (json['discountPercent'] as num?)?.toInt() ?? 0;
    if (discount == 0 && discountLabel.isNotEmpty) {
      final match = RegExp(r'(\d+)').firstMatch(discountLabel);
      if (match != null) {
        discount = int.tryParse(match.group(1) ?? '0') ?? 0;
      }
    }
    if (discount == 0 && originalPrice != null && originalPrice > price) {
      discount = (((originalPrice - price) / originalPrice) * 100).round();
    }

    final rating = (json['rating'] as num?)?.toDouble() ?? 4.5;
    final reviewsCount =
        ((json['reviewsCount'] ?? json['reviewCount']) as num?)?.toInt() ?? 0;
    final customerReviewsCount =
        (json['customerReviewsCount'] as num?)?.toInt() ?? 0;
    final inStock = json['inStock'] is bool
        ? json['inStock'] as bool
        : (json['inStock']?.toString().toLowerCase() != 'false' &&
              json['inStock']?.toString() != '0');

    // Images parsing: image + gallery + images, resolving `./uploads/...` relative paths
    final imagesList = <String>[];
    void addImage(dynamic raw) {
      if (raw == null) return;
      final resolved = ApiEndpoints.resolveImageUrl(raw.toString());
      if (resolved.isNotEmpty && !imagesList.contains(resolved)) {
        imagesList.add(resolved);
      }
    }

    addImage(json['image']);
    if (json['images'] is List) {
      for (final img in json['images'] as List) {
        addImage(img);
      }
    }
    if (json['gallery'] is List) {
      for (final img in json['gallery'] as List) {
        addImage(img);
      }
    }
    if (imagesList.isEmpty) {
      imagesList.add(
        'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=800&q=80',
      );
    }

    // Colors & Color Images
    final colorsList =
        (json['colors'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    final colorImagesMap = <String, String>{};
    if (json['colorImages'] is Map) {
      (json['colorImages'] as Map).forEach((k, v) {
        final resolved = ApiEndpoints.resolveImageUrl(v?.toString());
        if (k.toString().trim().isNotEmpty && resolved.isNotEmpty) {
          colorImagesMap[k.toString().trim()] = resolved;
          if (!imagesList.contains(resolved)) {
            imagesList.add(resolved);
          }
        }
      });
    }

    // Materials & Sizes
    final materialsList =
        (json['materials'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];
    final sizesList =
        (json['sizes'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    // Configurations (prefer explicit configurations, then sizes, then materials)
    final configList = <String>[];
    if (json['configurations'] is List) {
      configList.addAll(
        (json['configurations'] as List)
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty),
      );
    } else if (sizesList.isNotEmpty) {
      configList.addAll(sizesList);
    } else if (materialsList.isNotEmpty) {
      configList.addAll(materialsList);
    }

    // Features
    final featuresList =
        (json['features'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const <String>[];

    // Specifications
    final specsMap = <String, String>{};
    if (json['specifications'] is Map) {
      (json['specifications'] as Map).forEach((k, v) {
        if (v != null && v.toString().trim().isNotEmpty) {
          specsMap[k.toString()] = v.toString();
        }
      });
    }

    // Reviews (present when fetching single product via website/products.php?id=...)
    final reviewsList = <ProductReview>[];
    if (json['reviews'] is List) {
      for (final item in json['reviews'] as List) {
        if (item is Map<String, dynamic>) {
          reviewsList.add(ProductReview.fromJson(item));
        }
      }
    }

    final isBestSeller = json['isBestSeller'] == true;
    final isTrending = json['isTrending'] == true || isBestSeller;

    return Product(
      id: json['id']?.toString() ?? json['productId']?.toString() ?? '',
      title: title,
      categoryId: categoryId,
      category: category,
      subcategoryId: subcategoryId,
      subcategory: subcategory,
      brand: brand,
      sku: sku,
      price: price,
      originalPrice: originalPrice,
      discountPercent: discount,
      discountLabel: discountLabel,
      rating: rating,
      reviewCount: reviewsCount,
      customerReviewsCount: customerReviewsCount,
      inStock: inStock,
      images: imagesList,
      colors: colorsList,
      colorImages: colorImagesMap,
      materials: materialsList,
      sizes: sizesList,
      configurations: configList,
      description: json['description']?.toString() ?? '',
      features: featuresList,
      specifications: specsMap,
      isTrending: isTrending,
      isBestSeller: isBestSeller,
      unit: json['unit']?.toString() ?? '',
      reviews: reviewsList,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': title,
      'category': categoryId.isNotEmpty ? categoryId : category,
      'categoryName': category,
      'subcategory': subcategoryId,
      'subcategoryName': subcategory,
      'brand': brand,
      'sku': sku,
      'price': price,
      'originalPrice': originalPrice,
      'discount': discountLabel,
      'discountPercent': discountPercent,
      'rating': rating,
      'reviewsCount': reviewCount,
      'inStock': inStock,
      'image': images.isNotEmpty ? images.first : '',
      'images': images,
      'gallery': images,
      'colors': colors,
      'colorImages': colorImages,
      'materials': materials,
      'sizes': sizes,
      'configurations': configurations,
      'description': description,
      'features': features,
      'specifications': specifications,
      'isTrending': isTrending,
      'isBestSeller': isBestSeller,
      'unit': unit,
    };
  }
}
