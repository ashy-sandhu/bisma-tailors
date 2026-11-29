import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/api/api_client.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../../core/api/auth_service.dart';
import '../auth/login_screen.dart';
import 'bookings_calendar_screen.dart';
import '../reports/report_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _printerIpCtrl = TextEditingController();
  final _printerPortCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _shopPhoneCtrl = TextEditingController();
  final _shopAddressCtrl = TextEditingController();
  final _cloudUrlCtrl = TextEditingController();

  int _paperWidthMm = 80;

  @override
  void initState() {
    super.initState();
    final s = context.read<SettingsProvider>();
    _printerIpCtrl.text = s.printerIp;
    _printerPortCtrl.text = s.printerPort.toString();
    _shopNameCtrl.text = s.shopName;
    _shopPhoneCtrl.text = s.shopPhone;
    _shopAddressCtrl.text = s.shopAddress;
    _cloudUrlCtrl.text = s.cloudServerUrl;
    _paperWidthMm = s.paperWidthMm;
  }

  @override
  void dispose() {
    _printerIpCtrl.dispose();
    _printerPortCtrl.dispose();
    _shopNameCtrl.dispose();
    _shopPhoneCtrl.dispose();
    _shopAddressCtrl.dispose();
    _cloudUrlCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    final settings = context.read<SettingsProvider>();
    settings.updatePrinterSettings(
      ip: _printerIpCtrl.text,
      port: int.tryParse(_printerPortCtrl.text) ?? 9100,
      paperWidthMm: _paperWidthMm,
    );
    settings.updateShopInfo(
      name: _shopNameCtrl.text,
      phone: _shopPhoneCtrl.text,
      address: _shopAddressCtrl.text,
      cloudUrl: _cloudUrlCtrl.text,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Settings saved successfully!'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  void _testPrinter() async {
    final settings = context.read<SettingsProvider>();
    settings.updatePrinterSettings(
      ip: _printerIpCtrl.text,
      port: int.tryParse(_printerPortCtrl.text) ?? 9100,
      paperWidthMm: _paperWidthMm,
    );

    final success = await settings.testPrinterConnection();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Printer reachable at ${_printerIpCtrl.text}:${_printerPortCtrl.text}!'
                : 'Could not connect to printer at ${_printerIpCtrl.text}:${_printerPortCtrl.text}. Verify Wi-Fi and IP.',
          ),
          backgroundColor: success ? AppColors.secondary : AppColors.statusOverdue,
        ),
      );
    }
  }

  void _triggerSync() async {
    final settings = context.read<SettingsProvider>();
    final orderProvider = context.read<OrderProvider>();
    final scaffold = ScaffoldMessenger.of(context);

    settings.updateShopInfo(
      name: _shopNameCtrl.text,
      phone: _shopPhoneCtrl.text,
      address: _shopAddressCtrl.text,
      cloudUrl: _cloudUrlCtrl.text,
    );

    if (_cloudUrlCtrl.text.trim().isNotEmpty) {
      await ApiClient.instance.setBaseUrl(_cloudUrlCtrl.text.trim());
    }

    scaffold.showSnackBar(
      const SnackBar(content: Text('Starting full two-way cloud sync & photo upload...')),
    );

    try {
      final res = await orderProvider.syncNow();
      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text('Sync complete! Pushed: ${res['pushed']} | Pulled: ${res['pulled']}'),
            backgroundColor: AppColors.secondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        scaffold.showSnackBar(
          SnackBar(
            content: Text('Sync error: $e'),
            backgroundColor: AppColors.statusOverdue,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('System Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check, size: 20),
            tooltip: 'Save Settings',
            onPressed: _saveSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 80),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section 1: Network Thermal Printer
            const Text(
              'Network Thermal Printer (ESC/POS)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 2),
            const Text(
              'Connect directly over Wi-Fi to print receipts and cloth tags.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 38,
                          child: TextField(
                            controller: _printerIpCtrl,
                            style: const TextStyle(fontSize: 12),
                            decoration: const InputDecoration(
                              labelText: 'Printer IP Address',
                              hintText: 'e.g. 192.168.100.34',
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SizedBox(
                          height: 38,
                          child: TextField(
                            controller: _printerPortCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 12),
                            decoration: const InputDecoration(
                              labelText: 'Port',
                              hintText: '9100',
                              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Paper Width Segmented Selector (Side-by-side, Never Wraps)
                  Row(
                    children: [
                      const Text('Paper Width: ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildPaperWidthOption(80, '80mm (Standard)'),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _buildPaperWidthOption(58, '58mm (Compact)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: settings.isTestingPrinter ? null : _testPrinter,
                      icon: settings.isTestingPrinter
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.wifi_tethering, size: 16),
                      label: Text(
                        settings.isTestingPrinter ? 'Testing Connection...' : 'Test Printer Connection',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  ),
                ],
              ),
            ),



            const SizedBox(height: 16),

            // Section: Bookings & Schedule Calendar
            const Text(
              'Shop Bookings & Schedule',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 2),
            const Text(
              'Interactive calendar showing daily booked suits with Mall (Blue) vs Outside (Gold) distribution.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.calendar_month, color: AppColors.primary),
                ),
                title: const Text('Bookings Calendar (بکنگز کیلنڈر)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                subtitle: const Text('View suits booked per day with Mall (Blue) vs Outside (Gold) badges', style: TextStyle(fontSize: 11)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BookingsCalendarScreen()),
                  );
                },
              ),
            ),

            if (context.watch<AuthService>().canViewReports) ...[
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.bar_chart_rounded, color: AppColors.primary),
                  ),
                  title: const Text('Operations Report (کارکردگی رپورٹ)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5)),
                  subtitle: const Text('View suits booked, expected, overdue audit table & thermal print', style: TextStyle(fontSize: 11)),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textSecondary),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ReportScreen()),
                    );
                  },
                ),
              ),
            ],



            const SizedBox(height: 16),

            // Section 2: Online Cloud Sync
            const Text(
              'Online Dashboard & Cloud Sync',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 2),
            const Text(
              'Syncs offline tailor entries to your central server.',
              style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _cloudUrlCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Server Base URL (REST API / Supabase)',
                        hintText: 'e.g. https://api.bismamall.com',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _triggerSync,
                      icon: const Icon(Icons.sync, size: 16),
                      label: const Text('Sync Now to Cloud', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                  ),
                ],
              ),
            ),



            const SizedBox(height: 16),

            // Section 3: Shop Information & Receipts
            const Text(
              'Shop Information (Printed on Slips)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _shopNameCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Shop Name',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _shopPhoneCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Contact Phone Number',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: TextField(
                      controller: _shopAddressCtrl,
                      style: const TextStyle(fontSize: 12),
                      decoration: const InputDecoration(
                        labelText: 'Store Address / Location',
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
            ),



            const SizedBox(height: 16),

            // Section 4: Daily Awareness Notifications
            const Text(
              'Daily Awareness & Reminders',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.alarm, color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Morning Briefing (09:00 AM)', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                        Text('Summarizes scheduled deliveries & overdue orders automatically every morning.', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),



            const SizedBox(height: 16),

            // Section 5: Offline Storage & Two-Way Sync
            const Text(
              'Offline Storage & Two-Way Sync',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.sync, size: 18, color: AppColors.primary),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Bidirectional Cloud Sync',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      Consumer<OrderProvider>(
                        builder: (ctx, op, _) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: op.unsyncedDraftsCount > 0 ? Colors.amber.shade100 : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            op.unsyncedDraftsCount > 0 ? '${op.unsyncedDraftsCount} Draft(s)' : 'All Synced',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: op.unsyncedDraftsCount > 0 ? Colors.amber.shade900 : Colors.green.shade800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pushes offline drafts to online server, downloads newly booked or updated orders, and prunes orders deleted on the central server.',
                    style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: SizedBox(
                          height: 34,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              elevation: 0,
                            ),
                            onPressed: () async {
                              final scaffold = ScaffoldMessenger.of(context);
                              scaffold.showSnackBar(
                                const SnackBar(
                                  content: Text('Synchronizing with central server...'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                              final res = await context.read<OrderProvider>().syncPendingOrders();
                              if (context.mounted) {
                                scaffold.showSnackBar(
                                  SnackBar(
                                    content: Text('Sync finished: ${res['pushed']} pushed, ${res['pulled']} pulled, ${res['pruned']} pruned.'),
                                    backgroundColor: AppColors.secondary,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.cloud_sync_outlined, size: 15, color: Colors.white),
                            label: const Text('Sync Now (دو طرفہ ہم آہنگی)', style: TextStyle(fontSize: 11, color: Colors.white)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 34,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.statusOverdue),
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                            ),
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Row(
                                    children: [
                                      Icon(Icons.warning_amber_rounded, color: AppColors.statusOverdue),
                                      SizedBox(width: 8),
                                      Text('Reset Local Cache?', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  content: const Text(
                                    'This will clear local phone database and re-pull all fresh orders and customers from the server.\n\nMake sure your device has an active internet connection.',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Cancel'),
                                    ),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.statusOverdue),
                                      onPressed: () async {
                                        Navigator.pop(ctx);
                                        final scaffold = ScaffoldMessenger.of(context);
                                        scaffold.showSnackBar(
                                          const SnackBar(content: Text('Wiping local cache & re-syncing from server...')),
                                        );
                                        await context.read<OrderProvider>().clearLocalCacheAndReSync();
                                        if (context.mounted) {
                                          scaffold.showSnackBar(
                                            const SnackBar(
                                              content: Text('Local storage refreshed cleanly from server!'),
                                              backgroundColor: AppColors.secondary,
                                            ),
                                          );
                                        }
                                      },
                                      child: const Text('Wipe & Re-Sync', style: TextStyle(color: Colors.white)),
                                    ),
                                  ],
                                ),
                              );
                            },
                            icon: const Icon(Icons.delete_sweep_outlined, size: 14, color: AppColors.statusOverdue),
                            label: const Text('Clear & Reset', style: TextStyle(fontSize: 11, color: AppColors.statusOverdue)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),


            const SizedBox(height: 16),

            // Section 6: Staff Account & Session
            const Text(
              'Active Staff Session',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Consumer<AuthService>(
              builder: (context, auth, _) {
                final user = auth.currentUser;
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.badge_outlined, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              user?.name ?? (auth.isOfflineMode ? 'Floor Tailor (Offline Mode)' : 'Staff User'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user?.roleName ?? (auth.isOfflineMode ? 'Offline' : 'Staff'),
                              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Phone: ${user?.phone ?? '0308-910018'}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 32,
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await AuthService.instance.logout();
                            if (context.mounted) {
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const LoginScreen()),
                                (route) => false,
                              );
                            }
                          },
                          icon: const Icon(Icons.logout, size: 14, color: AppColors.statusOverdue),
                          label: const Text('Sign Out of Terminal', style: TextStyle(fontSize: 11, color: AppColors.statusOverdue)),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.check, size: 18),
                label: const Text(
                  'Save All Settings (سیٹنگز محفوظ کریں)',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),

            const SizedBox(height: 24),
            Center(
              child: Column(
                children: [
                  Image.asset('assets/images/logo.png', height: 40, fit: BoxFit.contain),
                  const SizedBox(height: 8),
                  const Text('Bisma Tailors App v1.0.0', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    'Part of Bisma Shopping Mall Ecosystem',
                    style: TextStyle(fontSize: 10, color: AppColors.textMuted.withValues(alpha: 0.8)),
                  ),
                ],
              ),
            ),


          ],
        ),
      ),
    );
  }

  Widget _buildPaperWidthOption(int width, String label) {
    final isSelected = _paperWidthMm == width;
    return InkWell(
      onTap: () => setState(() => _paperWidthMm = width),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.gold : AppColors.surface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? AppColors.goldDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
