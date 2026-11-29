import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../api/api_client.dart';
import '../api/auth_service.dart';
import '../database/database_helper.dart';
import '../../models/customer_model.dart';
import 'notification_service.dart';

class MultiDeviceSyncService {
  MultiDeviceSyncService._();
  static final MultiDeviceSyncService instance = MultiDeviceSyncService._();

  final ApiClient _api = ApiClient.instance;
  final _storage = const FlutterSecureStorage();

  Timer? _pollingTimer;
  bool _isPolling = false;
  int _lastSeenNotificationId = 0;

  // Callback to inform UI/OrderProvider to refresh when new order arrives
  VoidCallback? onNewOrderReceived;

  // Callback to inform CustomerProvider to refresh when customer data changes
  VoidCallback? onCustomerChanged;

  Future<void> start() async {
    // 1. Load last seen notification ID from persistent storage
    try {
      final savedId = await _storage.read(key: 'last_seen_notification_id');
      if (savedId != null) {
        _lastSeenNotificationId = int.tryParse(savedId) ?? 0;
      }
    } catch (_) {}

    // 2. Immediate catch-up check
    await pollNewNotifications();

    // 3. Start recurring background check (every 15 seconds)
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      pollNewNotifications();
    });
  }

  void stop() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> pollNewNotifications() async {
    if (_isPolling) return;
    if (!AuthService.instance.isAuthenticated) {
      debugPrint('[MultiDeviceSyncService] Skipping poll: User not authenticated yet');
      return;
    }
    _isPolling = true;

    try {
      debugPrint('[MultiDeviceSyncService] Polling /notifications/feed (after_id=$_lastSeenNotificationId)...');
      final response = await _api.get(
        '/notifications/feed?after_id=$_lastSeenNotificationId&limit=25',
      );

      final notifications = response['notifications'] as List<dynamic>?;
      final latestId = response['latest_id'] as int? ?? _lastSeenNotificationId;

      debugPrint('[MultiDeviceSyncService] Server returned ${notifications?.length ?? 0} notification(s), latestId=$latestId');

      if (notifications != null && notifications.isNotEmpty) {
        final currentDeviceId = AuthService.instance.deviceIdentifier;
        bool hasNewOrders = false;
        bool hasCustomerChanges = false;

        for (final item in notifications) {
          if (item is! Map<String, dynamic>) continue;

          final id = item['id'] as int? ?? 0;
          final type = item['type'] as String? ?? '';
          final deviceId = item['device_identifier'] as String?;
          final payload = item['payload'] is Map<String, dynamic>
              ? item['payload'] as Map<String, dynamic>
              : (item['payload'] is String ? jsonDecode(item['payload']) : null);

          debugPrint('[MultiDeviceSyncService] Incoming event #$id type=$type sender=$deviceId (myDevice=$currentDeviceId)');

          // Update last seen tracking
          if (id > _lastSeenNotificationId) {
            _lastSeenNotificationId = id;
          }

          // Case 1: Order Booked on another device
          if (type == 'order_booked') {
            // If booked by THIS device, don't show duplicate alert
            if (deviceId != null && deviceId == currentDeviceId) {
              continue;
            }

            final slipNumber = payload?['slip_number']?.toString() ?? 'Slip';
            final custName = payload?['customer_name']?.toString() ?? 'Customer';
            final qty = (payload?['suit_quantity'] as num?)?.toInt() ?? 1;
            final delivDate = payload?['delivery_date']?.toString() ?? '';
            final isUrgent = payload?['is_urgent'] == true || payload?['is_urgent'] == 1;
            final orderId = (payload?['order_id'] as num?)?.toInt();

            await NotificationService.instance.showOrderBookedAlert(
              slipNumber: slipNumber,
              customerName: custName,
              suitQuantity: qty,
              deliveryDate: delivDate,
              isUrgent: isUrgent,
              orderId: orderId,
            );

            hasNewOrders = true;
          }

          // Case 2: 9:00 AM Today's Deliveries Briefing
          else if (type == 'today_deliveries_9am') {
            final totalToday = (payload?['total_today'] as num?)?.toInt() ?? 0;
            final urgentToday = (payload?['urgent_today'] as num?)?.toInt() ?? 0;

            await NotificationService.instance.showTodayDeliveriesBriefing(
              totalSuits: totalToday,
              urgentSuits: urgentToday,
            );
          }

          // Case 3: 9:00 AM Overdue Suits Alert
          else if (type == 'overdue_alert_9am') {
            final overdueCount = (payload?['overdue_count'] as num?)?.toInt() ?? 0;
            if (overdueCount > 0) {
              await NotificationService.instance.showOverdueAlert(
                overdueSuits: overdueCount,
              );
            }
          }

          // Case 4: Customer Created on another device
          else if (type == 'customer_created') {
            if (deviceId != null && deviceId == currentDeviceId) continue;
            hasCustomerChanges = true;
          }

          // Case 5: Customer or Measurements Updated on another device
          else if (type == 'customer_updated') {
            if (deviceId != null && deviceId == currentDeviceId) continue;
            final custNumber = payload?['customer_number']?.toString();
            final phone = payload?['phone']?.toString();
            final newName = payload?['name']?.toString();

            try {
              CustomerModel? localCust;
              if (custNumber != null && custNumber.isNotEmpty) {
                localCust = await DatabaseHelper.instance.getCustomerByUuid(custNumber);
              }
              if (localCust == null && phone != null && phone.isNotEmpty) {
                localCust = await DatabaseHelper.instance.getCustomerByPhone(phone);
              }

              if (localCust != null && (newName != null || phone != null)) {
                await DatabaseHelper.instance.updateCustomer(localCust.copyWith(
                  name: newName ?? localCust.name,
                  phone: (phone != null && phone.isNotEmpty) ? phone : localCust.phone,
                ));
              }
            } catch (_) {}

            hasCustomerChanges = true;
          }

          // Case 6: Customer Deleted on another device
          else if (type == 'customer_deleted') {
            if (deviceId != null && deviceId == currentDeviceId) continue;
            final custNumber = payload?['customer_number']?.toString();
            final phone = payload?['phone']?.toString();
            try {
              CustomerModel? cust;
              if (custNumber != null && custNumber.isNotEmpty) {
                cust = await DatabaseHelper.instance.getCustomerByUuid(custNumber);
              }
              if (cust == null && phone != null && phone.isNotEmpty) {
                cust = await DatabaseHelper.instance.getCustomerByPhone(phone);
              }
              if (cust?.id != null) {
                await DatabaseHelper.instance.deleteCustomer(cust!.id!);
              }
            } catch (_) {}
            hasCustomerChanges = true;
          }

          // Case 7: Order Deleted on another device
          else if (type == 'order_deleted') {
            if (deviceId != null && deviceId == currentDeviceId) continue;
            final uuid = payload?['client_order_uuid']?.toString();
            final slip = payload?['slip_number']?.toString();
            try {
              if (uuid != null && uuid.isNotEmpty) {
                await DatabaseHelper.instance.deleteOrderByUuid(uuid);
              } else if (slip != null && slip.isNotEmpty) {
                await DatabaseHelper.instance.deleteOrderBySlipNumber(slip);
              }
            } catch (_) {}
            hasNewOrders = true;
          }

          // Case 8: Order Updated on another device
          else if (type == 'order_updated') {
            if (deviceId != null && deviceId == currentDeviceId) continue;
            hasNewOrders = true;
          }
        }

        // Save progress to prevent duplicate alerts
        await _storage.write(
          key: 'last_seen_notification_id',
          value: _lastSeenNotificationId.toString(),
        );

        // Notify UI to refresh local data if new orders or customer events arrived
        if (hasNewOrders) {
          onNewOrderReceived?.call();
        }
        if (hasCustomerChanges) {
          onCustomerChanged?.call();
        }
      } else if (latestId > _lastSeenNotificationId) {
        _lastSeenNotificationId = latestId;
        await _storage.write(
          key: 'last_seen_notification_id',
          value: _lastSeenNotificationId.toString(),
        );
      }
    } catch (e) {
      debugPrint('[MultiDeviceSyncService] Poll error: $e');
    } finally {
      _isPolling = false;
    }
  }
}
