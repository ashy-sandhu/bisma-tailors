import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/api/auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import '../orders/order_detail_screen.dart';
import '../orders/delivery_tracker_screen.dart';
import '../reports/report_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final canViewReports = auth.canViewReports;
    final orderProvider = context.watch<OrderProvider>();
    final stats = orderProvider.stats;
    final todayOrders = orderProvider.todayOrders;
    final overdueOrders = orderProvider.overdueOrders;
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMMM yyyy').format(now);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/logo.png', height: 26, fit: BoxFit.contain),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BISMA TAILORS',
                  style: TextStyle(letterSpacing: 1.2, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.normal,
                    color: AppColors.textWhite.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (canViewReports)
            IconButton(
              icon: const Icon(Icons.bar_chart_rounded, size: 22),
              tooltip: 'Operations Report',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportScreen()),
                );
              },
            ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: 'Refresh',
            onPressed: () => context.read<OrderProvider>().refreshAllData(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<OrderProvider>().refreshAllData(),
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Offline Unsynced Drafts Banner
              if (orderProvider.unsyncedDraftsCount > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.cloud_upload_outlined, color: Colors.amber.shade800, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${orderProvider.unsyncedDraftsCount} offline draft(s) pending cloud upload',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                        ),
                      ),
                      SizedBox(
                        height: 26,
                        child: TextButton(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            backgroundColor: Colors.amber.shade100,
                          ),
                          onPressed: orderProvider.isSyncing ? null : () => orderProvider.syncPendingOrders(),
                          child: Text(
                            orderProvider.isSyncing ? 'Syncing...' : 'Sync Now',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Overdue Alert Banner (if any)
              if (overdueOrders.isNotEmpty) ...[
                InkWell(
                  onTap: () {
                    context.read<OrderProvider>().setFilter('Overdue');
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DeliveryTrackerScreen(initialTab: 'Overdue')),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.statusOverdue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.statusOverdue.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: AppColors.statusOverdue, size: 20),
                        const SizedBox(width: 8),
                        Builder(
                          builder: (context) {
                            final overdueSuitsCount = overdueOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);
                            return Expanded(
                              child: Text(
                                '$overdueSuitsCount Suit(s) Overdue! Tap to view.',
                                style: const TextStyle(
                                  color: AppColors.statusOverdue,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            );
                          },
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.statusOverdue),
                      ],
                    ),
                  ),
                ),
              ],

              // 4 Core Production Metrics Strip (Sum of Suits, Operational Tailor Pipeline)
              Row(
                children: [
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Today Due',
                      value: '${stats['due_today'] ?? 0}',
                      color: AppColors.goldDark,
                      bgColor: AppColors.gold.withValues(alpha: 0.12),
                      onTap: () {
                        context.read<OrderProvider>().setFilter('Today');
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DeliveryTrackerScreen(initialTab: 'Today')),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Overdue',
                      value: '${stats['overdue'] ?? 0}',
                      color: AppColors.statusOverdue,
                      bgColor: (stats['overdue'] as int? ?? 0) > 0
                          ? AppColors.statusOverdue.withValues(alpha: 0.10)
                          : AppColors.surface,
                      onTap: () {
                        context.read<OrderProvider>().setFilter('Overdue');
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DeliveryTrackerScreen(initialTab: 'Overdue')),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'In Stitching',
                      value: '${stats['in_progress'] ?? 0}',
                      color: AppColors.primary,
                      bgColor: AppColors.surface,
                      onTap: () {
                        context.read<OrderProvider>().setFilter('In Stitching');
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DeliveryTrackerScreen(initialTab: 'In Stitching')),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _buildMetricTile(
                      label: 'Delivered',
                      value: '${stats['delivered'] ?? 0}',
                      color: AppColors.secondary,
                      bgColor: AppColors.secondary.withValues(alpha: 0.12),
                      onTap: () {
                        context.read<OrderProvider>().setFilter('Delivered');
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DeliveryTrackerScreen(initialTab: 'Delivered')),
                        );
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Slim Pending Balances Summary Banner
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, color: AppColors.primary, size: 16),
                    const SizedBox(width: 8),
                    const Text(
                      'Uncollected Balances:',
                      style: TextStyle(fontWeight: FontWeight.w500, fontSize: 12),
                    ),
                    const Spacer(),
                    Text(
                      'Rs. ${((stats['pending_balance'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              if (canViewReports) ...[
                const SizedBox(height: 8),

                // Operations Report Shortcut Card (Superuser/Admin only)
                InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReportScreen()),
                    );
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.22)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 16),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                'Operations & Delivery Report',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary),
                              ),
                              Text(
                                'کارکردگی، تاخیر، مال اور آؤٹ سائیڈ سوٹس کا جائزہ',
                                style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'View & Print',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10.5, color: Colors.white),
                              ),
                              SizedBox(width: 2),
                              Icon(Icons.arrow_forward_ios, size: 10, color: Colors.white),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // "Giving Back Today" Priority Queue
              Builder(
                builder: (context) {
                  final todayTotalSuits = todayOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Giving Back Today',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.goldDark.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          '${todayOrders.length} Slips ($todayTotalSuits Suits)',
                          style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.goldDark),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 6),

              if (todayOrders.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_outline, color: AppColors.secondary, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'No suits due today — all deliveries on schedule',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: todayOrders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final order = todayOrders[index];
                    return _buildOrderCard(context, order);
                  },
                ),

              const SizedBox(height: 16),

              // Upcoming Deliveries (Grouped Chronologically by Day)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Upcoming Deliveries',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                  if (orderProvider.upcomingOrders.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${orderProvider.upcomingOrders.length} Slips (${orderProvider.upcomingOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity)} Suits)',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              _buildUpcomingList(context, orderProvider.upcomingOrders),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetricTile({
    required String label,
    required String value,
    required Color color,
    required Color bgColor,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: color),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
            ),
            const SizedBox(height: 1),
            Text(
              'Suits',
              style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w500, color: color.withValues(alpha: 0.7)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, OrderModel order) {
    final dueStr = DateFormat('EEE, d MMM').format(order.deliveryDate);
    final bookedStr = DateFormat('d MMM').format(order.bookingDate);
    final isOverdue = order.isOverdue;
    final isDueToday = order.isDueToday;
    final isDelivered = order.status == OrderStatus.delivered;

    Color badgeBg = AppColors.primary.withValues(alpha: 0.08);
    Color badgeText = AppColors.primary;

    if (isDelivered) {
      badgeBg = Colors.teal.shade50;
      badgeText = Colors.teal.shade800;
    } else if (isOverdue) {
      badgeBg = AppColors.statusOverdue.withValues(alpha: 0.12);
      badgeText = AppColors.statusOverdue;
    } else if (isDueToday) {
      badgeBg = AppColors.gold.withValues(alpha: 0.18);
      badgeText = AppColors.goldDark;
    }

    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => OrderDetailScreen(orderId: order.id!),
          ),
        );
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Slip Number Badge Avatar
            Container(
              width: 44,
              height: 42,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: badgeText.withValues(alpha: 0.25), width: 0.8),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('SLIP', style: TextStyle(fontSize: 7.5, fontWeight: FontWeight.bold, color: badgeText)),
                  Text(
                    order.slipNumber.replaceAll('BT-', ''),
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: badgeText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // Customer Name & Production Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row 1: Customer Name starts immediately after profile, Due Date on right
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.customerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Due: $dueStr',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isDelivered
                                  ? Colors.teal.shade700
                                  : (isOverdue
                                      ? AppColors.statusOverdue
                                      : (isDueToday ? AppColors.goldDark : AppColors.primary)),
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Booked: $bookedStr',
                            style: const TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),

                  // Row 2: Suits quantity, suit type, urgent pill, and Mall/Outside badge on right
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          '${order.suitQuantity}x Suit${order.suitQuantity > 1 ? 's' : ''}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          order.suitType,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ),
                      if (order.isUrgent) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.statusOverdue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            '⚡ URGENT',
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.statusOverdue),
                          ),
                        ),
                      ],
                      const Spacer(),
                      // Mall vs Outside Source Badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        decoration: BoxDecoration(
                          color: order.orderSource == 'outside' ? Colors.amber.shade50 : Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(3),
                          border: Border.all(
                            color: order.orderSource == 'outside' ? Colors.amber.shade300 : Colors.blue.shade200,
                            width: 0.6,
                          ),
                        ),
                        child: Text(
                          order.orderSource == 'outside' ? '🌐 OUT' : '🏢 MALL',
                          style: TextStyle(
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                            color: order.orderSource == 'outside' ? Colors.amber.shade900 : Colors.blue.shade800,
                          ),
                        ),
                      ),
                      if (isDelivered) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(3),
                            border: Border.all(color: Colors.teal.shade200, width: 0.6),
                          ),
                          child: Text(
                            'DELIVERED',
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.teal.shade800),
                          ),
                        ),
                      ],
                      if (order.isSynced == 0) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: Text(
                            'DRAFT',
                            style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingList(BuildContext context, List<OrderModel> upcoming) {
    if (upcoming.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: const Text(
          'No scheduled deliveries in the next 7 days.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      );
    }

    // Group upcoming orders by distinct delivery date (no 6-item cut-off!)
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final Map<DateTime, List<OrderModel>> groupedByDate = {};
    for (final order in upcoming) {
      final dateOnly = DateTime(order.deliveryDate.year, order.deliveryDate.month, order.deliveryDate.day);
      groupedByDate.putIfAbsent(dateOnly, () => []).add(order);
    }

    final sortedDates = groupedByDate.keys.toList()..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sortedDates.map((date) {
        final dayOrders = groupedByDate[date]!;
        final diffDays = date.difference(today).inDays;
        final totalSuits = dayOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);

        String title;
        IconData icon;
        Color headerBg;
        Color headerBorder;
        Color headerTextColor;

        if (diffDays == 1) {
          title = 'Tomorrow (${DateFormat('EEEE, d MMM').format(date)})';
          icon = Icons.event_available;
          headerBg = AppColors.primary.withValues(alpha: 0.08);
          headerBorder = AppColors.primary.withValues(alpha: 0.25);
          headerTextColor = AppColors.primary;
        } else if (diffDays == 2) {
          title = 'Day After Tomorrow (${DateFormat('EEEE, d MMM').format(date)})';
          icon = Icons.calendar_today;
          headerBg = Colors.orange.shade50;
          headerBorder = Colors.orange.shade200;
          headerTextColor = Colors.orange.shade900;
        } else {
          title = DateFormat('EEEE, d MMMM yyyy').format(date);
          icon = Icons.date_range;
          headerBg = AppColors.surface;
          headerBorder = AppColors.border;
          headerTextColor = AppColors.textPrimary;
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date Group Divider Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: headerBg,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: headerBorder),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 14, color: headerTextColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: headerTextColor,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: headerBorder, width: 0.5),
                      ),
                      child: Text(
                        '${dayOrders.length} slip${dayOrders.length > 1 ? 's' : ''} • $totalSuits suit${totalSuits > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: headerTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // List of Orders for that day
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: dayOrders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  return _buildOrderCard(context, dayOrders[index]);
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
