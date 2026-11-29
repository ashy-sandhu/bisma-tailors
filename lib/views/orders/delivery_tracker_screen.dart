import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order_model.dart';
import '../../providers/order_provider.dart';
import 'order_detail_screen.dart';

class DeliveryTrackerScreen extends StatefulWidget {
  final String? initialTab;

  const DeliveryTrackerScreen({super.key, this.initialTab});

  @override
  State<DeliveryTrackerScreen> createState() => _DeliveryTrackerScreenState();
}

class _DeliveryTrackerScreenState extends State<DeliveryTrackerScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  // 4 Tabs: All, Upcoming, Overdue, Delivered
  final List<String> _tabs = ['All', 'Upcoming', 'Overdue', 'Delivered'];

  // Collapsed state for delivered orders in 'All' tab
  bool _isDeliveredSectionExpanded = false;

  // Selected date for 'Upcoming' tab
  DateTime _selectedUpcomingDate = DateTime.now().add(const Duration(days: 1));

  @override
  void initState() {
    super.initState();
    int initialIndex = 0;
    if (widget.initialTab != null) {
      if (widget.initialTab == 'Today' || widget.initialTab == 'Upcoming') {
        initialIndex = 1; // Upcoming tab
        if (widget.initialTab == 'Today') {
          _selectedUpcomingDate = DateTime.now();
        }
      } else if (widget.initialTab == 'Overdue') {
        initialIndex = 2; // Overdue tab
      } else if (widget.initialTab == 'Delivered') {
        initialIndex = 3; // Delivered tab
      } else if (widget.initialTab == 'All' || widget.initialTab == 'In Stitching') {
        initialIndex = 0; // All tab
      }
    }

    _tabController = TabController(length: _tabs.length, vsync: this, initialIndex: initialIndex);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {});
      }
    });

    _searchCtrl.addListener(() {
      setState(() {
        _searchQuery = _searchCtrl.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  List<OrderModel> _filterOrders(List<OrderModel> list) {
    if (_searchQuery.isEmpty) return list;
    return list.where((o) {
      final slip = o.slipNumber.toLowerCase();
      final name = o.customerName.toLowerCase();
      final phone = o.customerPhone.toLowerCase();
      return slip.contains(_searchQuery) || name.contains(_searchQuery) || phone.contains(_searchQuery);
    }).toList();
  }

  String _getDateChipLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Today (آج)';
    if (diff == 1) return 'Tomorrow (کل)';
    if (diff == 2) return 'Parso (پرسوں)';
    if (diff == 3) return 'Tarso (ترسوں)';
    return DateFormat('EEE, d MMM').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderProvider>();
    final allOrders = orderProvider.allOrders;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Giving Back & Deliveries'),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.gold,
          labelColor: AppColors.gold,
          unselectedLabelColor: AppColors.textWhite.withValues(alpha: 0.7),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: 'All (سب)'),
            Tab(text: 'Upcoming (آئندہ)'),
            Tab(text: 'Overdue (تاخیر)'),
            Tab(text: 'Delivered (ڈیلیورڈ)'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search by Slip #, customer or phone...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () => _searchCtrl.clear(),
                      )
                    : null,
              ),
            ),
          ),

          // Main Tab Content
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                await context.read<OrderProvider>().refreshAllData();
              },
              color: AppColors.primary,
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildAllTab(allOrders),
                  _buildUpcomingTab(allOrders),
                  _buildOverdueTab(allOrders),
                  _buildDeliveredTab(allOrders),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== TAB 1: ALL ====================
  Widget _buildAllTab(List<OrderModel> orders) {
    final filtered = _filterOrders(orders);
    final activeOrders = filtered.where((o) => o.status != OrderStatus.delivered).toList();
    final deliveredOrders = filtered.where((o) => o.status == OrderStatus.delivered).toList();

    // Arrange sequence: Ready -> Stitching -> Cutting -> Received
    int statusWeight(String s) {
      switch (s) {
        case OrderStatus.ready:
          return 1;
        case OrderStatus.stitching:
          return 2;
        case OrderStatus.cutting:
          return 3;
        case OrderStatus.received:
          return 4;
        default:
          return 5;
      }
    }

    activeOrders.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      final wA = statusWeight(a.status);
      final wB = statusWeight(b.status);
      if (wA != wB) return wA.compareTo(wB);
      return a.deliveryDate.compareTo(b.deliveryDate);
    });

    final deliveredSuits = deliveredOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);
    final activeSuits = activeOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);

    if (activeOrders.isEmpty && deliveredOrders.isEmpty) {
      return const Center(child: Text('No orders found.', style: TextStyle(color: AppColors.textSecondary)));
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        // Active Orders Section Header
        if (activeOrders.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                const Icon(Icons.work_outline, size: 16, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  'Active In-Progress Suits (${activeOrders.length} Slips • $activeSuits Suits)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                ),
              ],
            ),
          ),
          for (final order in activeOrders) ...[
            _buildOrderCard(context, order),
            const SizedBox(height: 8),
          ],
        ],

        // Delivered Orders Collapsed Section
        if (deliveredOrders.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                InkWell(
                  onTap: () {
                    setState(() {
                      _isDeliveredSectionExpanded = !_isDeliveredSectionExpanded;
                    });
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.teal.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.check_circle_outline, color: Colors.teal, size: 18),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Delivered Orders (مکمل آرڈرز)',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                              ),
                              Text(
                                '${deliveredOrders.length} Slips • $deliveredSuits Suit(s) Handed Over',
                                style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Text(
                            _isDeliveredSectionExpanded ? 'Tap to Collapse ▲' : 'Tap to Expand ▼',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_isDeliveredSectionExpanded) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                    child: Column(
                      children: [
                        for (final order in deliveredOrders) ...[
                          _buildOrderCard(context, order),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ==================== TAB 2: UPCOMING ====================
  Widget _buildUpcomingTab(List<OrderModel> orders) {
    final filtered = _filterOrders(orders);
    final selectedDateStr = DateFormat('yyyy-MM-dd').format(_selectedUpcomingDate);

    // Orders for selected date
    final dateOrders = filtered.where((o) {
      if (o.status == OrderStatus.delivered) return false;
      final dStr = DateFormat('yyyy-MM-dd').format(o.deliveryDate);
      return dStr == selectedDateStr;
    }).toList();

    dateOrders.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      return a.id!.compareTo(b.id!);
    });

    // Counts for selected date
    final mallSuits = dateOrders.where((o) => o.orderSource != 'outside').fold<int>(0, (sum, o) => sum + o.suitQuantity);
    final outsideSuits = dateOrders.where((o) => o.orderSource == 'outside').fold<int>(0, (sum, o) => sum + o.suitQuantity);
    final totalSuits = mallSuits + outsideSuits;

    // Reactively compute suit counts for each upcoming date directly from orders
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final Map<String, int> suitsPerDate = {};
    for (final o in orders) {
      if (o.status == OrderStatus.delivered) continue;
      final dStr = DateFormat('yyyy-MM-dd').format(o.deliveryDate);
      suitsPerDate[dStr] = (suitsPerDate[dStr] ?? 0) + o.suitQuantity;
    }

    final Set<String> dateStrings = {};
    for (int i = 0; i < 7; i++) {
      dateStrings.add(DateFormat('yyyy-MM-dd').format(today.add(Duration(days: i))));
    }
    for (final dStr in suitsPerDate.keys) {
      final parsed = DateTime.tryParse(dStr);
      if (parsed != null && !parsed.isBefore(today)) {
        dateStrings.add(dStr);
      }
    }
    final sortedDates = dateStrings.toList()..sort();

    return Column(
      children: [
        // Horizontal Date Selectors Bar (Kal, Parso, Next Days...)
        Container(
          height: 64,
          margin: const EdgeInsets.only(top: 4, bottom: 4),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: sortedDates.length,
            itemBuilder: (context, idx) {
              final dateStr = sortedDates[idx];
              final parsedDate = DateTime.tryParse(dateStr) ?? DateTime.now();
              final isSelected = dateStr == selectedDateStr;
              final count = suitsPerDate[dateStr] ?? 0;
              final chipLabel = _getDateChipLabel(parsedDate);

              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedUpcomingDate = parsedDate;
                    });
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primaryDark : AppColors.border,
                        width: isSelected ? 1.5 : 1.0,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              )
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              chipLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? Colors.white : AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('d MMM yyyy').format(parsedDate),
                              style: TextStyle(
                                fontSize: 10,
                                color: isSelected ? Colors.white70 : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 10),
                        // Suit Badge (ONLY suit number)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.gold : AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? AppColors.primaryDark : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Selected Date Breakdown Strip (Inside Mall vs Outside distribution)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${DateFormat('EEEE, d MMMM yyyy').format(_selectedUpcomingDate)} ($totalSuits Suits)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                ),
              ),
              // Inside Mall Counter Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.blue.shade300, width: 0.8),
                ),
                child: Row(
                  children: [
                    const Text('🏢 Mall: ', style: TextStyle(fontSize: 10, color: Colors.blue, fontWeight: FontWeight.bold)),
                    Text('$mallSuits', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.blue.shade900)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              // Outside Counter Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.amber.shade400, width: 0.8),
                ),
                child: Row(
                  children: [
                    Text('🌐 Out: ', style: TextStyle(fontSize: 10, color: Colors.amber.shade900, fontWeight: FontWeight.bold)),
                    Text('$outsideSuits', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w900, color: Colors.amber.shade900)),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Orders List for Selected Date
        Expanded(
          child: dateOrders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_available, size: 40, color: Colors.grey.shade400),
                      const SizedBox(height: 8),
                      Text(
                        'No suits scheduled for ${_getDateChipLabel(_selectedUpcomingDate)}.',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: dateOrders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final order = dateOrders[idx];
                    return _buildOrderCard(context, order);
                  },
                ),
        ),
      ],
    );
  }

  // ==================== TAB 3: OVERDUE ====================
  Widget _buildOverdueTab(List<OrderModel> orders) {
    final filtered = _filterOrders(orders);
    final overdueOrders = filtered.where((o) => o.isOverdue && o.status != OrderStatus.delivered).toList();
    final overdueSuits = overdueOrders.fold<int>(0, (sum, o) => sum + o.suitQuantity);

    if (overdueOrders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_outline, size: 48, color: Colors.green.shade400),
            const SizedBox(height: 10),
            const Text(
              'No overdue orders! All suits on schedule.',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
            ),
          ],
        ),
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      children: [
        // Overdue Alert Banner
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: AppColors.statusOverdue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.statusOverdue.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.statusOverdue, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '⚠️ $overdueSuits Suit(s) Overdue (${overdueOrders.length} Slips)! Immediate action required.',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.statusOverdue),
                ),
              ),
            ],
          ),
        ),
        for (final order in overdueOrders) ...[
          _buildOrderCard(context, order),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  // ==================== TAB 4: DELIVERED ====================
  Widget _buildDeliveredTab(List<OrderModel> orders) {
    final filtered = _filterOrders(orders);
    final deliveredOrders = filtered.where((o) => o.status == OrderStatus.delivered).toList();

    if (deliveredOrders.isEmpty) {
      return const Center(
        child: Text(
          'No delivered orders found in archive.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
      itemCount: deliveredOrders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final order = deliveredOrders[idx];
        return _buildOrderCard(context, order);
      },
    );
  }

  // ==================== COMPACT ORDER CARD ====================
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
}
