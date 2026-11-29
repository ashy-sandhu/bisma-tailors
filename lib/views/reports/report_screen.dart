import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/api/auth_service.dart';
import '../../core/printing/thermal_printer_service.dart';
import '../../core/theme/app_colors.dart';
import '../../models/report_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../orders/order_detail_screen.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  String _selectedPreset = 'This Month';
  late DateTime _startDate;
  late DateTime _endDate;
  String _sourceFilter = 'all'; // 'all', 'mall', 'outside'
  bool _isPrinting = false;

  @override
  void initState() {
    super.initState();
    _applyPreset('This Month');
  }

  void _applyPreset(String preset) {
    final now = DateTime.now();
    DateTime start;
    DateTime end;

    switch (preset) {
      case 'Today':
        start = DateTime(now.year, now.month, now.day, 0, 0, 0);
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'Yesterday':
        final yest = now.subtract(const Duration(days: 1));
        start = DateTime(yest.year, yest.month, yest.day, 0, 0, 0);
        end = DateTime(yest.year, yest.month, yest.day, 23, 59, 59);
        break;
      case 'This Week':
        start = now.subtract(Duration(days: now.weekday - 1));
        start = DateTime(start.year, start.month, start.day, 0, 0, 0);
        end = DateTime(now.year, now.month, now.day, 23, 59, 59);
        break;
      case 'This Month':
      default:
        start = DateTime(now.year, now.month, 1, 0, 0, 0);
        end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
        break;
    }

    setState(() {
      _selectedPreset = preset;
      _startDate = start;
      _endDate = end;
    });
  }

  Future<void> _pickCustomDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedPreset = 'Custom';
        _startDate = DateTime(picked.start.year, picked.start.month, picked.start.day, 0, 0, 0);
        _endDate = DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59);
      });
    }
  }

  void _printReport(ReportData report) async {
    final settings = context.read<SettingsProvider>();
    final printerIp = settings.printerIp;

    if (printerIp.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Printer IP is not configured. Go to Settings to set it.'),
          backgroundColor: AppColors.statusOverdue,
        ),
      );
      return;
    }

    setState(() => _isPrinting = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sending report to thermal printer ($printerIp)...')),
    );

    final success = await ThermalPrinterService.instance.printOperationalReport(
      report: report,
      printerIp: printerIp,
    );

    if (mounted) {
      setState(() => _isPrinting = false);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Report printed successfully!' : 'Failed to print report. Check printer network.'),
          backgroundColor: success ? Colors.teal : AppColors.statusOverdue,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.canViewReports) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Access Restricted (رسائی محدود)'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.lock_person_outlined, size: 64, color: Colors.red.shade700),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Superuser / Admin Access Only',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'صرف ایڈمن یا سپریوزر کے لیے مخصوص',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                const Text(
                  'The Operations and Delivery Report contains financial audits and shop-wide performance metrics. It is restricted to shop owners and managerial superusers. Ordinary floor tailors cannot view this financial and operational audit.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Go Back (واپس جائیں)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final orderProvider = context.watch<OrderProvider>();
    final allOrders = orderProvider.allOrders;

    final report = ReportData.compute(
      allOrders: allOrders,
      rangeStart: _startDate,
      rangeEnd: _endDate,
      sourceFilter: _sourceFilter,
    );

    final dateFormat = DateFormat('d MMM yyyy');

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Operations Report'),
            Text(
              'کارکردگی اور ڈلیوری جائزہ',
              style: TextStyle(fontSize: 10, color: AppColors.gold, fontWeight: FontWeight.normal),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: _isPrinting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.print_outlined),
            tooltip: 'Print to Thermal Printer',
            onPressed: _isPrinting ? null : () => _printReport(report),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: () => orderProvider.refreshAllData(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Sleek Date Filter Card
            _buildDateFilterCard(dateFormat),
            const SizedBox(height: 10),

            // 2. Source Segmented Switch (All / Bisma Mall / Outside)
            _buildSourceSegmentedBar(),
            const SizedBox(height: 12),

            // 3. Card 1: Booked in this period (نئی بکنگ)
            _buildBookedCard(report),
            const SizedBox(height: 12),

            // 4. Card 2: Expected Deliveries in this period (واپسی اور ڈلیوری)
            _buildExpectedCard(report),
            const SizedBox(height: 14),

            // 5. Card 3: Late Deliveries & Overdue Audit (تاخیر کا جائزہ)
            _buildLateDeliveriesSection(report),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 42,
            child: ElevatedButton.icon(
              onPressed: _isPrinting ? null : () => _printReport(report),
              icon: _isPrinting
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.print, size: 18),
              label: Text(
                _isPrinting ? 'Printing...' : 'Print Report (تھرمل رپورٹ پرنٹ کریں)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ==================== 1. DATE FILTER ====================
  Widget _buildDateFilterCard(DateFormat dateFormat) {
    final presets = ['Today', 'Yesterday', 'This Week', 'This Month', 'Custom'];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calendar_month, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${dateFormat.format(_startDate)} - ${dateFormat.format(_endDate)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: _pickCustomDateRange,
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Text('Change', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 11)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: presets.map((p) {
                final isSelected = _selectedPreset == p;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      if (p == 'Custom') {
                        _pickCustomDateRange();
                      } else {
                        _applyPreset(p);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.primary : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.border,
                        ),
                      ),
                      child: Text(
                        p,
                        style: TextStyle(
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== 2. SOURCE FILTER ====================
  Widget _buildSourceSegmentedBar() {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFE2E8F0),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          _buildSegmentItem('all', 'All (سب)'),
          _buildSegmentItem('mall', '🏢 Mall (مال)'),
          _buildSegmentItem('outside', '🌐 Outside (باہر)'),
        ],
      ),
    );
  }

  Widget _buildSegmentItem(String value, String label) {
    final isSelected = _sourceFilter == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _sourceFilter = value),
        borderRadius: BorderRadius.circular(6),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: isSelected
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 3, offset: const Offset(0, 1))]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ==================== 3. BOOKED IN RANGE CARD ====================
  Widget _buildBookedCard(ReportData report) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: English + Urdu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.inventory_2_outlined, color: AppColors.primary, size: 17),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Suits Booked (نئی بکنگ)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${report.bookedOrders.length} Orders',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Total Number Hero
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${report.totalBookedSuits}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary),
              ),
              const SizedBox(width: 6),
              const Text('Suits Booked', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              const Spacer(),
              if (report.urgentBookedSuits > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.orange.shade300, width: 0.8),
                  ),
                  child: Text(
                    '⚡ ${report.urgentBookedSuits} Urgent',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange.shade900),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Mall vs Outside Pills Row
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200, width: 0.6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.storefront, size: 14, color: Colors.blue),
                      const SizedBox(width: 4),
                      const Text('Mall: ', style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
                      Text(
                        '${report.mallBookedSuits} suits',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.blue.shade900),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.shade200, width: 0.6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.public, size: 14, color: Color(0xFFD97706)),
                      const SizedBox(width: 4),
                      const Text('Outside: ', style: TextStyle(fontSize: 11, color: Colors.blueGrey)),
                      Text(
                        '${report.outsideBookedSuits} suits',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.amber.shade900),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Compact Financial Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSimpleFinance('Total', 'Rs. ${report.totalBookedAmount.toStringAsFixed(0)}', AppColors.primary),
                const Text('•', style: TextStyle(color: Colors.grey)),
                _buildSimpleFinance('Advance', 'Rs. ${report.advanceCollected.toStringAsFixed(0)}', Colors.teal.shade800),
                const Text('•', style: TextStyle(color: Colors.grey)),
                _buildSimpleFinance('Balance', 'Rs. ${report.balancePending.toStringAsFixed(0)}', AppColors.statusOverdue),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSimpleFinance(String label, String value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$label: ', style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
        Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  // ==================== 4. EXPECTED DELIVERIES CARD ====================
  Widget _buildExpectedCard(ReportData report) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: English + Urdu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.local_shipping_outlined, color: AppColors.primary, size: 17),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Deliveries Due (ڈلیوری و واپسی)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${report.expectedOrders.length} Orders Due',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Total Promised Hero + Mall/Outside subtitle
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${report.totalExpectedSuits}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.primary),
              ),
              const SizedBox(width: 6),
              const Text('Suits Promised', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
              const Spacer(),
              Text(
                '🏢 ${report.mallExpectedSuits} Mall  •  🌐 ${report.outsideExpectedSuits} Out',
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 3-Way Clean Status Metrics (Delivered, Overdue, Pending)
          Row(
            children: [
              // Delivered
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.teal.shade200, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      const Text('Delivered (ہو گئے)', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Colors.teal)),
                      const SizedBox(height: 2),
                      Text(
                        '${report.deliveredSuits}',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.teal.shade900),
                      ),
                      Text('${report.deliveredOrders.length} slips', style: TextStyle(fontSize: 9, color: Colors.teal.shade700)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Overdue
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: report.overdueSuits > 0 ? AppColors.statusOverdue.withValues(alpha: 0.10) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: report.overdueSuits > 0 ? AppColors.statusOverdue.withValues(alpha: 0.4) : AppColors.border,
                      width: 0.8,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Overdue (تاخیر)',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.bold,
                          color: report.overdueSuits > 0 ? AppColors.statusOverdue : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${report.overdueSuits}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: report.overdueSuits > 0 ? AppColors.statusOverdue : AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${report.overdueOrders.length} slips',
                        style: TextStyle(fontSize: 9, color: report.overdueSuits > 0 ? AppColors.statusOverdue : AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Remaining
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.amber.shade200, width: 0.8),
                  ),
                  child: Column(
                    children: [
                      const Text('Remaining (باقی)', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: Color(0xFFB45309))),
                      const SizedBox(height: 2),
                      Text(
                        '${report.remainingSuits}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFFB45309)),
                      ),
                      const Text('in progress', style: TextStyle(fontSize: 9, color: Color(0xFF92400E))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==================== 5. LATE DELIVERIES & OVERDUE AUDIT ====================
  Widget _buildLateDeliveriesSection(ReportData report) {
    final items = report.lateOrOverdueItems;
    final shortDate = DateFormat('d MMM');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      items.isEmpty ? Icons.check_circle : Icons.warning_amber_rounded,
                      color: items.isEmpty ? Colors.green : AppColors.statusOverdue,
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Late & Overdue Audit (تاخیر کا ریکارڈ)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                          color: items.isEmpty ? Colors.green.shade800 : AppColors.statusOverdue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: items.isEmpty ? Colors.green.shade50 : AppColors.statusOverdue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${items.length} Order${items.length == 1 ? '' : 's'}',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: items.isEmpty ? Colors.green.shade800 : AppColors.statusOverdue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          if (items.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, color: Colors.green.shade600, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'No overdue or late orders in this period! (کوئی تاخیر نہیں)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.green),
                  ),
                ],
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 8, color: Color(0xFFF1F5F9)),
              itemBuilder: (context, index) {
                final item = items[index];
                final isDelivered = item.isDelivered;
                final deliveredStatusText = isDelivered
                    ? (item.actualDeliveredDate != null
                        ? '${DateFormat('d MMM').format(item.actualDeliveredDate!)} (+${item.daysLate}d late)'
                        : 'Delivered (+${item.daysLate}d late)')
                    : 'Overdue (+${item.daysLate}d)';

                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: item.order.id!)),
                    );
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: isDelivered ? const Color(0xFFFFFBEB) : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: isDelivered ? Colors.amber.shade200 : Colors.red.shade200,
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Row 1: Slip Pill + Customer Name + Source Badge
                        Row(
                          children: [
                            // Slip Number Pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: isDelivered ? Colors.amber.shade400 : Colors.red.shade400,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                item.order.slipNumber.replaceAll('BT-', ''),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDelivered ? Colors.amber.shade900 : Colors.red.shade900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Customer Name
                            Expanded(
                              child: Text(
                                item.order.customerName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Suits & Source Pill
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: item.order.orderSource == 'outside' ? Colors.amber.shade100 : Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                '${item.order.suitQuantity}x • ${item.order.orderSource == "outside" ? "Out" : "Mall"}',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.bold,
                                  color: item.order.orderSource == 'outside' ? Colors.amber.shade900 : Colors.blue.shade900,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),

                        // Row 2: Dates (Booked & Due) + Status Badge (Delivered or Overdue)
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Booked: ${shortDate.format(item.bookingDate)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text('•', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Due: ${shortDate.format(item.expectedDeliveryDate)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                        color: isDelivered ? Colors.amber.shade900 : AppColors.statusOverdue,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Status Badge
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: isDelivered ? Colors.amber.shade100 : Colors.red.shade100,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: isDelivered ? Colors.amber.shade300 : Colors.red.shade300,
                                  width: 0.6,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isDelivered ? Icons.check_circle_outline : Icons.warning_amber_rounded,
                                    size: 10,
                                    color: isDelivered ? Colors.amber.shade900 : Colors.red.shade900,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    deliveredStatusText,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: isDelivered ? Colors.amber.shade900 : Colors.red.shade900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
