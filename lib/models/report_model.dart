import 'package:intl/intl.dart';
import 'order_model.dart';

class LateOrderAuditItem {
  final OrderModel order;
  final bool isDelivered;
  final DateTime bookingDate;
  final DateTime expectedDeliveryDate;
  final DateTime? actualDeliveredDate;
  final int daysLate;

  LateOrderAuditItem({
    required this.order,
    required this.isDelivered,
    required this.bookingDate,
    required this.expectedDeliveryDate,
    this.actualDeliveredDate,
    required this.daysLate,
  });

  String get customerDisplayName => '${order.customerName} (${order.slipNumber})';
  
  String get deliveredOnDisplay {
    if (isDelivered && actualDeliveredDate != null) {
      final dateStr = DateFormat('d MMM yyyy').format(actualDeliveredDate!);
      return daysLate > 0 ? '$dateStr (+${daysLate}d late)' : dateStr;
    }
    return daysLate > 0 ? '⚠️ Pending (+${daysLate}d late)' : '⚠️ Pending';
  }
}

class ReportData {
  final DateTime startDate;
  final DateTime endDate;
  final String sourceFilter; // 'all', 'mall', 'outside'

  // Dimension 1: Booked in Range
  final List<OrderModel> bookedOrders;
  final int totalBookedSuits;
  final int mallBookedOrdersCount;
  final int mallBookedSuits;
  final int outsideBookedOrdersCount;
  final int outsideBookedSuits;
  final int urgentBookedSuits;
  final double totalBookedAmount;
  final double advanceCollected;
  final double balancePending;

  // Dimension 2: Expected in Range
  final List<OrderModel> expectedOrders;
  final int totalExpectedSuits;
  final int mallExpectedSuits;
  final int outsideExpectedSuits;

  // Delivery Performance on Expected
  final List<OrderModel> deliveredOrders;
  final int deliveredSuits;
  final List<OrderModel> overdueOrders;
  final int overdueSuits;
  final List<OrderModel> remainingOrders;
  final int remainingSuits;

  // Section 3: Late Deliveries & Overdue Orders Audit List
  final List<LateOrderAuditItem> lateOrOverdueItems;

  ReportData({
    required this.startDate,
    required this.endDate,
    required this.sourceFilter,
    required this.bookedOrders,
    required this.totalBookedSuits,
    required this.mallBookedOrdersCount,
    required this.mallBookedSuits,
    required this.outsideBookedOrdersCount,
    required this.outsideBookedSuits,
    required this.urgentBookedSuits,
    required this.totalBookedAmount,
    required this.advanceCollected,
    required this.balancePending,
    required this.expectedOrders,
    required this.totalExpectedSuits,
    required this.mallExpectedSuits,
    required this.outsideExpectedSuits,
    required this.deliveredOrders,
    required this.deliveredSuits,
    required this.overdueOrders,
    required this.overdueSuits,
    required this.remainingOrders,
    required this.remainingSuits,
    required this.lateOrOverdueItems,
  });

  /// Computes the complete operational and delivery report from local orders
  factory ReportData.compute({
    required List<OrderModel> allOrders,
    required DateTime rangeStart,
    required DateTime rangeEnd,
    String sourceFilter = 'all', // 'all', 'mall', 'outside'
  }) {
    final start = DateTime(rangeStart.year, rangeStart.month, rangeStart.day, 0, 0, 0);
    final end = DateTime(rangeEnd.year, rangeEnd.month, rangeEnd.day, 23, 59, 59);
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day, 0, 0, 0);

    bool inDateRange(DateTime dt) {
      final d = DateTime(dt.year, dt.month, dt.day);
      final s = DateTime(start.year, start.month, start.day);
      final e = DateTime(end.year, end.month, end.day);
      return !d.isBefore(s) && !d.isAfter(e);
    }

    bool matchesSource(OrderModel o) {
      if (sourceFilter == 'all') return true;
      return o.orderSource.toLowerCase() == sourceFilter.toLowerCase();
    }

    // 1. Booked in Range
    final bookedOrders = allOrders
        .where((o) => inDateRange(o.bookingDate) && matchesSource(o))
        .toList();

    int totalBookedSuits = 0;
    int mallBookedOrdersCount = 0;
    int mallBookedSuits = 0;
    int outsideBookedOrdersCount = 0;
    int outsideBookedSuits = 0;
    int urgentBookedSuits = 0;
    double totalBookedAmount = 0.0;
    double advanceCollected = 0.0;
    double balancePending = 0.0;

    for (final o in bookedOrders) {
      totalBookedSuits += o.suitQuantity;
      if (o.orderSource.toLowerCase() == 'outside') {
        outsideBookedOrdersCount++;
        outsideBookedSuits += o.suitQuantity;
      } else {
        mallBookedOrdersCount++;
        mallBookedSuits += o.suitQuantity;
      }
      if (o.isUrgent) {
        urgentBookedSuits += o.suitQuantity;
      }
      totalBookedAmount += o.totalAmount;
      advanceCollected += o.advancePaid;
      balancePending += o.balanceAmount;
    }

    // 2. Expected Deliveries in Range
    final expectedOrders = allOrders
        .where((o) => inDateRange(o.deliveryDate) && matchesSource(o))
        .toList();

    int totalExpectedSuits = 0;
    int mallExpectedSuits = 0;
    int outsideExpectedSuits = 0;

    final List<OrderModel> deliveredOrders = [];
    final List<OrderModel> overdueOrders = [];
    final List<OrderModel> remainingOrders = [];

    int deliveredSuits = 0;
    int overdueSuits = 0;
    int remainingSuits = 0;

    for (final o in expectedOrders) {
      totalExpectedSuits += o.suitQuantity;
      if (o.orderSource.toLowerCase() == 'outside') {
        outsideExpectedSuits += o.suitQuantity;
      } else {
        mallExpectedSuits += o.suitQuantity;
      }

      final isDelivered = o.status == OrderStatus.delivered;
      final deliveryDateOnly = DateTime(o.deliveryDate.year, o.deliveryDate.month, o.deliveryDate.day);
      final isOverdue = !isDelivered && deliveryDateOnly.isBefore(todayStart);

      if (isDelivered) {
        deliveredOrders.add(o);
        deliveredSuits += o.suitQuantity;
      } else if (isOverdue) {
        overdueOrders.add(o);
        overdueSuits += o.suitQuantity;
      } else {
        remainingOrders.add(o);
        remainingSuits += o.suitQuantity;
      }
    }

    // 3. Late Deliveries & Overdue Orders Audit List
    // - Orders with expected delivery in this range that are overdue
    // - OR orders delivered during this range that were delivered late
    final List<LateOrderAuditItem> lateOrOverdueItems = [];

    for (final o in allOrders) {
      if (!matchesSource(o)) continue;

      final deliveryDateOnly = DateTime(o.deliveryDate.year, o.deliveryDate.month, o.deliveryDate.day);
      final isDelivered = o.status == OrderStatus.delivered;

      if (isDelivered && o.deliveredAt != null) {
        // Delivered late? Check if delivery date or deliveredAt was in this range
        final deliveredDateOnly = DateTime(o.deliveredAt!.year, o.deliveredAt!.month, o.deliveredAt!.day);
        if (deliveredDateOnly.isAfter(deliveryDateOnly)) {
          if (inDateRange(o.deliveryDate) || inDateRange(o.deliveredAt!)) {
            final daysLate = deliveredDateOnly.difference(deliveryDateOnly).inDays;
            lateOrOverdueItems.add(
              LateOrderAuditItem(
                order: o,
                isDelivered: true,
                bookingDate: o.bookingDate,
                expectedDeliveryDate: o.deliveryDate,
                actualDeliveredDate: o.deliveredAt,
                daysLate: daysLate > 0 ? daysLate : 1,
              ),
            );
          }
        }
      } else if (!isDelivered && deliveryDateOnly.isBefore(todayStart)) {
        // Overdue pending order whose expected delivery was in this range (or before range end)
        if (inDateRange(o.deliveryDate) || deliveryDateOnly.isBefore(start)) {
          final daysLate = todayStart.difference(deliveryDateOnly).inDays;
          lateOrOverdueItems.add(
            LateOrderAuditItem(
              order: o,
              isDelivered: false,
              bookingDate: o.bookingDate,
              expectedDeliveryDate: o.deliveryDate,
              actualDeliveredDate: null,
              daysLate: daysLate > 0 ? daysLate : 1,
            ),
          );
        }
      }
    }

    // Sort audit items by days late descending
    lateOrOverdueItems.sort((a, b) => b.daysLate.compareTo(a.daysLate));

    return ReportData(
      startDate: start,
      endDate: end,
      sourceFilter: sourceFilter,
      bookedOrders: bookedOrders,
      totalBookedSuits: totalBookedSuits,
      mallBookedOrdersCount: mallBookedOrdersCount,
      mallBookedSuits: mallBookedSuits,
      outsideBookedOrdersCount: outsideBookedOrdersCount,
      outsideBookedSuits: outsideBookedSuits,
      urgentBookedSuits: urgentBookedSuits,
      totalBookedAmount: totalBookedAmount,
      advanceCollected: advanceCollected,
      balancePending: balancePending,
      expectedOrders: expectedOrders,
      totalExpectedSuits: totalExpectedSuits,
      mallExpectedSuits: mallExpectedSuits,
      outsideExpectedSuits: outsideExpectedSuits,
      deliveredOrders: deliveredOrders,
      deliveredSuits: deliveredSuits,
      overdueOrders: overdueOrders,
      overdueSuits: overdueSuits,
      remainingOrders: remainingOrders,
      remainingSuits: remainingSuits,
      lateOrOverdueItems: lateOrOverdueItems,
    );
  }
}
