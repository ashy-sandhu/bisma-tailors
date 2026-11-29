import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../models/order_model.dart';
import '../../models/measurement_model.dart';
import '../../providers/order_provider.dart';
import '../../providers/settings_provider.dart';
import '../../core/printing/thermal_printer_service.dart';
import '../../core/printing/pdf_bill_service.dart';
import '../../core/api/auth_service.dart';
import '../../core/api/api_client.dart';
import 'new_order_wizard_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderModel? _order;
  bool _isLoading = true;
  bool _isUpdatingStatus = false;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    final order = await context.read<OrderProvider>().getOrderDetails(widget.orderId);
    if (mounted) {
      setState(() {
        _order = order;
        _isLoading = false;
      });
    }
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchWhatsApp(String phone, String text) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final formattedPhone = cleanPhone.startsWith('0') ? '92${cleanPhone.substring(1)}' : cleanPhone;
    final uri = Uri.parse('https://wa.me/$formattedPhone?text=${Uri.encodeComponent(text)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _sendReadyWhatsAppAlert() {
    if (_order == null) return;
    final text = 'Assalam-o-Alaikum ${_order!.customerName},\n'
        'Your suit (Slip #${_order!.slipNumber}) is stitched and ready for pickup at Bisma Tailors!\n'
        '${_order!.isFullyPaid ? "Payment: Fully Paid" : "Remaining Balance: Rs. ${_order!.balanceAmount.toStringAsFixed(0)}"}\n'
        'Thank you for visiting Bisma Shopping Mall.';
    _launchWhatsApp(_order!.customerPhone, text);
  }

  void _showStatusBottomSheet() {
    if (_order == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Update Suit Status',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Slip #${_order!.slipNumber} • ${_order!.customerName}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 10),
            ...OrderStatus.all.map((status) {
              final isCurrent = _order!.status == status;
              final icon = _getStatusIcon(status);
              final color = _getStatusTextColor(status);
              final subtitle = _getStatusDescription(status);

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    if (isCurrent) return;
                    if (status == OrderStatus.delivered && !_order!.isFullyPaid) {
                      _confirmDeliveryAndSettlement(status);
                    } else {
                      _applyStatusUpdate(status);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isCurrent ? color.withValues(alpha: 0.08) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isCurrent ? color : AppColors.border.withValues(alpha: 0.6),
                        width: isCurrent ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(icon, color: color, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                status,
                                style: TextStyle(
                                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w600,
                                  fontSize: 14.5,
                                  color: isCurrent ? color : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                        if (isCurrent)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.check, color: Colors.white, size: 14),
                          )
                        else
                          const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _getStatusDescription(String status) {
    switch (status) {
      case OrderStatus.received:
        return 'Order booked and queued for cutting';
      case OrderStatus.cutting:
        return 'Fabric is cut and queued for tailor';
      case OrderStatus.stitching:
        return 'Garment is currently being stitched';
      case OrderStatus.ready:
        return 'Suit stitched, pressed & ready for pickup';
      case OrderStatus.delivered:
        return 'Handed over to customer (Archived)';
      default:
        return 'Current tailoring workflow stage';
    }
  }

  Future<void> _applyStatusUpdate(String status) async {
    if (_order == null || _order!.id == null) return;

    // 1. Immediate optimistic UI update
    setState(() {
      _isUpdatingStatus = true;
      _order = _order!.copyWith(
        status: status,
        deliveredAt: status == OrderStatus.delivered ? DateTime.now() : _order!.deliveredAt,
        balanceAmount: status == OrderStatus.delivered ? 0.0 : _order!.balanceAmount,
      );
    });

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(_getStatusIcon(status), color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('Suit status updated to "$status"')),
          ],
        ),
        backgroundColor: _getStatusTextColor(status),
        duration: const Duration(seconds: 3),
      ),
    );

    // 2. Persist to DB and sync with backend
    try {
      await context.read<OrderProvider>().updateStatus(_order!.id!, status);
    } catch (e) {
      debugPrint('Error updating status: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isUpdatingStatus = false;
        });
        _loadOrder();
      }
    }
  }

  void _confirmDeliveryAndSettlement(String status) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hand Over & Collect Balance'),
        content: Text(
          'Customer balance of Rs. ${_order!.balanceAmount.toStringAsFixed(0)} will be marked as settled and order will be archived as Delivered.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _applyStatusUpdate(status);
            },
            child: const Text('Confirm & Mark Delivered'),
          ),
        ],
      ),
    );
  }

  void _sendPdfBillWhatsApp() async {
    if (_order == null) return;
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Generating official PDF bill for WhatsApp...')),
      );
      await PdfBillService.instance.sendPdfBillViaWhatsApp(_order!);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not share PDF: $e'), backgroundColor: AppColors.statusOverdue),
        );
      }
    }
  }

  void _printReceipt(bool isClothTag) async {
    if (_order == null) return;
    final settings = context.read<SettingsProvider>();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Sending ${isClothTag ? "Cloth Tag" : "Customer Receipt"} to printer (${settings.printerIp})...')),
    );

    bool success = false;
    if (isClothTag && _order!.measurementSnapshot != null) {
      success = await ThermalPrinterService.instance.printClothPinTag(
        order: _order!,
        measurement: _order!.measurementSnapshot!,
        printerIp: settings.printerIp,
        printerPort: settings.printerPort,
      );
    } else {
      success = await ThermalPrinterService.instance.printCustomerReceipt(
        order: _order!,
        printerIp: settings.printerIp,
        printerPort: settings.printerPort,
        shopPhone: settings.shopPhone,
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? '${isClothTag ? "Cloth Tag" : "Customer Receipt"} printed successfully!' : 'Could not reach printer at ${settings.printerIp}:${settings.printerPort}'),
          backgroundColor: success ? Colors.teal : AppColors.statusOverdue,
        ),
      );
    }
  }

  void _showPrintMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Thermal Print Options (پرنٹ سلپ)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.primary),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.receipt_long, color: AppColors.primary),
                ),
                title: const Text('Customer Receipt Slip (گاہک رسید)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Full customer receipt with measurements & financial details', style: TextStyle(fontSize: 11)),
                onTap: () {
                  Navigator.pop(ctx);
                  _printReceipt(false);
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.tag, color: AppColors.goldDark),
                ),
                title: const Text('Tailor Cloth Pin Tag (ٹیگ سلپ)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: const Text('Compact cloth tag with measurements for stitching tailor', style: TextStyle(fontSize: 11)),
                onTap: () {
                  Navigator.pop(ctx);
                  _printReceipt(true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editOrder() async {
    if (_order == null) return;
    final res = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderWizardScreen(existingOrder: _order),
      ),
    );
    if (res == true && mounted) {
      _loadOrder();
    }
  }

  void _confirmDeleteOrder() {
    if (_order == null) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.statusOverdue),
            SizedBox(width: 8),
            Text('Delete Order Slip?'),
          ],
        ),
        content: Text(
          'Are you sure you want to delete Slip #${_order!.slipNumber} for customer "${_order!.customerName}"?\n\n'
          'This will permanently remove this order, measurements, styling, and payments from all devices.\n\n'
          'This action cannot be undone.',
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
              final orderId = _order!.id;
              final slip = _order!.slipNumber;
              if (orderId != null) {
                await context.read<OrderProvider>().deleteOrder(orderId);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Order #$slip deleted successfully.'),
                      backgroundColor: AppColors.statusOverdue,
                    ),
                  );
                  Navigator.pop(context);
                }
              }
            },
            child: const Text('Yes, Delete Order', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoWidget(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) {
    String resolvedPath = path;
    if (resolvedPath.contains('localhost') || resolvedPath.contains('127.0.0.1')) {
      final serverBase = ApiClient.instance.baseUrl.replaceAll('/api/v1', '');
      resolvedPath = resolvedPath.replaceAll(RegExp(r'https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?'), serverBase);
    }

    final isNetwork = resolvedPath.startsWith('http://') || resolvedPath.startsWith('https://');

    if (isNetwork) {
      return Image.network(
        resolvedPath,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        },
        errorBuilder: (ctx, err, stack) => _buildPhotoPlaceholder(width, height),
      );
    }

    final localFile = File(path);
    if (localFile.existsSync()) {
      return Image.file(localFile, width: width, height: height, fit: fit);
    }

    if (path.isNotEmpty) {
      final baseUrl = ApiClient.instance.baseUrl.replaceAll('/api/v1', '');
      final cleanPath = path.startsWith('/') ? path.substring(1) : path;
      final fullUrl = cleanPath.startsWith('storage/') ? '$baseUrl/$cleanPath' : '$baseUrl/storage/$cleanPath';
      return Image.network(
        fullUrl,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: Colors.grey.shade200,
            child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        },
        errorBuilder: (ctx, err, stack) => _buildPhotoPlaceholder(width, height),
      );
    }

    return _buildPhotoPlaceholder(width, height);
  }

  Widget _buildPhotoPlaceholder(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade100,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.photo_outlined, color: Colors.grey, size: 28),
          SizedBox(height: 2),
          Text('Sample', style: TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }

    if (_order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Suit Ticket')),
        body: const Center(child: Text('Order not found.')),
      );
    }

    final order = _order!;
    final user = AuthService.instance.currentUser;
    final canEdit = user?.canEditOrder ?? false;
    final canDelete = user?.canDeleteOrder ?? false;

    return Scaffold(
      appBar: AppBar(
        title: Text('Ticket: ${order.slipNumber}'),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Order (Super User)',
              onPressed: _editOrder,
            ),
          if (canDelete)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: 'Delete Order (Super User)',
              onPressed: _confirmDeleteOrder,
            ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Send WhatsApp PDF Bill',
            onPressed: _sendPdfBillWhatsApp,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Send WhatsApp Ready Alert',
            onPressed: _sendReadyWhatsAppAlert,
          ),
        ],
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Countdown Banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _getStatusBgColor(order.status),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _getStatusBorderColor(order.status)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(_getStatusIcon(order.status), color: _getStatusTextColor(order.status), size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  order.status,
                                  style: TextStyle(
                                    color: _getStatusTextColor(order.status),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: order.orderSource == 'outside' ? Colors.amber.shade100 : Colors.blue.shade100,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                order.orderSource == 'outside' ? '🌐 OUTSIDE' : '🏢 BISMA MALL',
                                style: TextStyle(
                                  color: order.orderSource == 'outside' ? Colors.amber.shade900 : Colors.blue.shade900,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            if (order.isUrgent)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade800,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '🔥 URGENT',
                                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 2,
                          children: [
                            Text(
                              'Booked: ${DateFormat('d MMM yyyy').format(order.bookingDate)}',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                            ),
                            Text(
                              '• Due: ${DateFormat('d MMM yyyy').format(order.deliveryDate)}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: order.isOverdue
                                    ? AppColors.statusOverdue
                                    : (order.isDueToday ? AppColors.goldDark : AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _isUpdatingStatus ? null : _showStatusBottomSheet,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(80, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: _isUpdatingStatus
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Change Status'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Customer Contact Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(Icons.person, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.customerName,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          Text(
                            order.customerPhone,
                            style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.phone, color: AppColors.secondary),
                      tooltip: 'Call Customer',
                      onPressed: () => _launchCall(order.customerPhone),
                    ),
                    IconButton(
                      icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
                      tooltip: 'WhatsApp',
                      onPressed: () => _launchWhatsApp(order.customerPhone, 'Assalam-o-Alaikum ${order.customerName}, regarding your suit slip #${order.slipNumber}...'),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Fabric Photo Gallery (Sample Reference)
            if (order.photos.isNotEmpty) ...[
              const Text(
                'Fabric Sample Photos',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: order.photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final photo = order.photos[i];
                    return InkWell(
                      onTap: () {
                        // Fullscreen Preview
                        showDialog(
                          context: context,
                          builder: (ctx) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.all(16),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: _buildPhotoWidget(photo.photoPath, fit: BoxFit.contain),
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: _buildPhotoWidget(
                          photo.photoPath,
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Measurements Card
            if (order.measurementSnapshot != null) ...[
              const Text(
                'Suit Measurements (Inches)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: _buildMeasurementGrid(order.measurementSnapshot!),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Suit Styles & Specifications Card
            const Text(
              'Styling & Tailoring Details',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _buildDetailRow('Suit Quantity', '${order.suitQuantity} Suit(s)'),
                    _buildDetailRow('Order Source', order.orderSource == 'outside' ? '🌐 Outside (باہر کا گاہک)' : '🏢 Bisma Mall (اندرون مال)'),
                    _buildDetailRow('Suit Type', order.suitType),
                    _buildDetailRow('Collar / Gala', order.collarStyle),
                    _buildDetailRow('Cuffs', order.cuffStyle),
                    _buildDetailRow('Pockets', order.pocketStyle),
                    _buildDetailRow('Ghera', order.damanStyle),
                    _buildDetailRow('Stitch Type', order.stitchType),
                    if (order.specialInstructions != null && order.specialInstructions!.isNotEmpty)
                      _buildDetailRow('Instructions', order.specialInstructions!),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Financial & Balance Card
            const Text(
              'Payment & Remaining Balance',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primary),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _buildDetailRow('Base Stitching (${order.suitQuantity}x)', 'Rs. ${order.baseAmount.toStringAsFixed(0)}'),
                    if (order.extras.isNotEmpty) ...[
                      const Divider(height: 14),
                      for (final extra in order.extras)
                        _buildDetailRow(' + ${extra.itemName}', 'Rs. ${extra.price.toStringAsFixed(0)}'),
                    ] else if (order.extraAmount > 0) ...[
                      const Divider(height: 14),
                      _buildDetailRow('Special Add-ons Total', 'Rs. ${order.extraAmount.toStringAsFixed(0)}'),
                    ],
                    const Divider(height: 14),
                    _buildDetailRow('Grand Total', 'Rs. ${order.totalAmount.toStringAsFixed(0)}', isBold: true),
                    _buildDetailRow('Advance Received', 'Rs. ${order.advancePaid.toStringAsFixed(0)}'),
                    const Divider(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Remaining Balance Due:',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                          ),
                        ),
                        Text(
                          order.isFullyPaid ? 'FULLY PAID' : 'Rs. ${order.balanceAmount.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: order.isFullyPaid ? AppColors.secondary : AppColors.statusOverdue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showPrintMenu,
                    icon: const Icon(Icons.print, size: 16),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('Print Slip ▾', maxLines: 1),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _sendPdfBillWhatsApp,
                    icon: const Icon(Icons.picture_as_pdf, size: 16, color: Colors.white),
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('WhatsApp Bill', maxLines: 1, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sendReadyWhatsAppAlert,
                  icon: const Icon(Icons.chat, color: Colors.white),
                  tooltip: '1-Tap WhatsApp Ready Alert',
                  style: IconButton.styleFrom(backgroundColor: const Color(0xFF25D366)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeasurementGrid(MeasurementModel m) {
    return Column(
      children: [
        _buildMeasRow('1. Length', m.lambaai, '8. Shalwar L', m.shalwarLength),
        _buildMeasRow('2. Bazu', m.baazu, '9. Shalwar W', m.shalwarWidth),
        _buildMeasRow('3. Tera', m.tera, '10. Paoncha', m.paoncha),
        _buildMeasRow('4. Gala / Collar', m.collarSize, '11. Cuff Width', m.cuffWidth),
        _buildMeasRow('5. Chati', m.chaati, '12. Cuff Length', m.cuffLength),
        _buildMeasRow('6. Kamar', m.kamar, '13. Asan', m.asan),
        _buildMeasStringRow('7. Ghera', m.ghaer != null ? m.ghaer!.toStringAsFixed(1) : "-", '14. Ban Patti / Extra', m.banPatti ?? m.extraMeasurement ?? "-"),
      ],
    );
  }

  Widget _buildMeasStringRow(String label1, String val1, String label2, String val2) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text('$label1: $val1', style: const TextStyle(fontSize: 13))),
          Expanded(child: Text('$label2: $val2', style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildMeasRow(String label1, double? val1, String label2, double? val2) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text('$label1: ${val1 != null ? val1.toStringAsFixed(1) : "-"}', style: const TextStyle(fontSize: 13))),
          Expanded(child: Text('$label2: ${val2 != null ? val2.toStringAsFixed(1) : "-"}', style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusBgColor(String status) {
    switch (status) {
      case OrderStatus.ready:
        return AppColors.statusReady.withValues(alpha: 0.1);
      case OrderStatus.stitching:
        return AppColors.gold.withValues(alpha: 0.15);
      case OrderStatus.cutting:
        return AppColors.statusCutting.withValues(alpha: 0.1);
      case OrderStatus.delivered:
        return AppColors.secondary.withValues(alpha: 0.1);
      default:
        return AppColors.statusReceived.withValues(alpha: 0.1);
    }
  }

  Color _getStatusBorderColor(String status) {
    switch (status) {
      case OrderStatus.ready:
        return AppColors.statusReady;
      case OrderStatus.stitching:
        return AppColors.gold;
      case OrderStatus.cutting:
        return AppColors.statusCutting;
      case OrderStatus.delivered:
        return AppColors.secondary;
      default:
        return AppColors.statusReceived;
    }
  }

  Color _getStatusTextColor(String status) {
    switch (status) {
      case OrderStatus.ready:
        return AppColors.statusReady;
      case OrderStatus.stitching:
        return AppColors.goldDark;
      case OrderStatus.cutting:
        return AppColors.statusCutting;
      case OrderStatus.delivered:
        return AppColors.secondary;
      default:
        return AppColors.statusReceived;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case OrderStatus.ready:
        return Icons.check_circle_outline;
      case OrderStatus.stitching:
        return Icons.cut;
      case OrderStatus.cutting:
        return Icons.content_cut;
      case OrderStatus.delivered:
        return Icons.done_all;
      default:
        return Icons.receipt_long;
    }
  }
}

