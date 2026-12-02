// ignore_for_file: avoid_print
import 'package:surexoglobal/core/constants/api_endpoints.dart';
import 'package:surexoglobal/core/network/api_client.dart';
import 'package:surexoglobal/services/api_service.dart';

Future<void> main() async {
  print('================================================================');
  print('       SUREXOGLOBAL LIVE API ENDPOINT VERIFICATION RUNNER       ');
  print('       Base URL: ${ApiEndpoints.baseUrl}                      ');
  print('================================================================\n');

  final api = ApiService.instance;
  final results = <String, bool>{};

  Future<void> testEndpoint(
    String name,
    Future<ApiResponse<dynamic>> Function() call,
  ) async {
    print('\n>>> Running Test: $name');
    try {
      final res = await call();
      final success = res.statusCode >= 200 && res.statusCode < 400;
      results[name] = success;
      print(
        '>>> Result for "$name": ${success ? "PASSED (Status ${res.statusCode})" : "FAILED (Status ${res.statusCode} - ${res.message})"}\n',
      );
    } catch (e) {
      results[name] = false;
      print('>>> Exception for "$name": $e\n');
    }
  }

  await testEndpoint('0. Health Check (/api/)', () => api.checkHealth());
  await testEndpoint(
    '1. Storefront Bootstrap (/website/bootstrap.php)',
    () => api.getBootstrap(),
  );
  await testEndpoint(
    '2. Products Catalog (/website/products.php)',
    () => api.getProducts(),
  );
  await testEndpoint(
    '3. Single Product Detail (/website/products.php?id=prod-sofa)',
    () => api.getProductDetail('prod-sofa'),
  );
  await testEndpoint(
    '4. Categories List (/website/categories.php)',
    () => api.getCategories(),
  );
  await testEndpoint(
    '5. Subcategories List (/website/subcategories.php)',
    () => api.getSubcategories(categoryId: 'furniture'),
  );
  await testEndpoint(
    '6. Explore Search & Subcategory Filter',
    () => api.getProducts(
      category: 'furniture',
      subcategory: 'sofas-sectionals',
      search: 'Sofa',
    ),
  );
  await testEndpoint(
    '7. Fetch Reviews (/website/reviews.php)',
    () => api.getProductReviews('prod-sofa'),
  );
  await testEndpoint(
    '8. Active Coupons (/website/coupons.php)',
    () => api.getActiveCoupons(),
  );
  await testEndpoint(
    '9. Validate Coupon (/website/coupons.php)',
    () => api.validateCoupon(code: 'SUREXO10', subtotal: 25000),
  );
  await testEndpoint(
    '10. Cart Add & Fetch (/website/cart.php)',
    () => api.addToCart(
      productId: 'prod-sofa',
      quantity: 1,
      selectedColor: '#808080',
      selectedMaterial: 'Fabric',
      selectedSize: '3 Seater',
    ),
  );
  await testEndpoint(
    '11. Wishlist Toggle (/website/wishlist.php)',
    () => api.toggleWishlist('prod-sofa'),
  );
  await testEndpoint(
    '12. Track Order (#1005)',
    () => api.trackOrder('#1005'),
  );
  await testEndpoint(
    '13. Customer Orders List (/website/orders.php?email=...)',
    () => api.getOrders('nivetha@gmail.com'),
  );
  await testEndpoint(
    '14. Custom Requests List (/website/custom_requests.php)',
    () => api.getCustomRequests('nivetha@gmail.com'),
  );

  print('================================================================');
  results.forEach((name, passed) {
    print('${passed ? "[PASS]" : "[FAIL]"} $name');
  });
  print('================================================================\n');
}
