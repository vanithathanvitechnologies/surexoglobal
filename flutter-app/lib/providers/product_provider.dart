import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/coupon.dart';
import '../models/custom_request.dart';
import '../models/faq.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/review.dart';
import '../services/api_service.dart';

class StorefrontBootstrapBundle {
  final List<Product> products;
  final List<ProductCategory> categories;
  final List<ProductSubcategory> subcategories;
  final List<CouponModel> coupons;
  final List<FaqItem> faqs;
  final List<OrderModel> orders;
  final List<CustomProductRequest> customRequests;
  final List<CartItem> cart;
  final List<Product> wishlist;
  final Map<String, dynamic>? user;

  const StorefrontBootstrapBundle({
    required this.products,
    required this.categories,
    required this.subcategories,
    required this.coupons,
    required this.faqs,
    required this.orders,
    required this.customRequests,
    required this.cart,
    required this.wishlist,
    required this.user,
  });
}

class ProductProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;

  bool _isLoading = false;
  bool _isExploreLoading = false;
  String? _errorMessage;
  String? _lastActionMessage;

  List<ProductCategory> _homeCategories = [];
  List<ProductSubcategory> _allSubcategories = [];
  List<Product> _allProducts = [];
  List<Product>? _exploreApiProducts;
  List<CouponModel> _coupons = [];
  List<FaqItem> _faqs = [];
  final Map<String, List<ProductReview>> _productReviews = {};

  int _exploreRequestSeq = 0;

  // Explore screen filter state
  String _selectedCategoryId = 'all';
  String? _selectedExploreSubcategoryId;
  String _searchQuery = '';
  bool _filterInStock = false;
  double _minRating = 0.0;
  int _minDiscount = 0;
  String _selectedSort = 'recommended';

  // Home screen category + subcategory + live search state
  String? _selectedHomeCategoryId;
  String? _selectedHomeSubcategoryId;
  String _homeSearchQuery = '';

  ProductProvider() {
    initStorefront();
  }

  bool get isLoading => _isLoading;
  bool get isExploreLoading => _isExploreLoading;
  String? get errorMessage => _errorMessage;
  String? get lastActionMessage => _lastActionMessage;

  /// Categories for Explore screen (includes 'All')
  List<ProductCategory> get categories => [
    ProductCategory(
      id: 'all',
      name: 'All',
      icon: Icons.grid_view_rounded,
      emoji: '✨',
      count: _allProducts.length,
    ),
    ..._homeCategories,
  ];

  /// Top-row Categories for Home screen (excludes 'all')
  List<ProductCategory> get homeCategories => _homeCategories;
  List<ProductSubcategory> get allSubcategories => _allSubcategories;

  String? get selectedHomeCategoryId => _selectedHomeCategoryId;
  String? get selectedHomeSubcategoryId => _selectedHomeSubcategoryId;
  String get homeSearchQuery => _homeSearchQuery;

  ProductCategory? get selectedHomeCategory {
    if (_selectedHomeCategoryId == null) return null;
    for (final c in _homeCategories) {
      if (c.id == _selectedHomeCategoryId) return c;
    }
    return null;
  }

  List<ProductSubcategory> get activeHomeSubcategories {
    final cat = selectedHomeCategory;
    if (cat == null) return const [];
    if (cat.subcategories.isNotEmpty) return cat.subcategories;
    return _allSubcategories
        .where((s) => s.categoryId.toLowerCase() == cat.id.toLowerCase())
        .toList();
  }

  List<CouponModel> get coupons => _coupons;
  List<FaqItem> get faqs => _faqs;

  String get promoBadgeText {
    if (_coupons.isNotEmpty) {
      final c = _coupons.first;
      if (c.discountType.toLowerCase().contains('percent')) {
        return 'Extra ${c.discountValue.toInt()}% OFF • ${c.code}';
      }
      return 'Flat ₹${c.discountValue.toInt()} OFF • ${c.code}';
    }
    return 'Explore Great Deals';
  }

  String get selectedCategoryId => _selectedCategoryId;
  String? get selectedExploreSubcategoryId => _selectedExploreSubcategoryId;

  ProductCategory? get selectedExploreCategory {
    if (_selectedCategoryId == 'all' || _selectedCategoryId == 'cat_all') {
      return null;
    }
    for (final category in _homeCategories) {
      if (category.id == _selectedCategoryId) return category;
    }
    return null;
  }

  List<ProductSubcategory> get activeExploreSubcategories {
    final cat = selectedExploreCategory;
    if (cat == null) return const [];
    if (cat.subcategories.isNotEmpty) return cat.subcategories;
    return _allSubcategories
        .where((s) => s.categoryId.toLowerCase() == cat.id.toLowerCase())
        .toList();
  }

  String get searchQuery => _searchQuery;
  bool get filterInStock => _filterInStock;
  double get minRating => _minRating;
  int get minDiscount => _minDiscount;
  String get selectedSort => _selectedSort;

  List<Product> get allProducts => _allProducts;

  List<Product> get trendingProducts =>
      _allProducts.where((p) => p.isTrending).toList();

  bool _matchesCategory(Product product, ProductCategory cat) {
    final cId = cat.id.toLowerCase();
    final cName = cat.name.toLowerCase();
    if (product.categoryId.isNotEmpty &&
        product.categoryId.toLowerCase() == cId) {
      return true;
    }
    final pCat = product.category.toLowerCase();
    return pCat == cName || pCat == cId;
  }

  bool _matchesSubcategory(Product product, ProductSubcategory sub) {
    final sId = sub.id.toLowerCase();
    final sName = sub.name.replaceAll('\n', ' ').trim().toLowerCase();
    if (product.subcategoryId.isNotEmpty &&
        product.subcategoryId.toLowerCase() == sId) {
      return true;
    }
    final pSub = product.subcategory.trim().toLowerCase();
    return pSub.isNotEmpty && (pSub == sName || pSub == sId);
  }

  List<Product> _applySort(List<Product> items) {
    final list = List<Product>.from(items);
    switch (_selectedSort) {
      case 'price-low':
      case 'price_asc':
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price-high':
      case 'price_desc':
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'rating':
        list.sort((a, b) {
          final r = b.rating.compareTo(a.rating);
          return r != 0 ? r : b.reviewCount.compareTo(a.reviewCount);
        });
        break;
      default:
        break;
    }
    return list;
  }

  /// Filtered products specifically for Home screen (Category + Subcategory + Home Search)
  List<Product> get homeFilteredProducts {
    final activeCat = selectedHomeCategory;
    ProductSubcategory? activeSub;
    if (activeCat != null && _selectedHomeSubcategoryId != null) {
      for (final s in activeHomeSubcategories) {
        if (s.id == _selectedHomeSubcategoryId) {
          activeSub = s;
          break;
        }
      }
    }

    return _allProducts.where((product) {
      if (_homeSearchQuery.isNotEmpty) {
        final q = _homeSearchQuery.toLowerCase();
        final match =
            product.title.toLowerCase().contains(q) ||
            product.id.toLowerCase().contains(q) ||
            product.sku.toLowerCase().contains(q) ||
            product.brand.toLowerCase().contains(q) ||
            product.category.toLowerCase().contains(q) ||
            product.subcategory.toLowerCase().contains(q) ||
            product.description.toLowerCase().contains(q);
        if (!match) return false;
      }

      if (activeCat != null && !_matchesCategory(product, activeCat)) {
        return false;
      }

      if (activeSub != null && !_matchesSubcategory(product, activeSub)) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Filtered products for Explore screen (backed by `api/website/products.php` + local filters)
  List<Product> get filteredProducts {
    final source = _exploreApiProducts ?? _allProducts;
    final activeCategory = selectedExploreCategory;
    ProductSubcategory? activeSubcategory;
    if (activeCategory != null && _selectedExploreSubcategoryId != null) {
      for (final subcategory in activeExploreSubcategories) {
        if (subcategory.id == _selectedExploreSubcategoryId) {
          activeSubcategory = subcategory;
          break;
        }
      }
    }

    final filtered = source.where((product) {
      if (activeCategory != null &&
          !_matchesCategory(product, activeCategory)) {
        return false;
      }

      if (activeSubcategory != null &&
          !_matchesSubcategory(product, activeSubcategory)) {
        return false;
      }

      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        final matchTitle = product.title.toLowerCase().contains(query);
        final matchId = product.id.toLowerCase().contains(query);
        final matchSku = product.sku.toLowerCase().contains(query);
        final matchBrand = product.brand.toLowerCase().contains(query);
        final matchCat = product.category.toLowerCase().contains(query);
        final matchSub = product.subcategory.toLowerCase().contains(query);
        final matchDesc = product.description.toLowerCase().contains(query);
        if (!matchTitle &&
            !matchId &&
            !matchSku &&
            !matchBrand &&
            !matchCat &&
            !matchSub &&
            !matchDesc) {
          return false;
        }
      }

      if (_filterInStock && !product.inStock) return false;
      if (product.rating < _minRating) return false;
      if (product.discountPercent < _minDiscount) return false;

      return true;
    }).toList();

    return _applySort(filtered);
  }

  void _applyCategoriesAndSubcategories(
    List<ProductCategory> apiCategories, [
    List<ProductSubcategory>? apiSubcategories,
  ]) {
    if (apiSubcategories != null) {
      _allSubcategories = apiSubcategories;
    }

    final subsByCategory = <String, List<ProductSubcategory>>{};
    for (final sub in _allSubcategories) {
      subsByCategory.putIfAbsent(sub.categoryId, () => []).add(sub);
    }

    final cleaned = <ProductCategory>[];
    for (final cat in apiCategories) {
      if (cat.id.toLowerCase() == 'all') continue;
      final mergedSubs = cat.subcategories.isNotEmpty
          ? cat.subcategories
          : (subsByCategory[cat.id] ?? const <ProductSubcategory>[]);
      cleaned.add(cat.copyWith(subcategories: mergedSubs));
    }

    _homeCategories = cleaned;

    // Reset stale selections if a category/subcategory was removed on server
    if (_selectedHomeCategoryId != null &&
        !_homeCategories.any((c) => c.id == _selectedHomeCategoryId)) {
      _selectedHomeCategoryId = null;
      _selectedHomeSubcategoryId = null;
    }
    if (_selectedCategoryId != 'all' &&
        !_homeCategories.any((c) => c.id == _selectedCategoryId)) {
      _selectedCategoryId = 'all';
      _selectedExploreSubcategoryId = null;
    }
  }

  Future<StorefrontBootstrapBundle?> initStorefront() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    StorefrontBootstrapBundle? bundle;

    try {
      final bootstrapRes = await _apiService.getBootstrap();
      if (bootstrapRes.isOk && bootstrapRes.data != null) {
        final data = bootstrapRes.data!;

        // 1. Live API products
        final parsedProducts = (data['products'] is List)
            ? (data['products'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(Product.fromJson)
                  .toList()
            : <Product>[];
        _allProducts = parsedProducts;
        _exploreApiProducts = null;

        // 2. Live API subcategories
        final parsedSubcategories = (data['subcategories'] is List)
            ? (data['subcategories'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(ProductSubcategory.fromJson)
                  .toList()
            : <ProductSubcategory>[];

        // 3. Live API categories (with nested subcategories)
        final parsedCategories = (data['categories'] is List)
            ? (data['categories'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(ProductCategory.fromJson)
                  .toList()
            : <ProductCategory>[];
        _applyCategoriesAndSubcategories(parsedCategories, parsedSubcategories);

        // 4. Live API coupons
        if (data['coupons'] is List) {
          _coupons = (data['coupons'] as List)
              .whereType<Map<String, dynamic>>()
              .map(CouponModel.fromJson)
              .toList();
        }

        // 5. Live API FAQs
        if (data['faqs'] is List) {
          _faqs = (data['faqs'] as List)
              .whereType<Map<String, dynamic>>()
              .map(FaqItem.fromJson)
              .toList();
        }

        // 6. Live API approved reviews
        _productReviews.clear();
        if (data['reviews'] is List) {
          for (final r in data['reviews'] as List) {
            if (r is Map<String, dynamic>) {
              final review = ProductReview.fromJson(r);
              _productReviews
                  .putIfAbsent(review.productId, () => [])
                  .add(review);
            }
          }
        }

        // 7. Parse user/orders/requests/cart/wishlist from bootstrap for cross-provider sync
        final orders = (data['orders'] is List)
            ? (data['orders'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(OrderModel.fromJson)
                  .toList()
            : <OrderModel>[];
        final customRequests = (data['customRequests'] is List)
            ? (data['customRequests'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(CustomProductRequest.fromJson)
                  .toList()
            : <CustomProductRequest>[];
        final cart = (data['cart'] is List)
            ? (data['cart'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(CartItem.fromJson)
                  .toList()
            : <CartItem>[];
        final wishlist = (data['wishlist'] is List)
            ? (data['wishlist'] as List)
                  .whereType<Map<String, dynamic>>()
                  .map(Product.fromJson)
                  .toList()
            : <Product>[];
        final user = data['user'] is Map<String, dynamic>
            ? data['user'] as Map<String, dynamic>
            : null;

        bundle = StorefrontBootstrapBundle(
          products: parsedProducts,
          categories: _homeCategories,
          subcategories: _allSubcategories,
          coupons: _coupons,
          faqs: _faqs,
          orders: orders,
          customRequests: customRequests,
          cart: cart,
          wishlist: wishlist,
          user: user,
        );
      } else {
        _errorMessage = bootstrapRes.message;
        await Future.wait([
          fetchProductsFromApi(),
          fetchCategoriesFromApi(),
          fetchSubcategoriesFromApi(),
          fetchCouponsFromApi(),
        ]);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    return bundle;
  }

  Future<void> fetchProductsFromApi() async {
    final reqSeq = ++_exploreRequestSeq;
    _isExploreLoading = true;
    notifyListeners();

    final hasFilter =
        (_selectedCategoryId != 'all' && _selectedCategoryId != 'cat_all') ||
        (_selectedExploreSubcategoryId != null &&
            _selectedExploreSubcategoryId!.isNotEmpty) ||
        _searchQuery.trim().isNotEmpty ||
        _filterInStock ||
        _selectedSort != 'recommended';

    final response = await _apiService.getProducts(
      category:
          (_selectedCategoryId != 'all' && _selectedCategoryId != 'cat_all')
          ? _selectedCategoryId
          : null,
      subcategory: _selectedExploreSubcategoryId,
      search: _searchQuery.trim().isNotEmpty ? _searchQuery.trim() : null,
      inStock: _filterInStock ? true : null,
      sort: _selectedSort,
    );

    if (reqSeq != _exploreRequestSeq) return;

    _isExploreLoading = false;
    if (response.isOk && response.data != null) {
      if (hasFilter) {
        _exploreApiProducts = response.data!;
      } else {
        _allProducts = response.data!;
        _exploreApiProducts = null;
      }
      _errorMessage = null;
    } else if (_allProducts.isEmpty) {
      _errorMessage = response.message;
    }
    notifyListeners();
  }

  Future<void> fetchCategoriesFromApi() async {
    final response = await _apiService.getCategories();
    if (response.isOk && response.data != null) {
      _applyCategoriesAndSubcategories(response.data!);
      notifyListeners();
    }
  }

  Future<void> fetchSubcategoriesFromApi({String? categoryId}) async {
    final response = await _apiService.getSubcategories(categoryId: categoryId);
    if (response.isOk && response.data != null) {
      if (categoryId == null || categoryId.isEmpty || categoryId == 'all') {
        _allSubcategories = response.data!;
        _applyCategoriesAndSubcategories(_homeCategories, _allSubcategories);
      } else {
        final idx = _homeCategories.indexWhere((c) => c.id == categoryId);
        if (idx >= 0) {
          _homeCategories[idx] = _homeCategories[idx].copyWith(
            subcategories: response.data!,
          );
        }
      }
      notifyListeners();
    }
  }

  Future<void> fetchCouponsFromApi() async {
    final response = await _apiService.getActiveCoupons();
    if (response.isOk && response.data != null) {
      _coupons = response.data!;
      notifyListeners();
    }
  }

  Future<Product?> fetchProductDetail(String productId) async {
    final response = await _apiService.getProductDetail(productId);
    if (response.isOk && response.data != null) {
      final detailed = response.data!;
      _replaceProductInLists(detailed);
      _productReviews[productId] = detailed.reviews;
      notifyListeners();
      return detailed;
    }
    await fetchProductReviews(productId);
    return findById(productId);
  }

  void _replaceProductInLists(Product updated) {
    final allIdx = _allProducts.indexWhere((p) => p.id == updated.id);
    if (allIdx >= 0) {
      _allProducts[allIdx] = updated;
    }
    if (_exploreApiProducts != null) {
      final expIdx = _exploreApiProducts!.indexWhere((p) => p.id == updated.id);
      if (expIdx >= 0) {
        _exploreApiProducts![expIdx] = updated;
      }
    }
  }

  List<ProductReview> getReviewsForProduct(String productId) {
    return _productReviews[productId] ?? const [];
  }

  Future<void> fetchProductReviews(String productId) async {
    final response = await _apiService.getProductReviews(productId);
    if (response.isOk && response.data != null) {
      _productReviews[productId] = response.data!;
      notifyListeners();
    }
  }

  Future<bool> submitReview({
    required String productId,
    required String productName,
    required String name,
    required double rating,
    required String title,
    required String comment,
    String? avatar,
  }) async {
    final response = await _apiService.submitReview(
      productId: productId,
      productName: productName,
      name: name,
      rating: rating,
      title: title,
      comment: comment,
      avatar: avatar,
    );

    _lastActionMessage = response.message;

    if (response.isOk && response.data != null) {
      _productReviews
          .putIfAbsent(productId, () => [])
          .insert(0, response.data!);

      // Update product rating & review count from recalculated DB product returned by API
      final rawData = response.raw is Map<String, dynamic>
          ? (response.raw as Map<String, dynamic>)['data']
          : null;
      if (rawData is Map<String, dynamic> &&
          rawData['product'] is Map<String, dynamic>) {
        final updatedProduct = Product.fromJson(
          rawData['product'] as Map<String, dynamic>,
        );
        _replaceProductInLists(updatedProduct);
      }

      notifyListeners();
      return true;
    }

    notifyListeners();
    return false;
  }

  void selectHomeCategory(String categoryId) {
    if (_selectedHomeCategoryId == categoryId) {
      if (_selectedHomeSubcategoryId != null) {
        _selectedHomeSubcategoryId = null;
      } else {
        _selectedHomeCategoryId = null;
      }
    } else {
      _selectedHomeCategoryId = categoryId;
      _selectedHomeSubcategoryId = null;
      // Ensure subcategories for this category are fresh from API if empty
      final selected = selectedHomeCategory;
      if (selected != null && activeHomeSubcategories.isEmpty) {
        fetchSubcategoriesFromApi(categoryId: categoryId);
      }
    }
    notifyListeners();
  }

  void selectHomeSubcategory(String? subcategoryId) {
    if (_selectedHomeSubcategoryId == subcategoryId) {
      _selectedHomeSubcategoryId = null;
    } else {
      _selectedHomeSubcategoryId = subcategoryId;
    }
    notifyListeners();
  }

  void setHomeSearchQuery(String query) {
    _homeSearchQuery = query;
    notifyListeners();
  }

  void selectCategory(String categoryId) {
    _selectedCategoryId = categoryId == 'cat_all' ? 'all' : categoryId;
    _selectedExploreSubcategoryId = null;
    _exploreApiProducts = null;
    notifyListeners();
    if (_selectedCategoryId != 'all' && activeExploreSubcategories.isEmpty) {
      fetchSubcategoriesFromApi(categoryId: _selectedCategoryId);
    }
    fetchProductsFromApi();
  }

  void selectExploreSubcategory(String? subcategoryId) {
    _selectedExploreSubcategoryId = subcategoryId;
    _exploreApiProducts = null;
    notifyListeners();
    fetchProductsFromApi();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
    fetchProductsFromApi();
  }

  void toggleInStockFilter() {
    _filterInStock = !_filterInStock;
    notifyListeners();
    fetchProductsFromApi();
  }

  void setMinRating(double rating) {
    _minRating = _minRating == rating ? 0.0 : rating;
    notifyListeners();
  }

  void setMinDiscount(int discount) {
    _minDiscount = _minDiscount == discount ? 0 : discount;
    notifyListeners();
  }

  void setSort(String sort) {
    _selectedSort = sort;
    notifyListeners();
    fetchProductsFromApi();
  }

  Product? findById(String id) {
    final norm = id.toLowerCase().replaceAll('-', '_');
    for (final p in _allProducts) {
      if (p.id == id || p.id.toLowerCase().replaceAll('-', '_') == norm) {
        return p;
      }
    }
    return null;
  }
}
