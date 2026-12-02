import 'package:flutter_test/flutter_test.dart';
import 'package:surexoglobal/core/constants/api_endpoints.dart';
import 'package:surexoglobal/models/cart_item.dart';
import 'package:surexoglobal/models/category.dart';
import 'package:surexoglobal/models/coupon.dart';
import 'package:surexoglobal/models/custom_request.dart';
import 'package:surexoglobal/models/faq.dart';
import 'package:surexoglobal/models/order.dart';
import 'package:surexoglobal/models/product.dart';
import 'package:surexoglobal/models/review.dart';

void main() {
  group('ApiEndpoints & URL Resolution', () {
    test('resolves relative ./uploads paths against storefront rootUrl', () {
      expect(ApiEndpoints.rootUrl, 'https://ttbilling.in/surexoglobal');
      expect(
        ApiEndpoints.resolveImageUrl('./uploads/products/sofa.jpg'),
        'https://ttbilling.in/surexoglobal/uploads/products/sofa.jpg',
      );
      expect(
        ApiEndpoints.resolveImageUrl('/uploads/requests/req1.png'),
        'https://ttbilling.in/surexoglobal/uploads/requests/req1.png',
      );
      expect(
        ApiEndpoints.resolveImageUrl('https://example.com/img.png'),
        'https://example.com/img.png',
      );
    });

    test('exposes all website and admin PHP endpoints', () {
      expect(ApiEndpoints.bootstrap, endsWith('/website/bootstrap.php'));
      expect(ApiEndpoints.products, endsWith('/website/products.php'));
      expect(ApiEndpoints.categories, endsWith('/website/categories.php'));
      expect(
        ApiEndpoints.subcategories,
        endsWith('/website/subcategories.php'),
      );
      expect(ApiEndpoints.reviews, endsWith('/website/reviews.php'));
      expect(ApiEndpoints.coupons, endsWith('/website/coupons.php'));
      expect(ApiEndpoints.cart, endsWith('/website/cart.php'));
      expect(ApiEndpoints.wishlist, endsWith('/website/wishlist.php'));
      expect(ApiEndpoints.orders, endsWith('/website/orders.php'));
      expect(
        ApiEndpoints.customRequests,
        endsWith('/website/custom_requests.php'),
      );
      expect(ApiEndpoints.upload, endsWith('/website/upload.php'));
      expect(ApiEndpoints.contact, endsWith('/website/contact.php'));
      expect(ApiEndpoints.auth, endsWith('/website/auth.php'));

      expect(ApiEndpoints.adminAuth, endsWith('/admin/auth.php'));
      expect(ApiEndpoints.adminBootstrap, endsWith('/admin/bootstrap.php'));
      expect(ApiEndpoints.adminDashboard, endsWith('/admin/dashboard.php'));
      expect(ApiEndpoints.adminProducts, endsWith('/admin/products.php'));
      expect(ApiEndpoints.adminCategories, endsWith('/admin/categories.php'));
      expect(
        ApiEndpoints.adminSubcategories,
        endsWith('/admin/subcategories.php'),
      );
      expect(ApiEndpoints.adminOrders, endsWith('/admin/orders.php'));
      expect(ApiEndpoints.adminReviews, endsWith('/admin/reviews.php'));
      expect(ApiEndpoints.adminRequests, endsWith('/admin/requests.php'));
      expect(ApiEndpoints.adminCustomers, endsWith('/admin/customers.php'));
      expect(ApiEndpoints.adminCoupons, endsWith('/admin/coupons.php'));
      expect(ApiEndpoints.adminMessages, endsWith('/admin/messages.php'));
      expect(ApiEndpoints.adminUpload, endsWith('/admin/upload.php'));
    });
  });

  group('PHP API Response Model Parsing', () {
    test('parses Product with subcategory, brand, features, gallery & relative upload path', () {
      final product = Product.fromJson({
        'id': 'prod-sofa',
        'name': 'Modern Fabric Sofa',
        'category': 'furniture',
        'categoryName': 'Furniture',
        'subcategory': 'sofas-sectionals',
        'subcategoryName': 'Sofas & Sectionals',
        'brand': 'FurniHome',
        'sku': 'FH-SF-001',
        'price': 24999.0,
        'originalPrice': 32999.0,
        'discount': '24% OFF',
        'rating': 4.5,
        'reviewsCount': 120,
        'inStock': true,
        'isTrending': true,
        'isBestSeller': true,
        'image': './uploads/products/sofa.jpg',
        'gallery': ['./uploads/products/sofa.jpg', './uploads/products/sofa2.jpg'],
        'colors': ['#808080', '#e5d3b3'],
        'materials': ['Fabric', 'Leather'],
        'sizes': ['2 Seater', '3 Seater'],
        'description': 'Scandinavian sofa',
        'features': ['Sturdy wooden frame'],
        'specifications': {'Brand': 'FurniHome'},
      });

      expect(product.id, 'prod-sofa');
      expect(product.categoryId, 'furniture');
      expect(product.category, 'Furniture');
      expect(product.subcategoryId, 'sofas-sectionals');
      expect(product.subcategory, 'Sofas & Sectionals');
      expect(product.brand, 'FurniHome');
      expect(product.sku, 'FH-SF-001');
      expect(product.discountPercent, 24);
      expect(product.images, [
        'https://ttbilling.in/surexoglobal/uploads/products/sofa.jpg',
        'https://ttbilling.in/surexoglobal/uploads/products/sofa2.jpg',
      ]);
      expect(product.materials, ['Fabric', 'Leather']);
      expect(product.sizes, ['2 Seater', '3 Seater']);
      expect(product.features, ['Sturdy wooden frame']);
    });

    test('parses Category with live API subcategories', () {
      final cat = ProductCategory.fromJson({
        'id': 'furniture',
        'name': 'Furniture',
        'icon': 'sofa',
        'count': 4,
        'image': './uploads/categories/furniture.jpg',
        'description': 'Modern sofas and tables',
        'subcategories': [
          {
            'id': 'sofas-sectionals',
            'categoryId': 'furniture',
            'categoryName': 'Furniture',
            'name': 'Sofas & Sectionals',
            'image': './uploads/subcategories/sofas.jpg',
            'count': 1,
            'sortOrder': 1,
          },
        ],
      });

      expect(cat.id, 'furniture');
      expect(
        cat.image,
        'https://ttbilling.in/surexoglobal/uploads/categories/furniture.jpg',
      );
      expect(cat.subcategories.length, 1);
      expect(cat.subcategories.first.id, 'sofas-sectionals');
      expect(cat.subcategories.first.categoryId, 'furniture');
      expect(
        cat.subcategories.first.image,
        'https://ttbilling.in/surexoglobal/uploads/subcategories/sofas.jpg',
      );
    });

    test('parses OrderModel with API date format "Nov 10, 2026"', () {
      final order = OrderModel.fromJson({
        'id': '#1005',
        'date': 'Nov 10, 2026',
        'customerName': 'Nivetha Raman',
        'customerEmail': 'nivetha@gmail.com',
        'productName': 'Modern Fabric Sofa',
        'category': 'Furniture',
        'quantity': 1,
        'subtotal': 24999,
        'total': 24999,
        'paymentMethod': 'upi',
        'paymentStatus': 'Paid',
        'orderStatus': 'Delivered',
        'trackingStep': 5,
        'address': 'Chennai',
        'items': [],
      });

      expect(order.orderNumber, '#1005');
      expect(order.date, DateTime(2026, 11, 10));
      expect(order.dateDisplay, 'Nov 10, 2026');
      expect(order.status, OrderStatus.delivered);
      expect(order.paymentStatus, 'Paid');
      expect(order.trackingTimeline.length, 5);
    });

    test('parses CustomProductRequest with "08-10-2026" date and ./uploads/requests path', () {
      final req = CustomProductRequest.fromJson({
        'id': 'PRQ-1007',
        'date': '08-10-2026',
        'productName': 'Custom Chair',
        'category': 'Furniture',
        'subcategory': 'Chairs & Seating',
        'budget': 15000,
        'quantity': 4,
        'requirements': 'Dark walnut',
        'status': 'Under Review',
        'images': ['./uploads/requests/chair.jpg'],
      });

      expect(req.id, 'PRQ-1007');
      expect(req.createdAt, DateTime(2026, 10, 8));
      expect(req.dateDisplay, '08-10-2026');
      expect(req.images, [
        'https://ttbilling.in/surexoglobal/uploads/requests/chair.jpg',
      ]);
    });

    test('parses CartItem, CouponModel, ProductReview, and FaqItem', () {
      final cartItem = CartItem.fromJson({
        'id': 'prod-sofa',
        'name': 'Modern Fabric Sofa',
        'price': 24999,
        'quantity': 2,
        'selectedColor': '#808080',
        'selectedMaterial': 'Fabric',
        'selectedSize': '3 Seater',
      });
      expect(cartItem.quantity, 2);
      expect(cartItem.selectedMaterial, 'Fabric');
      expect(cartItem.selectedConfiguration, '3 Seater');
      expect(cartItem.toJson()['selectedSize'], '3 Seater');

      final coupon = CouponModel.fromJson({
        'id': 'CPN-002',
        'code': 'surexo10',
        'discountType': 'percentage',
        'discountValue': 10,
        'minOrderAmount': 999,
        'status': 'Active',
      });
      expect(coupon.code, 'SUREXO10');
      expect(coupon.calculateDiscount(2500), 250);

      final review = ProductReview.fromJson({
        'id': 1,
        'productId': 'prod-sofa',
        'productName': 'Modern Fabric Sofa',
        'name': 'Priya S.',
        'rating': 5,
        'title': 'Great',
        'comment': 'Loved it',
        'avatar': './uploads/avatars/priya.jpg',
        'date': 'Nov 10, 2026',
        'status': 'Approved',
      });
      expect(
        review.avatar,
        'https://ttbilling.in/surexoglobal/uploads/avatars/priya.jpg',
      );

      final faq = FaqItem.fromJson({
        'id': 1,
        'question': 'How to order?',
        'answer': 'Add to cart and checkout.',
      });
      expect(faq.id, 1);
      expect(faq.question, 'How to order?');
    });
  });
}
