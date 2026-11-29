import 'package:flutter_test/flutter_test.dart';
import 'package:bisma_tailors/core/api/api_client.dart';
import 'package:bisma_tailors/core/api/auth_service.dart';

void main() {
  group('Phase 4: Flutter API & Auth Verification', () {
    test('ApiClient initializes with default production base URL and allows reconfiguration', () {
      final client = ApiClient.instance;
      expect(client.baseUrl, equals(ApiClient.defaultProductionUrl));

      client.setBaseUrl('http://192.168.100.35:8000/api/v1/');
      expect(client.baseUrl, equals('http://192.168.100.35:8000/api/v1'));

      // Restore default
      client.setBaseUrl(ApiClient.defaultProductionUrl);
      expect(client.baseUrl, equals(ApiClient.defaultProductionUrl));
    });

    test('UserModel role parsing correctly detects Owner and Tailor capabilities', () {
      final owner = UserModel(
        id: 1,
        name: 'Ahsan Malik',
        phone: '0308910018',
        role: 'owner',
        roleName: 'Executive Admin',
        permissions: ['*'],
      );

      expect(owner.isOwner, isTrue);
      expect(owner.isManager, isTrue);
      expect(owner.isTailor, isFalse);

      final tailor = UserModel(
        id: 2,
        name: 'Master Tailor',
        phone: '03089120018',
        role: 'tailor',
        roleName: 'Floor Tailor',
        permissions: ['orders.create', 'orders.view'],
      );

      expect(tailor.isOwner, isFalse);
      expect(tailor.isManager, isFalse);
      expect(tailor.isTailor, isTrue);
    });

    test('AuthService offline mode activation provides immediate fallback session', () {
      final auth = AuthService.instance;
      auth.enableOfflineMode();

      expect(auth.isOfflineMode, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.currentUser?.role, equals('tailor'));
    });
  });
}

