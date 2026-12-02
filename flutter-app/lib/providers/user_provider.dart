import 'package:flutter/material.dart';
import '../core/constants/api_endpoints.dart';
import '../core/network/api_client.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../services/api_service.dart';

class UserProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;

  String _userId = '';
  String _userName = '';
  String _email = '';
  String _phone = '';
  String _avatar = '';
  String _deliveryRecipient = '';
  String _deliveryAddress = '';
  String _city = 'Chennai';
  String _state = 'Tamil Nadu';
  String _role = 'Customer';
  String _joinedDate = '';
  int _totalOrders = 0;
  double _totalSpent = 0.0;

  bool _isLoggedIn = false;
  bool _isLoading = false;
  String? _lastErrorMessage;
  String? _lastMessage;

  final List<OrderModel> _orders = [];
  OrderModel? _currentTrackedOrder;

  UserProvider();

  String get userId => _userId;
  String get userName => _userName;
  String get email => _email;
  String get phone => _phone;
  String get avatar => _avatar;
  String get city => _city;
  String get state => _state;
  String get role => _role;
  String get joinedDate => _joinedDate;
  int get totalOrders => _totalOrders > 0 ? _totalOrders : _orders.length;
  double get totalSpent => _totalSpent;
  String get deliveryRecipient =>
      _deliveryRecipient.isNotEmpty ? _deliveryRecipient : _userName;
  String get deliveryAddress => _deliveryAddress.isNotEmpty
      ? _deliveryAddress
      : '$_city, $_state';
  bool get hasCustomDeliveryAddress => _deliveryAddress.trim().isNotEmpty;
  bool get isLoggedIn => _isLoggedIn;
  bool get isLoading => _isLoading;
  String? get lastErrorMessage => _lastErrorMessage;
  String? get lastMessage => _lastMessage;
  List<OrderModel> get orders => _orders;
  OrderModel? get currentTrackedOrder =>
      _currentTrackedOrder ?? (_orders.isNotEmpty ? _orders.first : null);

  void setCurrentTrackedOrder(OrderModel order) {
    _currentTrackedOrder = order;
    notifyListeners();
  }

  void applyCustomerData(Map<String, dynamic> userData) {
    _isLoggedIn = true;
    _userId = userData['id']?.toString() ?? _userId;
    _userName = userData['name']?.toString() ?? _userName;
    _email = userData['email']?.toString() ?? _email;
    _phone = userData['mobile']?.toString() ?? _phone;
    _avatar = ApiEndpoints.resolveImageUrl(
      userData['avatar']?.toString(),
      fallback: _avatar,
    );
    _city = (userData['city']?.toString().trim().isNotEmpty ?? false)
        ? userData['city'].toString().trim()
        : _city;
    _state = (userData['state']?.toString().trim().isNotEmpty ?? false)
        ? userData['state'].toString().trim()
        : _state;
    _role = userData['role']?.toString() ?? _role;
    _joinedDate = userData['joinedDate']?.toString() ?? _joinedDate;
    _totalOrders = (userData['totalOrders'] as num?)?.toInt() ?? _totalOrders;
    _totalSpent = (userData['totalSpent'] as num?)?.toDouble() ?? _totalSpent;
    if (_deliveryRecipient.isEmpty) {
      _deliveryRecipient = _userName;
    }
    notifyListeners();
  }

  void hydrateFromBootstrap({
    Map<String, dynamic>? user,
    List<OrderModel>? orders,
  }) {
    if (user != null) {
      applyCustomerData(user);
    }
    if (orders != null) {
      _orders
        ..clear()
        ..addAll(orders);
      if (_orders.isNotEmpty) {
        _currentTrackedOrder = _orders.first;
      }
      notifyListeners();
    }
  }

  Future<bool> checkSession() async {
    final res = await _apiService.getProfile();
    if (res.isOk && res.data != null) {
      final isAuth = res.data!['isLoggedIn'] == true;
      final user = res.data!['user'];
      if (isAuth && user is Map<String, dynamic>) {
        applyCustomerData(user);
        return true;
      }
    }
    return false;
  }

  Future<void> fetchOrdersFromApi() async {
    if (!_isLoggedIn && _email.trim().isEmpty) {
      return;
    }

    try {
      _isLoading = true;
      notifyListeners();

      final res = await _apiService.getOrders(
        _email.trim().isNotEmpty ? _email.trim() : null,
      );
      if (res.isOk && res.data != null) {
        _orders
          ..clear()
          ..addAll(res.data!);
        if (_orders.isNotEmpty) {
          _currentTrackedOrder = _orders.first;
        }
      }
    } catch (_) {
      // Keep existing list on transient failure
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<OrderModel?> trackOrderById(String orderId) async {
    try {
      final res = await _apiService.trackOrder(orderId);
      _lastMessage = res.message;
      if (res.isOk && res.data != null) {
        final tracked = res.data!;
        _currentTrackedOrder = tracked;
        final existingIdx = _orders.indexWhere(
          (o) =>
              o.id == tracked.id ||
              o.orderNumber == tracked.orderNumber,
        );
        if (existingIdx >= 0) {
          _orders[existingIdx] = tracked;
        }
        notifyListeners();
        return tracked;
      }
      _lastErrorMessage = res.message;
    } catch (e) {
      _lastErrorMessage = e.toString();
    }
    return null;
  }

  Future<bool> updateProfileApi({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? recipient,
    String? city,
    String? state,
    String? avatar,
  }) async {
    if (name != null) _userName = name;
    if (email != null) _email = email;
    if (phone != null) _phone = phone;
    if (address != null) _deliveryAddress = address;
    if (recipient != null) _deliveryRecipient = recipient;
    if (city != null) _city = city;
    if (state != null) _state = state;
    if (avatar != null) {
      _avatar = ApiEndpoints.resolveImageUrl(avatar, fallback: _avatar);
    }
    notifyListeners();

    if (!_isLoggedIn && _email.trim().isEmpty) {
      _lastMessage = 'Saved locally.';
      return true;
    }

    final res = await _apiService.updateProfile(
      name: _userName,
      email: _email,
      mobile: _phone,
      city: _city,
      state: _state,
      avatar: avatar,
    );
    _lastMessage = res.message;
    if (res.isOk && res.data != null) {
      applyCustomerData(res.data!);
      _lastErrorMessage = null;
      return true;
    }
    _lastErrorMessage = res.message;
    notifyListeners();
    return false;
  }

  void updateUser({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? recipient,
    String? city,
    String? state,
    String? avatar,
  }) {
    updateProfileApi(
      name: name,
      email: email,
      phone: phone,
      address: address,
      recipient: recipient,
      city: city,
      state: state,
      avatar: avatar,
    );
  }

  Future<ApiResponse<dynamic>> changePasswordApi({
    required String currentPassword,
    required String newPassword,
  }) async {
    final res = await _apiService.changePassword(
      email: _email,
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    _lastMessage = res.message;
    _lastErrorMessage = res.isOk ? null : res.message;
    notifyListeners();
    return res;
  }

  Future<bool> loginApi(String email, String password) async {
    _isLoading = true;
    _lastErrorMessage = null;
    _lastMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.login(email: email, password: password);
      _lastMessage = res.message;
      if (res.isOk && res.data != null) {
        applyCustomerData(res.data!);
        await fetchOrdersFromApi();
        return true;
      }
      _lastErrorMessage = res.message;
    } catch (e) {
      _lastErrorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> registerApi({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? city,
    String? state,
  }) async {
    _isLoading = true;
    _lastErrorMessage = null;
    _lastMessage = null;
    notifyListeners();

    try {
      final res = await _apiService.register(
        fullName: name,
        email: email,
        mobile: phone,
        password: password,
        city: city ?? _city,
        state: state ?? _state,
      );
      _lastMessage = res.message;

      if (res.isOk && res.data != null) {
        applyCustomerData(res.data!);
        await fetchOrdersFromApi();
        return true;
      }
      _lastErrorMessage = res.message;
    } catch (e) {
      _lastErrorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> loginWithGoogle({
    required String email,
    required String displayName,
    String? photoUrl,
    String? phone,
  }) async {
    _isLoading = true;
    _lastErrorMessage = null;
    _lastMessage = null;
    notifyListeners();

    try {
      // 1. Attempt login with Google verified email
      final loginRes = await _apiService.login(
        email: email,
        password: 'GoogleUser@2026',
      );

      if (loginRes.isOk && loginRes.data != null) {
        applyCustomerData(loginRes.data!);
        if (photoUrl != null && photoUrl.isNotEmpty && _avatar.isEmpty) {
          _avatar = photoUrl;
        }
        await fetchOrdersFromApi();
        return true;
      }

      // 2. If user is not yet in the MySQL DB, automatically register them via API
      final regRes = await _apiService.register(
        fullName: displayName,
        email: email,
        mobile: phone != null && phone.isNotEmpty ? phone : '+91 98765 00000',
        password: 'GoogleUser@2026',
        city: _city,
        state: _state,
      );

      _lastMessage = regRes.message;
      if (regRes.isOk && regRes.data != null) {
        applyCustomerData(regRes.data!);
        if (photoUrl != null && photoUrl.isNotEmpty) {
          await updateProfileApi(avatar: photoUrl);
        }
        await fetchOrdersFromApi();
        return true;
      }

      _lastErrorMessage = regRes.message;
      return false;
    } catch (e) {
      _lastErrorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _apiService.logout();
    _isLoggedIn = false;
    _userId = '';
    _userName = '';
    _email = '';
    _phone = '';
    _avatar = '';
    _deliveryRecipient = '';
    _deliveryAddress = '';
    _totalOrders = 0;
    _totalSpent = 0.0;
    _orders.clear();
    _currentTrackedOrder = null;
    _lastErrorMessage = null;
    _lastMessage = null;
    notifyListeners();
  }

  Future<OrderModel?> placeOrderApi({
    required List<CartItem> items,
    required double subtotal,
    required double discountAmount,
    required double shippingCost,
    required double taxAmount,
    required double totalPayable,
    String? couponCode,
    required String paymentMethod,
    required String deliveryType,
    required String deliveryAddress,
    String orderNotes = '',
  }) async {
    _isLoading = true;
    _lastErrorMessage = null;
    _lastMessage = null;
    notifyListeners();

    final firstItem = items.isNotEmpty ? items.first.product : null;
    final customerName = deliveryRecipient.isNotEmpty
        ? deliveryRecipient
        : 'Valued Customer';

    final payload = {
      'customerName': customerName,
      'customerEmail': _email.isNotEmpty ? _email : 'guest@surexoglobal.com',
      'customerPhone': _phone,
      'productName': items.length > 1 && firstItem != null
          ? '${firstItem.title} (+${items.length - 1} more)'
          : (firstItem?.title ?? 'Store Purchase'),
      'category': firstItem?.category ?? 'General',
      'quantity': items.fold<int>(0, (sum, i) => sum + i.quantity),
      'subtotal': subtotal,
      'discountAmount': discountAmount,
      'shippingCost': shippingCost,
      'taxAmount': taxAmount,
      'totalPayable': totalPayable,
      if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
      'paymentMethod': paymentMethod,
      'deliveryType': deliveryType,
      'deliveryAddress': deliveryAddress,
      'orderNotes': orderNotes,
      'image': firstItem != null && firstItem.images.isNotEmpty
          ? firstItem.images.first
          : '',
      'items': items.map((i) => i.toJson()).toList(),
    };

    try {
      final res = await _apiService.placeOrder(payload);
      _lastMessage = res.message;
      if (res.isOk && res.data != null) {
        final placed = res.data!;
        _orders.insert(0, placed);
        _currentTrackedOrder = placed;
        _totalOrders = _orders.length;
        return placed;
      }
      _lastErrorMessage = res.message;
      return null;
    } catch (e) {
      _lastErrorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
