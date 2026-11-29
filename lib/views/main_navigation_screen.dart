import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/notifications/notification_service.dart';
import '../core/notifications/multi_device_sync_service.dart';
import '../core/theme/app_colors.dart';
import '../providers/customer_provider.dart';
import '../providers/order_provider.dart';
import 'dashboard/dashboard_screen.dart';
import 'orders/delivery_tracker_screen.dart';
import 'customers/customer_list_screen.dart';
import 'settings/settings_screen.dart';
import 'orders/new_order_wizard_screen.dart';
import 'orders/order_detail_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().refreshAllData();
      context.read<CustomerProvider>().loadCustomers();

      // Hook real-time multi-device sync
      MultiDeviceSyncService.instance.onNewOrderReceived = () {
        if (mounted) {
          context.read<OrderProvider>().refreshAllData(syncIfOnline: true);
          context.read<CustomerProvider>().loadCustomers();
        }
      };
      MultiDeviceSyncService.instance.onCustomerChanged = () {
        if (mounted) {
          context.read<CustomerProvider>().loadCustomers();
          context.read<OrderProvider>().refreshAllData(syncIfOnline: false);
        }
      };
      MultiDeviceSyncService.instance.start();

      // Hook notification tap deep linking
      NotificationService.onNotificationTapped = (payload) {
        if (payload == null || !mounted) return;
        try {
          final data = jsonDecode(payload);
          final type = data['type'];
          if (type == 'today_deliveries' || type == 'overdue_orders') {
            setState(() => _currentIndex = 1); // Delivery tracker screen
          } else if (type == 'order_booked') {
            final orderId = data['order_id'];
            if (orderId != null && orderId is int && orderId > 0) {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => OrderDetailScreen(orderId: orderId),
                ),
              );
            } else {
              setState(() => _currentIndex = 1);
            }
          }
        } catch (_) {}
      };
    });
  }

  final List<Widget> _screens = const [
    DashboardScreen(),
    DeliveryTrackerScreen(),
    CustomerListScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => const NewOrderWizardScreen(),
            ),
          );
        },
        tooltip: 'New Suit Booking',
        child: const Icon(Icons.add, size: 28, color: AppColors.primaryDark),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        notchMargin: 6,
        color: AppColors.primary,
        elevation: 8,
        padding: EdgeInsets.zero,
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 54,
            child: Row(
              children: [
                Expanded(
                  child: _buildNavButton(
                    index: 0,
                    icon: Icons.dashboard_outlined,
                    activeIcon: Icons.dashboard,
                    label: 'Dashboard',
                  ),
                ),
                Expanded(
                  child: _buildNavButton(
                    index: 1,
                    icon: Icons.calendar_today_outlined,
                    activeIcon: Icons.calendar_today,
                    label: 'Giving Back',
                  ),
                ),
                const SizedBox(width: 48), // Spacer for notched FAB
                Expanded(
                  child: _buildNavButton(
                    index: 2,
                    icon: Icons.people_outline,
                    activeIcon: Icons.people,
                    label: 'Customers',
                  ),
                ),
                Expanded(
                  child: _buildNavButton(
                    index: 3,
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings,
                    label: 'Settings',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavButton({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;
    final color = isSelected ? AppColors.gold : AppColors.textWhite.withValues(alpha: 0.7);

    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isSelected ? activeIcon : icon, color: color, size: 20),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

