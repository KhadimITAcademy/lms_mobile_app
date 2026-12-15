import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../models/purchase_models.dart';

/// The invoice as an A4 PDF, drawn in the app from the server's invoice data
/// (the website's partials/invoice_sheet.blade.php layout: company + INVOICE
/// number + PAID badge, billed to + dates, items table, totals, footer).
/// The server has no PDF library and the website is not changed, so the PDF
/// is made here.
class InvoicePdf {
  InvoicePdf._();

  /// Tests: receives (action, invoice) instead of making the PDF and opening
  /// the save / share / print dialogs. Action: download | share | print.
  /// [build] itself is tested on its own.
  @visibleForTesting
  static Future<bool> Function(String action, InvoiceData invoice)? debugOutput;

  static const _brand = PdfColor.fromInt(0xFF1B4FA0);
  static const _ink = PdfColor.fromInt(0xFF1D2433);
  static const _muted = PdfColor.fromInt(0xFF6B7385);
  static const _line = PdfColor.fromInt(0xFFE6E9F0);
  static const _soft = PdfColor.fromInt(0xFFF5F7FB);

  /// The PDF file's bytes.
  static Future<Uint8List> build(InvoiceData d) async {
    final regular = pw.Font.ttf(await rootBundle.load('assets/fonts/Poppins-Regular.ttf'));
    final bold = pw.Font.ttf(await rootBundle.load('assets/fonts/Poppins-Bold.ttf'));
    final semi = pw.Font.ttf(await rootBundle.load('assets/fonts/Poppins-SemiBold.ttf'));
    pw.MemoryImage? logo;
    try {
      logo = pw.MemoryImage((await rootBundle.load('assets/images/logo.png')).buffer.asUint8List());
    } catch (_) {
      logo = null;
    }

    final doc = pw.Document(
      title: 'Invoice ${d.invoiceNo}',
      author: d.companyName,
      theme: pw.ThemeData.withFont(base: regular, bold: bold),
    );

    pw.TextStyle t(double size, {PdfColor color = _ink, pw.Font? font}) =>
        pw.TextStyle(fontSize: size, color: color, font: font);
    pw.Widget label(String s) => pw.Text(s.toUpperCase(),
        style: pw.TextStyle(fontSize: 8, color: _muted, font: bold, letterSpacing: 1));

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (_) => [
        // ---- top: company + INVOICE
        pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 16),
          decoration: const pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: _brand, width: 2)),
          ),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    if (logo != null) ...[
                      pw.Image(logo, height: 40),
                      pw.SizedBox(height: 8),
                    ],
                    pw.Text(d.companyName, style: t(11, font: bold)),
                    for (final s in [d.companyAddress, d.companyEmail, d.companyPhone])
                      if (s.isNotEmpty) pw.Text(s, style: t(9, color: _muted)),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('INVOICE', style: pw.TextStyle(fontSize: 24, color: _brand, font: bold, letterSpacing: 3)),
                  pw.Text(d.invoiceNo, style: t(12, font: bold)),
                  pw.SizedBox(height: 6),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: pw.BoxDecoration(
                      color: const PdfColor.fromInt(0xFFE5F6EC),
                      borderRadius: pw.BorderRadius.circular(10),
                    ),
                    child: pw.Text('PAID', style: t(9, color: const PdfColor.fromInt(0xFF17803D), font: bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.SizedBox(height: 20),

        // ---- billed to + dates
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  label('Billed To'),
                  pw.SizedBox(height: 3),
                  pw.Text(d.customerName.isEmpty ? '-' : d.customerName, style: t(11, font: bold)),
                  if (d.customerEmail.isNotEmpty) pw.Text(d.customerEmail, style: t(9.5)),
                  if (d.customerPhone.isNotEmpty) pw.Text(d.customerPhone, style: t(9.5)),
                ],
              ),
            ),
            pw.Table(
              defaultColumnWidth: const pw.IntrinsicColumnWidth(),
              children: [
                for (final (k, v) in [
                  ('Issue Date', d.issueDate),
                  ('Payment Date', d.paymentDate),
                  ('Payment Method', d.method),
                ])
                  pw.TableRow(children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(right: 14, bottom: 3),
                      child: pw.Text(k, style: t(9.5, color: _muted)),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.only(bottom: 3),
                      child: pw.Text(v, style: t(9.5, font: semi), textAlign: pw.TextAlign.right),
                    ),
                  ]),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 20),

        // ---- items
        pw.Table(
          columnWidths: const {
            0: pw.FlexColumnWidth(5),
            1: pw.FixedColumnWidth(40),
            2: pw.FixedColumnWidth(80),
            3: pw.FixedColumnWidth(80),
          },
          border: const pw.TableBorder(horizontalInside: pw.BorderSide(color: _line)),
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(
                color: _soft,
                border: pw.Border(bottom: pw.BorderSide(color: _line)),
              ),
              children: [
                for (final (h, a) in [
                  ('Item', pw.TextAlign.left),
                  ('Qty', pw.TextAlign.center),
                  ('Unit Price', pw.TextAlign.right),
                  ('Amount', pw.TextAlign.right),
                ])
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                    child: pw.Text(h.toUpperCase(),
                        textAlign: a, style: pw.TextStyle(fontSize: 8, color: _muted, font: bold, letterSpacing: 1)),
                  ),
              ],
            ),
            for (final i in d.items)
              pw.TableRow(
                verticalAlignment: pw.TableCellVerticalAlignment.top,
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(i.title, style: t(10, font: semi)),
                        if (i.sub != null) pw.Text(i.sub!, style: t(8.5, color: _muted)),
                      ],
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text('${i.quantity}', textAlign: pw.TextAlign.center, style: t(10)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(i.unitText, textAlign: pw.TextAlign.right, style: t(10)),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Text(i.amountText, textAlign: pw.TextAlign.right, style: t(10)),
                  ),
                ],
              ),
          ],
        ),
        pw.Divider(color: _line, height: 1),
        pw.SizedBox(height: 12),

        // ---- totals
        pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.SizedBox(
            width: 230,
            child: pw.Column(children: [
              _total('Subtotal', d.subtotalText, t(10)),
              if (d.discount > 0) _total('Discount${d.coupon == null ? '' : ' (${d.coupon})'}', '- ${d.discountText}', t(10)),
              _total('Tax', d.taxText, t(10)),
              pw.SizedBox(height: 4),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: pw.BoxDecoration(color: _brand, borderRadius: pw.BorderRadius.circular(5)),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Grand Total', style: t(11.5, color: PdfColors.white, font: bold)),
                    pw.Text(d.totalText, style: t(11.5, color: PdfColors.white, font: bold)),
                  ],
                ),
              ),
            ]),
          ),
        ),
        pw.SizedBox(height: 28),

        // ---- footer
        pw.Container(
          padding: const pw.EdgeInsets.only(top: 10),
          decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _line))),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: pw.Text(d.thanks, style: t(9, color: _muted))),
              if (d.transactionId != null)
                pw.Flexible(
                  child: pw.Text('Transaction ID: ${d.transactionId}',
                      textAlign: pw.TextAlign.right, style: t(9, color: _muted)),
                ),
            ],
          ),
        ),
      ],
    ));
    return doc.save();
  }

  static pw.Widget _total(String k, String v, pw.TextStyle s) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [pw.Text(k, style: s), pw.Text(v, style: s)],
        ),
      );

  /// "Download PDF": the phone's own "Save as" dialog (Android: Downloads or
  /// any folder; iOS: Files). False when the student cancelled.
  static Future<bool> download(InvoiceData d) async {
    if (debugOutput != null) return debugOutput!('download', d);
    final bytes = await build(d);
    final uri = await FilePicker.saveFile(
      fileName: d.fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
      dialogTitle: 'Save invoice',
    );
    return uri != null;
  }

  /// Share the PDF file (WhatsApp, email, Drive …).
  static Future<bool> share(InvoiceData d) async {
    if (debugOutput != null) return debugOutput!('share', d);
    final bytes = await build(d);
    return Printing.sharePdf(bytes: bytes, filename: d.fileName);
  }

  /// The phone's print dialog (also "Save as PDF").
  static Future<bool> print(InvoiceData d) async {
    if (debugOutput != null) return debugOutput!('print', d);
    final bytes = await build(d);
    return Printing.layoutPdf(onLayout: (_) async => bytes, name: d.fileName);
  }
}
