import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';
import 'api_client.dart';

class UserModel {
  final int id;
  final String name;
  final String phone;
  final String? email;
  final String role;
  final String roleName;
  final List<String> permissions;

  UserModel({
    required this.id,
    required this.name,
    required this.phone,
    this.email,
    required this.role,
    required this.roleName,
    required this.permissions,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] is int ? json['id'] : int.parse(json['id'].toString()),
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'],
      role: json['role'] ?? 'tailor',
      roleName: json['role_name'] ?? 'Floor Tailor',
      permissions: (json['permissions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'role': role,
        'role_name': roleName,
        'permissions': permissions,
      };

  bool get isOwner =>
      role == 'owner' ||
      role == 'admin' ||
      role == 'superuser' ||
      role == 'super_admin';
  bool get isManager => isOwner || role == 'manager';
  bool get isTailor => role == 'tailor' || role == 'staff';

  bool get canEditOrder =>
      isOwner ||
      isManager ||
      permissions.contains('orders.edit') ||
      permissions.contains('*');
  bool get canDeleteOrder =>
      isOwner ||
      isManager ||
      permissions.contains('orders.delete') ||
      permissions.contains('*');
  bool get isSuperUser =>
      isOwner ||
      isManager ||
      role == 'admin' ||
      role == 'superuser' ||
      role == 'super_admin' ||
      permissions.contains('*');
  bool get canViewReports =>
      isSuperUser || permissions.contains('reports.view');
}

class AuthService extends ChangeNotifier {
  static final AuthService instance = AuthService._();
  AuthService._();

  final _storage = const FlutterSecureStorage();
  final ApiClient _api = ApiClient.instance;

  UserModel? _currentUser;
  bool _isOfflineMode = false;
  String? _deviceIdentifier;

  UserModel? get currentUser => _currentUser;
  bool get isOfflineMode => _isOfflineMode;
  bool get isAuthenticated => _currentUser != null || _isOfflineMode;
  bool get isSuperUser => _currentUser?.isSuperUser ?? false;
  bool get canViewReports => _currentUser?.canViewReports ?? false;

  Future<void> initialize() async {
    // 0. Load persistent base URL if configured
    try {
      await _api.loadBaseUrl();
    } catch (_) {}

    // 1. Get or generate persistent device identifier with keystore protection
    try {
      _deviceIdentifier = await _storage.read(key: 'device_identifier');
      if (_deviceIdentifier == null) {
        _deviceIdentifier = const Uuid().v4();
        await _storage.write(key: 'device_identifier', value: _deviceIdentifier);
      }
    } catch (e) {
      // If Android KeyStore encountered BadPaddingException or invalid key
      try {
        await _storage.deleteAll();
      } catch (_) {}
      _deviceIdentifier = const Uuid().v4();
      try {
        await _storage.write(key: 'device_identifier', value: _deviceIdentifier);
      } catch (_) {}
    }

    // 2. Load cached user profile if exists
    try {
      final cachedUserJson = await _storage.read(key: 'cached_user_profile');
      if (cachedUserJson != null) {
        try {
          _currentUser = UserModel.fromJson(jsonDecode(cachedUserJson));
        } catch (_) {}
      }
    } catch (_) {}

    notifyListeners();
  }

  String get deviceIdentifier => _deviceIdentifier ?? 'unknown-device';

  Future<UserModel> login({
    required String phoneOrLogin,
    required String password,
    String? deviceName,
  }) async {
    final response = await _api.post('/auth/login', body: {
      'login': phoneOrLogin,
      'password': password,
      'device_identifier': deviceIdentifier,
      'device_name': deviceName ?? (kIsWeb ? 'Web Browser' : (Platform.isAndroid ? 'Android Phone' : 'Staff Device')),
      'platform': kIsWeb ? 'web' : Platform.operatingSystem,
      'app_version': '1.0.0',
    });

    final token = response['token'] as String;
    await _api.setToken(token);

    final user = UserModel.fromJson(response['user']);
    _currentUser = user;
    _isOfflineMode = false;

    // Cache user profile for offline session continuity
    await _storage.write(key: 'cached_user_profile', value: jsonEncode(user.toJson()));

    notifyListeners();
    return user;
  }

  void enableOfflineMode() {
    _isOfflineMode = true;
    _currentUser ??= UserModel(
      id: 0,
      name: 'Floor Tailor (Offline Mode)',
      phone: '0300-0000000',
      role: 'tailor',
      roleName: 'Floor Staff (Offline)',
      permissions: ['orders.create', 'orders.view', 'customers.view'],
    );
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await _api.post('/auth/logout');
    } catch (_) {
      // Ignored if offline
    }

    await _api.clearToken();
    await _storage.delete(key: 'cached_user_profile');
    _currentUser = null;
    _isOfflineMode = false;

    notifyListeners();
  }
}

