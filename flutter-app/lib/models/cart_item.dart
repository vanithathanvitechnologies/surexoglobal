import 'product.dart';

class CartItem {
  final Product product;
  int quantity;
  String? selectedColor;
  String? selectedMaterial;
  String? selectedConfiguration;

  CartItem({
    required this.product,
    this.quantity = 1,
    this.selectedColor,
    this.selectedMaterial,
    this.selectedConfiguration,
  });

  double get totalPrice => product.price * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final Product prod = json['product'] is Map<String, dynamic>
        ? Product.fromJson(json['product'] as Map<String, dynamic>)
        : Product.fromJson(json);

    String? cleanOption(dynamic value) {
      final str = value?.toString().trim() ?? '';
      return str.isNotEmpty ? str : null;
    }

    return CartItem(
      product: prod,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      selectedColor: cleanOption(json['selectedColor'] ?? json['color']),
      selectedMaterial: cleanOption(
        json['selectedMaterial'] ?? json['material'],
      ),
      selectedConfiguration:
          cleanOption(json['selectedSize']) ??
          cleanOption(json['selectedConfiguration']) ??
          cleanOption(json['configuration']) ??
          cleanOption(json['selectedMaterial']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': product.id,
      'productId': product.id,
      'name': product.title,
      'category': product.categoryId.isNotEmpty
          ? product.categoryId
          : product.category,
      'categoryName': product.category,
      'subcategory': product.subcategoryId,
      'subcategoryName': product.subcategory,
      'price': product.price,
      'quantity': quantity,
      'image': product.images.isNotEmpty ? product.images.first : '',
      'selectedColor': selectedColor ?? '',
      'selectedMaterial': selectedMaterial ?? '',
      'selectedSize': selectedConfiguration ?? '',
      'selectedConfiguration': selectedConfiguration ?? '',
      'description': product.description,
      'specifications': product.specifications,
      'unit': product.unit,
    };
  }
}
