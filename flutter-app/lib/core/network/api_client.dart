import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

enum ApiScope { website, admin }

class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final int statusCode;
  final dynamic raw;

  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    required this.statusCode,
    this.raw,
  });

  bool get isOk => success && statusCode >= 200 && statusCode < 300;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  static String _generateSessionKey() {
    final rand = Random().nextInt(999999).toString().padLeft(6, '0');
    return 'sess_app_${DateTime.now().millisecondsSinceEpoch}_$rand';
  }

  String _sessionKey = _generateSessionKey();
  String? _customerToken;
  String? _adminToken;

  String get sessionKey => _sessionKey;
  String? get customerToken => _customerToken;
  String? get adminToken => _adminToken;

  void setCustomerToken(String? token) {
    _customerToken = (token != null && token.trim().isNotEmpty)
        ? token.trim()
        : null;
    _log(
      '🔑 [API CLIENT] Customer token set: ${_customerToken != null ? "${_customerToken!.substring(0, _customerToken!.length > 10 ? 10 : _customerToken!.length)}..." : "null"}',
    );
  }

  void setAdminToken(String? token) {
    _adminToken = (token != null && token.trim().isNotEmpty)
        ? token.trim()
        : null;
    _log(
      '🔑 [API CLIENT] Admin token set: ${_adminToken != null ? "${_adminToken!.substring(0, _adminToken!.length > 10 ? 10 : _adminToken!.length)}..." : "null"}',
    );
  }

  void setSessionKey(String key) {
    if (key.trim().isNotEmpty) {
      _sessionKey = key.trim();
    }
  }

  void resetSessionKey() {
    _sessionKey = _generateSessionKey();
  }

  ApiScope _resolveScope(String url, ApiScope? explicit) {
    if (explicit != null) return explicit;
    return url.contains('/admin/') ? ApiScope.admin : ApiScope.website;
  }

  Map<String, String> _buildHeaders({
    required ApiScope scope,
    Map<String, String>? additionalHeaders,
    String? methodOverride,
  }) {
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-Session-Key': _sessionKey,
    };

    final token = scope == ApiScope.admin ? _adminToken : _customerToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
      headers[scope == ApiScope.admin ? 'X-Admin-Token' : 'X-Customer-Token'] =
          token;
    }

    if (methodOverride != null) {
      headers['X-HTTP-Method-Override'] = methodOverride;
    }

    if (additionalHeaders != null) {
      headers.addAll(additionalHeaders);
    }

    return headers;
  }

  Uri _buildUri(
    String url, {
    Map<String, dynamic>? queryParams,
    String? methodOverride,
  }) {
    final baseUri = Uri.parse(url);
    final mergedParams = <String, String>{...baseUri.queryParameters};

    if (queryParams != null) {
      queryParams.forEach((key, value) {
        if (value != null && value.toString().isNotEmpty) {
          mergedParams[key] = value.toString();
        }
      });
    }

    if (methodOverride != null) {
      mergedParams['_method'] = methodOverride;
    }

    if (mergedParams.isEmpty) {
      return baseUri;
    }
    return baseUri.replace(queryParameters: mergedParams);
  }

  void _log(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

  void _logRequest({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    dynamic body,
  }) {
    _log('================================================================');
    _log('🚀 [API REQUEST] $method $uri');
    _log('📋 [API HEADERS] $headers');
    if (body != null) {
      _log('📦 [API BODY] ${body is String ? body : jsonEncode(body)}');
    }
  }

  void _logResponse({
    required String method,
    required Uri uri,
    required int statusCode,
    required String body,
    required Duration duration,
  }) {
    _log(
      '✅ [API RESPONSE] [$statusCode] $method $uri (${duration.inMilliseconds} ms)',
    );
    if (body.length > 1500) {
      _log(
        '📄 [API RESPONSE BODY] ${body.substring(0, 1500)}... (truncated, total length: ${body.length})',
      );
    } else {
      _log('📄 [API RESPONSE BODY] $body');
    }
    _log('================================================================');
  }

  void _logError({
    required String method,
    required Uri uri,
    required Object error,
    StackTrace? stackTrace,
  }) {
    _log('❌ [API ERROR] $method $uri');
    _log('⚠️ [ERROR DETAILS] $error');
    if (stackTrace != null) {
      _log('📍 [STACKTRACE] $stackTrace');
    }
    _log('================================================================');
  }

  Future<ApiResponse<T>> get<T>(
    String url, {
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    ApiScope? scope,
    T Function(dynamic data)? parser,
  }) async {
    final uri = _buildUri(url, queryParams: queryParams);
    final resolvedScope = _resolveScope(url, scope);
    final requestHeaders = _buildHeaders(
      scope: resolvedScope,
      additionalHeaders: headers,
    );

    _logRequest(method: 'GET', uri: uri, headers: requestHeaders);

    final stopwatch = Stopwatch()..start();
    try {
      final response = await http
          .get(uri, headers: requestHeaders)
          .timeout(const Duration(seconds: 20));
      stopwatch.stop();

      _logResponse(
        method: 'GET',
        uri: uri,
        statusCode: response.statusCode,
        body: response.body,
        duration: stopwatch.elapsed,
      );

      return _processResponse<T>(response, parser);
    } catch (e, st) {
      _logError(method: 'GET', uri: uri, error: e, stackTrace: st);
      return ApiResponse<T>(
        success: false,
        message: 'Unable to reach server. Please check your connection.',
        statusCode: 0,
      );
    }
  }

  Future<ApiResponse<T>> post<T>(
    String url, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    String? methodOverride,
    ApiScope? scope,
    T Function(dynamic data)? parser,
  }) async {
    final uri = _buildUri(
      url,
      queryParams: queryParams,
      methodOverride: methodOverride,
    );
    final resolvedScope = _resolveScope(url, scope);
    final requestHeaders = _buildHeaders(
      scope: resolvedScope,
      additionalHeaders: {'Content-Type': 'application/json', ...?headers},
      methodOverride: methodOverride,
    );

    final encodedBody = body != null ? jsonEncode(body) : null;
    final logMethod = methodOverride != null ? 'POST ($methodOverride)' : 'POST';

    _logRequest(
      method: logMethod,
      uri: uri,
      headers: requestHeaders,
      body: encodedBody,
    );

    final stopwatch = Stopwatch()..start();
    try {
      final response = await http
          .post(uri, headers: requestHeaders, body: encodedBody)
          .timeout(const Duration(seconds: 25));
      stopwatch.stop();

      _logResponse(
        method: logMethod,
        uri: uri,
        statusCode: response.statusCode,
        body: response.body,
        duration: stopwatch.elapsed,
      );

      return _processResponse<T>(response, parser);
    } catch (e, st) {
      _logError(method: logMethod, uri: uri, error: e, stackTrace: st);
      return ApiResponse<T>(
        success: false,
        message: 'Unable to reach server. Please check your connection.',
        statusCode: 0,
      );
    }
  }

  Future<ApiResponse<T>> put<T>(
    String url, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    ApiScope? scope,
    T Function(dynamic data)? parser,
  }) {
    return post<T>(
      url,
      body: body,
      queryParams: queryParams,
      headers: headers,
      methodOverride: 'PUT',
      scope: scope,
      parser: parser,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String url, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    ApiScope? scope,
    T Function(dynamic data)? parser,
  }) {
    return post<T>(
      url,
      body: body,
      queryParams: queryParams,
      headers: headers,
      methodOverride: 'PATCH',
      scope: scope,
      parser: parser,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String url, {
    dynamic body,
    Map<String, dynamic>? queryParams,
    Map<String, String>? headers,
    ApiScope? scope,
    T Function(dynamic data)? parser,
  }) {
    return post<T>(
      url,
      body: body,
      queryParams: queryParams,
      headers: headers,
      methodOverride: 'DELETE',
      scope: scope,
      parser: parser,
    );
  }

  Future<ApiResponse<Map<String, dynamic>>> uploadFile({
    required String url,
    required String folder,
    required String filePath,
    String fileField = 'files[]',
    ApiScope? scope,
  }) async {
    final uri = Uri.parse(url);
    final resolvedScope = _resolveScope(url, scope);
    final requestHeaders = _buildHeaders(scope: resolvedScope);

    _logRequest(
      method: 'POST [MULTIPART]',
      uri: uri,
      headers: requestHeaders,
      body: 'Folder: $folder, File: $filePath',
    );

    final stopwatch = Stopwatch()..start();
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(requestHeaders);
      request.fields['folder'] = folder;
      request.files.add(await http.MultipartFile.fromPath(fileField, filePath));

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 40),
      );
      final response = await http.Response.fromStream(streamedResponse);
      stopwatch.stop();

      _logResponse(
        method: 'POST [MULTIPART]',
        uri: uri,
        statusCode: response.statusCode,
        body: response.body,
        duration: stopwatch.elapsed,
      );

      return _processResponse<Map<String, dynamic>>(
        response,
        (data) => data is Map<String, dynamic> ? data : {'raw': data},
      );
    } catch (e, st) {
      _logError(
        method: 'POST [MULTIPART]',
        uri: uri,
        error: e,
        stackTrace: st,
      );
      return const ApiResponse<Map<String, dynamic>>(
        success: false,
        message: 'Image upload failed. Please check your connection.',
        statusCode: 0,
      );
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> uploadFileBytes({
    required String url,
    required String folder,
    required String fileName,
    required List<int> bytes,
    String fileField = 'files[]',
    ApiScope? scope,
  }) async {
    final uri = Uri.parse(url);
    final resolvedScope = _resolveScope(url, scope);
    final requestHeaders = _buildHeaders(scope: resolvedScope);

    _logRequest(
      method: 'POST [MULTIPART]',
      uri: uri,
      headers: requestHeaders,
      body: 'Folder: $folder, File: $fileName (${bytes.length} bytes)',
    );

    final stopwatch = Stopwatch()..start();
    try {
      final request = http.MultipartRequest('POST', uri);
      request.headers.addAll(requestHeaders);
      request.fields['folder'] = folder;
      request.files.add(
        http.MultipartFile.fromBytes(fileField, bytes, filename: fileName),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 40),
      );
      final response = await http.Response.fromStream(streamedResponse);
      stopwatch.stop();

      _logResponse(
        method: 'POST [MULTIPART]',
        uri: uri,
        statusCode: response.statusCode,
        body: response.body,
        duration: stopwatch.elapsed,
      );

      return _processResponse<Map<String, dynamic>>(
        response,
        (data) => data is Map<String, dynamic> ? data : {'raw': data},
      );
    } catch (e, st) {
      _logError(
        method: 'POST [MULTIPART]',
        uri: uri,
        error: e,
        stackTrace: st,
      );
      return const ApiResponse<Map<String, dynamic>>(
        success: false,
        message: 'Image upload failed. Please check your connection.',
        statusCode: 0,
      );
    }
  }

  ApiResponse<T> _processResponse<T>(
    http.Response response,
    T Function(dynamic data)? parser,
  ) {
    final httpOk = response.statusCode >= 200 && response.statusCode < 300;
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final success = httpOk && decoded['success'] == true;
        final message =
            decoded['message']?.toString() ??
            (success ? 'Request completed successfully' : 'Request failed');
        final rawData = decoded['data'];

        T? parsedData;
        if (parser != null && rawData != null) {
          try {
            parsedData = parser(rawData);
          } catch (e) {
            _log('⚠️ [PARSING WARNING] Parser threw an error: $e');
            parsedData = null;
          }
        } else if (rawData is T) {
          parsedData = rawData;
        }

        return ApiResponse<T>(
          success: success,
          message: message,
          data: parsedData,
          statusCode: response.statusCode,
          raw: decoded,
        );
      } else {
        return ApiResponse<T>(
          success: httpOk,
          message: 'Received response',
          data: parser != null
              ? parser(decoded)
              : (decoded is T ? decoded : null),
          statusCode: response.statusCode,
          raw: decoded,
        );
      }
    } catch (_) {
      return ApiResponse<T>(
        success: httpOk,
        message: response.body.isNotEmpty
            ? response.body
            : 'Invalid server response (${response.statusCode})',
        statusCode: response.statusCode,
        raw: response.body,
      );
    }
  }
}
