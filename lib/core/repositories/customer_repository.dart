import 'package:flutter/foundation.dart';
import '../api/api_client.dart';
import '../database/database_helper.dart';
import '../../models/customer_model.dart';
import '../../models/measurement_model.dart';

class CustomerRepository {
  static final CustomerRepository instance = CustomerRepository._();
  CustomerRepository._();

  final ApiClient _api = ApiClient.instance;
  final DatabaseHelper _db = DatabaseHelper.instance;

  MeasurementModel _parseMeasurementJson(Map<String, dynamic> mJson, int customerId) {
    return MeasurementModel(
      uuid: mJson['id']?.toString() ?? '',
      customerId: customerId,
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
  }

  Map<String, dynamic> _buildMeasurementPayload(MeasurementModel m) {
    return {
      'lambaai': m.lambaai?.toString(),
      'tera': m.tera?.toString(),
      'chaati': m.chaati?.toString(),
      'kamar': m.kamar?.toString(),
      'ghaer': m.ghaer?.toString(),
      'baazu': m.baazu?.toString(),
      'gala': m.collarSize?.toString(),
      'cuff_width': m.cuffWidth?.toString(),
      'cuff_length': m.cuffLength?.toString(),
      'shalwar_length': m.shalwarLength?.toString(),
      'shalwar_width': m.shalwarWidth?.toString(),
      'paoncha': m.paoncha?.toString(),
      'asan': m.asan?.toString(),
      'ban_patti': m.banPatti,
      'extra_measurement': m.extraMeasurement,
      'special_instructions': m.customNotes,
    };
  }

  /// Fetch customers, combining local fast cache with remote API updates
  Future<List<CustomerModel>> getCustomers({String? query}) async {
    // 1. Instant local SQLite read
    List<CustomerModel> localCustomers;
    if (query != null && query.trim().isNotEmpty) {
      localCustomers = await _db.getAllCustomers(searchQuery: query.trim());
    } else {
      localCustomers = await _db.getAllCustomers();
    }

    // 2. If online, fetch from backend (with high per_page to avoid 30-item cut-off)
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final params = <String, String>{
          'per_page': '500',
        };
        if (query != null && query.trim().isNotEmpty) {
          params['query'] = query.trim();
        }

        final response = await _api.get('/customers', queryParams: params);
        if (response != null && response['data'] is List) {
          final List remoteList = response['data'];
          // High-speed in-memory indexing: avoids hundreds of blocking SQLite queries during sync
          final allLocal = await _db.getAllCustomers();
          final byUuid = <String, CustomerModel>{};
          final byPhone = <String, CustomerModel>{};
          for (final c in allLocal) {
            if (c.uuid.isNotEmpty) byUuid[c.uuid] = c;
            if (c.phone.isNotEmpty) byPhone[c.phone] = c;
          }

          for (final item in remoteList) {
            final phone = (item['phone'] ?? '').toString();
            final name = (item['name'] ?? '').toString();
            final custNumber = (item['customer_number'] ?? item['id']?.toString() ?? '').toString();
            if (phone.isEmpty && name.isEmpty) continue;

            // Match by unique customer_number (uuid) first, then fallback to phone
            CustomerModel? existing;
            if (custNumber.isNotEmpty && byUuid.containsKey(custNumber)) {
              existing = byUuid[custNumber];
            } else if (phone.isNotEmpty && byPhone.containsKey(phone)) {
              existing = byPhone[phone];
            }

            int custId;

            if (existing == null) {
              final newCust = CustomerModel(
                uuid: custNumber.isNotEmpty ? custNumber : phone,
                name: name,
                phone: phone,
                alternatePhone: item['alternate_phone']?.toString(),
                address: item['notes']?.toString(),
                isSynced: 1,
              );
              custId = await _db.insertCustomer(newCust);
              final inserted = newCust.copyWith(id: custId);
              if (inserted.uuid.isNotEmpty) byUuid[inserted.uuid] = inserted;
              if (inserted.phone.isNotEmpty) byPhone[inserted.phone] = inserted;
            } else {
              custId = existing.id!;
              // Only trigger disk update if server data actually differs
              if (existing.name != name || existing.phone != phone || (custNumber.isNotEmpty && existing.uuid != custNumber)) {
                final updatedCust = existing.copyWith(
                  uuid: custNumber.isNotEmpty ? custNumber : existing.uuid,
                  name: name.isNotEmpty ? name : existing.name,
                  phone: phone.isNotEmpty ? phone : existing.phone,
                  alternatePhone: item['alternate_phone']?.toString(),
                  address: item['notes']?.toString(),
                  isSynced: 1,
                );
                await _db.updateCustomer(updatedCust);
                if (updatedCust.uuid.isNotEmpty) byUuid[updatedCust.uuid] = updatedCust;
                if (updatedCust.phone.isNotEmpty) byPhone[updatedCust.phone] = updatedCust;
              }
            }

            // Update/insert measurements for new or existing customers
            if (item['measurements'] is List && (item['measurements'] as List).isNotEmpty) {
              final mJson = (item['measurements'] as List).first;
              final mModel = _parseMeasurementJson(mJson, custId);
              await _db.saveOrUpdateMeasurement(mModel);
            }
          }

          // Re-read local cache with merged records
          if (query != null && query.trim().isNotEmpty) {
            return await _db.getAllCustomers(searchQuery: query.trim());
          }
          return await _db.getAllCustomers();
        }
      }
    } catch (e) {
      debugPrint('Error syncing customers from server (using local cache): $e');
    }

    return localCustomers;
  }

  /// Create customer locally and on remote server
  Future<CustomerModel> createCustomer(
    CustomerModel customer, {
    MeasurementModel? measurements,
    bool allowDuplicate = true,
  }) async {
    int localId = await _db.insertCustomer(customer);
    var savedCustomer = customer.copyWith(id: localId);

    if (measurements != null) {
      await _db.saveOrUpdateMeasurement(measurements.copyWith(customerId: localId));
    }

    // Try synchronizing with backend API immediately
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        Map<String, dynamic>? measurementsPayload;
        if (measurements != null) {
          measurementsPayload = _buildMeasurementPayload(measurements);
        }

        final response = await _api.post('/customers', body: {
          'name': customer.name,
          'phone': customer.phone,
          'alternate_phone': customer.alternatePhone,
          'notes': customer.address,
          'measurements': measurementsPayload,
          'allow_duplicate': allowDuplicate,
        });

        if (response != null && (response['customer'] != null || response['duplicate'] == true)) {
          final serverCust = response['customer'] ?? response['existing_customer'];
          final serverNumber = serverCust?['customer_number']?.toString();
          savedCustomer = savedCustomer.copyWith(
            uuid: serverNumber ?? savedCustomer.uuid,
            isSynced: 1,
          );
          await _db.updateCustomer(savedCustomer);
          if (measurements != null) {
            await _db.saveOrUpdateMeasurement(measurements.copyWith(customerId: localId, isSynced: 1));
          }
        }
      }
    } catch (e) {
      debugPrint('Error creating customer on server (saved offline): $e');
    }

    return savedCustomer;
  }

  /// Update customer profile details
  Future<CustomerModel> updateCustomer(CustomerModel customer) async {
    await _db.updateCustomer(customer);
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        // Prefer customer_number (uuid) because if user modified phone, using new phone as URL identifier gives 404
        final identifier = (customer.uuid.isNotEmpty && customer.uuid.startsWith('CUST-'))
            ? customer.uuid
            : (customer.phone.isNotEmpty ? customer.phone : customer.uuid);
        await _api.put('/customers/$identifier', body: {
          'name': customer.name,
          'phone': customer.phone,
          'alternate_phone': customer.alternatePhone,
          'notes': customer.address,
        });
      }
    } catch (e) {
      debugPrint('Error updating customer on server: $e');
    }
    return customer;
  }

  /// Save or update customer master measurements locally and push to server
  Future<MeasurementModel> saveCustomerMeasurements(
    int customerId,
    String phone,
    MeasurementModel measurement,
  ) async {
    final measurementToSave = measurement.copyWith(
      customerId: customerId,
      isSynced: 0,
    );
    await _db.saveOrUpdateMeasurement(measurementToSave);

    // Immediate online sync
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline && phone.isNotEmpty) {
        final payload = _buildMeasurementPayload(measurement);
        final response = await _api.post('/customers/$phone/measurements', body: payload);
        if (response != null && response['measurements'] != null) {
          final syncedModel = measurementToSave.copyWith(isSynced: 1);
          await _db.saveOrUpdateMeasurement(syncedModel);
          return syncedModel;
        }
      }
    } catch (e) {
      debugPrint('Error pushing measurements to server (saved offline): $e');
    }

    return measurementToSave;
  }

  /// Zero-latency verification: fetches latest customer details and master measurements from server
  Future<MeasurementModel?> getCustomerWithLatestMeasurements(int customerId, String phone) async {
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline && phone.isNotEmpty) {
        final response = await _api.get('/customers/$phone');
        if (response != null && response['customer'] != null) {
          final cJson = response['customer'];
          if (cJson['measurements'] is List && (cJson['measurements'] as List).isNotEmpty) {
            final mJson = (cJson['measurements'] as List).first;
            final mModel = _parseMeasurementJson(mJson, customerId);
            await _db.saveOrUpdateMeasurement(mModel);
            return mModel;
          }
        }
      }
    } catch (e) {
      debugPrint('Error verifying latest customer measurements from server: $e');
    }

    // Fall back to local SQLite cache
    return await _db.getMeasurementByCustomerId(customerId);
  }

  /// Delete customer locally and on live server
  Future<void> deleteCustomer(CustomerModel customer) async {
    if (customer.id != null) {
      await _db.deleteCustomer(customer.id!);
    }
    try {
      final isOnline = await _api.isNetworkConnected();
      if (isOnline) {
        final identifier = (customer.uuid.isNotEmpty && customer.uuid.startsWith('CUST-'))
            ? customer.uuid
            : (customer.phone.isNotEmpty ? customer.phone : customer.uuid);
        await _api.delete('/customers/$identifier');
      }
    } catch (e) {
      debugPrint('Error deleting customer on server: $e');
    }
  }

  /// Push all pending offline customers and offline measurements to central server
  Future<int> syncPendingCustomers() async {
    final isOnline = await _api.isNetworkConnected();
    if (!isOnline) return 0;

    int syncedCount = 0;
    final db = await _db.database;

    // 1. Sync pending offline customers
    final unsyncedCustomers = await db.query(
      'customers',
      where: 'is_synced = 0',
    );

    for (final row in unsyncedCustomers) {
      try {
        final localId = row['id'] as int;
        final phone = (row['phone'] ?? '').toString();
        final name = (row['name'] ?? '').toString();
        if (phone.isEmpty || name.isEmpty) continue;

        final localMeas = await _db.getMeasurementByCustomerId(localId);
        Map<String, dynamic>? measurementsPayload;
        if (localMeas != null) {
          measurementsPayload = _buildMeasurementPayload(localMeas);
        }

        final response = await _api.post('/customers', body: {
          'name': name,
          'phone': phone,
          'alternate_phone': row['alternate_phone'],
          'notes': row['address'],
          'measurements': measurementsPayload,
          'allow_duplicate': true,
        });

        if (response != null && (response['customer'] != null || response['duplicate'] == true)) {
          final serverCust = response['customer'] ?? response['existing_customer'];
          final serverNumber = serverCust?['customer_number']?.toString();
          await db.update(
            'customers',
            {
              if (serverNumber != null) 'uuid': serverNumber,
              'is_synced': 1,
            },
            where: 'id = ?',
            whereArgs: [localId],
          );
          if (localMeas != null) {
            await db.update('measurements', {'is_synced': 1}, where: 'customer_id = ?', whereArgs: [localId]);
          }
          syncedCount++;
        }
      } catch (e) {
        debugPrint('Error syncing pending customer: $e');
      }
    }

    // 2. Sync pending offline measurements
    final unsyncedMeasurements = await db.query(
      'measurements',
      where: 'is_synced = 0',
    );

    for (final mRow in unsyncedMeasurements) {
      try {
        final custId = mRow['customer_id'] as int;
        final custRow = await db.query('customers', where: 'id = ?', whereArgs: [custId]);
        if (custRow.isNotEmpty) {
          final phone = custRow.first['phone'] as String?;
          if (phone != null && phone.isNotEmpty) {
            final mModel = MeasurementModel.fromMap(mRow);
            final payload = _buildMeasurementPayload(mModel);
            final res = await _api.post('/customers/$phone/measurements', body: payload);
            if (res != null && res['measurements'] != null) {
              await db.update('measurements', {'is_synced': 1}, where: 'customer_id = ?', whereArgs: [custId]);
              syncedCount++;
            }
          }
        }
      } catch (e) {
        debugPrint('Error syncing pending measurement: $e');
      }
    }

    return syncedCount;
  }
}
