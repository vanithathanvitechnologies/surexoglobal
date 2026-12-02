import 'package:flutter/material.dart';
import '../core/constants/api_endpoints.dart';

class ProductSubcategory {
  final String id;
  final String categoryId;
  final String categoryName;
  final String name;
  final String image;
  final String description;
  final int count;
  final int sortOrder;
  final List<String> keywords;

  const ProductSubcategory({
    required this.id,
    required this.name,
    required this.image,
    this.categoryId = '',
    this.categoryName = '',
    this.description = '',
    this.count = 0,
    this.sortOrder = 0,
    this.keywords = const [],
  });

  factory ProductSubcategory.fromJson(Map<String, dynamic> json) {
    final name = json['name']?.toString() ?? '';
    final resolvedImage = ApiEndpoints.resolveImageUrl(
      json['image']?.toString(),
    );
    return ProductSubcategory(
      id: json['id']?.toString() ?? '',
      categoryId:
          json['categoryId']?.toString() ??
          json['category_id']?.toString() ??
          '',
      categoryName:
          json['categoryName']?.toString() ??
          json['category_name']?.toString() ??
          '',
      name: name,
      image: resolvedImage,
      description: json['description']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
      sortOrder:
          (json['sortOrder'] as num?)?.toInt() ??
          (json['sort_order'] as num?)?.toInt() ??
          0,
      keywords: [name],
    );
  }
}

class ProductCategory {
  final String id;
  final String name;
  final IconData icon;
  final String? emoji;
  final Color color;
  final int count;
  final String? image;
  final String? description;
  final List<ProductSubcategory> subcategories;

  const ProductCategory({
    required this.id,
    required this.name,
    required this.icon,
    this.emoji,
    this.color = const Color(0xFFF0FDFA),
    this.count = 0,
    this.image,
    this.description,
    this.subcategories = const [],
  });

  ProductCategory copyWith({
    String? id,
    String? name,
    IconData? icon,
    String? emoji,
    Color? color,
    int? count,
    String? image,
    String? description,
    List<ProductSubcategory>? subcategories,
  }) {
    return ProductCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      count: count ?? this.count,
      image: image ?? this.image,
      description: description ?? this.description,
      subcategories: subcategories ?? this.subcategories,
    );
  }

  static (IconData, String) _resolveIconAndEmoji(
    String iconKey,
    String id,
    String name,
  ) {
    final key = iconKey.toLowerCase();
    final lowerId = id.toLowerCase();
    final lowerName = name.toLowerCase();

    if (key == 'grid' || lowerId == 'all') {
      return (Icons.grid_view_rounded, '✨');
    }
    if (key == 'sofa' ||
        lowerId.contains('furniture') ||
        lowerName.contains('furniture')) {
      return (Icons.chair_rounded, '🛋️');
    }
    if (key == 'carrot' ||
        lowerId.contains('veg') ||
        lowerName.contains('vegetable')) {
      return (Icons.eco_rounded, '🥦');
    }
    if (key == 'apple' ||
        lowerId.contains('fruit') ||
        lowerName.contains('fruit')) {
      return (Icons.apple_rounded, '🍎');
    }
    if (lowerId.contains('food') ||
        lowerId.contains('grocer') ||
        lowerName.contains('food') ||
        lowerName.contains('grocer')) {
      return (Icons.shopping_basket_rounded, '🛒');
    }
    if (key == 'shirt' ||
        lowerId.contains('mens') ||
        lowerName.contains("men's")) {
      return (Icons.checkroom_rounded, '👔');
    }
    if (key == 'dress' ||
        lowerId.contains('womens') ||
        lowerName.contains("women's")) {
      return (Icons.checkroom_rounded, '👗');
    }
    if (key == 'baby' ||
        lowerId.contains('kids') ||
        lowerName.contains('kid')) {
      return (Icons.child_care_rounded, '🧒');
    }
    if (lowerId.contains('fashion') ||
        lowerId.contains('cloth') ||
        lowerName.contains('fashion') ||
        lowerName.contains('cloth')) {
      return (Icons.checkroom_rounded, '👗');
    }
    if (key == 'headphones' ||
        lowerId.contains('elect') ||
        lowerName.contains('elect') ||
        lowerName.contains('tech')) {
      return (Icons.headphones_rounded, '🎧');
    }
    if (key == 'smartphone' ||
        lowerId.contains('digital') ||
        lowerName.contains('accessor')) {
      return (Icons.devices_other_rounded, '📱');
    }
    if (key == 'lamp' ||
        lowerId.contains('decor') ||
        lowerName.contains('decor') ||
        lowerName.contains('home')) {
      return (Icons.light_rounded, '🏡');
    }
    if (key == 'pot' ||
        lowerId.contains('kitchen') ||
        lowerName.contains('kitchen')) {
      return (Icons.kitchen_rounded, '🍳');
    }
    if (lowerId.contains('indust') || lowerName.contains('hardware')) {
      return (Icons.precision_manufacturing_rounded, '⚙️');
    }
    return (Icons.category_rounded, '✨');
  }

  factory ProductCategory.fromJson(Map<String, dynamic> json) {
    final id = json['id']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    final count = (json['count'] as num?)?.toInt() ?? 0;
    final rawImage = json['image']?.toString();
    final resolvedImage = ApiEndpoints.resolveImageUrl(rawImage);
    final description = json['description']?.toString();
    final iconKey = json['icon']?.toString() ?? '';

    final (iconData, emojiChar) = _resolveIconAndEmoji(iconKey, id, name);

    final parsedSubcategories = <ProductSubcategory>[];
    if (json['subcategories'] is List) {
      for (final item in json['subcategories'] as List) {
        if (item is Map<String, dynamic>) {
          parsedSubcategories.add(ProductSubcategory.fromJson(item));
        }
      }
    }

    return ProductCategory(
      id: id,
      name: name,
      icon: iconData,
      emoji: emojiChar,
      count: count,
      image: resolvedImage.isNotEmpty ? resolvedImage : null,
      description: description,
      subcategories: parsedSubcategories,
    );
  }
}
