import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../core/database/database_helper.dart';
import '../core/notifications/notification_service.dart';
import '../core/repositories/order_repository.dart';
import '../models/order_model.dart';
import '../models/measurement_model.dart';
import '../models/order_extra_model.dart';
import '../models/fabric_photo_model.dart';

class OrderProvider with ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final OrderRepository _repo = OrderRepository.instance;

  List<OrderModel> _allOrders = [];
  List<OrderModel> get allOrders => _allOrders;

  List<OrderModel> _todayOrders = [];
  List<OrderModel> get todayOrders => _todayOrders;

  List<OrderModel> _overdueOrders = [];
  List<OrderModel> get overdueOrders => _overdueOrders;

  List<OrderModel> _upcomingOrders = [];
  List<OrderModel> get upcomingOrders => _upcomingOrders;

  Map<String, dynamic> _stats = {
    'due_today': 0,
    'overdue': 0,
    'in_progress': 0,
    'delivered_month': 0,
    'pending_balance': 0.0,
    'unsynced_count': 0,
  };
  Map<String, dynamic> get stats => _stats;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  int get unsyncedDraftsCount => _stats['unsynced_count'] ?? 0;

  String _currentFilter = 'All';
  String get currentFilter => _currentFilter;

  Future<void> refreshAllData({bool syncIfOnline = true}) async {
    _isLoading = true;
    notifyListeners();

    // 1. Two-way sync if online to ensure local SQLite reflects server mutations/wipes
    if (syncIfOnline) {
      try {
        await _repo.performTwoWaySync();
      } catch (_) {}
    }

    try {
      // 2. Fetch KPI Summary (combining server with local calculation)
      final summary = await _repo.getDashboardSummary();
      final dbStats = await _db.getDashboardStats();

      _stats = {
        'due_today': summary['today_due'] ?? dbStats['due_today'] ?? 0,
        'overdue': summary['urgent_overdue'] ?? dbStats['overdue'] ?? 0,
        'in_progress': summary['in_stitching'] ?? dbStats['in_progress'] ?? 0,
        'ready_pickup': summary['ready_pickup'] ?? dbStats['ready_pickup'] ?? 0,
        'delivered': summary['delivered'] ?? dbStats['delivered'] ?? 0,
        'pending_balance': summary['uncollected_balances'] ?? dbStats['pending_balance'] ?? 0.0,
        'unsynced_count': dbStats['unsynced_count'] ?? 0,
      };

      // 3. Fetch Order Lists from reconciled local database
      _todayOrders = await _db.getTodayGivingBackOrders();
      _overdueOrders = await _db.getOverdueOrders();
      _upcomingOrders = await _db.getUpcomingOrders();
      _allOrders = await _db.getAllOrders();

      // 4. Update scheduled 9:00 AM local delivery & overdue notifications
      final totalSuitsToday = _todayOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);
      final urgentSuitsToday = _todayOrders.where((o) => o.isUrgent).fold<int>(0, (sum, o) => sum + o.suitQuantity);
      final overdueSuits = _overdueOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);

      await NotificationService.instance.scheduleDaily9AMBriefing(
        totalSuitsToday: totalSuitsToday,
        urgentSuitsToday: urgentSuitsToday,
        overdueSuits: overdueSuits,
      );
    } catch (e) {
      debugPrint('OrderProvider refreshAllData error: $e');
      try {
        _todayOrders = await _db.getTodayGivingBackOrders();
        _overdueOrders = await _db.getOverdueOrders();
        _upcomingOrders = await _db.getUpcomingOrders();
        _allOrders = await _db.getAllOrders();
      } catch (_) {}
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Map<String, int>> syncPendingOrders() async {
    if (_isSyncing) return {'pushed': 0, 'pulled': 0, 'pruned': 0};
    _isSyncing = true;
    notifyListeners();

    Map<String, int> syncResult = {'pushed': 0, 'pulled': 0, 'pruned': 0};
    try {
      syncResult = await _repo.performTwoWaySync();
      await refreshAllData(syncIfOnline: false);
    } finally {
      _isSyncing = false;
      notifyListeners();
    }

    return syncResult;
  }

  /// Full two-way sync alias
  Future<Map<String, int>> syncNow() => syncPendingOrders();

  /// Wipes local SQLite storage and re-pulls authoritative database from server.
  Future<void> clearLocalCacheAndReSync() async {
    _isLoading = true;
    notifyListeners();
    try {
      await _db.wipeLocalData();
      await _repo.performTwoWaySync();
    } finally {
      await refreshAllData(syncIfOnline: false);
    }
  }

  Future<void> setFilter(String filter) async {
    _currentFilter = filter;
    _isLoading = true;
    notifyListeners();

    if (filter == 'Today') {
      _allOrders = await _db.getTodayGivingBackOrders();
    } else if (filter == 'Overdue') {
      _allOrders = await _db.getOverdueOrders();
    } else if (filter == 'Upcoming') {
      _allOrders = await _db.getUpcomingOrders();
    } else if (filter == 'Ready') {
      _allOrders = await _db.getAllOrders(statusFilter: OrderStatus.ready);
    } else if (filter == 'In Stitching' || filter == 'Stitching') {
      _allOrders = (await _db.getAllOrders()).where((o) =>
          o.status == OrderStatus.received ||
          o.status == OrderStatus.cutting ||
          o.status == OrderStatus.stitching).toList();
    } else if (filter == 'Delivered') {
      _allOrders = await _db.getAllOrders(statusFilter: OrderStatus.delivered);
    } else {
      _allOrders = await _db.getAllOrders();
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<OrderModel?> getOrderDetails(int orderId) async {
    return await _db.getOrderWithDetails(orderId);
  }

  Future<OrderModel> createNewOrder({
    required int customerId,
    required String customerName,
    required String customerPhone,
    required int suitQuantity,
    required double ratePerSuit,
    required String suitType,
    required String collarStyle,
    required String cuffStyle,
    required String pocketStyle,
    required String damanStyle,
    String stitchType = 'Single Silai',
    bool isUrgent = false,
    String orderSource = 'mall',
    String? specialInstructions,
    required List<OrderExtraModel> extras,
    required double advancePaid,
    required DateTime deliveryDate,
    required MeasurementModel measurement,
    required List<String> fabricPhotos,
  }) async {
    final clientUuid = const Uuid().v4();
    final temporarySlip = await _db.generateNextSlipNumber();
    final baseAmount = suitQuantity * ratePerSuit;
    final extraAmount = extras.fold<double>(0.0, (sum, item) => sum + item.price);
    final totalAmount = baseAmount + extraAmount;
    final balanceAmount = totalAmount - advancePaid;

    final order = OrderModel(
      uuid: clientUuid,
      slipNumber: temporarySlip,
      customerId: customerId,
      customerName: customerName,
      customerPhone: customerPhone,
      suitQuantity: suitQuantity,
      ratePerSuit: ratePerSuit,
      suitType: suitType,
      collarStyle: collarStyle,
      cuffStyle: cuffStyle,
      pocketStyle: pocketStyle,
      damanStyle: damanStyle,
      stitchType: stitchType,
      orderSource: orderSource,
      isUrgent: isUrgent,
      specialInstructions: specialInstructions,
      baseAmount: baseAmount,
      extraAmount: extraAmount,
      totalAmount: totalAmount,
      advancePaid: advancePaid,
      balanceAmount: balanceAmount,
      deliveryDate: deliveryDate,
      status: OrderStatus.received,
    );

    final photoModels = fabricPhotos
        .map((p) => FabricPhotoModel(orderId: 0, photoPath: p))
        .toList();

    // Submit via OrderRepository (submits directly to server if online, else queues as local draft)
    final savedOrder = await _repo.createOrder(
      order: order,
      measurements: measurement,
      photos: photoModels,
      extras: extras,
    );

    // Refresh memory lists & stats
    await refreshAllData();

    // Trigger local reminder notification
    if (savedOrder.id != null) {
      await NotificationService.instance.showOrderBookedAlert(
        slipNumber: savedOrder.slipNumber,
        customerName: customerName,
        suitQuantity: suitQuantity,
        deliveryDate: _formatDate(deliveryDate),
        isUrgent: isUrgent,
        orderId: savedOrder.id,
      );
    }

    final completeOrder = await _db.getOrderWithDetails(savedOrder.id ?? 0);
    return completeOrder ?? savedOrder;
  }

  Future<void> updateStatus(int orderId, String newStatus, {String? notes}) async {
    // 1. Optimistic in-memory update for instant 0ms UI responsiveness
    void updateList(List<OrderModel> list) {
      final idx = list.indexWhere((o) => o.id == orderId);
      if (idx != -1) {
        list[idx] = list[idx].copyWith(
          status: newStatus,
          deliveredAt: newStatus == OrderStatus.delivered ? DateTime.now() : list[idx].deliveredAt,
          balanceAmount: newStatus == OrderStatus.delivered ? 0.0 : list[idx].balanceAmount,
        );
      }
    }

    updateList(_allOrders);
    updateList(_todayOrders);
    updateList(_overdueOrders);
    updateList(_upcomingOrders);
    notifyListeners();

    // 2. Persist locally and sync with backend
    await _repo.updateOrderStatus(orderId, newStatus, notes: notes);

    // 3. Reconcile full dataset in background
    await refreshAllData();
  }

  Future<void> recordPayment(int orderId, double amount, {String method = 'cash'}) async {
    await _repo.recordPayment(orderId, amount, method: method);
    await refreshAllData();
  }

  Future<void> deleteOrder(int orderId) async {
    // 1. Optimistic removal from in-memory lists for instant 0ms UI update
    _allOrders.removeWhere((o) => o.id == orderId);
    _todayOrders.removeWhere((o) => o.id == orderId);
    _overdueOrders.removeWhere((o) => o.id == orderId);
    _upcomingOrders.removeWhere((o) => o.id == orderId);
    notifyListeners();

    // 2. Persist deletion in SQLite and sync to backend
    await _repo.deleteOrder(orderId);

    // 3. Refresh dashboard metrics and data
    await refreshAllData(syncIfOnline: false);
  }

  Future<OrderModel> updateOrder({
    required OrderModel order,
    MeasurementModel? measurement,
    List<OrderExtraModel>? extras,
    List<String>? fabricPhotos,
  }) async {
    await _repo.updateOrder(
      order,
      measurement: measurement,
      extras: extras,
      photoPaths: fabricPhotos,
    );

    await refreshAllData();
    final updated = await _db.getOrderWithDetails(order.id!);
    return updated ?? order;
  }

  String _formatDate(DateTime d) {
    return '${d.day}/${d.month}/${d.year}';
  }
}
