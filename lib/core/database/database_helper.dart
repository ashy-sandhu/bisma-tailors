import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../models/customer_model.dart';
import '../../models/measurement_model.dart';
import '../../models/order_model.dart';
import '../../models/order_extra_model.dart';
import '../../models/fabric_photo_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('bisma_tailors.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 8,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          try { await db.execute("ALTER TABLE measurements ADD COLUMN cuff_width REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE order_measurements ADD COLUMN cuff_width REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE orders ADD COLUMN stitch_type TEXT DEFAULT 'Single Silai';"); } catch (_) {}
        }
        if (oldVersion < 3) {
          try { await db.execute("ALTER TABLE orders ADD COLUMN is_urgent INTEGER DEFAULT 0;"); } catch (_) {}
        }
        if (oldVersion < 4) {
          try { await db.execute("ALTER TABLE measurements ADD COLUMN cuff_length REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE measurements ADD COLUMN shalwar_width REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE measurements ADD COLUMN ban_patti TEXT;"); } catch (_) {}
          try { await db.execute("ALTER TABLE measurements ADD COLUMN extra_measurement TEXT;"); } catch (_) {}
          try { await db.execute("ALTER TABLE order_measurements ADD COLUMN cuff_length REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE order_measurements ADD COLUMN shalwar_width REAL;"); } catch (_) {}
          try { await db.execute("ALTER TABLE order_measurements ADD COLUMN ban_patti TEXT;"); } catch (_) {}
          try { await db.execute("ALTER TABLE order_measurements ADD COLUMN extra_measurement TEXT;"); } catch (_) {}
        }
        if (oldVersion < 5) {
          try { await db.execute("ALTER TABLE orders ADD COLUMN order_source TEXT DEFAULT 'mall';"); } catch (_) {}
        }
        if (oldVersion < 6) {
          try { await db.execute("ALTER TABLE orders ADD COLUMN extra_amount REAL DEFAULT 0.0;"); } catch (_) {}
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS order_extras (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                uuid TEXT NOT NULL UNIQUE,
                order_id INTEGER NOT NULL,
                name TEXT NOT NULL,
                amount REAL NOT NULL DEFAULT 0.0,
                is_synced INTEGER DEFAULT 0,
                created_at TEXT NOT NULL,
                FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
              )
            ''');
          } catch (_) {}
        }
        if (oldVersion < 7) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS pending_status_updates (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                order_uuid TEXT NOT NULL UNIQUE,
                slip_number TEXT,
                new_status TEXT NOT NULL,
                notes TEXT,
                updated_at TEXT NOT NULL
              )
            ''');
          } catch (_) {}
        }
        if (oldVersion < 8) {
          try {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS pending_order_deletions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                order_uuid TEXT,
                slip_number TEXT,
                deleted_at TEXT NOT NULL
              )
            ''');
            await db.execute('''
              CREATE TABLE IF NOT EXISTS pending_order_updates (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                order_uuid TEXT,
                slip_number TEXT,
                payload TEXT NOT NULL,
                updated_at TEXT NOT NULL
              )
            ''');
          } catch (_) {}
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Customers Table
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        alternate_phone TEXT,
        address TEXT,
        is_synced INTEGER DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // Customer Measurements Table (Master profiles)
    await db.execute('''
      CREATE TABLE measurements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        customer_id INTEGER NOT NULL,
        gender_type TEXT DEFAULT 'Gents',
        lambaai REAL,
        tera REAL,
        chaati REAL,
        kamar REAL,
        ghaer REAL,
        baazu REAL,
        collar_size REAL,
        cuff_width REAL,
        cuff_length REAL,
        shalwar_length REAL,
        shalwar_width REAL,
        paoncha REAL,
        asan REAL,
        ban_patti TEXT,
        extra_measurement TEXT,
        custom_notes TEXT,
        is_synced INTEGER DEFAULT 0,
        updated_at TEXT NOT NULL,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE
      )
    ''');

    // Suit Orders Table
    await db.execute('''
      CREATE TABLE orders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        slip_number TEXT NOT NULL UNIQUE,
        customer_id INTEGER NOT NULL,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL,
        suit_quantity INTEGER DEFAULT 1,
        rate_per_suit REAL NOT NULL,
        suit_type TEXT DEFAULT 'Shalwar Kameez',
        collar_style TEXT DEFAULT 'Ban',
        cuff_style TEXT DEFAULT 'Cut Cuff',
        pocket_style TEXT DEFAULT '1 Front, 1 Side',
        daman_style TEXT DEFAULT 'Gol (Round)',
        stitch_type TEXT DEFAULT 'Single Silai',
        order_source TEXT DEFAULT 'mall',
        is_urgent INTEGER DEFAULT 0,
        special_instructions TEXT,
        base_amount REAL NOT NULL,
        extra_amount REAL DEFAULT 0.0,
        total_amount REAL NOT NULL,
        advance_paid REAL DEFAULT 0.0,
        balance_amount REAL NOT NULL,
        booking_date TEXT NOT NULL,
        delivery_date TEXT NOT NULL,
        status TEXT DEFAULT '${OrderStatus.received}',
        delivered_at TEXT,
        is_synced INTEGER DEFAULT 0,
        FOREIGN KEY (customer_id) REFERENCES customers (id)
      )
    ''');

    // Order Measurements Snapshot (preserved at time of order booking)
    await db.execute('''
      CREATE TABLE order_measurements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL UNIQUE,
        lambaai REAL,
        tera REAL,
        chaati REAL,
        kamar REAL,
        ghaer REAL,
        baazu REAL,
        collar_size REAL,
        cuff_width REAL,
        cuff_length REAL,
        shalwar_length REAL,
        shalwar_width REAL,
        paoncha REAL,
        asan REAL,
        ban_patti TEXT,
        extra_measurement TEXT,
        custom_notes TEXT,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
      )
    ''');

    // Itemized Extra Add-ons Table
    await db.execute('''
      CREATE TABLE order_extras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        item_name TEXT NOT NULL,
        price REAL NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
      )
    ''');

    // Fabric Photos Table
    await db.execute('''
      CREATE TABLE fabric_photos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id INTEGER NOT NULL,
        photo_path TEXT NOT NULL,
        captured_at TEXT NOT NULL,
        FOREIGN KEY (order_id) REFERENCES orders (id) ON DELETE CASCADE
      )
    ''');

    // Pending Offline Status Updates Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_status_updates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_uuid TEXT NOT NULL UNIQUE,
        slip_number TEXT,
        new_status TEXT NOT NULL,
        notes TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    // Pending Offline Order Deletions Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_order_deletions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_uuid TEXT,
        slip_number TEXT,
        deleted_at TEXT NOT NULL
      )
    ''');

    // Pending Offline Order Updates Table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pending_order_updates (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_uuid TEXT,
        slip_number TEXT,
        payload TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Indexes for high-performance instant searches
    await db.execute('CREATE INDEX idx_customers_phone ON customers (phone)');
    await db.execute('CREATE INDEX idx_customers_name ON customers (name)');
    await db.execute('CREATE INDEX idx_orders_slip ON orders (slip_number)');
    await db.execute('CREATE INDEX idx_orders_delivery ON orders (delivery_date)');
    await db.execute('CREATE INDEX idx_orders_status ON orders (status)');
  }

  // ==================== CUSTOMER OPERATIONS ====================

  Future<int> insertCustomer(CustomerModel customer) async {
    final db = await instance.database;
    return await db.insert('customers', customer.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> updateCustomer(CustomerModel customer) async {
    final db = await instance.database;
    final count = await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );

    // Cascade update to orders so customer name and phone updates reflect on existing orders
    if (customer.id != null) {
      await db.update(
        'orders',
        {
          'customer_name': customer.name,
          'customer_phone': customer.phone,
        },
        where: 'customer_id = ?',
        whereArgs: [customer.id],
      );
    }
    return count;
  }

  Future<int> deleteCustomer(int customerId) async {
    final db = await instance.database;
    await db.delete('measurements', where: 'customer_id = ?', whereArgs: [customerId]);
    return await db.delete('customers', where: 'id = ?', whereArgs: [customerId]);
  }

  Future<List<CustomerModel>> getAllCustomers({String? searchQuery}) async {
    final db = await instance.database;
    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = '%${searchQuery.trim()}%';
      final result = await db.query(
        'customers',
        where: 'name LIKE ? OR phone LIKE ?',
        whereArgs: [query, query],
        orderBy: 'name ASC',
      );
      return result.map((m) => CustomerModel.fromMap(m)).toList();
    }
    final result = await db.query('customers', orderBy: 'name ASC');
    return result.map((m) => CustomerModel.fromMap(m)).toList();
  }

  Future<CustomerModel?> getCustomerById(int id) async {
    final db = await instance.database;
    final result = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (result.isNotEmpty) {
      return CustomerModel.fromMap(result.first);
    }
    return null;
  }

  Future<CustomerModel?> getCustomerByPhone(String phone) async {
    final db = await instance.database;
    final result = await db.query('customers', where: 'phone = ?', whereArgs: [phone]);
    if (result.isNotEmpty) {
      return CustomerModel.fromMap(result.first);
    }
    return null;
  }

  Future<CustomerModel?> getCustomerByUuid(String uuid) async {
    final db = await instance.database;
    final result = await db.query('customers', where: 'uuid = ?', whereArgs: [uuid]);
    if (result.isNotEmpty) {
      return CustomerModel.fromMap(result.first);
    }
    return null;
  }

  Future<CustomerModel?> getCustomerByPhoneAndName(String phone, String name) async {
    final db = await instance.database;
    final result = await db.query(
      'customers',
      where: 'phone = ? AND name = ?',
      whereArgs: [phone, name],
    );
    if (result.isNotEmpty) {
      return CustomerModel.fromMap(result.first);
    }
    return null;
  }

  // ==================== MEASUREMENT OPERATIONS ====================

  Future<int> saveOrUpdateMeasurement(MeasurementModel measurement) async {
    final db = await instance.database;
    final existing = await db.query(
      'measurements',
      where: 'customer_id = ?',
      whereArgs: [measurement.customerId],
    );

    final map = measurement.toMap();
    map.remove('id');

    if (existing.isNotEmpty) {
      return await db.update(
        'measurements',
        map,
        where: 'customer_id = ?',
        whereArgs: [measurement.customerId],
      );
    } else {
      return await db.insert('measurements', map);
    }
  }

  Future<MeasurementModel?> getMeasurementByCustomerId(int customerId) async {
    final db = await instance.database;
    final result = await db.query(
      'measurements',
      where: 'customer_id = ?',
      whereArgs: [customerId],
    );
    if (result.isNotEmpty) {
      return MeasurementModel.fromMap(result.first);
    }
    return null;
  }

  // ==================== ORDER OPERATIONS ====================

  Future<String> generateNextSlipNumber() async {
    final db = await instance.database;
    final result = await db.rawQuery('SELECT MAX(id) as max_id FROM orders');
    final maxId = (result.first['max_id'] as int?) ?? 0;
    final nextNumber = 1001 + maxId;
    return 'BT-$nextNumber';
  }

  Future<int> insertOrder({
    required OrderModel order,
    required MeasurementModel measurement,
    required List<OrderExtraModel> extras,
    required List<String> photoPaths,
  }) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      // 1. Insert Order
      final orderId = await txn.insert('orders', order.toMap());

      // 2. Insert Measurement Snapshot
      await txn.insert('order_measurements', {
        'order_id': orderId,
        'lambaai': measurement.lambaai,
        'tera': measurement.tera,
        'chaati': measurement.chaati,
        'kamar': measurement.kamar,
        'ghaer': measurement.ghaer,
        'baazu': measurement.baazu,
        'collar_size': measurement.collarSize,
        'cuff_width': measurement.cuffWidth,
        'cuff_length': measurement.cuffLength,
        'shalwar_length': measurement.shalwarLength,
        'shalwar_width': measurement.shalwarWidth,
        'paoncha': measurement.paoncha,
        'asan': measurement.asan,
        'ban_patti': measurement.banPatti,
        'extra_measurement': measurement.extraMeasurement,
        'custom_notes': measurement.customNotes,
      });

      // 3. Insert Extra Items
      for (final extra in extras) {
        await txn.insert('order_extras', {
          'order_id': orderId,
          'item_name': extra.itemName,
          'price': extra.price,
        });
      }

      // 4. Insert Fabric Photos
      final now = DateTime.now().toIso8601String();
      for (final path in photoPaths) {
        await txn.insert('fabric_photos', {
          'order_id': orderId,
          'photo_path': path,
          'captured_at': now,
        });
      }

      return orderId;
    });
  }

  Future<int> deleteOrder(int orderId) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final orderRes = await txn.query('orders', where: 'id = ?', whereArgs: [orderId]);
      if (orderRes.isNotEmpty) {
        final row = orderRes.first;
        final uuid = row['uuid'] as String? ?? '';
        final slip = row['slip_number'] as String? ?? '';
        final isSynced = (row['is_synced'] as int? ?? 0) == 1;

        if (isSynced) {
          try {
            await txn.insert('pending_order_deletions', {
              'order_uuid': uuid,
              'slip_number': slip,
              'deleted_at': DateTime.now().toIso8601String(),
            });
          } catch (_) {}
        }
      }

      await txn.delete('fabric_photos', where: 'order_id = ?', whereArgs: [orderId]);
      await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [orderId]);
      await txn.delete('order_measurements', where: 'order_id = ?', whereArgs: [orderId]);
      return await txn.delete('orders', where: 'id = ?', whereArgs: [orderId]);
    });
  }

  Future<int> deleteOrderByUuid(String uuid) async {
    final db = await instance.database;
    final orderRes = await db.query('orders', where: 'uuid = ?', whereArgs: [uuid]);
    if (orderRes.isEmpty) return 0;
    return await deleteOrder(orderRes.first['id'] as int);
  }

  Future<int> deleteOrderBySlipNumber(String slipNumber) async {
    final db = await instance.database;
    final orderRes = await db.query('orders', where: 'slip_number = ?', whereArgs: [slipNumber]);
    if (orderRes.isEmpty) return 0;
    return await deleteOrder(orderRes.first['id'] as int);
  }

  Future<int> updateOrder(
    OrderModel order, {
    MeasurementModel? measurement,
    List<OrderExtraModel>? extras,
    List<String>? photoPaths,
  }) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final orderId = order.id!;
      final orderData = order.toMap();
      orderData.remove('id');
      orderData['is_synced'] = 0; // mark pending sync until synced to server

      final count = await txn.update('orders', orderData, where: 'id = ?', whereArgs: [orderId]);

      if (measurement != null) {
        final measData = {
          'order_id': orderId,
          'lambaai': measurement.lambaai,
          'tera': measurement.tera,
          'chaati': measurement.chaati,
          'kamar': measurement.kamar,
          'ghaer': measurement.ghaer,
          'baazu': measurement.baazu,
          'collar_size': measurement.collarSize,
          'cuff_width': measurement.cuffWidth,
          'cuff_length': measurement.cuffLength,
          'shalwar_length': measurement.shalwarLength,
          'shalwar_width': measurement.shalwarWidth,
          'paoncha': measurement.paoncha,
          'asan': measurement.asan,
          'ban_patti': measurement.banPatti,
          'extra_measurement': measurement.extraMeasurement,
          'custom_notes': measurement.customNotes,
        };
        final existingMeas = await txn.query('order_measurements', where: 'order_id = ?', whereArgs: [orderId]);
        if (existingMeas.isNotEmpty) {
          await txn.update('order_measurements', measData, where: 'order_id = ?', whereArgs: [orderId]);
        } else {
          await txn.insert('order_measurements', measData);
        }
      }

      if (extras != null) {
        await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [orderId]);
        for (final ex in extras) {
          await txn.insert('order_extras', {
            'order_id': orderId,
            'item_name': ex.itemName,
            'price': ex.price,
          });
        }
      }

      if (photoPaths != null) {
        final now = DateTime.now().toIso8601String();
        for (final path in photoPaths) {
          final existing = await txn.query(
            'fabric_photos',
            where: 'order_id = ? AND photo_path = ?',
            whereArgs: [orderId, path],
          );
          if (existing.isEmpty) {
            await txn.insert('fabric_photos', {
              'order_id': orderId,
              'photo_path': path,
              'captured_at': now,
            });
          }
        }
      }

      return count;
    });
  }

  Future<int> updateOrderStatus(int orderId, String newStatus, {String? notes}) async {
    final db = await instance.database;
    final orderRes = await db.query('orders', where: 'id = ?', whereArgs: [orderId]);
    if (orderRes.isEmpty) return 0;

    final uuid = orderRes.first['uuid'] as String? ?? '';
    final slip = orderRes.first['slip_number'] as String? ?? '';

    final values = <String, dynamic>{'status': newStatus};
    if (newStatus == OrderStatus.delivered) {
      values['delivered_at'] = DateTime.now().toIso8601String();
      values['balance_amount'] = 0.0; // settled upon delivery
    }
    final count = await db.update('orders', values, where: 'id = ?', whereArgs: [orderId]);

    // Record pending status update so it survives offline mode and is never overwritten on sync pull
    if (uuid.isNotEmpty) {
      try {
        await db.insert(
          'pending_status_updates',
          {
            'order_uuid': uuid,
            'slip_number': slip,
            'new_status': newStatus,
            'notes': notes,
            'updated_at': DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (e) {
        debugPrint('Could not insert pending status update: $e');
      }
    }

    return count;
  }

  Future<List<Map<String, dynamic>>> getPendingStatusUpdates() async {
    final db = await instance.database;
    try {
      return await db.query('pending_status_updates');
    } catch (_) {
      return [];
    }
  }

  Future<void> clearPendingStatusUpdate(String orderUuid) async {
    final db = await instance.database;
    try {
      await db.delete('pending_status_updates', where: 'order_uuid = ?', whereArgs: [orderUuid]);
    } catch (_) {}
  }

  Future<int> addOrderPayment(int orderId, double amount) async {
    final db = await instance.database;
    final orderRes = await db.query('orders', where: 'id = ?', whereArgs: [orderId]);
    if (orderRes.isEmpty) return 0;
    final currentAdvance = (orderRes.first['advance_paid'] as num?)?.toDouble() ?? 0.0;
    final total = (orderRes.first['total_amount'] as num?)?.toDouble() ?? 0.0;
    final newAdvance = currentAdvance + amount;
    final newBalance = (total - newAdvance).clamp(0.0, double.infinity);
    return await db.update(
      'orders',
      {
        'advance_paid': newAdvance,
        'balance_amount': newBalance,
      },
      where: 'id = ?',
      whereArgs: [orderId],
    );
  }

  Future<MeasurementModel?> getOrderMeasurements(int orderId) async {
    final details = await getOrderWithDetails(orderId);
    return details?.measurementSnapshot;
  }

  Future<OrderModel?> getOrderWithDetails(int orderId) async {
    final db = await instance.database;
    final orderRes = await db.query('orders', where: 'id = ?', whereArgs: [orderId]);
    if (orderRes.isEmpty) return null;

    final extrasRes = await db.query('order_extras', where: 'order_id = ?', whereArgs: [orderId]);
    final photosRes = await db.query('fabric_photos', where: 'order_id = ?', whereArgs: [orderId]);
    final measRes = await db.query('order_measurements', where: 'order_id = ?', whereArgs: [orderId]);

    final extras = extrasRes.map((m) => OrderExtraModel.fromMap(m)).toList();
    final photos = photosRes.map((m) => FabricPhotoModel.fromMap(m)).toList();
    MeasurementModel? meas;
    if (measRes.isNotEmpty) {
      final m = measRes.first;
      meas = MeasurementModel(
        uuid: '',
        customerId: orderRes.first['customer_id'] as int,
        lambaai: (m['lambaai'] as num?)?.toDouble(),
        tera: (m['tera'] as num?)?.toDouble(),
        chaati: (m['chaati'] as num?)?.toDouble(),
        kamar: (m['kamar'] as num?)?.toDouble(),
        ghaer: (m['ghaer'] as num?)?.toDouble(),
        baazu: (m['baazu'] as num?)?.toDouble(),
        collarSize: (m['collar_size'] as num?)?.toDouble(),
        cuffWidth: (m['cuff_width'] as num?)?.toDouble(),
        cuffLength: (m['cuff_length'] as num?)?.toDouble(),
        shalwarLength: (m['shalwar_length'] as num?)?.toDouble(),
        shalwarWidth: (m['shalwar_width'] as num?)?.toDouble(),
        paoncha: (m['paoncha'] as num?)?.toDouble(),
        asan: (m['asan'] as num?)?.toDouble(),
        banPatti: m['ban_patti']?.toString(),
        extraMeasurement: m['extra_measurement']?.toString(),
        customNotes: m['custom_notes'] as String?,
      );
    }

    return OrderModel.fromMap(
      orderRes.first,
      extras: extras,
      photos: photos,
      measurementSnapshot: meas,
    );
  }

  Future<List<OrderModel>> getAllOrders({String? statusFilter, String? searchQuery}) async {
    final db = await instance.database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    if (statusFilter != null && statusFilter.isNotEmpty) {
      whereClause = 'status = ?';
      whereArgs.add(statusFilter);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      final searchClause = '(slip_number LIKE ? OR customer_name LIKE ? OR customer_phone LIKE ?)';
      if (whereClause.isNotEmpty) {
        whereClause += ' AND $searchClause';
      } else {
        whereClause = searchClause;
      }
      whereArgs.addAll([q, q, q]);
    }

    final result = await db.query(
      'orders',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'delivery_date ASC, id DESC',
    );

    // Map basic orders (photos/extras loaded lazily or batch)
    return result.map((m) => OrderModel.fromMap(m)).toList();
  }

  Future<List<OrderModel>> getTodayGivingBackOrders() async {
    final db = await instance.database;
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).toIso8601String();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

    final result = await db.query(
      'orders',
      where: 'delivery_date >= ? AND delivery_date <= ? AND status != ?',
      whereArgs: [startOfDay, endOfDay, OrderStatus.delivered],
      orderBy: 'delivery_date ASC',
    );

    return result.map((m) => OrderModel.fromMap(m)).toList();
  }

  Future<List<OrderModel>> getOverdueOrders() async {
    final db = await instance.database;
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day).toIso8601String();

    final result = await db.query(
      'orders',
      where: 'delivery_date < ? AND status != ?',
      whereArgs: [startOfToday, OrderStatus.delivered],
      orderBy: 'delivery_date ASC',
    );

    return result.map((m) => OrderModel.fromMap(m)).toList();
  }

  Future<List<OrderModel>> getUpcomingOrders({int days = 60}) async {
    final db = await instance.database;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1).toIso8601String();
    final endOfWindow = DateTime(now.year, now.month, now.day + days, 23, 59, 59).toIso8601String();

    final result = await db.query(
      'orders',
      where: 'delivery_date >= ? AND delivery_date <= ? AND status != ?',
      whereArgs: [tomorrow, endOfWindow, OrderStatus.delivered],
      orderBy: 'delivery_date ASC',
    );

    return result.map((m) => OrderModel.fromMap(m)).toList();
  }

  /// Get orders scheduled for a specific delivery date
  Future<List<OrderModel>> getOrdersForDeliveryDate(DateTime date) async {
    final db = await instance.database;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final result = await db.query(
      'orders',
      where: "(delivery_date LIKE ? OR substr(delivery_date, 1, 10) = ?)",
      whereArgs: ['$dateStr%', dateStr],
      orderBy: 'status = "${OrderStatus.delivered}" ASC, is_urgent DESC, id ASC',
    );
    return result.map((m) => OrderModel.fromMap(m)).toList();
  }

  /// Get distinct upcoming dates with non-delivered suit counts and mall vs outside distribution
  Future<List<Map<String, dynamic>>> getAllUpcomingDatesWithSuits() async {
    final db = await instance.database;
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final rows = await db.rawQuery('''
      SELECT 
        substr(delivery_date, 1, 10) as date_str,
        COALESCE(SUM(CASE WHEN order_source = 'outside' THEN suit_quantity ELSE 0 END), 0) as outside_suits,
        COALESCE(SUM(CASE WHEN order_source != 'outside' OR order_source IS NULL THEN suit_quantity ELSE 0 END), 0) as mall_suits,
        COALESCE(SUM(suit_quantity), 0) as total_suits,
        COALESCE(SUM(CASE WHEN is_urgent = 1 THEN suit_quantity ELSE 0 END), 0) as urgent_suits,
        COUNT(*) as total_orders
      FROM orders
      WHERE substr(delivery_date, 1, 10) >= ?
        AND status != '${OrderStatus.delivered}'
      GROUP BY substr(delivery_date, 1, 10)
      ORDER BY date_str ASC
    ''', [todayStr]);

    return rows.map((r) => {
      'date_str': r['date_str'] as String,
      'outside_suits': (r['outside_suits'] as num?)?.toInt() ?? 0,
      'mall_suits': (r['mall_suits'] as num?)?.toInt() ?? 0,
      'total_suits': (r['total_suits'] as num?)?.toInt() ?? 0,
      'urgent_suits': (r['urgent_suits'] as num?)?.toInt() ?? 0,
      'total_orders': (r['total_orders'] as num?)?.toInt() ?? 0,
    }).toList();
  }

  /// Get booked suits breakdown by month for the bookings calendar
  Future<Map<String, Map<String, int>>> getBookedSuitsByMonth(int year, int month) async {
    final db = await instance.database;
    final monthPrefix = '$year-${month.toString().padLeft(2, '0')}';
    final rows = await db.rawQuery('''
      SELECT 
        substr(delivery_date, 1, 10) as day_str,
        COALESCE(SUM(CASE WHEN order_source = 'outside' THEN suit_quantity ELSE 0 END), 0) as outside_suits,
        COALESCE(SUM(CASE WHEN order_source != 'outside' OR order_source IS NULL THEN suit_quantity ELSE 0 END), 0) as mall_suits,
        COALESCE(SUM(suit_quantity), 0) as total_suits,
        COUNT(*) as total_orders
      FROM orders
      WHERE (delivery_date LIKE ? OR substr(delivery_date, 1, 7) = ?)
      GROUP BY substr(delivery_date, 1, 10)
    ''', ['$monthPrefix%', monthPrefix]);

    final Map<String, Map<String, int>> map = {};
    for (final r in rows) {
      final dayStr = r['day_str'] as String?;
      if (dayStr != null && dayStr.isNotEmpty) {
        map[dayStr] = {
          'mall_suits': (r['mall_suits'] as num?)?.toInt() ?? 0,
          'outside_suits': (r['outside_suits'] as num?)?.toInt() ?? 0,
          'total_suits': (r['total_suits'] as num?)?.toInt() ?? 0,
          'total_orders': (r['total_orders'] as num?)?.toInt() ?? 0,
        };
      }
    }
    return map;
  }

  // ==================== DASHBOARD STATS ====================

  Future<Map<String, dynamic>> getDashboardStats() async {
    final db = await instance.database;
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day).toIso8601String();
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59).toIso8601String();

    // 1. Due Today suits (total suit quantity due today and not yet delivered)
    final dueTodayRes = await db.rawQuery('''
      SELECT COALESCE(SUM(suit_quantity), 0) as total_suits FROM orders 
      WHERE delivery_date >= ? AND delivery_date <= ? AND status != ?
    ''', [startOfToday, endOfToday, OrderStatus.delivered]);

    // 2. Overdue suits (total suit quantity past promised delivery date and not delivered)
    final overdueRes = await db.rawQuery('''
      SELECT COALESCE(SUM(suit_quantity), 0) as total_suits FROM orders 
      WHERE delivery_date < ? AND status != ?
    ''', [startOfToday, OrderStatus.delivered]);

    // 3. Active in production suits (received, cutting, stitching)
    final inProgressRes = await db.rawQuery('''
      SELECT COALESCE(SUM(suit_quantity), 0) as total_suits FROM orders 
      WHERE status IN (?, ?, ?)
    ''', [OrderStatus.received, OrderStatus.cutting, OrderStatus.stitching]);

    // 4. Ready for pickup suits
    final readyRes = await db.rawQuery('''
      SELECT COALESCE(SUM(suit_quantity), 0) as total_suits FROM orders 
      WHERE status = ?
    ''', [OrderStatus.ready]);

    // 5. Delivered suits (total suit quantity marked delivered)
    final deliveredRes = await db.rawQuery('''
      SELECT COALESCE(SUM(suit_quantity), 0) as total_suits FROM orders 
      WHERE status = ?
    ''', [OrderStatus.delivered]);

    // 6. Total pending uncollected balance
    final pendingBalanceRes = await db.rawQuery('''
      SELECT COALESCE(SUM(balance_amount), 0.0) as total FROM orders 
      WHERE status != ?
    ''', [OrderStatus.delivered]);

    // 7. Unsynced drafts count
    final unsyncedRes = await db.rawQuery('SELECT COUNT(*) as count FROM orders WHERE is_synced = 0');

    return {
      'due_today': (dueTodayRes.first['total_suits'] as num?)?.toInt() ?? 0,
      'overdue': (overdueRes.first['total_suits'] as num?)?.toInt() ?? 0,
      'in_progress': (inProgressRes.first['total_suits'] as num?)?.toInt() ?? 0,
      'ready_pickup': (readyRes.first['total_suits'] as num?)?.toInt() ?? 0,
      'delivered': (deliveredRes.first['total_suits'] as num?)?.toInt() ?? 0,
      'pending_balance': (pendingBalanceRes.first['total'] as num?)?.toDouble() ?? 0.0,
      'unsynced_count': (unsyncedRes.first['count'] as int?) ?? 0,
    };
  }

  // ==================== WORKLOAD CAPACITY & SCHEDULING ====================

  /// Get suit count breakdown for a specific delivery date.
  /// Standard tailor daily capacity: 5 normal suits + 1 urgent emergency slot (max 6).
  Future<Map<String, int>> getDailySuitCapacity(DateTime date) async {
    final db = await instance.database;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);

    final result = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(suit_quantity), 0) as total_suits,
        COALESCE(SUM(CASE WHEN is_urgent = 1 THEN suit_quantity ELSE 0 END), 0) as urgent_suits,
        COALESCE(SUM(CASE WHEN is_urgent = 0 OR is_urgent IS NULL THEN suit_quantity ELSE 0 END), 0) as normal_suits,
        COUNT(*) as total_orders
      FROM orders 
      WHERE (delivery_date LIKE ? OR substr(delivery_date, 1, 10) = ?) 
        AND status != '${OrderStatus.delivered}'
    ''', ['$dateStr%', dateStr]);

    if (result.isNotEmpty) {
      final row = result.first;
      return {
        'total_suits': (row['total_suits'] as num?)?.toInt() ?? 0,
        'urgent_suits': (row['urgent_suits'] as num?)?.toInt() ?? 0,
        'normal_suits': (row['normal_suits'] as num?)?.toInt() ?? 0,
        'total_orders': (row['total_orders'] as num?)?.toInt() ?? 0,
      };
    }
    return {'total_suits': 0, 'urgent_suits': 0, 'normal_suits': 0, 'total_orders': 0};
  }

  /// Calculates the next available delivery date based on tailor workload constraints:
  /// - Normal workload: 5 suits per day. Rolls over to next day when 5 suits are reached.
  /// - Urgent workload: 1 urgent suit slot per day (allowing up to 6th suit).
  Future<DateTime> findNextAvailableDeliveryDate({
    required bool isUrgent,
    int quantity = 1,
    DateTime? fromDate,
  }) async {
    DateTime candidate = fromDate ?? DateTime.now().add(const Duration(days: 1));
    // Check up to 30 days ahead
    for (int i = 0; i < 30; i++) {
      final cap = await getDailySuitCapacity(candidate);
      final normalSuits = cap['normal_suits'] ?? 0;
      final urgentSuits = cap['urgent_suits'] ?? 0;
      final totalSuits = cap['total_suits'] ?? 0;

      if (!isUrgent) {
        // Normal booking: must fit within 5 normal suits AND max 6 total suits
        if ((normalSuits + quantity) <= 5 && (totalSuits + quantity) <= 6) {
          return candidate;
        }
      } else {
        // Urgent booking: can occupy the 1 emergency slot (urgent <= 1) and max 6 total
        if ((urgentSuits + quantity) <= 1 && (totalSuits + quantity) <= 6) {
          return candidate;
        }
      }
      candidate = candidate.add(const Duration(days: 1));
    }
    return DateTime.now().add(const Duration(days: 1));
  }

  // ==================== TWO-WAY SYNC RECONCILIATION ====================

  /// Wipe all local SQLite transactional and master data.
  /// Used for full reset and re-sync from server.
  Future<void> wipeLocalData() async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('fabric_photos');
      await txn.delete('order_extras');
      await txn.delete('order_measurements');
      await txn.delete('orders');
      await txn.delete('measurements');
      await txn.delete('customers');
    });
  }

  /// Upsert remote customer into local SQLite cache.
  Future<int> upsertCustomer(CustomerModel customer) async {
    final db = await instance.database;
    final existing = await db.query('customers', where: 'phone = ?', whereArgs: [customer.phone]);
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as int;
      await db.update(
        'customers',
        {
          'name': customer.name,
          'alternate_phone': customer.alternatePhone,
          'address': customer.address,
          'is_synced': 1,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
      return id;
    } else {
      final map = customer.toMap();
      map.remove('id');
      return await db.insert('customers', map);
    }
  }

  /// Upsert downloaded authoritative order from server.
  Future<void> upsertOrderFromRemote(
    OrderModel order, {
    MeasurementModel? measurement,
    List<OrderExtraModel>? extras,
    List<String>? photoUrls,
  }) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      // 1. Check by slip_number first (authoritative business key), then by uuid
      final bySlip = await txn.query('orders', where: 'slip_number = ?', whereArgs: [order.slipNumber]);
      final byUuid = await txn.query('orders', where: 'uuid = ?', whereArgs: [order.uuid]);

      int orderId;
      final orderData = order.toMap();
      orderData['is_synced'] = 1;
      orderData.remove('id');

      // Check if there is an unsynced pending local status update for this order
      final pendingStatus = await txn.query(
        'pending_status_updates',
        where: 'order_uuid = ? OR slip_number = ?',
        whereArgs: [order.uuid, order.slipNumber],
      );
      if (pendingStatus.isNotEmpty) {
        orderData['status'] = pendingStatus.first['new_status'];
        if (orderData['status'] == OrderStatus.delivered) {
          orderData['delivered_at'] = pendingStatus.first['updated_at'];
          orderData['balance_amount'] = 0.0;
        }
      }

      if (bySlip.isNotEmpty) {
        orderId = bySlip.first['id'] as int;
        // If an old local draft with same uuid existed under a different temporary slip, remove it
        if (byUuid.isNotEmpty && (byUuid.first['id'] as int) != orderId) {
          final dupId = byUuid.first['id'] as int;
          await txn.delete('order_measurements', where: 'order_id = ?', whereArgs: [dupId]);
          await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [dupId]);
          await txn.delete('fabric_photos', where: 'order_id = ?', whereArgs: [dupId]);
          await txn.delete('orders', where: 'id = ?', whereArgs: [dupId]);
        }

        // Preserve local extras and amounts if server didn't provide extras and order.extraAmount == 0
        final existingExtra = (bySlip.first['extra_amount'] as num?)?.toDouble() ?? 0.0;
        if (order.extraAmount == 0.0 && existingExtra > 0.0 && (extras == null || extras.isEmpty)) {
          orderData['extra_amount'] = existingExtra;
          orderData['total_amount'] = (orderData['base_amount'] as num).toDouble() + existingExtra;
          orderData['balance_amount'] = (orderData['total_amount'] as num).toDouble() - (orderData['advance_paid'] as num).toDouble();
        }

        await txn.update('orders', orderData, where: 'id = ?', whereArgs: [orderId]);
      } else if (byUuid.isNotEmpty) {
        orderId = byUuid.first['id'] as int;

        // Clean up any conflicting record with the same slip number
        final conflictSlip = await txn.query(
          'orders',
          where: 'slip_number = ? AND id != ?',
          whereArgs: [order.slipNumber, orderId],
        );
        if (conflictSlip.isNotEmpty) {
          final conflictId = conflictSlip.first['id'] as int;
          await txn.delete('order_measurements', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('fabric_photos', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('orders', where: 'id = ?', whereArgs: [conflictId]);
        }

        final existingExtra = (byUuid.first['extra_amount'] as num?)?.toDouble() ?? 0.0;
        if (order.extraAmount == 0.0 && existingExtra > 0.0 && (extras == null || extras.isEmpty)) {
          orderData['extra_amount'] = existingExtra;
          orderData['total_amount'] = (orderData['base_amount'] as num).toDouble() + existingExtra;
          orderData['balance_amount'] = (orderData['total_amount'] as num).toDouble() - (orderData['advance_paid'] as num).toDouble();
        }
        await txn.update('orders', orderData, where: 'id = ?', whereArgs: [orderId]);
      } else {
        // Clean up any conflicting record with the same slip number before insert
        final conflictSlip = await txn.query(
          'orders',
          where: 'slip_number = ?',
          whereArgs: [order.slipNumber],
        );
        if (conflictSlip.isNotEmpty) {
          final conflictId = conflictSlip.first['id'] as int;
          await txn.delete('order_measurements', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('fabric_photos', where: 'order_id = ?', whereArgs: [conflictId]);
          await txn.delete('orders', where: 'id = ?', whereArgs: [conflictId]);
        }
        orderId = await txn.insert('orders', orderData);
      }

      if (extras != null && extras.isNotEmpty) {
        await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [orderId]);
        for (final ex in extras) {
          await txn.insert('order_extras', {
            'order_id': orderId,
            'item_name': ex.itemName,
            'price': ex.price,
          });
        }
      }

      if (measurement != null) {
        final measData = {
          'order_id': orderId,
          'lambaai': measurement.lambaai,
          'tera': measurement.tera,
          'chaati': measurement.chaati,
          'kamar': measurement.kamar,
          'ghaer': measurement.ghaer,
          'baazu': measurement.baazu,
          'collar_size': measurement.collarSize,
          'cuff_width': measurement.cuffWidth,
          'cuff_length': measurement.cuffLength,
          'shalwar_length': measurement.shalwarLength,
          'shalwar_width': measurement.shalwarWidth,
          'paoncha': measurement.paoncha,
          'asan': measurement.asan,
          'ban_patti': measurement.banPatti,
          'extra_measurement': measurement.extraMeasurement,
          'custom_notes': measurement.customNotes,
        };
        final existingMeas = await txn.query('order_measurements', where: 'order_id = ?', whereArgs: [orderId]);
        if (existingMeas.isNotEmpty) {
          await txn.update('order_measurements', measData, where: 'order_id = ?', whereArgs: [orderId]);
        } else {
          await txn.insert('order_measurements', measData);
        }
      }

      if (photoUrls != null && photoUrls.isNotEmpty) {
        final existingPhotos = await txn.query('fabric_photos', where: 'order_id = ?', whereArgs: [orderId]);
        final existingPaths = existingPhotos.map((p) => p['photo_path'] as String).toSet();
        final now = DateTime.now().toIso8601String();
        for (final url in photoUrls) {
          if (!existingPaths.contains(url)) {
            await txn.insert('fabric_photos', {
              'order_id': orderId,
              'photo_path': url,
              'captured_at': now,
            });
          }
        }
      }
    });
  }

  /// Prune local orders that were previously synced (`is_synced = 1`) but no longer exist on server.
  /// Preserves unsynced local drafts (`is_synced = 0`).
  Future<int> pruneDeletedServerOrders(List<String> activeServerUuids, List<String> activeServerSlips) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final localSyncedOrders = await txn.query('orders', where: 'is_synced = 1');
      int pruned = 0;
      for (final row in localSyncedOrders) {
        final uuid = row['uuid'] as String?;
        final slip = row['slip_number'] as String?;
        final id = row['id'] as int;

        final bool existsOnServer = (uuid != null && activeServerUuids.contains(uuid)) ||
            (slip != null && activeServerSlips.contains(slip));

        if (!existsOnServer) {
          await txn.delete('fabric_photos', where: 'order_id = ?', whereArgs: [id]);
          await txn.delete('order_extras', where: 'order_id = ?', whereArgs: [id]);
          await txn.delete('order_measurements', where: 'order_id = ?', whereArgs: [id]);
          await txn.delete('orders', where: 'id = ?', whereArgs: [id]);
          pruned++;
        }
      }
      return pruned;
    });
  }

  /// Prune local customers that were previously synced (`is_synced = 1`) but no longer exist on server.
  /// Never prunes customers referenced by pending unsynced drafts.
  Future<int> pruneDeletedServerCustomers(List<String> activePhones) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final localCustomers = await txn.query('customers', where: 'is_synced = 1');
      int pruned = 0;
      for (final row in localCustomers) {
        final phone = row['phone'] as String?;
        final id = row['id'] as int;
        if (phone != null && !activePhones.contains(phone)) {
          final refOrders = await txn.query('orders', where: 'customer_id = ? AND is_synced = 0', whereArgs: [id]);
          if (refOrders.isEmpty) {
            await txn.delete('measurements', where: 'customer_id = ?', whereArgs: [id]);
            await txn.delete('customers', where: 'id = ?', whereArgs: [id]);
            pruned++;
          }
        }
      }
      return pruned;
    });
  }
}
