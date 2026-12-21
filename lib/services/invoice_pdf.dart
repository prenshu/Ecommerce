import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/models.dart';

String _pdfSafe(String s) => s.replaceAll('•', '*').replaceAll('×', 'x');

/// Generates an itemized SnapMart PDF invoice/receipt for a placed order.
Future<Uint8List> buildOrderInvoicePdf(
  OrderModel order, {
  String storeName = 'SnapMart',
}) async {
  final doc = pw.Document();
  final dateStr = DateFormat('MMM d, yyyy | h:mm a').format(order.createdAt);

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    storeName,
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromHex('#1D5464'),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Official Order Invoice & Receipt',
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    order.id,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    dateStr,
                    style: const pw.TextStyle(
                      fontSize: 10,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Status: ${order.status.label}',
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Divider(color: PdfColors.grey400),
          pw.SizedBox(height: 12),

          // Customer & Delivery Info
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BILLED TO',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(order.userName, style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text(order.userEmail, style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Payment: ${_pdfSafe(order.paymentMethod)}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'DELIVERED TO',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      '${order.shippingAddress.fullName} (${order.shippingAddress.label})',
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(order.shippingAddress.formatted, style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Phone: ${order.shippingAddress.phone}', style: const pw.TextStyle(fontSize: 10)),
                    pw.Text('Tracking: ${order.trackingNumber}', style: const pw.TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),

          // Items Table
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1D5464'),
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            border: pw.TableBorder.all(color: PdfColors.grey300),
            headers: ['Item', 'Variant', 'Qty', 'Unit Price', 'Line Total'],
            data: order.items.map((item) {
              return [
                _pdfSafe(item.product.name),
                _pdfSafe(item.selectedVariant),
                '${item.quantity}',
                '\$${item.product.price.toStringAsFixed(2)}',
                '\$${item.lineTotal.toStringAsFixed(2)}',
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 18),

          // Totals Box
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 230,
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                children: [
                  _pdfTotalRow('Subtotal', '\$${order.subtotal.toStringAsFixed(2)}'),
                  if (order.discount > 0)
                    _pdfTotalRow(
                      'Promo (${order.promoCode ?? ''})',
                      '-\$${order.discount.toStringAsFixed(2)}',
                    ),
                  if (order.pointsDiscount > 0)
                    _pdfTotalRow(
                      'Rewards (${order.pointsRedeemed} pts)',
                      '-\$${order.pointsDiscount.toStringAsFixed(2)}',
                    ),
                  _pdfTotalRow(
                    'Shipping',
                    order.shippingFee == 0
                        ? 'FREE'
                        : '\$${order.shippingFee.toStringAsFixed(2)}',
                  ),
                  _pdfTotalRow('Tax', '\$${order.tax.toStringAsFixed(2)}'),
                  pw.Divider(color: PdfColors.grey400),
                  _pdfTotalRow(
                    'Total Paid',
                    '\$${order.total.toStringAsFixed(2)}',
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          pw.Spacer(),
          pw.Divider(color: PdfColors.grey300),
          pw.Center(
            child: pw.Text(
              'Thank you for shopping with $storeName!',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ),
        ],
      ),
    ),
  );

  return doc.save();
}

pw.Widget _pdfTotalRow(String label, String value, {bool bold = false}) {
  final style = pw.TextStyle(
    fontSize: bold ? 12 : 10,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(value, style: style),
      ],
    ),
  );
}
