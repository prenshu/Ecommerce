import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/models.dart';

/// Replaces characters that built-in PDF Helvetica font cannot render cleanly.
String _pdfSafe(String s) {
  return s
      .replaceAll('•', ' - ')
      .replaceAll('×', 'x')
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('₹', 'Rs. ')
      .replaceAll('€', 'EUR ')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '');
}

final NumberFormat _pdfInrFormat = NumberFormat.currency(
  locale: 'en_IN',
  symbol: 'Rs. ',
  decimalDigits: 2,
);

String _formatPdfAmount(double usdAmount, String currency) {
  return _pdfInrFormat.format(usdAmount * 84.0);
}

/// Generates a properly formatted, itemized SnapMart PDF invoice/receipt.
Future<Uint8List> buildOrderInvoicePdf(
  OrderModel order, {
  String storeName = 'SnapMart',
  String currency = 'INR',
}) async {
  final doc = pw.Document(
    title: '$storeName Receipt ${order.id}',
    author: storeName,
    creator: storeName,
  );

  final primary = PdfColor.fromHex('#1D5464');
  final primaryLight = PdfColor.fromHex('#EDF5F7');
  final borderCol = PdfColor.fromHex('#D5DFE3');
  final mutedCol = PdfColor.fromHex('#5B6B73');
  final dateStr = DateFormat('MMM d, yyyy | h:mm a').format(order.createdAt);
  final safeStore = _pdfSafe(storeName);

  final isRefunded = order.status == OrderStatus.refunded;
  final isReturned = order.status == OrderStatus.returned;
  final badgeText = isRefunded
      ? 'REFUNDED'
      : isReturned
          ? 'RETURNED'
          : 'PAID';
  final badgeBg = isRefunded || isReturned
      ? PdfColor.fromHex('#FEF3C7')
      : PdfColor.fromHex('#D1FAE5');
  final badgeFg = isRefunded || isReturned
      ? PdfColor.fromHex('#92400E')
      : PdfColor.fromHex('#065F46');

  String money(double v) => _formatPdfAmount(v, currency);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      footer: (ctx) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 10),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: borderCol, width: 0.8)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Thank you for shopping with $safeStore! Computer-generated receipt.',
              style: pw.TextStyle(fontSize: 8.5, color: mutedCol),
            ),
            pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: pw.TextStyle(fontSize: 8.5, color: mutedCol),
            ),
          ],
        ),
      ),
      build: (ctx) => [
        // Branded Header Banner
        pw.Container(
          padding: const pw.EdgeInsets.all(18),
          decoration: pw.BoxDecoration(
            color: primary,
            borderRadius: pw.BorderRadius.circular(8),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    safeStore,
                    style: pw.TextStyle(
                      fontSize: 22,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'OFFICIAL ORDER INVOICE & RECEIPT',
                    style: pw.TextStyle(
                      fontSize: 9,
                      letterSpacing: 1.1,
                      color: PdfColor.fromHex('#CFE5EC'),
                    ),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: badgeBg,
                      borderRadius: pw.BorderRadius.circular(12),
                    ),
                    child: pw.Text(
                      badgeText,
                      style: pw.TextStyle(
                        fontSize: 8.5,
                        fontWeight: pw.FontWeight.bold,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Order #${_pdfSafe(order.id)}',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    dateStr,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      color: PdfColor.fromHex('#CFE5EC'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 16),

        // Order Summary Strip
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: pw.BoxDecoration(
            color: primaryLight,
            borderRadius: pw.BorderRadius.circular(6),
            border: pw.Border.all(color: borderCol, width: 0.7),
          ),
          child: pw.Row(
            children: [
              _metaCell('STATUS', _pdfSafe(order.status.label), mutedCol),
              _metaCell('PAYMENT', _pdfSafe(order.paymentMethod), mutedCol),
              _metaCell('TRACKING ID', _pdfSafe(order.trackingNumber), mutedCol),
              _metaCell('EST. DELIVERY', _pdfSafe(order.estimatedDelivery), mutedCol),
            ],
          ),
        ),
        pw.SizedBox(height: 14),

        // Billed To & Shipping Cards
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderCol, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BILLED TO',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.8,
                        color: primary,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      _pdfSafe(order.userName),
                      style: pw.TextStyle(
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (order.userEmail.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        _pdfSafe(order.userEmail),
                        style: pw.TextStyle(fontSize: 9, color: mutedCol),
                      ),
                    ],
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Currency: INR',
                      style: pw.TextStyle(fontSize: 9, color: mutedCol),
                    ),
                  ],
                ),
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderCol, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'SHIPPING ADDRESS',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 0.8,
                        color: primary,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      '${_pdfSafe(order.shippingAddress.fullName)} (${_pdfSafe(order.shippingAddress.label)})',
                      style: pw.TextStyle(
                        fontSize: 10.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      _pdfSafe(order.shippingAddress.formatted),
                      style: pw.TextStyle(fontSize: 9, color: mutedCol),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Phone: ${_pdfSafe(order.shippingAddress.phone)}',
                      style: pw.TextStyle(fontSize: 9, color: mutedCol),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 16),

        // Itemized Table
        pw.Text(
          'ORDER ITEMS (${order.items.fold<int>(0, (s, e) => s + e.quantity)} total)',
          style: pw.TextStyle(
            fontSize: 9,
            fontWeight: pw.FontWeight.bold,
            letterSpacing: 0.6,
            color: primary,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.Table(
          border: pw.TableBorder(
            top: pw.BorderSide(color: borderCol, width: 0.8),
            bottom: pw.BorderSide(color: borderCol, width: 0.8),
            left: pw.BorderSide(color: borderCol, width: 0.8),
            right: pw.BorderSide(color: borderCol, width: 0.8),
            horizontalInside: pw.BorderSide(color: borderCol, width: 0.5),
          ),
          columnWidths: const {
            0: pw.FixedColumnWidth(26),
            1: pw.FlexColumnWidth(3.0),
            2: pw.FlexColumnWidth(1.5),
            3: pw.FixedColumnWidth(36),
            4: pw.FixedColumnWidth(76),
            5: pw.FixedColumnWidth(80),
          },
          children: [
            pw.TableRow(
              decoration: pw.BoxDecoration(color: primary),
              children: [
                _th('#', pw.TextAlign.center),
                _th('Item Description', pw.TextAlign.left),
                _th('Variant', pw.TextAlign.left),
                _th('Qty', pw.TextAlign.center),
                _th('Unit Price', pw.TextAlign.right),
                _th('Amount', pw.TextAlign.right),
              ],
            ),
            ...List.generate(order.items.length, (i) {
              final item = order.items[i];
              final rowBg = i.isEven ? PdfColors.white : primaryLight;
              return pw.TableRow(
                decoration: pw.BoxDecoration(color: rowBg),
                children: [
                  _td('${i + 1}', pw.TextAlign.center),
                  _td(_pdfSafe(item.product.name), pw.TextAlign.left, bold: true),
                  _td(_pdfSafe(item.selectedVariant), pw.TextAlign.left, color: mutedCol),
                  _td('${item.quantity}', pw.TextAlign.center),
                  _td(money(item.product.price), pw.TextAlign.right),
                  _td(money(item.lineTotal), pw.TextAlign.right, bold: true),
                ],
              );
            }),
          ],
        ),
        pw.SizedBox(height: 16),

        // Totals + Fulfillment Timeline Row
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 5,
              child: order.history.isEmpty
                  ? pw.SizedBox()
                  : pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: borderCol, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'FULFILLMENT TIMELINE',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.8,
                              color: primary,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          ...order.history.map(
                            (ev) => pw.Padding(
                              padding: const pw.EdgeInsets.only(bottom: 4),
                              child: pw.Row(
                                crossAxisAlignment: pw.CrossAxisAlignment.start,
                                children: [
                                  pw.Container(
                                    width: 5,
                                    height: 5,
                                    margin: const pw.EdgeInsets.only(top: 3, right: 6),
                                    decoration: pw.BoxDecoration(
                                      color: primary,
                                      shape: pw.BoxShape.circle,
                                    ),
                                  ),
                                  pw.Expanded(
                                    child: pw.Text(
                                      '${_pdfSafe(ev.status.label)} (${DateFormat('MMM d, h:mm a').format(ev.timestamp)}): ${_pdfSafe(ev.note)}',
                                      style: pw.TextStyle(
                                        fontSize: 8.5,
                                        color: PdfColors.grey800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            pw.SizedBox(width: 14),
            pw.Expanded(
              flex: 4,
              child: pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: primaryLight,
                  border: pw.Border.all(color: borderCol, width: 0.8),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Column(
                  children: [
                    _pdfTotalRow('Subtotal', money(order.subtotal)),
                    if (order.discount > 0)
                      _pdfTotalRow(
                        'Promo (${_pdfSafe(order.promoCode ?? 'OFFER')})',
                        '-${money(order.discount)}',
                        valueColor: PdfColor.fromHex('#065F46'),
                      ),
                    if (order.pointsDiscount > 0)
                      _pdfTotalRow(
                        'Rewards (${order.pointsRedeemed} pts)',
                        '-${money(order.pointsDiscount)}',
                        valueColor: PdfColor.fromHex('#065F46'),
                      ),
                    _pdfTotalRow(
                      'Shipping',
                      order.shippingFee == 0 ? 'FREE' : money(order.shippingFee),
                    ),
                    _pdfTotalRow('Tax', money(order.tax)),
                    pw.SizedBox(height: 4),
                    pw.Divider(color: primary, thickness: 1),
                    pw.SizedBox(height: 4),
                    _pdfTotalRow(
                      isRefunded ? 'Total Refunded' : 'Grand Total',
                      money(order.total),
                      bold: true,
                      valueColor: primary,
                    ),
                    if (order.walletUsed > 0) ...[
                      _pdfTotalRow(
                        'SnapMart Wallet',
                        '-${money(order.walletUsed)}',
                        valueColor: PdfColor.fromHex('#065F46'),
                      ),
                      _pdfTotalRow(
                        'Balance Paid',
                        money(order.amountDue),
                        bold: true,
                      ),
                    ],
                    if (order.pointsEarned > 0) ...[
                      pw.SizedBox(height: 6),
                      pw.Align(
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text(
                          'Reward points earned: +${order.pointsEarned} pts',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#065F46'),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
        if (order.returnRequest != null) ...[
          pw.SizedBox(height: 14),
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#FEF3C7'),
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(
                color: PdfColor.fromHex('#F59E0B'),
                width: 0.7,
              ),
            ),
            child: pw.Text(
              'Return Request ${_pdfSafe(order.returnRequest!.id)} (${_pdfSafe(order.returnRequest!.type.label)}) - Status: ${_pdfSafe(order.returnRequest!.status)} | Reason: ${_pdfSafe(order.returnRequest!.reason)}',
              style: pw.TextStyle(
                fontSize: 8.5,
                fontWeight: pw.FontWeight.bold,
                color: PdfColor.fromHex('#92400E'),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  return doc.save();
}

pw.Widget _metaCell(String label, String value, PdfColor mutedCol) {
  return pw.Expanded(
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(
            fontSize: 7,
            fontWeight: pw.FontWeight.bold,
            color: mutedCol,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 8.5,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

pw.Widget _th(String text, pw.TextAlign align) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 7),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
      ),
    ),
  );
}

pw.Widget _td(
  String text,
  pw.TextAlign align, {
  bool bold = false,
  PdfColor? color,
}) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    child: pw.Text(
      text,
      textAlign: align,
      style: pw.TextStyle(
        fontSize: 8.5,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color,
      ),
    ),
  );
}

pw.Widget _pdfTotalRow(
  String label,
  String value, {
  bool bold = false,
  PdfColor? valueColor,
}) {
  final style = pw.TextStyle(
    fontSize: bold ? 11.5 : 9,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  );
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: style),
        pw.Text(
          value,
          style: style.copyWith(color: valueColor),
        ),
      ],
    ),
  );
}
