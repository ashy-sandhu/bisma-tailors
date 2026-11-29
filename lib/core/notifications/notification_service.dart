import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int idTodayDeliveries = 1001;
  static const int idOverdueAlert = 1002;

  // Notification channels
  static const String channelToday = 'bisma_today_channel';
  static const String channelOverdue = 'bisma_overdue_channel';
  static const String channelBookings = 'bisma_bookings_channel';

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Function(String? payload)? onNotificationTapped;

  Future<void> init() async {
    try {
      tz.initializeTimeZones();
    } catch (_) {}

    try {
      const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Notification clicked: ${response.payload}');
          onNotificationTapped?.call(response.payload);
        },
      );

      // Explicitly register Android notification channels and request runtime permissions
      final androidImpl = _notificationsPlugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (androidImpl != null) {
        final granted = await androidImpl.requestNotificationsPermission();
        debugPrint('[NotificationService] Android Notification Permission Granted: $granted');

        try {
          await androidImpl.requestExactAlarmsPermission();
        } catch (_) {}

        await androidImpl.createNotificationChannel(
          const AndroidNotificationChannel(
            channelToday,
            'Today Deliveries Briefing',
            description: 'Morning summary of suits scheduled for giving back today',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );

        await androidImpl.createNotificationChannel(
          const AndroidNotificationChannel(
            channelOverdue,
            'Overdue Suits Alert',
            description: 'High-priority alerts for suits whose delivery dates have passed',
            importance: Importance.max,
            playSound: true,
            enableVibration: true,
          ),
        );

        await androidImpl.createNotificationChannel(
          const AndroidNotificationChannel(
            channelBookings,
            'New Suit Bookings',
            description: 'Real-time multi-device alerts when a suit order is booked',
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        );
        debugPrint('[NotificationService] All 3 Android Notification Channels created successfully');
      }
    } catch (e) {
      debugPrint('[NotificationService] init warning: $e');
    }
  }

  /// Generic notification sender (used for test alerts and fallback)
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String channelKey = channelBookings,
  }) async {
    final androidDetails = AndroidNotificationDetails(
      channelKey,
      'Bisma Tailors Alerts',
      channelDescription: 'Notifications for suit deliveries, reminders and shop awareness',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    try {
      debugPrint('[NotificationService] Posting generic notification id=$id title=$title');
      await _notificationsPlugin.show(
        id,
        title,
        body,
        NotificationDetails(android: androidDetails),
        payload: payload,
      );
      debugPrint('[NotificationService] Generic notification $id delivered');
    } catch (e) {
      debugPrint('[NotificationService] Error posting notification $id: $e');
    }
  }

  /// 1. Shows or updates the 9:00 AM Today's Deliveries Notification
  Future<void> showTodayDeliveriesBriefing({
    required int totalSuits,
    required int urgentSuits,
  }) async {
    final title = urgentSuits > 0
        ? '⚡ Today Deliveries: $totalSuits Suits Scheduled'
        : 'Today Deliveries: $totalSuits Suits Scheduled';

    final body = urgentSuits > 0
        ? '$totalSuits suits scheduled for delivery today (including $urgentSuits URGENT).'
        : '$totalSuits suits are scheduled for delivery today.';

    final androidDetails = AndroidNotificationDetails(
      channelToday,
      'Today Deliveries Briefing',
      channelDescription: 'Morning summary of suits scheduled for giving back today',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    try {
      debugPrint('[NotificationService] Posting 9 AM Today Deliveries: $title');
      await _notificationsPlugin.show(
        idTodayDeliveries,
        title,
        body,
        NotificationDetails(android: androidDetails),
        payload: jsonEncode({'type': 'today_deliveries'}),
      );
      debugPrint('[NotificationService] 9 AM Today Deliveries delivered to tray');
    } catch (e) {
      debugPrint('[NotificationService] Error posting 9 AM Today Deliveries: $e');
    }
  }

  /// 2. Shows the 9:00 AM Overdue Suits Notification (Only if overdue > 0)
  Future<void> showOverdueAlert({
    required int overdueSuits,
  }) async {
    if (overdueSuits <= 0) {
      await cancelNotification(idOverdueAlert);
      return;
    }

    final title = '⚠️ Overdue Alert: $overdueSuits Suits Pending!';
    final body = 'Delivery date has passed for $overdueSuits suit(s). Please complete and handover to customers.';

    final androidDetails = AndroidNotificationDetails(
      channelOverdue,
      'Overdue Suits Alert',
      channelDescription: 'High-priority alerts for suits whose delivery dates have passed',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    try {
      debugPrint('[NotificationService] Posting Overdue Alert: $title');
      await _notificationsPlugin.show(
        idOverdueAlert,
        title,
        body,
        NotificationDetails(android: androidDetails),
        payload: jsonEncode({'type': 'overdue_orders'}),
      );
      debugPrint('[NotificationService] Overdue Alert delivered to tray');
    } catch (e) {
      debugPrint('[NotificationService] Error posting Overdue Alert: $e');
    }
  }

  /// 3. Shows Real-Time Booking Alert when an order is booked on any device
  Future<void> showOrderBookedAlert({
    required String slipNumber,
    required String customerName,
    required int suitQuantity,
    required String deliveryDate,
    required bool isUrgent,
    int? orderId,
  }) async {
    final title = isUrgent
        ? '🚨 URGENT Order Booked: Slip #$slipNumber'
        : '🧵 New Order Booked: Slip #$slipNumber';

    final body = '$customerName • $suitQuantity Suit(s) • Due: $deliveryDate${isUrgent ? ' (URGENT)' : ''}';

    final androidDetails = AndroidNotificationDetails(
      channelBookings,
      'New Suit Bookings',
      channelDescription: 'Real-time multi-device alerts when a suit order is booked',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    final notifId = (orderId != null && orderId > 0)
        ? orderId
        : (slipNumber.hashCode.abs() % 100000) + 2000;

    try {
      debugPrint('[NotificationService] Posting Order Booked: $title');
      await _notificationsPlugin.show(
        notifId,
        title,
        body,
        NotificationDetails(android: androidDetails),
        payload: jsonEncode({
          'type': 'order_booked',
          'slip_number': slipNumber,
          'order_id': orderId,
        }),
      );
      debugPrint('[NotificationService] Order Booked delivered to tray');
    } catch (e) {
      debugPrint('[NotificationService] Error posting Order Booked: $e');
    }
  }

  /// Schedule local offline 9:00 AM alarms as a failsafe
  Future<void> scheduleDaily9AMBriefing({
    required int totalSuitsToday,
    required int urgentSuitsToday,
    required int overdueSuits,
  }) async {
    final scheduledTime = _nextInstanceOfTime(9, 0);

    // Schedule Today's Deliveries Notification
    final todayTitle = urgentSuitsToday > 0
        ? '⚡ Today Deliveries: $totalSuitsToday Suits Scheduled'
        : 'Today Deliveries: $totalSuitsToday Suits Scheduled';
    final todayBody = urgentSuitsToday > 0
        ? '$totalSuitsToday suits scheduled for delivery today (including $urgentSuitsToday URGENT).'
        : '$totalSuitsToday suits are scheduled for delivery today.';

    try {
      await _notificationsPlugin.zonedSchedule(
        idTodayDeliveries,
        todayTitle,
        todayBody,
        scheduledTime,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            channelToday,
            'Today Deliveries Briefing',
            channelDescription: 'Morning summary of suits scheduled for giving back today',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: jsonEncode({'type': 'today_deliveries'}),
      );
    } catch (e) {
      debugPrint('scheduleDaily9AMBriefing today error: $e');
    }

    // Schedule Overdue Alert if overdue > 0
    if (overdueSuits > 0) {
      try {
        await _notificationsPlugin.zonedSchedule(
          idOverdueAlert,
          '⚠️ Overdue Alert: $overdueSuits Suits Pending!',
          'Delivery date has passed for $overdueSuits suit(s). Please complete and handover to customers.',
          scheduledTime,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              channelOverdue,
              'Overdue Suits Alert',
              channelDescription: 'High-priority alerts for suits whose delivery dates have passed',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: jsonEncode({'type': 'overdue_orders'}),
        );
      } catch (e) {
        debugPrint('scheduleDaily9AMBriefing overdue error: $e');
      }
    } else {
      await cancelNotification(idOverdueAlert);
    }
  }

  Future<void> cancelNotification(int id) async {
    try {
      await _notificationsPlugin.cancel(id);
    } catch (_) {}
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }
}
