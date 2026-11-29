import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import '../api/api_client.dart';
import '../database/database_helper.dart';
import 'customer_repository.dart';
import '../../models/order_model.dart';
import '../../models/customer_model.dart';
import '../../models/measurement_model.dart';
import '../../models/fabric_photo_model.dart';
import '../../models/order_extra_model.dart';

class OrderRepository {
  static final OrderRepository instance = OrderRepository._();
  OrderRepository._();

  final ApiClient _api = ApiClient.instance;
  final DatabaseHelper _db = DatabaseHelper.instance;

  /// Fetch dashboard KPIs, pulling from central server if connected or calculating locally
  Future<Map<String, dynamic>> getDashboardSummary() async {
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final response = await _api.get('/dashboard/summary');
        if (response != null && response['kpis'] != null) {
          return {
            'today_due': response['kpis']['today_due'] ?? 0,
            'urgent_overdue': response['kpis']['urgent_overdue'] ?? 0,
            'in_stitching': response['kpis']['in_stitching'] ?? 0,
            'ready_pickup': response['kpis']['ready_pickup'] ?? 0,
            'delivered': response['kpis']['delivered'] ?? 0,
            'uncollected_balances': (response['kpis']['uncollected_balances'] as num?)?.toDouble() ?? 0.0,
            'is_server_authoritative': true,
          };
        }
      }
    } catch (_) {
      // Graceful offline fallback
    }

    // Offline Local SQLite calculation
    final dbStats = await _db.getDashboardStats();
    return {
      'today_due': dbStats['due_today'] ?? 0,
      'urgent_overdue': dbStats['overdue'] ?? 0,
      'in_stitching': dbStats['in_progress'] ?? 0,
      'ready_pickup': dbStats['ready_pickup'] ?? 0,
      'uncollected_balances': dbStats['pending_balance'] ?? 0.0,
      'is_server_authoritative': false,
    };
  }

  /// Fetch orders with filtering
  Future<List<OrderModel>> getOrders({String? filter, String? status, String? query}) async {
    // 1. Fetch from local SQLite cache for instant response
    List<OrderModel> orders = await _db.getAllOrders(statusFilter: status, searchQuery: query);

    // 2. Refresh from server if online
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final params = <String, String>{};
        if (filter != null) params['filter'] = filter;
        if (status != null) params['status'] = status;
        if (query != null && query.isNotEmpty) params['query'] = query;

        final response = await _api.get('/orders', queryParams: params.isNotEmpty ? params : null);
        if (response != null && response['data'] is List) {
          // Merge server orders into local cache if needed
          return await _db.getAllOrders(statusFilter: status, searchQuery: query);
        }
      }
    } catch (_) {}

    return orders;
  }

  /// Create new suit intake order (Online first with atomic offline fallback)
  Future<OrderModel> createOrder({
    required OrderModel order,
    required MeasurementModel measurements,
    List<FabricPhotoModel> photos = const [],
    List<OrderExtraModel> extras = const [],
  }) async {
    String finalSlipNumber = order.slipNumber;
    int isSynced = 0;

    // Try submitting directly to server
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final measurementsPayload = {
          'lambaai': measurements.lambaai?.toString(),
          'tera': measurements.tera?.toString(),
          'chaati': measurements.chaati?.toString(),
          'kamar': measurements.kamar?.toString(),
          'ghaer': measurements.ghaer?.toString(),
          'baazu': measurements.baazu?.toString(),
          'gala': measurements.collarSize?.toString(),
          'cuff_width': measurements.cuffWidth?.toString(),
          'shalwar_length': measurements.shalwarLength?.toString(),
          'paoncha': measurements.paoncha?.toString(),
          'asan': measurements.asan?.toString(),
          'collar_type': order.collarStyle,
          'cuff_style': order.cuffStyle,
          'pocket_style': order.pocketStyle,
          'daman_style': order.damanStyle,
          'stitch_type': order.stitchType,
          'special_instructions': order.specialInstructions,
        };

        final response = await _api.post('/orders', body: {
          'client_order_uuid': order.uuid,
          'customer_data': {
            'name': order.customerName,
            'phone': order.customerPhone,
          },
          'suit_quantity': order.suitQuantity,
          'unit_price': order.ratePerSuit,
          'extra_amount': order.extraAmount,
          'extras': extras.map((e) => {'item_name': e.itemName, 'price': e.price}).toList(),
          'order_source': order.orderSource,
          'order_date': DateFormat('yyyy-MM-dd').format(order.bookingDate),
          'promised_delivery_date': DateFormat('yyyy-MM-dd').format(order.deliveryDate),
          'is_urgent': order.isUrgent,
          'special_instructions': order.specialInstructions,
          'measurements': measurementsPayload,
          'advance_payment': order.advancePaid,
          'payment_method': 'cash',
        });

        if (response != null && response['order'] != null) {
          finalSlipNumber = response['order']['order_number'] ?? order.slipNumber;
          isSynced = 1;
        }
      }
    } catch (_) {
      // Kept as offline draft (is_synced = 0)
      isSynced = 0;
    }

    final orderToSave = order.copyWith(
      slipNumber: finalSlipNumber,
      isSynced: isSynced,
    );

    // Save locally into SQLite
    final localId = await _db.insertOrder(
      order: orderToSave,
      measurement: measurements,
      extras: extras,
      photoPaths: photos.map((p) => p.photoPath).toList(),
    );

    // If order was submitted to server, immediately upload its fabric photos in background
    if (isSynced == 1 && photos.isNotEmpty) {
      final targetId = orderToSave.uuid.isNotEmpty ? orderToSave.uuid : finalSlipNumber;
      for (final ph in photos) {
        if (!ph.photoPath.startsWith('http')) {
          uploadOrderPhoto(localId, targetId, ph.photoPath).catchError((e) {
            debugPrint('Error uploading photo during createOrder: $e');
          });
        }
      }
    }

    return orderToSave.copyWith(id: localId);
  }

  /// Sync all pending offline draft orders to central backend
  Future<int> syncPendingDrafts() async {
    final isOnline = await _api.isNetworkConnected();
    if (!isOnline) return 0;

    // Push pending customers and measurements first so orders resolve properly
    await CustomerRepository.instance.syncPendingCustomers();

    final db = await _db.database;
    final unsynced = await db.query(
      'orders',
      where: 'is_synced = 0',
    );

    if (unsynced.isEmpty) return 0;

    final List<Map<String, dynamic>> draftsPayload = [];
    for (final row in unsynced) {
      final orderId = row['id'] as int;
      final mSnapshot = await _db.getOrderMeasurements(orderId);
      final extrasRows = await db.query('order_extras', where: 'order_id = ?', whereArgs: [orderId]);
      final extrasList = extrasRows.map((e) => {
        'item_name': e['item_name'],
        'price': e['price'],
      }).toList();

      draftsPayload.add({
        'client_order_uuid': row['uuid'],
        'customer_name': row['customer_name'],
        'customer_phone': row['customer_phone'],
        'suit_quantity': row['suit_quantity'],
        'unit_price': row['rate_per_suit'],
        'extra_amount': row['extra_amount'] ?? 0.0,
        'extras': extrasList,
        'advance_payment': row['advance_paid'],
        'promised_delivery_date': row['delivery_date'],
        'is_urgent': (row['is_urgent'] == 1),
        'order_source': row['order_source'] ?? 'mall',
        'special_instructions': row['special_instructions'],
        'status': row['status'],
        'measurements': {
          'lambaai': mSnapshot?.lambaai?.toString(),
          'tera': mSnapshot?.tera?.toString(),
          'chaati': mSnapshot?.chaati?.toString(),
          'kamar': mSnapshot?.kamar?.toString(),
          'ghaer': mSnapshot?.ghaer?.toString(),
          'baazu': mSnapshot?.baazu?.toString(),
          'gala': mSnapshot?.collarSize?.toString(),
          'cuff_width': mSnapshot?.cuffWidth?.toString(),
          'cuff_length': mSnapshot?.cuffLength?.toString(),
          'shalwar_length': mSnapshot?.shalwarLength?.toString(),
          'shalwar_width': mSnapshot?.shalwarWidth?.toString(),
          'paoncha': mSnapshot?.paoncha?.toString(),
          'asan': mSnapshot?.asan?.toString(),
          'ban_patti': mSnapshot?.banPatti,
          'extra_measurement': mSnapshot?.extraMeasurement,
          'collar_type': row['collar_style'],
          'cuff_style': row['cuff_style'],
          'pocket_style': row['pocket_style'],
          'daman_style': row['daman_style'],
          'stitch_type': row['stitch_type'],
        },
      });
    }

    try {
      final response = await _api.post('/sync/batch-intake', body: {'drafts': draftsPayload});
      if (response != null && response['results'] is List) {
        int syncedCount = 0;
        final results = response['results'] as List;

        for (final item in results) {
          final clientUuid = item['client_order_uuid'];
          final serverOrder = item['order'];
          final serverNumber = serverOrder?['order_number'];

          if (serverNumber != null) {
            await db.update(
              'orders',
              {
                'slip_number': serverNumber,
                'is_synced': 1,
              },
              where: 'uuid = ?',
              whereArgs: [clientUuid],
            );
            syncedCount++;
          }
        }
        return syncedCount;
      }
    } catch (_) {}

    return 0;
  }

  /// Delete order (Super User / Owner / Admin only)
  Future<void> deleteOrder(int orderId) async {
    final order = await _db.getOrderWithDetails(orderId);
    await _db.deleteOrder(orderId);

    if (order != null) {
      try {
        final isOnline = await _api.isNetworkConnected();
        if (isOnline) {
          final targetId = order.uuid.isNotEmpty ? order.uuid : order.slipNumber;
          await _api.delete('/orders/$targetId');
          final db = await _db.database;
          await db.delete(
            'pending_order_deletions',
            where: 'order_uuid = ? OR slip_number = ?',
            whereArgs: [order.uuid, order.slipNumber],
          );
        }
      } catch (e) {
        debugPrint('Delete order deferred to background sync: $e');
      }
    }
  }

  /// Update order details with atomic snapshot & itemized extras
  Future<void> updateOrder(
    OrderModel order, {
    MeasurementModel? measurement,
    List<OrderExtraModel>? extras,
    List<String>? photoPaths,
  }) async {
    await _db.updateOrder(
      order,
      measurement: measurement,
      extras: extras,
      photoPaths: photoPaths,
    );

    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final targetId = order.uuid.isNotEmpty ? order.uuid : order.slipNumber;
        final payload = {
          'customer_name': order.customerName,
          'customer_phone': order.customerPhone,
          'suit_quantity': order.suitQuantity,
          'unit_price': order.ratePerSuit,
          'extra_amount': order.extraAmount,
          'extras': extras?.map((e) => {'item_name': e.itemName, 'price': e.price}).toList(),
          'order_source': order.orderSource,
          'is_urgent': order.isUrgent,
          'promised_delivery_date': order.deliveryDate.toIso8601String().substring(0, 10),
          'special_instructions': order.specialInstructions,
          'stitch_type': order.stitchType,
          'status': order.status,
          if (measurement != null)
            'measurements': {
              'lambaai': measurement.lambaai,
              'tera': measurement.tera,
              'chaati': measurement.chaati,
              'kamar': measurement.kamar,
              'ghaer': measurement.ghaer,
              'baazu': measurement.baazu,
              'gala': measurement.collarSize,
              'cuff_width': measurement.cuffWidth,
              'cuff_length': measurement.cuffLength,
              'shalwar_length': measurement.shalwarLength,
              'shalwar_width': measurement.shalwarWidth,
              'paoncha': measurement.paoncha,
              'asan': measurement.asan,
              'ban_patti': measurement.banPatti,
              'extra_measurement': measurement.extraMeasurement,
              'special_instructions': measurement.customNotes,
              'collar_type': order.collarStyle,
              'cuff_style': order.cuffStyle,
              'pocket_style': order.pocketStyle,
              'daman_style': order.damanStyle,
              'stitch_type': order.stitchType,
            },
        };

        final res = await _api.put('/orders/$targetId', body: payload);
        if (res != null) {
          final db = await _db.database;
          await db.update('orders', {'is_synced': 1}, where: 'id = ?', whereArgs: [order.id]);
        }
      }
    } catch (e) {
      debugPrint('Update order error / deferred: $e');
    }

    // Upload local photos to server
    if (photoPaths != null && order.id != null) {
      final targetId = order.uuid.isNotEmpty ? order.uuid : order.slipNumber;
      for (final p in photoPaths) {
        if (!p.startsWith('http')) {
          uploadOrderPhoto(order.id!, targetId, p).catchError((_) {});
        }
      }
    }
  }

  /// Upload a fabric sample photo to the server and update local DB with remote URL
  Future<void> uploadOrderPhoto(int orderId, String identifier, String localFilePath) async {
    final file = File(localFilePath);
    if (!await file.exists()) return;

    final isOnline = await _api.isNetworkConnected();
    if (!isOnline) return;

    try {
      final res = await _api.uploadFile('/orders/$identifier/photos', file);
      if (res != null && res['photo'] != null) {
        final photoData = res['photo'];
        final serverUrl = photoData['url']?.toString() ?? photoData['file_path']?.toString();
        if (serverUrl != null && serverUrl.isNotEmpty) {
          final db = await _db.database;
          await db.update(
            'fabric_photos',
            {'photo_path': serverUrl},
            where: 'order_id = ? AND photo_path = ?',
            whereArgs: [orderId, localFilePath],
          );
        }
      }
    } catch (e) {
      debugPrint('Error uploading photo $localFilePath: $e');
    }
  }

  /// Update garment status (e.g. cutting, stitching, ready, delivered)
  Future<void> updateOrderStatus(int orderId, String newStatus, {String? notes}) async {
    await _db.updateOrderStatus(orderId, newStatus, notes: notes);

    final order = await _db.getOrderWithDetails(orderId);
    if (order == null) return;

    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        String apiStatus = 'received';
        if (newStatus == OrderStatus.cutting) {
          apiStatus = 'cutting';
        } else if (newStatus == OrderStatus.stitching) {
          apiStatus = 'stitching';
        } else if (newStatus == OrderStatus.ready) {
          apiStatus = 'ready';
        } else if (newStatus == OrderStatus.delivered) {
          apiStatus = 'delivered';
        } else {
          apiStatus = newStatus.toLowerCase().replaceAll(' ', '_');
        }

        final targetId = order.uuid.isNotEmpty ? order.uuid : order.slipNumber;
        final res = await _api.patch('/orders/$targetId/status', body: {
          'status': apiStatus,
          'client_order_uuid': order.uuid,
          'slip_number': order.slipNumber,
          'notes': notes,
        });

        if (res != null) {
          await _db.clearPendingStatusUpdate(order.uuid);
        }
      }
    } catch (e) {
      debugPrint('Order status patch deferred to background queue: $e');
    }
  }

  /// Syncs any order status updates that occurred while offline or failed
  Future<int> syncPendingStatusUpdates() async {
    final pending = await _db.getPendingStatusUpdates();
    if (pending.isEmpty) return 0;

    int synced = 0;
    for (final item in pending) {
      try {
        final uuid = (item['order_uuid'] ?? '').toString();
        final slip = item['slip_number']?.toString();
        final newStatus = (item['new_status'] ?? '').toString();
        final notes = item['notes']?.toString();

        if (uuid.isEmpty && (slip == null || slip.isEmpty)) continue;

        String apiStatus = 'received';
        if (newStatus == OrderStatus.cutting) {
          apiStatus = 'cutting';
        } else if (newStatus == OrderStatus.stitching) {
          apiStatus = 'stitching';
        } else if (newStatus == OrderStatus.ready) {
          apiStatus = 'ready';
        } else if (newStatus == OrderStatus.delivered) {
          apiStatus = 'delivered';
        } else {
          apiStatus = newStatus.toLowerCase().replaceAll(' ', '_');
        }

        final targetId = uuid.isNotEmpty ? uuid : slip!;
        final res = await _api.patch('/orders/$targetId/status', body: {
          'status': apiStatus,
          'client_order_uuid': uuid,
          'slip_number': slip,
          'notes': notes,
        });

        if (res != null) {
          await _db.clearPendingStatusUpdate(uuid);
          synced++;
        }
      } catch (e) {
        debugPrint('Error syncing pending status update: $e');
      }
    }
    return synced;
  }

  /// Record additional payment
  Future<void> recordPayment(int orderId, double amount, {String method = 'cash'}) async {
    await _db.addOrderPayment(orderId, amount);

    final order = await _db.getOrderWithDetails(orderId);
    if (order == null) return;

    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final targetId = order.uuid.isNotEmpty ? order.uuid : order.slipNumber;
        await _api.post('/orders/$targetId/payments', body: {
          'amount': amount,
          'payment_method': method,
          'payment_type': 'interim',
          'client_order_uuid': order.uuid,
          'slip_number': order.slipNumber,
        });
      }
    } catch (_) {}
  }

  double _parseDouble(dynamic val, [double defaultVal = 0.0]) {
    if (val == null) return defaultVal;
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? defaultVal;
    return defaultVal;
  }

  int _parseInt(dynamic val, [int defaultVal = 0]) {
    if (val == null) return defaultVal;
    if (val is num) return val.toInt();
    if (val is String) return int.tryParse(val) ?? defaultVal;
    return defaultVal;
  }

  DateTime _parseDate(dynamic val, [DateTime? fallback]) {
    if (val == null) return fallback ?? DateTime.now();
    try {
      final dt = DateTime.parse(val.toString()).toLocal();
      return DateTime(dt.year, dt.month, dt.day);
    } catch (_) {
      return fallback ?? DateTime.now();
    }
  }

  /// Full Bidirectional Two-Way Synchronization:
  /// 1. PUSH: Uploads pending offline local drafts (is_synced = 0) to server.
  /// 2. PULL: Downloads authoritative orders & customers from server.
  /// 3. RECONCILE: Reconciles changes and prunes local records that were deleted on the server.
  Future<Map<String, int>> performTwoWaySync() async {
    final isOnline = await _api.isNetworkConnected();
    if (!isOnline) {
      return {'pushed': 0, 'pulled': 0, 'pruned': 0};
    }

    // 1. PUSH: Upload pending local offline drafts and pending status transitions first
    final pushedOrders = await syncPendingDrafts();
    final pushedCustomers = await CustomerRepository.instance.syncPendingCustomers();
    final pushedStatus = await syncPendingStatusUpdates();

    // Push pending order deletions
    int pushedDeletions = 0;
    try {
      final db = await _db.database;
      final pendingDeletions = await db.query('pending_order_deletions');
      for (final del in pendingDeletions) {
        final id = del['id'] as int;
        final uuid = del['order_uuid']?.toString();
        final slip = del['slip_number']?.toString();
        final targetId = (uuid != null && uuid.isNotEmpty) ? uuid : slip;
        if (targetId != null && targetId.isNotEmpty) {
          try {
            await _api.delete('/orders/$targetId');
            await db.delete('pending_order_deletions', where: 'id = ?', whereArgs: [id]);
            pushedDeletions++;
          } catch (_) {}
        }
      }
    } catch (e) {
      debugPrint('Error syncing pending deletions: $e');
    }

    // Push pending local photos for synced orders
    try {
      final db = await _db.database;
      final localPhotos = await db.rawQuery('''
        SELECT fp.id as photo_id, fp.order_id, fp.photo_path, o.uuid, o.slip_number 
        FROM fabric_photos fp
        INNER JOIN orders o ON o.id = fp.order_id
        WHERE fp.photo_path NOT LIKE 'http%'
      ''');
      for (final ph in localPhotos) {
        final orderId = ph['order_id'] as int;
        final photoPath = ph['photo_path'] as String;
        final uuid = ph['uuid'] as String?;
        final slip = ph['slip_number'] as String?;
        final targetId = (uuid != null && uuid.isNotEmpty) ? uuid : slip;
        if (targetId != null) {
          await uploadOrderPhoto(orderId, targetId, photoPath);
        }
      }
    } catch (e) {
      debugPrint('Error syncing local photos: $e');
    }

    final pushed = pushedOrders + pushedCustomers + pushedStatus + pushedDeletions;

    // 2. PULL: Fetch authoritative data from server
    int pulled = 0;
    int pruned = 0;

    List<dynamic>? serverOrders;
    List<dynamic>? serverCustomers;

    // Try dedicated pull endpoint first
    try {
      final response = await _api.get('/sync/pull');
      if (response != null && response['status'] == 'success') {
        serverOrders = response['orders'] as List<dynamic>?;
        serverCustomers = response['customers'] as List<dynamic>?;
      }
    } catch (e) {
      debugPrint('Sync pull primary endpoint failed: $e. Attempting fallback...');
    }

    // Fallback to standard paginated endpoints if /sync/pull was unavailable
    if (serverOrders == null) {
      try {
        final ordersRes = await _api.get('/orders', queryParams: {'per_page': '500'});
        if (ordersRes != null) {
          if (ordersRes['data'] is List) {
            serverOrders = ordersRes['data'] as List<dynamic>;
          } else if (ordersRes is List) {
            serverOrders = ordersRes;
          }
        }
      } catch (e) {
        debugPrint('Fallback orders fetch error: $e');
      }
    }

    if (serverCustomers == null) {
      try {
        final custRes = await _api.get('/customers', queryParams: {'per_page': '500'});
        if (custRes != null) {
          if (custRes['data'] is List) {
            serverCustomers = custRes['data'] as List<dynamic>;
          } else if (custRes is List) {
            serverCustomers = custRes;
          }
        }
      } catch (e) {
        debugPrint('Fallback customers fetch error: $e');
      }
    }

    // Reconcile Customers
    if (serverCustomers != null) {
      final List<String> activePhones = [];
      for (final cJson in serverCustomers) {
        try {
          final phone = (cJson['phone'] ?? '').toString();
          if (phone.isNotEmpty) {
            activePhones.add(phone);
            final cModel = CustomerModel(
              id: _parseInt(cJson['id'], 0) > 0 ? _parseInt(cJson['id']) : null,
              uuid: (cJson['customer_number'] ?? cJson['id']).toString(),
              name: (cJson['name'] ?? '').toString(),
              phone: phone,
              alternatePhone: cJson['alternate_phone']?.toString(),
              address: cJson['notes']?.toString(),
              isSynced: 1,
            );
            final localCustId = await _db.upsertCustomer(cModel);

            // Reconcile standard measurement profile
            if (cJson['measurements'] is List && (cJson['measurements'] as List).isNotEmpty) {
              final mJson = (cJson['measurements'] as List).first;
              final mModel = MeasurementModel(
                uuid: mJson['id']?.toString() ?? '',
                customerId: localCustId,
                genderType: mJson['gender_type']?.toString() ?? 'Gents',
                lambaai: double.tryParse(mJson['lambaai']?.toString() ?? ''),
                tera: double.tryParse(mJson['tera']?.toString() ?? ''),
                chaati: double.tryParse(mJson['chaati']?.toString() ?? ''),
                kamar: double.tryParse(mJson['kamar']?.toString() ?? ''),
                ghaer: double.tryParse(mJson['ghaer']?.toString() ?? ''),
                baazu: double.tryParse(mJson['baazu']?.toString() ?? ''),
                collarSize: double.tryParse(mJson['gala']?.toString() ?? ''),
                cuffWidth: double.tryParse(mJson['cuff_width']?.toString() ?? ''),
                cuffLength: double.tryParse(mJson['cuff_length']?.toString() ?? ''),
                shalwarLength: double.tryParse(mJson['shalwar_length']?.toString() ?? ''),
                shalwarWidth: double.tryParse(mJson['shalwar_width']?.toString() ?? ''),
                paoncha: double.tryParse(mJson['paoncha']?.toString() ?? ''),
                asan: double.tryParse(mJson['asan']?.toString() ?? ''),
                banPatti: mJson['ban_patti']?.toString(),
                extraMeasurement: mJson['extra_measurement']?.toString(),
                customNotes: mJson['special_instructions']?.toString(),
                isSynced: 1,
              );
              await _db.saveOrUpdateMeasurement(mModel);
            }
          }
        } catch (e) {
          debugPrint('Error syncing individual customer: $e');
        }
      }
      try {
        await _db.pruneDeletedServerCustomers(activePhones);
      } catch (e) {
        debugPrint('Error pruning customers: $e');
      }
    }

    // Reconcile Orders
    if (serverOrders != null) {
      final List<String> activeUuids = [];
      final List<String> activeSlips = [];

      for (final oJson in serverOrders) {
        try {
          final slip = (oJson['order_number'] ?? '').toString();
          final uuid = (oJson['client_order_uuid'] ?? slip).toString();
          if (slip.isNotEmpty || uuid.isNotEmpty) {
            if (uuid.isNotEmpty) activeUuids.add(uuid);
            if (slip.isNotEmpty) activeSlips.add(slip);

            final rawStatus = (oJson['status'] ?? 'received').toString().toLowerCase();
            String mappedStatus = OrderStatus.received;
            if (rawStatus == 'cutting') {
              mappedStatus = OrderStatus.cutting;
            } else if (rawStatus == 'in_stitching' || rawStatus == 'stitching') {
              mappedStatus = OrderStatus.stitching;
            } else if (rawStatus == 'ready_for_pickup' || rawStatus == 'ready') {
              mappedStatus = OrderStatus.ready;
            } else if (rawStatus == 'delivered') {
              mappedStatus = OrderStatus.delivered;
            }

            final custData = oJson['customer'] as Map<String, dynamic>?;
            final measJson = oJson['measurement_snapshot'] as Map<String, dynamic>?;

            final custPhone = (custData?['phone'] ?? '').toString();
            final custNumber = (custData?['customer_number'] ?? '').toString();
            int localCustomerId = _parseInt(oJson['customer_id'], 1);
            if (custNumber.isNotEmpty) {
              final localCust = await _db.getCustomerByUuid(custNumber);
              if (localCust?.id != null) {
                localCustomerId = localCust!.id!;
              }
            } else if (custPhone.isNotEmpty) {
              final localCust = await _db.getCustomerByPhone(custPhone);
              if (localCust?.id != null) {
                localCustomerId = localCust!.id!;
              }
            }

            final qty = _parseInt(oJson['suit_quantity'], 1);
            final rate = _parseDouble(oJson['unit_price'], 1000.0);
            final baseAmount = qty * rate;

            List<OrderExtraModel> orderExtras = [];
            if (oJson['extras'] is List) {
              for (final ex in (oJson['extras'] as List)) {
                if (ex is Map) {
                  orderExtras.add(OrderExtraModel(
                    itemName: (ex['item_name'] ?? '').toString(),
                    price: _parseDouble(ex['price'], 0.0),
                  ));
                }
              }
            }

            double extraAmount = _parseDouble(oJson['extra_amount'], 0.0);
            if (extraAmount == 0.0 && orderExtras.isNotEmpty) {
              extraAmount = orderExtras.fold<double>(0.0, (s, e) => s + e.price);
            }

            final rawTotal = _parseDouble(oJson['total_amount'], baseAmount + extraAmount);
            final computedTotal = (rawTotal < (baseAmount + extraAmount) && extraAmount > 0)
                ? (baseAmount + extraAmount)
                : rawTotal;
            final advance = _parseDouble(oJson['total_paid'], 0.0);
            final balance = _parseDouble(oJson['balance_due'], computedTotal - advance);

            final orderModel = OrderModel(
              uuid: uuid,
              slipNumber: slip,
              customerId: localCustomerId,
              customerName: (custData?['name'] ?? '').toString(),
              customerPhone: custPhone,
              suitQuantity: qty,
              ratePerSuit: rate,
              suitType: (measJson?['suit_type'] ?? 'Shalwar Kameez').toString(),
              collarStyle: (measJson?['collar_type'] ?? 'Ban').toString(),
              cuffStyle: (measJson?['cuff_style'] ?? 'Cut Cuff').toString(),
              pocketStyle: (measJson?['pocket_style'] ?? '1 Front, 1 Side').toString(),
              damanStyle: (measJson?['daman_style'] ?? 'Gol (Round)').toString(),
              stitchType: (oJson['stitch_type'] ?? measJson?['stitch_type'] ?? 'Single Silai').toString(),
              orderSource: (oJson['order_source']?.toString()) ?? 'mall',
              isUrgent: ((oJson['is_urgent'] is bool) ? (oJson['is_urgent'] as bool) : (oJson['is_urgent'] as int? ?? 0) == 1),
              specialInstructions: oJson['special_instructions']?.toString(),
              baseAmount: baseAmount,
              extraAmount: extraAmount,
              totalAmount: computedTotal,
              advancePaid: advance,
              balanceAmount: balance,
              bookingDate: _parseDate(oJson['order_date']),
              deliveryDate: _parseDate(oJson['promised_delivery_date'], DateTime.now().add(const Duration(days: 3))),
              status: mappedStatus,
              deliveredAt: oJson['delivered_at'] != null ? DateTime.parse(oJson['delivered_at'].toString()).toLocal() : null,
              isSynced: 1,
              extras: orderExtras,
            );

            MeasurementModel? measModel;
            if (measJson != null) {
              measModel = MeasurementModel(
                uuid: '',
                customerId: orderModel.customerId,
                lambaai: double.tryParse(measJson['lambaai']?.toString() ?? ''),
                tera: double.tryParse(measJson['tera']?.toString() ?? ''),
                chaati: double.tryParse(measJson['chaati']?.toString() ?? ''),
                kamar: double.tryParse(measJson['kamar']?.toString() ?? ''),
                ghaer: double.tryParse(measJson['ghaer']?.toString() ?? ''),
                baazu: double.tryParse(measJson['baazu']?.toString() ?? ''),
                collarSize: double.tryParse(measJson['gala']?.toString() ?? ''),
                cuffWidth: double.tryParse(measJson['cuff_width']?.toString() ?? ''),
                cuffLength: double.tryParse(measJson['cuff_length']?.toString() ?? ''),
                shalwarLength: double.tryParse(measJson['shalwar_length']?.toString() ?? ''),
                shalwarWidth: double.tryParse(measJson['shalwar_width']?.toString() ?? ''),
                paoncha: double.tryParse(measJson['paoncha']?.toString() ?? ''),
                asan: double.tryParse(measJson['asan']?.toString() ?? ''),
                banPatti: measJson['ban_patti']?.toString(),
                extraMeasurement: measJson['extra_measurement']?.toString(),
                customNotes: measJson['special_instructions']?.toString(),
              );
            }

            final photosJson = (oJson['fabric_photos'] ?? oJson['fabricPhotos']) as List<dynamic>?;
            final List<String> photoUrls = [];
            if (photosJson != null) {
              for (final ph in photosJson) {
                final url = ph['url']?.toString() ?? ph['file_path']?.toString();
                if (url != null && url.isNotEmpty) {
                  photoUrls.add(url);
                }
              }
            }

            await _db.upsertOrderFromRemote(
              orderModel,
              measurement: measModel,
              extras: orderExtras,
              photoUrls: photoUrls,
            );
            pulled++;
          }
        } catch (e, stack) {
          debugPrint('Error upserting order from server: $e\n$stack');
        }
      }

      // Prune local synced orders that were deleted on the central server
      try {
        pruned = await _db.pruneDeletedServerOrders(activeUuids, activeSlips);
      } catch (e) {
        debugPrint('Error pruning orders: $e');
      }
    }

    return {'pushed': pushed, 'pulled': pulled, 'pruned': pruned};
  }
}
