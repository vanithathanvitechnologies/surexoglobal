import 'package:flutter/material.dart';
import '../models/custom_request.dart';
import '../services/api_service.dart';

class CustomRequestProvider extends ChangeNotifier {
  final ApiService _apiService = ApiService.instance;

  final List<CustomProductRequest> _requests = [];
  bool _isLoading = false;
  String? _lastMessage;
  String? _errorMessage;

  CustomRequestProvider();

  void hydrateFromBootstrap(List<CustomProductRequest> items) {
    _requests
      ..clear()
      ..addAll(items);
    notifyListeners();
  }

  void resetLocalState() {
    _requests.clear();
    _lastMessage = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> syncWithApi(String email) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final res = await _apiService.getCustomRequests(email);
      if (res.isOk && res.data != null) {
        _requests
          ..clear()
          ..addAll(res.data!);
      } else {
        _errorMessage = res.message;
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<CustomProductRequest?> fetchRequestById(String id) async {
    final res = await _apiService.getCustomRequestById(id);
    if (res.isOk && res.data != null) {
      final fetched = res.data!;
      final idx = _requests.indexWhere((r) => r.id == fetched.id);
      if (idx >= 0) {
        _requests[idx] = fetched;
      } else {
        _requests.insert(0, fetched);
      }
      notifyListeners();
      return fetched;
    }
    return null;
  }

  List<CustomProductRequest> get requests => _requests;
  bool get isLoading => _isLoading;
  String? get lastMessage => _lastMessage;
  String? get errorMessage => _errorMessage;

  CustomProductRequest? get activeRequest =>
      _requests.isNotEmpty ? _requests.first : null;

  Future<CustomProductRequest?> submitRequest({
    required String productName,
    required String category,
    required String subcategory,
    required double expectedBudget,
    required int quantity,
    required String specifications,
    List<String> images = const [],
    required String fullName,
    required String email,
    required String mobile,
    String location = '',
    String contactPreference = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _lastMessage = null;
    notifyListeners();

    final payload = {
      'fullName': fullName,
      'email': email,
      'mobile': mobile,
      'productName': productName,
      'category': category,
      'subcategory': subcategory,
      'budget': expectedBudget,
      'quantity': quantity,
      'requirements': specifications,
      'location': location,
      'contactPreference': contactPreference,
      'notes': specifications,
      'images': images,
    };

    try {
      final res = await _apiService.submitCustomRequest(payload);
      _lastMessage = res.message;
      if (res.isOk && res.data != null) {
        final newReq = res.data!;
        _requests.insert(0, newReq);
        return newReq;
      }
      _errorMessage = res.message;
      return null;
    } catch (e) {
      _errorMessage = e.toString();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
