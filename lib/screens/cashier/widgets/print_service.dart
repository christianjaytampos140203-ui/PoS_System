// lib/services/print_service.dart
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../../models/sale.dart';
import '../../../providers/cart_provider.dart';

class PrintService {
  // ─── Receipt printing (enhanced with quantity embedded) ──────────
  static Future<void> printReceipt({
    required Sale sale,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required double paid,
    required double change,
  }) async {
    final pdf = await _generateReceiptPdf(
      sale: sale,
      items: items,
      subtotal: subtotal,
      discount: discount,
      tax: tax,
      total: total,
      paid: paid,
      change: change,
    );

    final format = PdfPageFormat(
      58 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 2.0 * PdfPageFormat.mm,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat _) async => pdf,
      name: 'Receipt_${sale.id.substring(0, 8)}',
      format: format,
    );
  }

  // ─── Invoice printing (detailed, already has columns) ──────────
  static Future<void> printInvoice({
    required Sale sale,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required double paid,
    required double change,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
  }) async {
    final pdf = await _generateInvoicePdf(
      sale: sale,
      items: items,
      subtotal: subtotal,
      discount: discount,
      tax: tax,
      total: total,
      paid: paid,
      change: change,
      customerName: customerName,
      customerPhone: customerPhone,
      customerAddress: customerAddress,
    );

    final format = PdfPageFormat(
      58 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 2.0 * PdfPageFormat.mm,
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat _) async => pdf,
      name: 'Invoice_${sale.id.substring(0, 8)}',
      format: format,
    );
  }

  // ─── Enhanced Receipt PDF generator (3‑column: ITEM | PRICE | TOTAL) ──
  static Future<Uint8List> _generateReceiptPdf({
    required Sale sale,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required double paid,
    required double change,
  }) async {
    final pdf = pw.Document();
    final formatter = NumberFormat('0.00', 'en_US');

    String formatPeso(double amount) => 'P${formatter.format(amount)}';

    String formatTime(DateTime dt) {
      final local = dt.toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(local);
    }

    const String storeAddress = 'Prk Durian, Pindasan, Mabini, Davao de Oro';
    final int totalQuantity = items.fold(0, (sum, item) => sum + item.quantity);

    // ─── Column widths (optimised for 58mm paper, no QTY column) ──
    // Adjusted to ensure headers "PRICE" and "TOTAL" fit on one line.
    const double priceWidth = 24;    // e.g. 'P999.99'
    const double totalWidth = 28;    // e.g. 'P9999.99'
    const double itemFontSize = 7.5;
    const double headerFontSize = 7.0; // reduced from 8.0 to prevent wrapping

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          58 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 2.0 * PdfPageFormat.mm,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ─── Header ──────────────────────────────────────────
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('LASAY STORE',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 2.0,
                        )),
                    pw.SizedBox(height: 1.0),
                    pw.Text(storeAddress,
                        style: pw.TextStyle(fontSize: 6, color: PdfColors.black)),
                    pw.SizedBox(height: 2.0),
                    pw.Text('Order Slip',
                        style: pw.TextStyle(fontSize: 10, color: PdfColors.black)),
                    pw.SizedBox(height: 2.0),
                    pw.Text('Order #${sale.id.substring(0, 8).toUpperCase()}',
                        style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold)),
                    pw.Text(formatTime(sale.createdAt),
                        style: pw.TextStyle(fontSize: 8)),
                    pw.Text('Payment: ${sale.paymentMethod.toUpperCase()}',
                        style: pw.TextStyle(fontSize: 8)),
                  ],
                ),
              ),
              pw.SizedBox(height: 4.0),
              pw.Divider(thickness: 0.8),
              pw.SizedBox(height: 4.0),

              // ─── Table header (3 columns: ITEM, PRICE, TOTAL) ──
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text('ITEM',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                  pw.SizedBox(width: 4), // spacing
                  pw.SizedBox(
                    width: priceWidth,
                    child: pw.Text('PRICE',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                  pw.SizedBox(width: 4), // spacing
                  pw.SizedBox(
                    width: totalWidth,
                    child: pw.Text('TOTAL',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                ],
              ),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 2.0),

              // ─── Items rows (quantity embedded in name) ─────────
              ...items.map((item) {
                final product = item.product;
                final variant = item.variant;
                final quantity = item.quantity;
                final unitPrice = item.effectivePrice;
                final totalPrice = item.total;
                final baseName = variant != null
                    ? '${product.name} (${variant.variantName})'
                    : product.name;
                final displayName = '$quantity× $baseName';

                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1.0),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // ITEM – flexible, can wrap to 2 lines if needed
                      pw.Expanded(
                        child: pw.Text(displayName,
                            style: pw.TextStyle(fontSize: itemFontSize, height: 1.2),
                            softWrap: true,
                            maxLines: 2),
                      ),
                      pw.SizedBox(width: 4), // spacing
                      // PRICE – right‑aligned, single line
                      pw.SizedBox(
                        width: priceWidth,
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(formatPeso(unitPrice),
                              style: pw.TextStyle(fontSize: itemFontSize),
                              maxLines: 1,
                              softWrap: false),
                        ),
                      ),
                      pw.SizedBox(width: 4), // spacing
                      // TOTAL – right‑aligned, single line
                      pw.SizedBox(
                        width: totalWidth,
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(formatPeso(totalPrice),
                              style: pw.TextStyle(fontSize: itemFontSize),
                              maxLines: 1,
                              softWrap: false),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),

              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 2.0),

              // ─── Totals ──────────────────────────────────────────
              _totalRow('Total Quantity', '$totalQuantity', 9.5),
              _totalRow('Subtotal', formatPeso(subtotal), 9.5),
              if (discount > 0) _totalRow('Discount', '-${formatPeso(discount)}', 9.5),
              if (tax > 0) _totalRow('Tax (12%)', formatPeso(tax), 9.5),

              pw.SizedBox(height: 2.0),
              pw.Divider(thickness: 0.8),
              pw.SizedBox(height: 2.0),

              // ─── Total (boxed) ──────────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 3, horizontal: 4),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(width: 1.0, color: PdfColors.black),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('TOTAL',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        )),
                    pw.Text(formatPeso(total),
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 14,
                        )),
                  ],
                ),
              ),

              pw.SizedBox(height: 2.0),
              _totalRow('Amount Paid', formatPeso(paid), 9.5, bold: true),
              _totalRow('Change', formatPeso(change), 9.5, bold: true),

              pw.SizedBox(height: 4.0),

              // ─── Barcode ────────────────────────────────────────
              pw.Center(
                child: pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: sale.id.substring(0, 8).toUpperCase(),
                  width: 35 * PdfPageFormat.mm,
                  height: 8 * PdfPageFormat.mm,
                  drawText: false,
                ),
              ),
              pw.Center(
                child: pw.Text(sale.id.substring(0, 8).toUpperCase(),
                    style: pw.TextStyle(fontSize: 6, color: PdfColors.black)),
              ),

              pw.SizedBox(height: 4.0),

              // ─── Footer ──────────────────────────────────────────
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 2.0),
              pw.Center(
                child: pw.Text('Salamat sa pag-palit!',
                    style: pw.TextStyle(fontSize: 8.5, fontStyle: pw.FontStyle.italic)),
              ),
              pw.Center(
                child: pw.Text('We appreciate your support!',
                    style: pw.TextStyle(fontSize: 7, color: PdfColors.black)),
              ),
              pw.Center(
                child: pw.Text('© ${DateTime.now().year} Lasay Store',
                    style: pw.TextStyle(fontSize: 6, color: PdfColors.black)),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // ─── Invoice PDF generator (3‑column: ITEM | PRICE | TOTAL) ──────
  static Future<Uint8List> _generateInvoicePdf({
    required Sale sale,
    required List<CartItem> items,
    required double subtotal,
    required double discount,
    required double tax,
    required double total,
    required double paid,
    required double change,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
  }) async {
    final pdf = pw.Document();
    final formatter = NumberFormat('0.00', 'en_US');

    String formatPeso(double amount) => 'P${formatter.format(amount)}';

    String formatTime(DateTime dt) {
      final local = dt.toLocal();
      return DateFormat('dd MMM yyyy, hh:mm a').format(local);
    }

    const String storeAddress = 'Prk Durian, Pindasan, Mabini, Davao de Oro';

    // ─── Column widths (optimised for 58mm paper) ─────────────────
    const double priceWidth = 24;
    const double totalWidth = 28;
    const double itemFontSize = 6.5;
    const double headerFontSize = 7.0; // reduced to fit on one line

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          58 * PdfPageFormat.mm,
          double.infinity,
          marginAll: 2.0 * PdfPageFormat.mm,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // ─── Header ──────────────────────────────────────────
              pw.Center(
                child: pw.Column(
                  children: [
                    pw.Text('LASAY STORE',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 16,
                          letterSpacing: 2.0,
                        )),
                    pw.SizedBox(height: 1.0),
                    pw.Text(storeAddress,
                        style: pw.TextStyle(fontSize: 6, color: PdfColors.black)),
                    pw.SizedBox(height: 2.0),
                    pw.Text('INVOICE',
                        style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 2.0),
                    pw.Text('Invoice No: #${sale.id.substring(0, 8).toUpperCase()}',
                        style: pw.TextStyle(fontSize: 8)),
                    pw.Text('Date: ${formatTime(sale.createdAt)}',
                        style: pw.TextStyle(fontSize: 7)),
                    pw.Text('Payment: ${sale.paymentMethod.toUpperCase()}',
                        style: pw.TextStyle(fontSize: 7)),
                  ],
                ),
              ),
              pw.SizedBox(height: 3.0),

              // ─── Customer info (optional) ──────────────────────
              if (customerName != null || customerPhone != null || customerAddress != null) ...[
                pw.Text('BILLED TO:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8)),
                if (customerName != null && customerName.isNotEmpty)
                  pw.Text(customerName, style: pw.TextStyle(fontSize: 7)),
                if (customerPhone != null && customerPhone.isNotEmpty)
                  pw.Text(customerPhone, style: pw.TextStyle(fontSize: 7)),
                if (customerAddress != null && customerAddress.isNotEmpty)
                  pw.Text(customerAddress, style: pw.TextStyle(fontSize: 7)),
                pw.SizedBox(height: 2.0),
              ],

              // ─── Table header (3 columns) ──────────────────────
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Text('ITEM',
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                  pw.SizedBox(width: 4),
                  pw.SizedBox(
                    width: priceWidth,
                    child: pw.Text('PRICE',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                  pw.SizedBox(width: 4),
                  pw.SizedBox(
                    width: totalWidth,
                    child: pw.Text('TOTAL',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: headerFontSize),
                        maxLines: 1,
                        softWrap: false),
                  ),
                ],
              ),
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 1.0),

              // ─── Items rows (quantity embedded) ────────────────
              ...items.map((item) {
                final product = item.product;
                final variant = item.variant;
                final quantity = item.quantity;
                final unitPrice = item.effectivePrice;
                final totalPrice = item.total;
                final baseName = variant != null
                    ? '${product.name} (${variant.variantName})'
                    : product.name;
                final displayName = '$quantity× $baseName';

                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1.0),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // ITEM – flexible, can wrap
                      pw.Expanded(
                        child: pw.Text(displayName,
                            style: pw.TextStyle(fontSize: itemFontSize, height: 1.2),
                            softWrap: true,
                            maxLines: 2),
                      ),
                      pw.SizedBox(width: 4),
                      // PRICE – right‑aligned, single line
                      pw.SizedBox(
                        width: priceWidth,
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(formatPeso(unitPrice),
                              style: pw.TextStyle(fontSize: itemFontSize),
                              maxLines: 1,
                              softWrap: false),
                        ),
                      ),
                      pw.SizedBox(width: 4),
                      // TOTAL – right‑aligned, single line
                      pw.SizedBox(
                        width: totalWidth,
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(formatPeso(totalPrice),
                              style: pw.TextStyle(fontSize: itemFontSize),
                              maxLines: 1,
                              softWrap: false),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),

              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 1.0),

              // ─── Totals ──────────────────────────────────────────
              _totalRow('Subtotal', formatPeso(subtotal), 8.5),
              if (discount > 0) _totalRow('Discount', '-${formatPeso(discount)}', 8.5),
              if (tax > 0) _totalRow('Tax (12%)', formatPeso(tax), 8.5),

              pw.SizedBox(height: 1.0),
              pw.Divider(thickness: 0.8),
              pw.SizedBox(height: 1.0),

              // ─── Total (boxed) ──────────────────────────────────
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 2, horizontal: 4),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(width: 1.0, color: PdfColors.black),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('TOTAL',
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                        )),
                    pw.Text(formatPeso(total),
                        style: pw.TextStyle(
                          fontWeight: pw.FontWeight.bold,
                          fontSize: 11,
                        )),
                  ],
                ),
              ),

              pw.SizedBox(height: 1.0),
              _totalRow('Amount Paid', formatPeso(paid), 8.5, bold: true),
              _totalRow('Change', formatPeso(change), 8.5, bold: true),

              pw.SizedBox(height: 3.0),

              // ─── Footer ──────────────────────────────────────────
              pw.Divider(thickness: 0.5),
              pw.SizedBox(height: 1.0),
              pw.Center(
                child: pw.Text('Payment: ${sale.paymentMethod.toUpperCase()}',
                    style: pw.TextStyle(fontSize: 7)),
              ),
              pw.Center(
                child: pw.Text('Thank you!',
                    style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic)),
              ),
              pw.SizedBox(height: 1.0),
              pw.Center(
                child: pw.Text('© ${DateTime.now().year} Lasay Store',
                    style: pw.TextStyle(fontSize: 5, color: PdfColors.black)),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // ─── Helper row ────────────────────────────────────────────────────
  static pw.Widget _totalRow(String label, String value, double fontSize,
      {bool bold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: pw.TextStyle(
                  fontSize: fontSize,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: fontSize,
                  fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        ],
      ),
    );
  }
}