import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/api/api_client.dart';
import '../core/printing/thermal_printer_service.dart';
import '../core/repositories/order_repository.dart';

class SettingsProvider with ChangeNotifier {
  final _storage = const FlutterSecureStorage();

  String _printerIp = '192.168.100.34';
  int _printerPort = 9100;
  int _paperWidthMm = 80;
  String _shopName = 'Bisma Tailors';
  String _shopPhone = '0306-4571000';
  String _shopAddress = 'Bisma Shopping Mall';
  String _cloudServerUrl = ApiClient.defaultProductionUrl;

  String get printerIp => _printerIp;
  int get printerPort => _printerPort;
  int get paperWidthMm => _paperWidthMm;
  String get shopName => _shopName;
  String get shopPhone => _shopPhone;
  String get shopAddress => _shopAddress;
  String get cloudServerUrl => _cloudServerUrl;

  bool _isTestingPrinter = false;
  bool get isTestingPrinter => _isTestingPrinter;

  SettingsProvider() {
    loadSettings();
  }

  Future<void> loadSettings() async {
    try {
      final ip = await _storage.read(key: 'setting_printer_ip');
      if (ip != null && ip.trim().isNotEmpty) _printerIp = ip.trim();

      final port = await _storage.read(key: 'setting_printer_port');
      if (port != null) _printerPort = int.tryParse(port) ?? 9100;

      final width = await _storage.read(key: 'setting_paper_width');
      if (width != null) _paperWidthMm = int.tryParse(width) ?? 80;

      final name = await _storage.read(key: 'setting_shop_name');
      if (name != null && name.trim().isNotEmpty) _shopName = name.trim();

      final phone = await _storage.read(key: 'setting_shop_phone');
      if (phone != null && phone.trim().isNotEmpty && !phone.contains('1234567') && !phone.contains('4828629')) {
        _shopPhone = phone.trim();
      } else {
        _shopPhone = '0306-4571000';
      }

      final address = await _storage.read(key: 'setting_shop_address');
      if (address != null && address.trim().isNotEmpty) _shopAddress = address.trim();

      final url = await _storage.read(key: 'setting_cloud_url');
      if (url != null && url.trim().isNotEmpty) {
        _cloudServerUrl = url.trim();
        await ApiClient.instance.setBaseUrl(_cloudServerUrl);
      } else {
        _cloudServerUrl = ApiClient.defaultProductionUrl;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> updatePrinterSettings({
    required String ip,
    required int port,
    required int paperWidthMm,
  }) async {
    _printerIp = ip.trim();
    _printerPort = port;
    _paperWidthMm = paperWidthMm;
    try {
      await _storage.write(key: 'setting_printer_ip', value: _printerIp);
      await _storage.write(key: 'setting_printer_port', value: _printerPort.toString());
      await _storage.write(key: 'setting_paper_width', value: _paperWidthMm.toString());
    } catch (_) {}
    notifyListeners();
  }

  Future<void> updateShopInfo({
    required String name,
    required String phone,
    required String address,
    String? cloudUrl,
  }) async {
    _shopName = name.trim();
    _shopPhone = phone.trim();
    _shopAddress = address.trim();
    if (cloudUrl != null && cloudUrl.trim().isNotEmpty) {
      _cloudServerUrl = cloudUrl.trim();
      await ApiClient.instance.setBaseUrl(_cloudServerUrl);
    }
    try {
      await _storage.write(key: 'setting_shop_name', value: _shopName);
      await _storage.write(key: 'setting_shop_phone', value: _shopPhone);
      await _storage.write(key: 'setting_shop_address', value: _shopAddress);
      if (cloudUrl != null && cloudUrl.trim().isNotEmpty) {
        await _storage.write(key: 'setting_cloud_url', value: _cloudServerUrl);
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<bool> testPrinterConnection() async {
    _isTestingPrinter = true;
    notifyListeners();

    final result = await ThermalPrinterService.instance.testConnection(_printerIp, _printerPort);

    _isTestingPrinter = false;
    notifyListeners();
    return result;
  }

  Future<Map<String, int>> triggerCloudSync() async {
    if (_cloudServerUrl.isNotEmpty) {
      await ApiClient.instance.setBaseUrl(_cloudServerUrl);
    }
    return await OrderRepository.instance.performTwoWaySync();
  }
}
