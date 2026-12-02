import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import '../models/coupon.dart';
import '../models/product.dart';
import '../services/api_service.dart';

class CartProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;

  final List<CartItem> _items = [];
  String? _appliedCoupon;
  double _couponDiscount = 0.0;
  String? _lastCouponMessage;
  String _selectedDeliveryMethod = 'standard'; // 'standard' or 'express'
  String _selectedPaymentMethod = 'upi'; // 'upi', 'card', 'netbanking', 'cod'
  List<CouponModel> _availableCoupons = [];
  bool _isLoading = false;

  CartProvider() {
    syncWithApi();
  }

  void hydrateFromBootstrap({
    List<CartItem>? items,
    List<CouponModel>? coupons,
  }) {
    if (items != null) {
      _items
        ..clear()
        ..addAll(items);
      if (_items.isEmpty) {
        _appliedCoupon = null;
        _couponDiscount = 0.0;
      }
    }
    if (coupons != null) {
      _availableCoupons = coupons;
    }
    notifyListeners();
  }

  Future<void> syncWithApi() async {
    try {
      _isLoading = true;
      notifyListeners();

      final results = await Future.wait([
        _apiService.getActiveCoupons(),
        _apiService.getCart(),
      ]);

      final couponRes = results[0];
      if (couponRes.isOk && couponRes.data is List<CouponModel>) {
        _availableCoupons = couponRes.data as List<CouponModel>;
      }

      final cartRes = results[1];
      if (cartRes.isOk && cartRes.data is List<CartItem>) {
        _items
          ..clear()
          ..addAll(cartRes.data as List<CartItem>);
        if (_items.isEmpty) {
          _appliedCoupon = null;
          _couponDiscount = 0.0;
        }
      }
    } catch (_) {
      // Keep current state safely on transient failure
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  List<CartItem> get items => _items;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);
  String? get appliedCoupon => _appliedCoupon;
  double get couponDiscount => _couponDiscount;
  String? get lastCouponMessage => _lastCouponMessage;
  String get selectedDeliveryMethod => _selectedDeliveryMethod;
  String get selectedPaymentMethod => _selectedPaymentMethod;
  List<CouponModel> get availableCoupons => _availableCoupons;
  bool get isLoading => _isLoading;

  double get subtotal =>
      _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get deliveryFee {
    if (_items.isEmpty) return 0.0;
    if (_selectedDeliveryMethod == 'express') return 99.0;
    return subtotal >= 500 ? 0.0 : 49.0;
  }

  double get totalPayable {
    if (_items.isEmpty) return 0.0;
    final discount = _appliedCoupon != null ? _couponDiscount : 0.0;
    final total = subtotal - discount + deliveryFee;
    return total > 0 ? total : 0.0;
  }

  void _applyServerCart(List<CartItem>? serverItems) {
    if (serverItems == null) return;
    _items
      ..clear()
      ..addAll(serverItems);
    if (_items.isEmpty) {
      _appliedCoupon = null;
      _couponDiscount = 0.0;
    }
    notifyListeners();
  }

  Future<void> _revalidateAppliedCoupon() async {
    if (_appliedCoupon == null) return;
    if (_items.isEmpty) {
      _appliedCoupon = null;
      _couponDiscount = 0.0;
      notifyListeners();
      return;
    }
    final res = await _apiService.validateCoupon(
      code: _appliedCoupon!,
      subtotal: subtotal,
    );
    if (res.isOk && res.data != null) {
      _couponDiscount =
          (res.data!['discountAmount'] as num?)?.toDouble() ?? 0.0;
    } else {
      _appliedCoupon = null;
      _couponDiscount = 0.0;
    }
    notifyListeners();
  }

  void addToCart(
    Product product, {
    int quantity = 1,
    String? color,
    String? material,
    String? configuration,
  }) {
    final effectiveColor =
        color ?? (product.colors.isNotEmpty ? product.colors.first : null);
    final effectiveMaterial =
        material ??
        (product.materials.isNotEmpty ? product.materials.first : null);
    final effectiveConfig =
        configuration ??
        (product.configurations.isNotEmpty
            ? product.configurations.first
            : null);

    final index = _items.indexWhere(
      (item) =>
          item.product.id == product.id &&
          item.selectedColor == effectiveColor &&
          item.selectedConfiguration == effectiveConfig,
    );

    if (index >= 0) {
      _items[index].quantity += quantity;
    } else {
      _items.add(
        CartItem(
          product: product,
          quantity: quantity,
          selectedColor: effectiveColor,
          selectedMaterial: effectiveMaterial,
          selectedConfiguration: effectiveConfig,
        ),
      );
    }
    notifyListeners();

    _apiService
        .addToCart(
          productId: product.id,
          quantity: quantity,
          selectedColor: effectiveColor,
          selectedMaterial: effectiveMaterial,
          selectedSize: effectiveConfig,
        )
        .then((res) {
          if (res.isOk && res.data != null) {
            _applyServerCart(res.data);
          }
          _revalidateAppliedCoupon();
        });
  }

  void incrementQuantity(int index) {
    if (index < 0 || index >= _items.length) return;
    _items[index].quantity++;
    final item = _items[index];
    notifyListeners();

    _apiService
        .updateCartQuantity(productId: item.product.id, quantity: item.quantity)
        .then((res) {
          if (res.isOk && res.data != null) {
            _applyServerCart(res.data);
          }
          _revalidateAppliedCoupon();
        });
  }

  void decrementQuantity(int index) {
    if (index < 0 || index >= _items.length) return;
    final item = _items[index];
    if (item.quantity > 1) {
      item.quantity--;
      notifyListeners();
      _apiService
          .updateCartQuantity(
            productId: item.product.id,
            quantity: item.quantity,
          )
          .then((res) {
            if (res.isOk && res.data != null) {
              _applyServerCart(res.data);
            }
            _revalidateAppliedCoupon();
          });
    } else {
      _items.removeAt(index);
      if (_items.isEmpty) {
        _appliedCoupon = null;
        _couponDiscount = 0.0;
      }
      notifyListeners();
      _apiService.removeFromCart(productId: item.product.id).then((res) {
        if (res.isOk && res.data != null) {
          _applyServerCart(res.data);
        }
        _revalidateAppliedCoupon();
      });
    }
  }

  void removeItem(int index) {
    if (index < 0 || index >= _items.length) return;
    final item = _items.removeAt(index);
    if (_items.isEmpty) {
      _appliedCoupon = null;
      _couponDiscount = 0.0;
    }
    notifyListeners();
    _apiService.removeFromCart(productId: item.product.id).then((res) {
      if (res.isOk && res.data != null) {
        _applyServerCart(res.data);
      }
      _revalidateAppliedCoupon();
    });
  }

  void clearCart() {
    _items.clear();
    _appliedCoupon = null;
    _couponDiscount = 0.0;
    _lastCouponMessage = null;
    notifyListeners();
    _apiService.removeFromCart();
  }

  /// Clears only in-memory state (e.g., on logout without wiping the signed-out customer's DB cart).
  void resetLocalState() {
    _items.clear();
    _appliedCoupon = null;
    _couponDiscount = 0.0;
    _lastCouponMessage = null;
    notifyListeners();
  }

  Future<bool> applyCoupon(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) {
      _lastCouponMessage = 'Please enter a coupon code.';
      return false;
    }

    final res = await _apiService.validateCoupon(
      code: trimmed,
      subtotal: subtotal,
    );
    _lastCouponMessage = res.message;

    if (res.isOk && res.data != null) {
      final discount = (res.data!['discountAmount'] as num?)?.toDouble() ?? 0.0;
      _appliedCoupon = res.data!['code']?.toString().toUpperCase() ?? trimmed;
      _couponDiscount = discount;
      notifyListeners();
      return true;
    }

    notifyListeners();
    return false;
  }

  void removeCoupon() {
    _appliedCoupon = null;
    _couponDiscount = 0.0;
    _lastCouponMessage = null;
    notifyListeners();
  }

  void setDeliveryMethod(String method) {
    _selectedDeliveryMethod = method;
    notifyListeners();
  }

  void setPaymentMethod(String method) {
    _selectedPaymentMethod = method;
    notifyListeners();
  }
}
