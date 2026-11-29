import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../../models/order_model.dart';

class PdfBillService {
  PdfBillService._();
  static final PdfBillService instance = PdfBillService._();

  Future<File> generateOrderPdf(OrderModel order) async {
    final pdf = pw.Document();
    final dateFormat = DateFormat('dd MMM yyyy');
    final m = order.measurementSnapshot;

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('064e3b'), // emerald-900
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'BISMA TAILORS',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Bisma Shopping Mall Ecosystem',
                          style: pw.TextStyle(color: PdfColor.fromHex('a7f3d0'), fontSize: 11),
                        ),
                        pw.Text(
                          'Phone: 0306-4571000',
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 10),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromHex('d97706'), // amber-600
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                          ),
                          child: pw.Text(
                            order.slipNumber,
                            style: pw.TextStyle(color: PdfColors.white, fontSize: 14, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Booked: ${dateFormat.format(order.bookingDate)}',
                          style: pw.TextStyle(color: PdfColors.white, fontSize: 9),
                        ),
                        pw.Text(
                          'Delivery Due: ${dateFormat.format(order.deliveryDate)}',
                          style: pw.TextStyle(color: PdfColor.fromHex('fef08a'), fontSize: 10, fontWeight: pw.FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // Customer Details & Suit Overview
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColor.fromHex('d1d5db')),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('CUSTOMER INFORMATION', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('064e3b'))),
                          pw.SizedBox(height: 4),
                          pw.Text('Name: ${order.customerName}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                          pw.Text('Phone: ${order.customerPhone}', style: const pw.TextStyle(fontSize: 10)),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColor.fromHex('d1d5db')),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text('SUIT SPECIFICATIONS', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('064e3b'))),
                          pw.SizedBox(height: 4),
                          pw.Text('${order.suitQuantity}x ${order.suitType}', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                          pw.Text('Stitch: ${order.stitchType} | Daman: ${order.damanStyle}', style: const pw.TextStyle(fontSize: 9.5)),
                          pw.Text('Collar: ${order.collarStyle} | Cuffs: ${order.cuffStyle}', style: const pw.TextStyle(fontSize: 9.5)),
                          pw.Text('Pockets: ${order.pocketStyle}', style: const pw.TextStyle(fontSize: 9.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 14),

              // Measurements Grid (if available)
              if (m != null) ...[
                pw.Text('RECORDED MEASUREMENTS (INCHES)', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('064e3b'))),
                pw.SizedBox(height: 6),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColor.fromHex('d1d5db'), width: 0.5),
                  children: [
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColor.fromHex('f3f4f6')),
                      children: [
                        _buildCell('Lambaai (Length)', isHeader: true),
                        _buildCell('Tera (Shoulder)', isHeader: true),
                        _buildCell('Chaati (Chest)', isHeader: true),
                        _buildCell('Kamar (Waist)', isHeader: true),
                        _buildCell('Ghaer (Daman)', isHeader: true),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _buildCell(m.lambaai != null ? '${m.lambaai}"' : '-'),
                        _buildCell(m.tera != null ? '${m.tera}"' : '-'),
                        _buildCell(m.chaati != null ? '${m.chaati}"' : '-'),
                        _buildCell(m.kamar != null ? '${m.kamar}"' : '-'),
                        _buildCell(m.ghaer != null ? '${m.ghaer}"' : '-'),
                      ],
                    ),
                    pw.TableRow(
                      decoration: pw.BoxDecoration(color: PdfColor.fromHex('f3f4f6')),
                      children: [
                        _buildCell('Baazu (Sleeve)', isHeader: true),
                        _buildCell('Collar / Gala', isHeader: true),
                        _buildCell('Cuff Width', isHeader: true),
                        _buildCell('Shalwar Length', isHeader: true),
                        _buildCell('Paoncha', isHeader: true),
                      ],
                    ),
                    pw.TableRow(
                      children: [
                        _buildCell(m.baazu != null ? '${m.baazu}"' : '-'),
                        _buildCell(m.collarSize != null ? '${m.collarSize}"' : '-'),
                        _buildCell(m.cuffWidth != null ? '${m.cuffWidth}"' : '-'),
                        _buildCell(m.shalwarLength != null ? '${m.shalwarLength}"' : '-'),
                        _buildCell(m.paoncha != null ? '${m.paoncha}"' : '-'),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
              ],

              // Financial Ledger
              pw.Text('FINANCIAL SUMMARY', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('064e3b'))),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: PdfColor.fromHex('d1d5db'), width: 0.5),
                children: [
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColor.fromHex('f3f4f6')),
                    children: [
                      _buildCell('Item / Service', isHeader: true),
                      _buildCell('Rate', isHeader: true, align: pw.TextAlign.right),
                      _buildCell('Qty', isHeader: true, align: pw.TextAlign.center),
                      _buildCell('Total (Rs.)', isHeader: true, align: pw.TextAlign.right),
                    ],
                  ),
                  pw.TableRow(
                    children: [
                      _buildCell('${order.suitType} Stitching'),
                      _buildCell('Rs. ${order.ratePerSuit.toStringAsFixed(0)}', align: pw.TextAlign.right),
                      _buildCell('${order.suitQuantity}', align: pw.TextAlign.center),
                      _buildCell('Rs. ${order.baseAmount.toStringAsFixed(0)}', align: pw.TextAlign.right),
                    ],
                  ),
                  for (final extra in order.extras)
                    pw.TableRow(
                      children: [
                        _buildCell(' + ${extra.itemName}'),
                        _buildCell('Rs. ${extra.price.toStringAsFixed(0)}', align: pw.TextAlign.right),
                        _buildCell('1', align: pw.TextAlign.center),
                        _buildCell('Rs. ${extra.price.toStringAsFixed(0)}', align: pw.TextAlign.right),
                      ],
                    ),
                  if (order.extras.isEmpty && order.extraAmount > 0)
                    pw.TableRow(
                      children: [
                        _buildCell('Special Add-ons / Extras'),
                        _buildCell('Rs. ${order.extraAmount.toStringAsFixed(0)}', align: pw.TextAlign.right),
                        _buildCell('1', align: pw.TextAlign.center),
                        _buildCell('Rs. ${order.extraAmount.toStringAsFixed(0)}', align: pw.TextAlign.right),
                      ],
                    ),
                ],
              ),

              pw.SizedBox(height: 8),

              // Totals breakdown box
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Container(
                  width: 240,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('f9fafb'),
                    border: pw.Border.all(color: PdfColor.fromHex('d1d5db')),
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                  ),
                  child: pw.Column(
                    children: [
                      _buildFinanceRow('Total Amount:', 'Rs. ${order.totalAmount.toStringAsFixed(0)}', isBold: true),
                      _buildFinanceRow('Advance Received:', 'Rs. ${order.advancePaid.toStringAsFixed(0)}'),
                      pw.Divider(color: PdfColor.fromHex('d1d5db'), height: 8),
                      _buildFinanceRow(
                        order.isFullyPaid ? 'STATUS:' : 'BALANCE DUE:',
                        order.isFullyPaid ? 'FULLY PAID' : 'Rs. ${order.balanceAmount.toStringAsFixed(0)}',
                        isBold: true,
                        isHighlight: true,
                      ),
                    ],
                  ),
                ),
              ),

              pw.Spacer(),

              // Footer Note
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromHex('f3f4f6'),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Please bring this slip or WhatsApp confirmation when collecting suits.', style: const pw.TextStyle(fontSize: 8.5)),
                    pw.Text('Track online: tailors.bismamall.com', style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColor.fromHex('064e3b'))),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    final outputDir = await getTemporaryDirectory();
    final file = File('${outputDir.path}/Bisma_Tailors_Slip_${order.slipNumber}.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  Future<void> sendPdfBillViaWhatsApp(OrderModel order) async {
    final pdfFile = await generateOrderPdf(order);
    final dateFormat = DateFormat('dd MMM yyyy');

    final message = '''
Assalam-o-Alaikum ${order.customerName},
Your suit stitching order has been booked with Bisma Tailors.

📋 Slip #: ${order.slipNumber}
📅 Promised Delivery: ${dateFormat.format(order.deliveryDate)}
✂️ Suits: ${order.suitQuantity}x ${order.suitType}
💵 Total Amount: Rs. ${order.totalAmount.toStringAsFixed(0)}
💰 Advance Paid: Rs. ${order.advancePaid.toStringAsFixed(0)}
🔴 Balance Due: ${order.isFullyPaid ? "PAID" : "Rs. ${order.balanceAmount.toStringAsFixed(0)}"}

📍 Bisma Tailors • Bisma Shopping Mall
📞 Support: 0306-4571000
🌐 Track live status: https://tailors.bismamall.com/track?slip_number=${order.slipNumber}

Please find your official PDF bill attached below.
''';

    // ignore: deprecated_member_use
    await Share.shareXFiles(
      [XFile(pdfFile.path, mimeType: 'application/pdf')],
      text: message,
      subject: 'Bisma Tailors Order Slip #${order.slipNumber}',
    );
  }

  pw.Widget _buildCell(String text, {bool isHeader = false, pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: isHeader ? 8.5 : 9,
          fontWeight: isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: isHeader ? PdfColor.fromHex('374151') : PdfColor.fromHex('111827'),
        ),
      ),
    );
  }

  pw.Widget _buildFinanceRow(String label, String value, {bool isBold = false, bool isHighlight = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: isHighlight ? 12 : 10,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isHighlight ? PdfColor.fromHex('064e3b') : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }
}
