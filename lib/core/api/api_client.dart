import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic errors;

  ApiException(this.message, {this.statusCode, this.errors});

  @override
  String toString() => message;
}

class AuthException extends ApiException {
  AuthException(super.message, {super.statusCode});
}

class ConflictException extends ApiException {
  final dynamic existingData;
  ConflictException(super.message, {super.statusCode, this.existingData});
}

class ApiClient {
  static final ApiClient instance = ApiClient._();
  ApiClient._();

  final _storage = const FlutterSecureStorage();
  final http.Client _httpClient = http.Client();

  // Default production & local fallback base URLs
  static const String defaultProductionUrl = 'https://tailors.bismamall.com/api/v1';
  String _baseUrl = defaultProductionUrl;

  String get baseUrl => _baseUrl;

  Future<void> loadBaseUrl() async {
    try {
      final savedUrl = await _storage.read(key: 'custom_base_url');
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _baseUrl = savedUrl.trim();
      }
    } catch (_) {}
  }

  Future<void> setBaseUrl(String url) async {
    if (url.trim().isNotEmpty) {
      _baseUrl = url.trim().endsWith('/')
          ? url.trim().substring(0, url.trim().length - 1)
          : url.trim();
      try {
        await _storage.write(key: 'custom_base_url', value: _baseUrl);
      } catch (_) {}
    }
  }

  Future<String?> getToken() async {
    try {
      return await _storage.read(key: 'sanctum_token');
    } catch (_) {
      return null;
    }
  }

  Future<void> setToken(String token) async {
    await _storage.write(key: 'sanctum_token', value: token);
  }

  Future<void> clearToken() async {
    await _storage.delete(key: 'sanctum_token');
  }

  Future<bool> isNetworkConnected() async {
    try {
      final connectivityResult = await Connectivity()
          .checkConnectivity()
          .timeout(const Duration(seconds: 2));
      if (connectivityResult.contains(ConnectivityResult.none)) {
        return false;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<Map<String, String>> _buildHeaders() async {
    final headers = {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  Future<dynamic> get(String endpoint, {Map<String, String>? queryParams}) async {
    final uri = Uri.parse('$_baseUrl$endpoint').replace(queryParameters: queryParams);
    return _sendRequest(() async => _httpClient.get(uri, headers: await _buildHeaders()));
  }

  Future<dynamic> post(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    final payload = body != null ? jsonEncode(body) : null;
    return _sendRequest(() async => _httpClient.post(uri, headers: await _buildHeaders(), body: payload));
  }

  Future<dynamic> patch(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    final payload = body != null ? jsonEncode(body) : null;
    return _sendRequest(() async => _httpClient.patch(uri, headers: await _buildHeaders(), body: payload));
  }

  Future<dynamic> put(String endpoint, {dynamic body}) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    final payload = body != null ? jsonEncode(body) : null;
    return _sendRequest(() async => _httpClient.put(uri, headers: await _buildHeaders(), body: payload));
  }

  Future<dynamic> delete(String endpoint) async {
    final uri = Uri.parse('$_baseUrl$endpoint');
    return _sendRequest(() async => _httpClient.delete(uri, headers: await _buildHeaders()));
  }

  Future<dynamic> uploadFile(
    String endpoint,
    File file, {
    String fieldName = 'photo',
    Map<String, String>? additionalFields,
  }) async {
    final isConnected = await isNetworkConnected();
    if (!isConnected) {
      throw ApiException('No internet connection. Operating in offline resilient mode.');
    }

    final uri = Uri.parse('$_baseUrl$endpoint');
    final request = http.MultipartRequest('POST', uri);

    final token = await getToken();
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json';

    if (additionalFields != null) {
      request.fields.addAll(additionalFields);
    }

    final ext = file.path.split('.').last.toLowerCase();
    final mimeSubtype = (ext == 'png') ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg');

    final multipartFile = await http.MultipartFile.fromPath(
      fieldName,
      file.path,
      contentType: MediaType('image', mimeSubtype),
    );
    request.files.add(multipartFile);

    try {
      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);
      final responseBody = response.body.isNotEmpty ? jsonDecode(response.body) : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return responseBody;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException(
          responseBody?['message'] ?? 'Authentication failed or session expired.',
          statusCode: response.statusCode,
        );
      }

      throw ApiException(
        responseBody?['message'] ?? 'Upload failed (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } on SocketException {
      throw ApiException('Unable to connect to Bisma Tailors API server.');
    } on TimeoutException {
      throw ApiException('Photo upload timed out.');
    }
  }

  Future<dynamic> _sendRequest(Future<http.Response> Function() requestFn) async {
    final isConnected = await isNetworkConnected();
    if (!isConnected) {
      throw ApiException('No internet connection. Operating in offline resilient mode.');
    }

    try {
      final response = await requestFn().timeout(const Duration(seconds: 12));
      final responseBody = response.body.isNotEmpty ? jsonDecode(response.body) : null;

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return responseBody;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        throw AuthException(
          responseBody?['message'] ?? 'Authentication failed or session expired.',
          statusCode: response.statusCode,
        );
      }

      if (response.statusCode == 409) {
        throw ConflictException(
          responseBody?['warning'] ?? responseBody?['error'] ?? 'Conflict detected.',
          statusCode: 409,
          existingData: responseBody?['existing_customer'],
        );
      }

      if (response.statusCode == 422) {
        final errors = responseBody?['errors'];
        final message = responseBody?['message'] ?? 'Validation failed.';
        throw ApiException(message, statusCode: 422, errors: errors);
      }

      throw ApiException(
        responseBody?['message'] ?? 'Server error occurred (HTTP ${response.statusCode}).',
        statusCode: response.statusCode,
      );
    } on SocketException {
      throw ApiException('Unable to connect to Bisma Tailors API server. Server may be offline.');
    } on TimeoutException {
      throw ApiException('API request timed out. Please check your network connection.');
    } on FormatException {
      throw ApiException('Invalid response format from server.');
    }
  }
}

