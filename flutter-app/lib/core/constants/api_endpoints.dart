class ApiEndpoints {
  ApiEndpoints._();

  /// Override at build/run time with:
  ///   flutter run --dart-define=SUREXO_API_BASE=http://10.0.2.2/surexoglobal/api
  static const String baseUrl = String.fromEnvironment(
    'SUREXO_API_BASE',
    defaultValue: 'https://ttbilling.in/surexoglobal/api',
  );

  /// Storefront root URL (used to resolve portable `./uploads/...` paths returned by PHP API).
  static String get rootUrl {
    final trimmed = baseUrl.replaceAll(RegExp(r'/+$'), '');
    if (trimmed.endsWith('/api')) {
      return trimmed.substring(0, trimmed.length - 4);
    }
    return trimmed;
  }

  /// Resolves relative upload/asset paths (e.g. `./uploads/products/img.jpg`)
  /// into absolute URLs rooted at [rootUrl], matching `api-config.js` and `api/helpers/upload.php`.
  static String resolveImageUrl(String? rawUrl, {String fallback = ''}) {
    if (rawUrl == null) return fallback;
    var url = rawUrl.trim();
    if (url.isEmpty) return fallback;

    // Mirror broken Unsplash seed sanitization from api/helpers/response.php
    url = url
        .replaceAll(
          'photo-1580481077195-c3a821a58875',
          'photo-1586023492125-27b2c045efd7',
        )
        .replaceAll(
          'photo-1584990347449-399c2794354c',
          'photo-1556911220-e15b29be8c8f',
        );

    final lower = url.toLowerCase();
    if (lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('data:')) {
      return url;
    }

    if (url.startsWith('./')) {
      return '$rootUrl/${url.substring(2)}';
    }
    if (url.startsWith('/')) {
      return '$rootUrl$url';
    }
    return '$rootUrl/$url';
  }

  // Health
  static const String health = '$baseUrl/';

  // Website — Catalog & Storefront
  static const String bootstrap = '$baseUrl/website/bootstrap.php';
  static const String products = '$baseUrl/website/products.php';
  static const String categories = '$baseUrl/website/categories.php';
  static const String subcategories = '$baseUrl/website/subcategories.php';
  static const String reviews = '$baseUrl/website/reviews.php';

  // Website — Cart, Wishlist & Coupons
  static const String coupons = '$baseUrl/website/coupons.php';
  static const String cart = '$baseUrl/website/cart.php';
  static const String wishlist = '$baseUrl/website/wishlist.php';

  // Website — Orders, Custom Requests & Contact
  static const String orders = '$baseUrl/website/orders.php';
  static const String customRequests = '$baseUrl/website/custom_requests.php';
  static const String upload = '$baseUrl/website/upload.php';
  static const String contact = '$baseUrl/website/contact.php';

  // Website — Customer Auth & Account
  static const String auth = '$baseUrl/website/auth.php';

  // Admin Portal Endpoints
  static const String adminAuth = '$baseUrl/admin/auth.php';
  static const String adminBootstrap = '$baseUrl/admin/bootstrap.php';
  static const String adminDashboard = '$baseUrl/admin/dashboard.php';
  static const String adminProducts = '$baseUrl/admin/products.php';
  static const String adminCategories = '$baseUrl/admin/categories.php';
  static const String adminSubcategories = '$baseUrl/admin/subcategories.php';
  static const String adminOrders = '$baseUrl/admin/orders.php';
  static const String adminReviews = '$baseUrl/admin/reviews.php';
  static const String adminRequests = '$baseUrl/admin/requests.php';
  static const String adminCustomers = '$baseUrl/admin/customers.php';
  static const String adminCoupons = '$baseUrl/admin/coupons.php';
  static const String adminMessages = '$baseUrl/admin/messages.php';
  static const String adminSettings = '$baseUrl/admin/settings.php';
  static const String adminUpload = '$baseUrl/admin/upload.php';
}
