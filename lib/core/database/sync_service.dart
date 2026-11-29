import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:http/http.dart' as http;
import 'database_helper.dart';

class SyncService {
  SyncService._();
  static final SyncService instance = SyncService._();

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  /// Checks if device currently has active internet connectivity
  Future<bool> hasInternet() async {
    final connectivityResults = await Connectivity().checkConnectivity();
    if (connectivityResults.contains(ConnectivityResult.mobile) ||
        connectivityResults.contains(ConnectivityResult.wifi) ||
        connectivityResults.contains(ConnectivityResult.ethernet)) {
      return true;
    }
    return false;
  }

  /// Triggers background sync to online server/dashboard
  Future<int> syncPendingRecords({String? serverBaseUrl}) async {
    if (_isSyncing) return 0;
    final isOnline = await hasInternet();
    if (!isOnline) return 0;

    _isSyncing = true;
    int syncedCount = 0;

    try {
      final db = await DatabaseHelper.instance.database;
      
      // 1. Fetch un-synced orders
      final unsyncedOrders = await db.query(
        'orders',
        where: 'is_synced = 0',
      );

      if (unsyncedOrders.isNotEmpty && serverBaseUrl != null && serverBaseUrl.isNotEmpty) {
        for (final row in unsyncedOrders) {
          try {
            final response = await http.post(
              Uri.parse('$serverBaseUrl/api/sync/orders'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode(row),
            ).timeout(const Duration(seconds: 10));

            if (response.statusCode >= 200 && response.statusCode < 300) {
              await db.update(
                'orders',
                {'is_synced': 1},
                where: 'id = ?',
                whereArgs: [row['id']],
              );
              syncedCount++;
            }
          } catch (_) {
            // Continues offline resilience if server is unreachable
          }
        }
      }
    } finally {
      _isSyncing = false;
    }

    return syncedCount;
  }
}

