// ignore_for_file: avoid_print
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:surexoglobal/core/constants/api_endpoints.dart';
import 'package:surexoglobal/services/api_service.dart';

class _RealHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _RealHttpOverrides();

  final apiService = ApiService.instance;
  final results = <String, bool>{};

  setUpAll(() {
    print('\n======================================================');
    print('  SUREXOGLOBAL LIVE API INTEGRATION TEST SUITE');
    print('  Base URL: ${ApiEndpoints.baseUrl}');
    print('======================================================\n');
  });

  tearDownAll(() {
    print('\n======================================================');
    print('          FINAL SCREEN API COMPLETION MATRIX          ');
    print('======================================================');
    results.forEach((screen, passed) {
      final status = passed ? '[YES]' : '[NO]';
      print('${screen.padRight(44)} : $status');
    });
    print('======================================================\n');
  });

  group('0. System & Health API', () {
    test('Health API endpoint', () async {
      final res = await apiService.checkHealth();
      expect(res.statusCode, inInclusiveRange(200, 299));
      results['System Health Endpoint'] = res.isOk;
    });
  });

  group('1. HomeScreen Integration (Catalog, Categories, Subcategories)', () {
    test('Bootstrap API (/website/bootstrap.php)', () async {
      final res = await apiService.getBootstrap();
      expect(res.isOk, isTrue);
      expect(res.data, isNotNull);
      results['HomeScreen (Bootstrap API)'] = res.isOk;
    });

    test('Products API (/website/products.php)', () async {
      final res = await apiService.getProducts();
      expect(res.isOk, isTrue);
      expect(res.data, isNotNull);
      results['HomeScreen (Products List API)'] = res.isOk;
    });

    test('Categories API (/website/categories.php)', () async {
      final res = await apiService.getCategories();
      expect(res.isOk, isTrue);
      expect(res.data, isNotNull);
      results['HomeScreen (Categories API)'] = res.isOk;
    });

    test('Subcategories API (/website/subcategories.php)', () async {
      final res = await apiService.getSubcategories(categoryId: 'furniture');
      expect(res.isOk, isTrue);
      expect(res.data, isNotNull);
      results['HomeScreen (Subcategories API)'] = res.isOk;
    });
  });

  group('2. ExploreScreen Integration (Search, Subcategory & Filters)', () {
    test('Product Search & Subcategory Filter API', () async {
      final searchRes = await apiService.getProducts(
        category: 'furniture',
        subcategory: 'sofas-sectionals',
        search: 'Sofa',
      );
      expect(searchRes.isOk, isTrue);
      results['ExploreScreen (Search & Filter API)'] = searchRes.isOk;
    });
  });

  group('3. ProductDetailScreen Integration (Detail & Reviews)', () {
    test('Product Detail & Reviews Fetching/Submission', () async {
      final detailRes = await apiService.getProductDetail('prod-sofa');
      expect(detailRes.statusCode, inInclusiveRange(200, 299));

      final getRes = await apiService.getProductReviews('prod-sofa');
      expect(getRes.isOk, isTrue);

      final postRes = await apiService.submitReview(
        productId: 'prod-sofa',
        productName: 'Modern Fabric Sofa',
        name: 'Test Reviewer',
        rating: 5.0,
        title: 'Outstanding Quality',
        comment: 'Super comfortable and fabric finish is top-notch.',
      );
      expect(postRes.statusCode, inInclusiveRange(200, 299));
      results['ProductDetailScreen (Detail & Reviews API)'] =
          detailRes.isOk && getRes.isOk && postRes.statusCode < 400;
    });
  });

  group('4. CartScreen Integration (Cart & Coupons)', () {
    test('Coupons Validation API (/website/coupons.php)', () async {
      final listRes = await apiService.getActiveCoupons();
      expect(listRes.statusCode, inInclusiveRange(200, 299));

      final couponCode = listRes.data != null && listRes.data!.isNotEmpty
          ? listRes.data!.first.code
          : 'SUREXO10';

      final res = await apiService.validateCoupon(
        code: couponCode,
        subtotal: 25000,
      );
      expect(res.statusCode, inInclusiveRange(200, 299));
      results['CartScreen (Coupons API)'] = res.statusCode < 400;
    });

    test('Cart CRUD Operations (/website/cart.php)', () async {
      final addRes = await apiService.addToCart(
        productId: 'prod-sofa',
        quantity: 1,
        selectedColor: '#808080',
        selectedMaterial: 'Fabric',
        selectedSize: '3 Seater',
      );
      expect(addRes.statusCode, inInclusiveRange(200, 299));

      final getRes = await apiService.getCart();
      expect(getRes.statusCode, inInclusiveRange(200, 299));

      results['CartScreen (Cart CRUD API)'] =
          addRes.statusCode < 400 && getRes.statusCode < 400;
    });
  });

  group('5. WishlistScreen Integration', () {
    test('Wishlist Get & Toggle API (/website/wishlist.php)', () async {
      final toggleRes = await apiService.toggleWishlist('prod-sofa');
      expect(toggleRes.statusCode, inInclusiveRange(200, 299));

      final getRes = await apiService.getWishlist();
      expect(getRes.statusCode, inInclusiveRange(200, 299));
      results['WishlistScreen (Wishlist API)'] =
          toggleRes.statusCode < 400 && getRes.statusCode < 400;
    });
  });

  group('6. CheckoutScreen Integration (Place Order)', () {
    test('Orders API - Place Order (/website/orders.php)', () async {
      final res = await apiService.placeOrder({
        'customerName': 'Nivetha Raman',
        'customerEmail': 'nivetha@gmail.com',
        'customerPhone': '+91 98765 43210',
        'deliveryAddress': 'No. 42, Anna Salai, Chennai, Tamil Nadu - 600002',
        'paymentMethod': 'upi',
        'deliveryType': 'standard',
        'items': [
          {
            'id': 'prod-sofa',
            'name': 'Modern Fabric Sofa',
            'categoryName': 'Furniture',
            'price': 24999,
            'quantity': 1,
            'selectedColor': '#808080',
            'selectedSize': '3 Seater',
            'image':
                'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=800&q=80',
          },
        ],
        'subtotal': 24999,
        'discountAmount': 2500,
        'shippingCost': 0,
        'taxAmount': 0,
        'totalPayable': 22499,
        'couponCode': 'SUREXO10',
      });
      expect(res.statusCode, inInclusiveRange(200, 299));
      results['CheckoutScreen (Place Order API)'] = res.statusCode < 400;
    });
  });

  group('7. TrackOrderScreen Integration', () {
    test('Orders API - Track Order by ID (/website/orders.php?id=...)', () async {
      final res = await apiService.trackOrder('#1005');
      expect(res.statusCode, inInclusiveRange(200, 299));
      results['TrackOrderScreen (Order Tracking API)'] = res.statusCode < 400;
    });
  });

  group('8. CustomRequestScreen Integration', () {
    test('Custom Requests Submit & Fetch (/website/custom_requests.php)', () async {
      final res = await apiService.submitCustomRequest({
        'fullName': 'Nivetha Raman',
        'email': 'nivetha@gmail.com',
        'mobile': '+91 98765 43210',
        'productName': 'Custom Teak Dining Table',
        'category': 'Furniture',
        'subcategory': 'Dining Tables',
        'budget': 16000,
        'quantity': 1,
        'requirements': 'Solid teak wood with natural finish.',
        'location': 'Chennai, Tamil Nadu',
        'contactPreference': 'WhatsApp',
        'images': [
          'https://images.unsplash.com/photo-1615066390971-03e4e1c36ddf?w=400&q=80',
        ],
      });
      expect(res.statusCode, inInclusiveRange(200, 299));

      final listRes = await apiService.getCustomRequests('nivetha@gmail.com');
      expect(listRes.statusCode, inInclusiveRange(200, 299));

      results['CustomRequestScreen (Custom Sourcing API)'] =
          res.statusCode < 400 && listRes.statusCode < 400;
    });
  });

  group('9. Auth Screens (Login, Register, Profile, Forgot Password)', () {
    test('Auth API (/website/auth.php)', () async {
      final testEmail =
          'user_${DateTime.now().millisecondsSinceEpoch}@example.com';
      const testPassword = 'Password@123';

      final regRes = await apiService.register(
        fullName: 'Test Customer',
        email: testEmail,
        mobile: '+91 91234 56789',
        password: testPassword,
      );
      expect(regRes.statusCode, inInclusiveRange(200, 299));

      final loginRes = await apiService.login(
        email: testEmail,
        password: testPassword,
      );
      expect(loginRes.statusCode, inInclusiveRange(200, 299));

      final meRes = await apiService.getProfile();
      expect(meRes.statusCode, inInclusiveRange(200, 299));

      final forgotRes = await apiService.forgotPassword(testEmail);
      expect(forgotRes.statusCode, inInclusiveRange(200, 299));

      await apiService.logout();

      results['RegisterScreen (Auth Register API)'] = regRes.statusCode < 400;
      results['LoginScreen (Auth Login & Me API)'] =
          loginRes.statusCode < 400 && meRes.statusCode < 400;
      results['ForgotPasswordScreen (Auth Reset API)'] =
          forgotRes.statusCode < 400;
    });
  });

  group('10. AccountScreen Integration (Orders & Support)', () {
    test('Customer Orders List API', () async {
      final ordersRes = await apiService.getOrders('nivetha@gmail.com');
      expect(ordersRes.statusCode, inInclusiveRange(200, 299));
      results['AccountScreen (Orders List API)'] = ordersRes.statusCode < 400;
    });

    test('Support Contact API (/website/contact.php)', () async {
      final contactRes = await apiService.submitContactMessage(
        fullName: 'Nivetha Raman',
        email: 'nivetha@gmail.com',
        mobile: '+91 98765 43210',
        subject: 'General Inquiry',
        message: 'Looking for bulk quotation on office furniture.',
      );
      expect(contactRes.statusCode, inInclusiveRange(200, 299));
      results['AccountScreen (Contact Support API)'] =
          contactRes.statusCode < 400;
    });
  });
}
