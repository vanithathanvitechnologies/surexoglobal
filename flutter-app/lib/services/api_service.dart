import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/coupon.dart';
import '../models/custom_request.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/review.dart';

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  final ApiClient _client = ApiClient.instance;

  List<CartItem> _parseCartItems(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(CartItem.fromJson)
          .toList();
    }
    return <CartItem>[];
  }

  List<Product> _parseProducts(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(Product.fromJson)
          .toList();
    }
    return <Product>[];
  }

  // -------------------------------------------------------------
  // 0. API Health
  // -------------------------------------------------------------
  Future<ApiResponse<Map<String, dynamic>>> checkHealth() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.health,
      scope: ApiScope.website,
      parser: (data) => data is Map<String, dynamic> ? data : {'raw': data},
    );
  }

  // -------------------------------------------------------------
  // 1. Website API — Catalog & Storefront
  // -------------------------------------------------------------
  Future<ApiResponse<Map<String, dynamic>>> getBootstrap() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.bootstrap,
      scope: ApiScope.website,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<List<Product>>> getProducts({
    String? category,
    String? subcategory,
    String? search,
    String? brand,
    double? minPrice,
    double? maxPrice,
    bool? inStock,
    bool? trending,
    bool? bestSeller,
    String? sort,
  }) async {
    final queryParams = <String, dynamic>{};
    if (category != null &&
        category.isNotEmpty &&
        category != 'all' &&
        category != 'cat_all') {
      queryParams['category'] = category;
    }
    if (subcategory != null &&
        subcategory.isNotEmpty &&
        subcategory != 'all') {
      queryParams['subcategory'] = subcategory;
    }
    if (search != null && search.trim().isNotEmpty) {
      queryParams['search'] = search.trim();
    }
    if (brand != null && brand.trim().isNotEmpty) {
      queryParams['brand'] = brand.trim();
    }
    if (minPrice != null) queryParams['minPrice'] = minPrice;
    if (maxPrice != null) queryParams['maxPrice'] = maxPrice;
    if (inStock != null) queryParams['inStock'] = inStock.toString();
    if (trending != null) queryParams['trending'] = trending.toString();
    if (bestSeller != null) queryParams['bestSeller'] = bestSeller.toString();
    if (sort != null && sort.isNotEmpty) queryParams['sort'] = sort;

    return _client.get<List<Product>>(
      ApiEndpoints.products,
      queryParams: queryParams.isNotEmpty ? queryParams : null,
      scope: ApiScope.website,
      parser: _parseProducts,
    );
  }

  Future<ApiResponse<Product>> getProductDetail(String id) async {
    return _client.get<Product>(
      ApiEndpoints.products,
      queryParams: {'id': id},
      scope: ApiScope.website,
      parser: (data) {
        if (data is Map<String, dynamic>) {
          return Product.fromJson(data);
        }
        throw Exception('Invalid product payload');
      },
    );
  }

  Future<ApiResponse<List<ProductCategory>>> getCategories() async {
    return _client.get<List<ProductCategory>>(
      ApiEndpoints.categories,
      scope: ApiScope.website,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(ProductCategory.fromJson)
              .toList();
        }
        return <ProductCategory>[];
      },
    );
  }

  Future<ApiResponse<List<ProductSubcategory>>> getSubcategories({
    String? categoryId,
  }) async {
    final params = <String, dynamic>{};
    if (categoryId != null &&
        categoryId.isNotEmpty &&
        categoryId != 'all' &&
        categoryId != 'cat_all') {
      params['categoryId'] = categoryId;
    }
    return _client.get<List<ProductSubcategory>>(
      ApiEndpoints.subcategories,
      queryParams: params.isNotEmpty ? params : null,
      scope: ApiScope.website,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(ProductSubcategory.fromJson)
              .toList();
        }
        return <ProductSubcategory>[];
      },
    );
  }

  Future<ApiResponse<List<ProductReview>>> getProductReviews([
    String? productId,
  ]) async {
    return _client.get<List<ProductReview>>(
      ApiEndpoints.reviews,
      queryParams: productId != null && productId.isNotEmpty
          ? {'productId': productId}
          : null,
      scope: ApiScope.website,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(ProductReview.fromJson)
              .toList();
        }
        return <ProductReview>[];
      },
    );
  }

  Future<ApiResponse<ProductReview>> submitReview({
    required String productId,
    required String productName,
    required String name,
    required double rating,
    required String title,
    required String comment,
    String? avatar,
  }) async {
    return _client.post<ProductReview>(
      ApiEndpoints.reviews,
      scope: ApiScope.website,
      body: {
        'productId': productId,
        'productName': productName,
        'name': name,
        'rating': rating,
        'title': title,
        'comment': comment,
        if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
      },
      parser: (data) {
        if (data is Map<String, dynamic>) {
          final reviewJson = data['review'] ?? data;
          return ProductReview.fromJson(reviewJson as Map<String, dynamic>);
        }
        throw Exception('Invalid review submission response');
      },
    );
  }

  // -------------------------------------------------------------
  // 2. Website API — Cart, Wishlist & Coupons
  // -------------------------------------------------------------
  Future<ApiResponse<List<CouponModel>>> getActiveCoupons() async {
    return _client.get<List<CouponModel>>(
      ApiEndpoints.coupons,
      scope: ApiScope.website,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(CouponModel.fromJson)
              .toList();
        }
        return <CouponModel>[];
      },
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> validateCoupon({
    required String code,
    required double subtotal,
  }) async {
    return _client.post<Map<String, dynamic>>(
      ApiEndpoints.coupons,
      scope: ApiScope.website,
      body: {'code': code.trim().toUpperCase(), 'subtotal': subtotal},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<List<CartItem>>> getCart() async {
    return _client.get<List<CartItem>>(
      ApiEndpoints.cart,
      scope: ApiScope.website,
      parser: _parseCartItems,
    );
  }

  Future<ApiResponse<List<CartItem>>> addToCart({
    required String productId,
    int quantity = 1,
    String? selectedColor,
    String? selectedMaterial,
    String? selectedSize,
  }) async {
    return _client.post<List<CartItem>>(
      ApiEndpoints.cart,
      scope: ApiScope.website,
      body: {
        'productId': productId,
        'quantity': quantity,
        if (selectedColor != null && selectedColor.isNotEmpty)
          'selectedColor': selectedColor,
        if (selectedMaterial != null && selectedMaterial.isNotEmpty)
          'selectedMaterial': selectedMaterial,
        if (selectedSize != null && selectedSize.isNotEmpty)
          'selectedSize': selectedSize,
      },
      parser: _parseCartItems,
    );
  }

  Future<ApiResponse<List<CartItem>>> updateCartQuantity({
    required String productId,
    required int quantity,
  }) async {
    return _client.put<List<CartItem>>(
      ApiEndpoints.cart,
      scope: ApiScope.website,
      body: {'productId': productId, 'quantity': quantity},
      parser: _parseCartItems,
    );
  }

  Future<ApiResponse<List<CartItem>>> syncCartBulk(
    List<Map<String, dynamic>> items,
  ) async {
    return _client.put<List<CartItem>>(
      ApiEndpoints.cart,
      scope: ApiScope.website,
      body: {'items': items},
      parser: _parseCartItems,
    );
  }

  Future<ApiResponse<List<CartItem>>> removeFromCart({
    String? productId,
  }) async {
    return _client.delete<List<CartItem>>(
      ApiEndpoints.cart,
      scope: ApiScope.website,
      queryParams: productId != null && productId.isNotEmpty
          ? {'productId': productId}
          : null,
      parser: _parseCartItems,
    );
  }

  Future<ApiResponse<List<Product>>> getWishlist() async {
    return _client.get<List<Product>>(
      ApiEndpoints.wishlist,
      scope: ApiScope.website,
      parser: _parseProducts,
    );
  }

  Future<ApiResponse<List<Product>>> toggleWishlist(String productId) async {
    return _client.post<List<Product>>(
      ApiEndpoints.wishlist,
      scope: ApiScope.website,
      body: {'productId': productId},
      parser: _parseProducts,
    );
  }

  Future<ApiResponse<List<Product>>> syncWishlistBulk(
    List<String> productIds,
  ) async {
    return _client.put<List<Product>>(
      ApiEndpoints.wishlist,
      scope: ApiScope.website,
      body: {'productIds': productIds},
      parser: _parseProducts,
    );
  }

  Future<ApiResponse<List<Product>>> removeFromWishlist([
    String? productId,
  ]) async {
    return _client.delete<List<Product>>(
      ApiEndpoints.wishlist,
      scope: ApiScope.website,
      queryParams: productId != null && productId.isNotEmpty
          ? {'productId': productId}
          : null,
      parser: _parseProducts,
    );
  }

  // -------------------------------------------------------------
  // 3. Website API — Orders, Custom Requests, Uploads & Contact
  // -------------------------------------------------------------
  Future<ApiResponse<List<OrderModel>>> getOrders([String? email]) async {
    return _client.get<List<OrderModel>>(
      ApiEndpoints.orders,
      scope: ApiScope.website,
      queryParams: email != null && email.trim().isNotEmpty
          ? {'email': email.trim()}
          : null,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(OrderModel.fromJson)
              .toList();
        }
        return <OrderModel>[];
      },
    );
  }

  Future<ApiResponse<OrderModel>> trackOrder(String orderId) async {
    return _client.get<OrderModel>(
      ApiEndpoints.orders,
      scope: ApiScope.website,
      queryParams: {'id': orderId.trim()},
      parser: (data) {
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
        throw Exception('Invalid order tracking response');
      },
    );
  }

  Future<ApiResponse<OrderModel>> placeOrder(
    Map<String, dynamic> orderPayload,
  ) async {
    return _client.post<OrderModel>(
      ApiEndpoints.orders,
      scope: ApiScope.website,
      body: orderPayload,
      parser: (data) {
        if (data is Map<String, dynamic>) {
          return OrderModel.fromJson(data);
        }
        throw Exception('Invalid order placement response');
      },
    );
  }

  Future<ApiResponse<List<CustomProductRequest>>> getCustomRequests([
    String? email,
  ]) async {
    return _client.get<List<CustomProductRequest>>(
      ApiEndpoints.customRequests,
      scope: ApiScope.website,
      queryParams: email != null && email.trim().isNotEmpty
          ? {'email': email.trim()}
          : null,
      parser: (data) {
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map(CustomProductRequest.fromJson)
              .toList();
        }
        return <CustomProductRequest>[];
      },
    );
  }

  Future<ApiResponse<CustomProductRequest>> getCustomRequestById(
    String id,
  ) async {
    return _client.get<CustomProductRequest>(
      ApiEndpoints.customRequests,
      scope: ApiScope.website,
      queryParams: {'id': id.trim()},
      parser: (data) {
        if (data is Map<String, dynamic>) {
          return CustomProductRequest.fromJson(data);
        }
        throw Exception('Invalid custom request response');
      },
    );
  }

  Future<ApiResponse<CustomProductRequest>> submitCustomRequest(
    Map<String, dynamic> requestPayload,
  ) async {
    return _client.post<CustomProductRequest>(
      ApiEndpoints.customRequests,
      scope: ApiScope.website,
      body: requestPayload,
      parser: (data) {
        if (data is Map<String, dynamic>) {
          return CustomProductRequest.fromJson(data);
        }
        throw Exception('Invalid custom request response');
      },
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> uploadFile(
    String filePath, {
    String folder = 'requests',
  }) async {
    return _client.uploadFile(
      url: ApiEndpoints.upload,
      folder: folder,
      filePath: filePath,
      scope: ApiScope.website,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> uploadFileBytes(
    List<int> bytes, {
    required String fileName,
    String folder = 'requests',
  }) {
    return _client.uploadFileBytes(
      url: ApiEndpoints.upload,
      folder: folder,
      fileName: fileName,
      bytes: bytes,
      scope: ApiScope.website,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> submitContactMessage({
    required String fullName,
    required String email,
    required String mobile,
    required String subject,
    required String message,
  }) async {
    return _client.post<Map<String, dynamic>>(
      ApiEndpoints.contact,
      scope: ApiScope.website,
      body: {
        'fullName': fullName,
        'email': email,
        'mobile': mobile,
        'subject': subject,
        'message': message,
      },
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  // -------------------------------------------------------------
  // 4. Website API — Customer Auth & Account
  // -------------------------------------------------------------
  Future<ApiResponse<Map<String, dynamic>>> register({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
    String? city,
    String? state,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'register'},
      body: {
        'fullName': fullName,
        'email': email,
        'mobile': mobile,
        'password': password,
        if (city != null && city.isNotEmpty) 'city': city,
        if (state != null && state.isNotEmpty) 'state': state,
      },
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.isOk && response.data != null) {
      final token = response.data!['token']?.toString();
      if (token != null && token.isNotEmpty) {
        _client.setCustomerToken(token);
      }
    }

    return response;
  }

  Future<ApiResponse<Map<String, dynamic>>> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'login'},
      body: {'email': email, 'password': password},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );

    if (response.isOk && response.data != null) {
      final token = response.data!['token']?.toString();
      if (token != null && token.isNotEmpty) {
        _client.setCustomerToken(token);
      }
    }

    return response;
  }

  Future<ApiResponse<Map<String, dynamic>>> getProfile() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'me'},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> updateProfile({
    required String name,
    required String email,
    required String mobile,
    String? city,
    String? state,
    String? avatar,
  }) async {
    return _client.put<Map<String, dynamic>>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'profile'},
      body: {
        'name': name,
        'email': email,
        'mobile': mobile,
        if (city != null && city.isNotEmpty) 'city': city,
        if (state != null && state.isNotEmpty) 'state': state,
        if (avatar != null && avatar.isNotEmpty) 'avatar': avatar,
      },
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<dynamic>> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    return _client.post<dynamic>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'change_password'},
      body: {
        'email': email,
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      },
    );
  }

  Future<ApiResponse<dynamic>> forgotPassword(String email) async {
    return _client.post<dynamic>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'forgot_password'},
      body: {'email': email},
    );
  }

  Future<ApiResponse<dynamic>> logout() async {
    final response = await _client.post<dynamic>(
      ApiEndpoints.auth,
      scope: ApiScope.website,
      queryParams: {'action': 'logout'},
    );
    _client.setCustomerToken(null);
    _client.resetSessionKey();
    return response;
  }

  // -------------------------------------------------------------
  // 5. Admin Portal API — Complete CRUD & Analytics Coverage
  // -------------------------------------------------------------
  Future<ApiResponse<Map<String, dynamic>>> adminLogin({
    required String email,
    required String password,
    bool remember = true,
  }) async {
    final response = await _client.post<Map<String, dynamic>>(
      ApiEndpoints.adminAuth,
      scope: ApiScope.admin,
      queryParams: {'action': 'login'},
      body: {'email': email, 'password': password, 'remember': remember},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
    if (response.isOk && response.data != null) {
      final token = response.data!['token']?.toString();
      if (token != null && token.isNotEmpty) {
        _client.setAdminToken(token);
      }
    }
    return response;
  }

  Future<ApiResponse<dynamic>> adminLogout() async {
    final response = await _client.post<dynamic>(
      ApiEndpoints.adminAuth,
      scope: ApiScope.admin,
      queryParams: {'action': 'logout'},
    );
    _client.setAdminToken(null);
    return response;
  }

  Future<ApiResponse<Map<String, dynamic>>> adminMe() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.adminAuth,
      scope: ApiScope.admin,
      queryParams: {'action': 'me'},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminBootstrap() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.adminBootstrap,
      scope: ApiScope.admin,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminGetDashboard() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.adminDashboard,
      scope: ApiScope.admin,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<List<Product>>> adminGetProducts() async {
    return _client.get<List<Product>>(
      ApiEndpoints.adminProducts,
      scope: ApiScope.admin,
      parser: _parseProducts,
    );
  }

  Future<ApiResponse<Product>> adminAddProduct(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<Product>(
      ApiEndpoints.adminProducts,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<Product>> adminUpdateProduct(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<Product>(
      ApiEndpoints.adminProducts,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<Product>> adminToggleProductStock(
    String id, {
    bool? inStock,
  }) async {
    return _client.patch<Product>(
      ApiEndpoints.adminProducts,
      scope: ApiScope.admin,
      queryParams: {'id': id, 'action': 'toggle_stock'},
      body: {'id': id, 'inStock': ?inStock},
      parser: (data) => Product.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteProduct(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminProducts,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<ProductCategory>>> adminGetCategories() async {
    return _client.get<List<ProductCategory>>(
      ApiEndpoints.adminCategories,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(ProductCategory.fromJson)
                .toList()
          : <ProductCategory>[],
    );
  }

  Future<ApiResponse<ProductCategory>> adminAddCategory(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<ProductCategory>(
      ApiEndpoints.adminCategories,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) => ProductCategory.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<ProductCategory>> adminUpdateCategory(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<ProductCategory>(
      ApiEndpoints.adminCategories,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) => ProductCategory.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteCategory(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminCategories,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<ProductSubcategory>>> adminGetSubcategories({
    String? categoryId,
  }) async {
    return _client.get<List<ProductSubcategory>>(
      ApiEndpoints.adminSubcategories,
      scope: ApiScope.admin,
      queryParams: categoryId != null && categoryId.isNotEmpty
          ? {'categoryId': categoryId}
          : null,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(ProductSubcategory.fromJson)
                .toList()
          : <ProductSubcategory>[],
    );
  }

  Future<ApiResponse<ProductSubcategory>> adminAddSubcategory(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<ProductSubcategory>(
      ApiEndpoints.adminSubcategories,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) =>
          ProductSubcategory.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<ProductSubcategory>> adminUpdateSubcategory(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<ProductSubcategory>(
      ApiEndpoints.adminSubcategories,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) =>
          ProductSubcategory.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteSubcategory(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminSubcategories,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<OrderModel>>> adminGetOrders() async {
    return _client.get<List<OrderModel>>(
      ApiEndpoints.adminOrders,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(OrderModel.fromJson)
                .toList()
          : <OrderModel>[],
    );
  }

  Future<ApiResponse<OrderModel>> adminUpdateOrder(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<OrderModel>(
      ApiEndpoints.adminOrders,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) => OrderModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteOrder(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminOrders,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<ProductReview>>> adminGetReviews() async {
    return _client.get<List<ProductReview>>(
      ApiEndpoints.adminReviews,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(ProductReview.fromJson)
                .toList()
          : <ProductReview>[],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminAddReview(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<Map<String, dynamic>>(
      ApiEndpoints.adminReviews,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUpdateReview(
    int id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<Map<String, dynamic>>(
      ApiEndpoints.adminReviews,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteReview(int id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminReviews,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<CustomProductRequest>>> adminGetRequests() async {
    return _client.get<List<CustomProductRequest>>(
      ApiEndpoints.adminRequests,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(CustomProductRequest.fromJson)
                .toList()
          : <CustomProductRequest>[],
    );
  }

  Future<ApiResponse<CustomProductRequest>> adminUpdateRequest(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<CustomProductRequest>(
      ApiEndpoints.adminRequests,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) =>
          CustomProductRequest.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteRequest(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminRequests,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> adminGetCustomers() async {
    return _client.get<List<Map<String, dynamic>>>(
      ApiEndpoints.adminCustomers,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminAddCustomer(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<Map<String, dynamic>>(
      ApiEndpoints.adminCustomers,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUpdateCustomer(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<Map<String, dynamic>>(
      ApiEndpoints.adminCustomers,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteCustomer(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminCustomers,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<CouponModel>>> adminGetCoupons() async {
    return _client.get<List<CouponModel>>(
      ApiEndpoints.adminCoupons,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data
                .whereType<Map<String, dynamic>>()
                .map(CouponModel.fromJson)
                .toList()
          : <CouponModel>[],
    );
  }

  Future<ApiResponse<CouponModel>> adminAddCoupon(
    Map<String, dynamic> payload,
  ) async {
    return _client.post<CouponModel>(
      ApiEndpoints.adminCoupons,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) => CouponModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<CouponModel>> adminUpdateCoupon(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _client.put<CouponModel>(
      ApiEndpoints.adminCoupons,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, ...payload},
      parser: (data) => CouponModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteCoupon(String id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminCoupons,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<List<Map<String, dynamic>>>> adminGetMessages() async {
    return _client.get<List<Map<String, dynamic>>>(
      ApiEndpoints.adminMessages,
      scope: ApiScope.admin,
      parser: (data) => data is List
          ? data.whereType<Map<String, dynamic>>().toList()
          : <Map<String, dynamic>>[],
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUpdateMessage(
    int id,
    String status,
  ) async {
    return _client.put<Map<String, dynamic>>(
      ApiEndpoints.adminMessages,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id, 'status': status},
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<dynamic>> adminDeleteMessage(int id) async {
    return _client.delete<dynamic>(
      ApiEndpoints.adminMessages,
      scope: ApiScope.admin,
      queryParams: {'id': id},
      body: {'id': id},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminGetSettings() async {
    return _client.get<Map<String, dynamic>>(
      ApiEndpoints.adminSettings,
      scope: ApiScope.admin,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUpdateSettings(
    Map<String, dynamic> payload,
  ) async {
    return _client.put<Map<String, dynamic>>(
      ApiEndpoints.adminSettings,
      scope: ApiScope.admin,
      body: payload,
      parser: (data) =>
          data is Map<String, dynamic> ? data : <String, dynamic>{},
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUploadFile(
    String filePath, {
    String folder = 'products',
  }) async {
    return _client.uploadFile(
      url: ApiEndpoints.adminUpload,
      folder: folder,
      filePath: filePath,
      scope: ApiScope.admin,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> adminUploadFileBytes(
    List<int> bytes, {
    required String fileName,
    String folder = 'products',
  }) {
    return _client.uploadFileBytes(
      url: ApiEndpoints.adminUpload,
      folder: folder,
      fileName: fileName,
      bytes: bytes,
      scope: ApiScope.admin,
    );
  }
}
