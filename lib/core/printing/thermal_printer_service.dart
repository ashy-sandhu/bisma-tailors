import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import '../../models/order_model.dart';
import '../../models/measurement_model.dart';
import '../../models/report_model.dart';

class ThermalPrinterService {
  ThermalPrinterService._();
  static final ThermalPrinterService instance = ThermalPrinterService._();

  /// Cleans non-ASCII characters to prevent esc_pos_utils Latin-1 encoding crashes
  String _safeText(String? input, {String fallback = ''}) {
    if (input == null || input.trim().isEmpty) return fallback;
    final buffer = StringBuffer();
    for (int i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 32 && code <= 126) {
        buffer.writeCharCode(code);
      } else if (code == 10 || code == 13 || code == 9) {
        buffer.writeCharCode(code);
      } else {
        buffer.write(' ');
      }
    }
    final cleaned = buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.isEmpty ? fallback : cleaned;
  }

  /// Tests direct TCP socket connection to the network printer
  Future<bool> testConnection(String ip, int port) async {
    final cleanIp = ip.trim();
    if (cleanIp.isEmpty) return false;
    try {
      final socket = await Socket.connect(
        cleanIp,
        port,
        timeout: const Duration(seconds: 2),
      );
      socket.destroy();
      return true;
    } catch (e) {
      debugPrint('Thermal printer test connection failed: $e');
      return false;
    }
  }

  /// Prints the full customer receipt slip over network Wi-Fi/LAN
  Future<bool> printCustomerReceipt({
    required OrderModel order,
    required String printerIp,
    int printerPort = 9100,
    PaperSize paperSize = PaperSize.mm80,
    String? shopPhone,
  }) async {
    try {
      if (printerIp.trim().isEmpty) {
        debugPrint('ThermalPrinterService: printerIp is empty.');
        return false;
      }

      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> bytes = [];

      final dateFormat = DateFormat('dd MMM yyyy');

      // Header
      bytes += generator.text(
        'BISMA TAILORS',
        styles: const PosStyles(
          align: PosAlign.center,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
          bold: true,
        ),
      );
      bytes += generator.text(
        'Bisma Shopping Mall',
        styles: const PosStyles(align: PosAlign.center, bold: false),
      );
      bytes += generator.text(
        'Phone: ${shopPhone ?? '0306-4571000'}',
        styles: const PosStyles(align: PosAlign.center, bold: false),
      );
      bytes += generator.hr();

      // Urgent Order Banner
      if (order.isUrgent) {
        bytes += generator.text(
          '*** URGENT SUIT ***',
          styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2, width: PosTextSize.size2),
        );
        bytes += generator.hr();
      }

      // Slip & Customer Info
      bytes += generator.row([
        PosColumn(text: 'Slip No:', width: 4, styles: const PosStyles(bold: true)),
        PosColumn(text: _safeText(order.slipNumber, fallback: '-'), width: 8, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Customer:', width: 4),
        PosColumn(text: _safeText(order.customerName, fallback: 'Customer'), width: 8, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Phone:', width: 4),
        PosColumn(text: _safeText(order.customerPhone, fallback: '-'), width: 8, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Booked On:', width: 4),
        PosColumn(text: dateFormat.format(order.bookingDate), width: 8, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Delivery Due:', width: 5, styles: const PosStyles(bold: true)),
        PosColumn(text: dateFormat.format(order.deliveryDate), width: 7, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Source:', width: 4),
        PosColumn(text: order.orderSource == 'outside' ? 'OUTSIDE' : 'BISMA MALL', width: 8, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.hr();

      // Suit Details
      bytes += generator.row([
        PosColumn(text: '${order.suitQuantity}x ${_safeText(order.suitType, fallback: "Suit")}', width: 8, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Rs. ${order.baseAmount.toStringAsFixed(0)}', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.text('Collar: ${_safeText(order.collarStyle)} | Cuffs: ${_safeText(order.cuffStyle)}');
      bytes += generator.text('Pockets: ${_safeText(order.pocketStyle)}');
      bytes += generator.text('Stitch: ${_safeText(order.stitchType)} | Ghera: ${_safeText(order.damanStyle)}');
      if (order.specialInstructions != null && order.specialInstructions!.isNotEmpty) {
        final notes = _safeText(order.specialInstructions);
        if (notes.isNotEmpty) {
          bytes += generator.text('Notes: $notes');
        }
      }

      // Measurements on Customer Bill
      if (order.measurementSnapshot != null) {
        bytes += generator.hr(ch: '-');
        bytes += generator.text(
          'MEASUREMENTS (INCHES)',
          styles: const PosStyles(bold: true, align: PosAlign.center),
        );

        void addMeasRow(String label1, dynamic val1, String label2, dynamic val2) {
          final s1 = val1 != null ? (val1 is double ? val1.toStringAsFixed(1) : val1.toString()) : "-";
          final s2 = val2 != null ? (val2 is double ? val2.toStringAsFixed(1) : val2.toString()) : "-";
          bytes += generator.row([
            PosColumn(text: '$label1: $s1', width: 6),
            PosColumn(text: '$label2: $s2', width: 6),
          ]);
        }

        final m = order.measurementSnapshot!;
        addMeasRow('1.Length', m.lambaai, '8.ShalwarL', m.shalwarLength);
        addMeasRow('2.Bazu', m.baazu, '9.ShalwarW', m.shalwarWidth);
        addMeasRow('3.Tera', m.tera, '10.Paoncha', m.paoncha);
        addMeasRow('4.Gala', m.collarSize, '11.Cuff W', m.cuffWidth);
        addMeasRow('5.Chati', m.chaati, '12.Cuff L', m.cuffLength);
        addMeasRow('6.Kamar', m.kamar, '13.Asan', m.asan);
        addMeasRow('7.Ghera', m.ghaer, '14.Extra', m.banPatti ?? m.extraMeasurement);
      }

      // Itemized Extras
      if (order.extras.isNotEmpty) {
        bytes += generator.hr(ch: '-');
        bytes += generator.text('Special Add-ons & Extras:', styles: const PosStyles(bold: true));
        for (final extra in order.extras) {
          bytes += generator.row([
            PosColumn(text: ' + ${_safeText(extra.itemName)}', width: 8),
            PosColumn(text: 'Rs. ${extra.price.toStringAsFixed(0)}', width: 4, styles: const PosStyles(align: PosAlign.right)),
          ]);
        }
      } else if (order.extraAmount > 0) {
        bytes += generator.hr(ch: '-');
        bytes += generator.row([
          PosColumn(text: 'Special Add-ons / Extras:', width: 8, styles: const PosStyles(bold: true)),
          PosColumn(text: 'Rs. ${order.extraAmount.toStringAsFixed(0)}', width: 4, styles: const PosStyles(align: PosAlign.right)),
        ]);
      }

      bytes += generator.hr();

      // Financial Summary
      if (order.extraAmount > 0 || order.extras.isNotEmpty) {
        final extrasSum = order.extraAmount > 0 ? order.extraAmount : order.extras.fold<double>(0.0, (s, e) => s + e.price);
        bytes += generator.row([
          PosColumn(text: 'Base Stitching:', width: 7),
          PosColumn(text: 'Rs. ${order.baseAmount.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
        ]);
        bytes += generator.row([
          PosColumn(text: 'Add-ons Total:', width: 7),
          PosColumn(text: 'Rs. ${extrasSum.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
        ]);
      }
      bytes += generator.row([
        PosColumn(text: 'Total Amount:', width: 7, styles: const PosStyles(bold: true)),
        PosColumn(text: 'Rs. ${order.totalAmount.toStringAsFixed(0)}', width: 5, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Advance Paid:', width: 7),
        PosColumn(text: 'Rs. ${order.advancePaid.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(
          text: order.isFullyPaid ? 'PAYMENT STATUS:' : 'BALANCE DUE:',
          width: 7,
          styles: const PosStyles(bold: true, height: PosTextSize.size1),
        ),
        PosColumn(
          text: order.isFullyPaid ? 'FULLY PAID' : 'Rs. ${order.balanceAmount.toStringAsFixed(0)}',
          width: 5,
          styles: const PosStyles(bold: true, align: PosAlign.right, height: PosTextSize.size1),
        ),
      ]);

      bytes += generator.hr();
      bytes += generator.text(
        'Please bring this slip when collecting suits.',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      bytes += generator.text(
        'Thank you for trusting Bisma Tailors!',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.feed(2);
      bytes += generator.cut();

      // Send to network socket
      final socket = await Socket.connect(printerIp, printerPort, timeout: const Duration(seconds: 4));
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return true;
    } catch (e, stack) {
      debugPrint('ThermalPrinterService printCustomerReceipt error: $e\n$stack');
      return false;
    }
  }

  /// Prints small Cloth Tag slip to pin directly to the fabric roll for Karigars
  Future<bool> printClothPinTag({
    required OrderModel order,
    required MeasurementModel measurement,
    required String printerIp,
    int printerPort = 9100,
    PaperSize paperSize = PaperSize.mm80,
  }) async {
    try {
      if (printerIp.trim().isEmpty) {
        debugPrint('ThermalPrinterService: printerIp is empty.');
        return false;
      }

      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> bytes = [];

      final dateFormat = DateFormat('dd MMM yyyy');

      bytes += generator.text(
        'BISMA TAILORS - CLOTH TAG',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      );
      if (order.isUrgent) {
        bytes += generator.text(
          '*** URGENT SUIT ***',
          styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2, width: PosTextSize.size2),
        );
      }
      bytes += generator.row([
        PosColumn(text: 'SLIP: ${_safeText(order.slipNumber, fallback: "-")}', width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size2)),
        PosColumn(text: '${order.suitQuantity} SUIT(S)', width: 6, styles: const PosStyles(bold: true, align: PosAlign.right, height: PosTextSize.size2)),
      ]);
      bytes += generator.text('Customer: ${_safeText(order.customerName, fallback: "Customer")} (${_safeText(order.customerPhone, fallback: "-")})', styles: const PosStyles(bold: true));
      bytes += generator.row([
        PosColumn(text: 'DUE: ${dateFormat.format(order.deliveryDate)}', width: 7, styles: const PosStyles(bold: true)),
        PosColumn(text: order.orderSource == 'outside' ? '[OUTSIDE]' : '[MALL]', width: 5, styles: const PosStyles(bold: true, align: PosAlign.right)),
      ]);
      bytes += generator.hr();

      bytes += generator.text('MEASUREMENTS (INCHES):', styles: const PosStyles(bold: true, align: PosAlign.center));
      
      void addMeasRow(String label1, dynamic val1, String label2, dynamic val2) {
        final s1 = val1 != null ? (val1 is double ? val1.toStringAsFixed(1) : val1.toString()) : "-";
        final s2 = val2 != null ? (val2 is double ? val2.toStringAsFixed(1) : val2.toString()) : "-";
        bytes += generator.row([
          PosColumn(text: '$label1: $s1', width: 6),
          PosColumn(text: '$label2: $s2', width: 6),
        ]);
      }

      addMeasRow('1.Length', measurement.lambaai, '8.ShalwarL', measurement.shalwarLength);
      addMeasRow('2.Bazu', measurement.baazu, '9.ShalwarW', measurement.shalwarWidth);
      addMeasRow('3.Tera', measurement.tera, '10.Paoncha', measurement.paoncha);
      addMeasRow('4.Gala', measurement.collarSize, '11.Cuff W', measurement.cuffWidth);
      addMeasRow('5.Chati', measurement.chaati, '12.Cuff L', measurement.cuffLength);
      addMeasRow('6.Kamar', measurement.kamar, '13.Asan', measurement.asan);
      addMeasRow('7.Ghera', measurement.ghaer, '14.Extra', measurement.banPatti ?? measurement.extraMeasurement);

      bytes += generator.hr(ch: '-');
      bytes += generator.text('STYLING:');
      bytes += generator.text('Collar: ${_safeText(order.collarStyle)} | Cuffs: ${_safeText(order.cuffStyle)}');
      bytes += generator.text('Pockets: ${_safeText(order.pocketStyle)}');
      bytes += generator.text('Stitch: ${_safeText(order.stitchType)} | Ghera: ${_safeText(order.damanStyle)}');

      if (order.specialInstructions != null && order.specialInstructions!.isNotEmpty) {
        final notes = _safeText(order.specialInstructions);
        if (notes.isNotEmpty) {
          bytes += generator.text('Notes: $notes', styles: const PosStyles(bold: true));
        }
      }

      if (order.extras.isNotEmpty) {
        bytes += generator.hr(ch: '-');
        bytes += generator.text('ADD-ONS & EXTRAS:', styles: const PosStyles(bold: true));
        for (final extra in order.extras) {
          bytes += generator.text(' - ${_safeText(extra.itemName)}');
        }
      }

      bytes += generator.feed(2);
      bytes += generator.cut();

      final socket = await Socket.connect(printerIp, printerPort, timeout: const Duration(seconds: 4));
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return true;
    } catch (e, stack) {
      debugPrint('ThermalPrinterService printClothPinTag error: $e\n$stack');
      return false;
    }
  }

  /// Prints the complete operational report (Bookings, Expected Deliveries, Overdue audit)
  Future<bool> printOperationalReport({
    required ReportData report,
    required String printerIp,
    int printerPort = 9100,
    PaperSize paperSize = PaperSize.mm80,
    String? shopPhone,
  }) async {
    try {
      if (printerIp.trim().isEmpty) {
        debugPrint('ThermalPrinterService: printerIp is empty.');
        return false;
      }

      final profile = await CapabilityProfile.load();
      final generator = Generator(paperSize, profile);
      List<int> bytes = [];

      final dateFormat = DateFormat('dd MMM yyyy');
      final shortDate = DateFormat('dd MMM');

      // Header
      bytes += generator.text(
        'BISMA TAILORS',
        styles: const PosStyles(
          align: PosAlign.center,
          height: PosTextSize.size2,
          width: PosTextSize.size2,
          bold: true,
        ),
      );
      bytes += generator.text(
        'Bisma Shopping Mall',
        styles: const PosStyles(align: PosAlign.center, bold: false),
      );
      bytes += generator.text(
        'Phone: ${shopPhone ?? '0306-4571000'}',
        styles: const PosStyles(align: PosAlign.center, bold: false),
      );
      bytes += generator.hr();

      bytes += generator.text(
        'OPERATIONAL REPORT',
        styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size1),
      );
      bytes += generator.text(
        'Range: ${dateFormat.format(report.startDate)} - ${dateFormat.format(report.endDate)}',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.text(
        'Printed: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.hr();

      // Section 1: Booked in Range
      bytes += generator.text('1. BOOKINGS (Booked in Range)', styles: const PosStyles(bold: true));
      bytes += generator.row([
        PosColumn(text: 'Total Booked:', width: 7),
        PosColumn(text: '${report.totalBookedSuits} Suits (${report.bookedOrders.length} Ords)', width: 5, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  - Mall Suits:', width: 7),
        PosColumn(text: '${report.mallBookedSuits} Suits (${report.mallBookedOrdersCount} Ords)', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  - Outside Suits:', width: 7),
        PosColumn(text: '${report.outsideBookedSuits} Suits (${report.outsideBookedOrdersCount} Ords)', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      if (report.urgentBookedSuits > 0) {
        bytes += generator.row([
          PosColumn(text: '  - Urgent Suits:', width: 7),
          PosColumn(text: '${report.urgentBookedSuits} Suits', width: 5, styles: const PosStyles(align: PosAlign.right, bold: true)),
        ]);
      }
      bytes += generator.row([
        PosColumn(text: 'Total Amount:', width: 7),
        PosColumn(text: 'Rs. ${report.totalBookedAmount.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Advance Collected:', width: 7),
        PosColumn(text: 'Rs. ${report.advanceCollected.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Pending Balance:', width: 7),
        PosColumn(text: 'Rs. ${report.balancePending.toStringAsFixed(0)}', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.hr(ch: '-');

      // Section 2: Expected Deliveries
      bytes += generator.text('2. DELIVERIES (Due in Range)', styles: const PosStyles(bold: true));
      bytes += generator.row([
        PosColumn(text: 'Total Expected:', width: 7),
        PosColumn(text: '${report.totalExpectedSuits} Suits (${report.expectedOrders.length} Ords)', width: 5, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  - Mall Expected:', width: 7),
        PosColumn(text: '${report.mallExpectedSuits} Suits', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  - Outside Expected:', width: 7),
        PosColumn(text: '${report.outsideExpectedSuits} Suits', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.text('Performance on Expected:');
      bytes += generator.row([
        PosColumn(text: '  * Delivered:', width: 7),
        PosColumn(text: '${report.deliveredSuits} Suits (${report.deliveredOrders.length})', width: 5, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  * Overdue (Late):', width: 7),
        PosColumn(text: '${report.overdueSuits} Suits (${report.overdueOrders.length})', width: 5, styles: const PosStyles(align: PosAlign.right, bold: true)),
      ]);
      bytes += generator.row([
        PosColumn(text: '  * Remaining to Delv:', width: 7),
        PosColumn(text: '${report.remainingSuits} Suits (${report.remainingOrders.length})', width: 5, styles: const PosStyles(align: PosAlign.right)),
      ]);
      bytes += generator.hr(ch: '-');

      // Section 3: Late Deliveries & Overdue Orders Table
      if (report.lateOrOverdueItems.isNotEmpty) {
        bytes += generator.text(
          '3. LATE DELIVERIES & OVERDUE ORDERS',
          styles: const PosStyles(bold: true),
        );
        bytes += generator.row([
          PosColumn(text: 'NAME (SLIP)', width: 5, styles: const PosStyles(bold: true)),
          PosColumn(text: 'BKD', width: 2, styles: const PosStyles(bold: true)),
          PosColumn(text: 'EXP', width: 2, styles: const PosStyles(bold: true)),
          PosColumn(text: 'STATUS', width: 3, styles: const PosStyles(bold: true, align: PosAlign.right)),
        ]);
        bytes += generator.hr(ch: '.');

        for (final item in report.lateOrOverdueItems) {
          final slipNum = item.order.slipNumber.replaceAll('BT-', '');
          final nameStr = _safeText(item.order.customerName);
          final shortName = nameStr.length > 8 ? '${nameStr.substring(0, 7)}.' : nameStr;
          final displayName = '$shortName(#$slipNum)';
          final bkdStr = shortDate.format(item.bookingDate);
          final expStr = shortDate.format(item.expectedDeliveryDate);
          final statusStr = item.isDelivered
              ? '${shortDate.format(item.actualDeliveredDate!)}(+${item.daysLate}d)'
              : 'PEND(+${item.daysLate}d)';

          bytes += generator.row([
            PosColumn(text: displayName, width: 5),
            PosColumn(text: bkdStr, width: 2),
            PosColumn(text: expStr, width: 2),
            PosColumn(text: statusStr, width: 3, styles: const PosStyles(align: PosAlign.right)),
          ]);
        }
        bytes += generator.hr(ch: '-');
        bytes += generator.text(
          'Total Delayed/Overdue: ${report.lateOrOverdueItems.length} orders',
          styles: const PosStyles(align: PosAlign.center, bold: true),
        );
      }

      bytes += generator.hr();
      bytes += generator.text(
        'Generated by Bisma Tailors App',
        styles: const PosStyles(align: PosAlign.center),
      );
      bytes += generator.feed(2);
      bytes += generator.cut();

      final socket = await Socket.connect(printerIp, printerPort, timeout: const Duration(seconds: 4));
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return true;
    } catch (e, stack) {
      debugPrint('ThermalPrinterService printOperationalReport error: $e\n$stack');
      return false;
    }
  }
}

