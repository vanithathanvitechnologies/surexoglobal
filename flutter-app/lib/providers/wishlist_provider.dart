import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class WishlistProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;

  final List<Product> _items = [];
  bool _isLoading = false;

  WishlistProvider() {
    syncWithApi();
  }

  void hydrateFromBootstrap(List<Product> wishlistItems) {
    _items
      ..clear()
      ..addAll(wishlistItems);
    notifyListeners();
  }

  Future<void> syncWithApi() async {
    try {
      _isLoading = true;
      notifyListeners();

      final res = await _apiService.getWishlist();
      if (res.isOk && res.data != null) {
        _items
          ..clear()
          ..addAll(res.data!);
      }
    } catch (_) {
      // Keep existing state safely on transient network failure
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<Product> get items => _items;
  int get count => _items.length;
  bool get isLoading => _isLoading;

  bool isFavorite(String productId) {
    return _items.any((item) => item.id == productId);
  }

  void _applyServerWishlist(List<Product>? serverItems) {
    if (serverItems == null) return;
    _items
      ..clear()
      ..addAll(serverItems);
    notifyListeners();
  }

  void toggleFavorite(Product product) {
    final index = _items.indexWhere((item) => item.id == product.id);
    if (index >= 0) {
      _items.removeAt(index);
      notifyListeners();
      _apiService.removeFromWishlist(product.id).then((res) {
        if (res.isOk && res.data != null) {
          _applyServerWishlist(res.data);
        }
      });
    } else {
      _items.add(product);
      notifyListeners();
      _apiService.toggleWishlist(product.id).then((res) {
        if (res.isOk && res.data != null) {
          _applyServerWishlist(res.data);
        }
      });
    }
  }

  void removeFavorite(Product product) {
    _items.removeWhere((item) => item.id == product.id);
    notifyListeners();
    _apiService.removeFromWishlist(product.id).then((res) {
      if (res.isOk && res.data != null) {
        _applyServerWishlist(res.data);
      }
    });
  }

  void removeItem(String productId) {
    final index = _items.indexWhere((item) => item.id == productId);
    if (index >= 0) {
      final product = _items.removeAt(index);
      notifyListeners();
      _apiService.removeFromWishlist(product.id).then((res) {
        if (res.isOk && res.data != null) {
          _applyServerWishlist(res.data);
        }
      });
    }
  }

  void clearWishlist() {
    _items.clear();
    notifyListeners();
    _apiService.removeFromWishlist();
  }

  /// Clears only in-memory state (e.g., on logout without deleting signed-out customer's DB wishlist).
  void resetLocalState() {
    _items.clear();
    notifyListeners();
  }
}
