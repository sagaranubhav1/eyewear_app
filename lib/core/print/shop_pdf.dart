import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/entities/catalog.dart';
import '../../domain/entities/commerce.dart';
import '../../domain/entities/operations.dart';
import '../../domain/entities/people.dart';
import '../utils/formatters.dart';
import '../utils/gst.dart';
import '../utils/money.dart';

class ShopPdf {
  const ShopPdf._();

  static Future<void> printInvoice({
    required ShopSettings settings,
    required Sale sale,
    required List<Product> products,
    Customer? customer,
    String staffName = '',
  }) async {
    final bytes = await invoiceBytes(
      settings: settings,
      sale: sale,
      products: products,
      customer: customer,
      staffName: staffName,
    );
    try {
      await Printing.layoutPdf(
        name: sale.number,
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      await Printing.sharePdf(bytes: bytes, filename: '${sale.number}.pdf');
    }
  }

  static Future<void> shareInvoice({
    required ShopSettings settings,
    required Sale sale,
    required List<Product> products,
    Customer? customer,
    String staffName = '',
  }) async {
    final bytes = await invoiceBytes(
      settings: settings,
      sale: sale,
      products: products,
      customer: customer,
      staffName: staffName,
    );
    await Printing.sharePdf(bytes: bytes, filename: '${sale.number}.pdf');
  }

  static Future<Uint8List> invoiceBytes({
    required ShopSettings settings,
    required Sale sale,
    required List<Product> products,
    Customer? customer,
    String staffName = '',
  }) async {
    final gst = GstMath.forSale(sale);
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(settings.name, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.Text(settings.address),
          if (settings.gstin.isNotEmpty) pw.Text('GSTIN ${settings.gstin}'),
          pw.SizedBox(height: 12),
          pw.Text('Tax invoice ${sale.number}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Text(Formatters.dateTime(sale.createdAt)),
          pw.Text(customer == null ? 'Walk-in customer' : '${customer.name} · ${customer.phone}'),
          if (staffName.isNotEmpty) pw.Text('Billed by $staffName'),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const ['Item', 'HSN', 'Qty', 'Amount'],
            data: [
              for (final line in sale.lines)
                [
                  '${line.name}\n${line.sku}',
                  GstMath.hsnFor(GstMath.categoryFor(products, line.productId)),
                  '${line.quantity}',
                  Money.format(line.lineTotal, currency: settings.currency),
                ],
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('Taxable ${Money.format(gst.taxable, currency: settings.currency)}'),
                pw.Text('CGST ${Money.format(gst.cgst, currency: settings.currency)}'),
                pw.Text('SGST ${Money.format(gst.sgst, currency: settings.currency)}'),
                if (sale.discount > 0)
                  pw.Text('Discount ${Money.format(sale.discount, currency: settings.currency)}'),
                pw.Text(
                  'Total ${Money.format(sale.total, currency: settings.currency)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text('Paid ${Money.format(sale.paid, currency: settings.currency)}'),
                pw.Text('Balance ${Money.format(sale.balance, currency: settings.currency)}'),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Text(settings.receiptFooter),
        ],
      ),
    );
    return doc.save();
  }

  static Future<void> printLabels({
    required ShopSettings settings,
    required List<Product> products,
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final product in products)
                pw.Container(
                  width: 170,
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(border: pw.Border.all()),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(settings.name, style: const pw.TextStyle(fontSize: 8)),
                      pw.Text(product.name, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                      pw.Text(product.sku, style: const pw.TextStyle(fontSize: 8)),
                      pw.SizedBox(height: 4),
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.code128(),
                        data: product.barcode.isEmpty ? product.sku : product.barcode,
                        width: 150,
                        height: 36,
                      ),
                      pw.Text(Money.format(product.price, currency: settings.currency)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    final bytes = await doc.save();
    try {
      await Printing.layoutPdf(
        name: 'labels',
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      await Printing.sharePdf(bytes: bytes, filename: 'labels.pdf');
    }
  }
}
