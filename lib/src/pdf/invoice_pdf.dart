
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../utils/utils.dart';

class InvoicePdf {
  static Future<Uint8List> buildPdf({
    required Map hostProfile,
    required Map apartment,
    required Map customer,
    required Map invoice,
    Uint8List? watermarkBytes,
  }) async {
    final doc = pw.Document();

    final issueDate = DateTime.parse(invoice['issueDate'] as String);
    final dueDate = DateTime.parse(invoice['dueDate'] as String);

    final items = (invoice['items'] as List).cast<Map>();
    final vatRate = (invoice['vatRate'] as num).toDouble();

    num netSum = 0;
    for (final it in items) {
      netSum += (it['net'] as num);
    }
    final totals = calcTotals(netSum: netSum, vatRatePercent: vatRate);

    pw.ImageProvider? watermark;
    if (watermarkBytes != null) {
      watermark = pw.MemoryImage(watermarkBytes);
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        build: (context) => [
          pw.Stack(
            children: [
              if (watermark != null)
                pw.Positioned.fill(
                  child: pw.Opacity(
                    opacity: 0.12,
                    child: pw.Center(
                      child: pw.Image(
                        watermark,
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _header(hostProfile, invoice),
                  pw.SizedBox(height: 18),
                  _addresses(hostProfile, customer),
                  pw.SizedBox(height: 18),
                  _meta(invoice, apartment, issueDate, dueDate),
                  pw.SizedBox(height: 18),
                  _itemsTable(items),
                  pw.SizedBox(height: 8),
                  _totals(totals, vatRate),
                  pw.SizedBox(height: 18),
                  _payment(hostProfile, dueDate),
                  pw.SizedBox(height: 10),
                  _foot(hostProfile),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _header(Map host, Map invoice) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              (host['companyName'] ?? 'FeWo Vidi Apartments').toString(),
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Text('${host['street'] ?? ''}'),
            pw.Text('${host['zipCity'] ?? ''}'),
            pw.Text('${host['country'] ?? 'Deutschland'}'),
            if ((host['email'] ?? '').toString().isNotEmpty) pw.Text('E-Mail: ${host['email']}'),
            if ((host['phone'] ?? '').toString().isNotEmpty) pw.Text('Tel.: ${host['phone']}'),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('RECHNUNG', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6),
            pw.Text('Nr.: ${invoice['invoiceNo']}'),
          ],
        ),
      ],
    );
  }

  static pw.Widget _addresses(Map host, Map customer) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Rechnungssteller', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.Text((host['companyName'] ?? '').toString()),
                if ((host['ownerName'] ?? '').toString().isNotEmpty) pw.Text((host['ownerName']).toString()),
                pw.Text((host['street'] ?? '').toString()),
                pw.Text((host['zipCity'] ?? '').toString()),
                pw.Text((host['country'] ?? 'Deutschland').toString()),
                if ((host['ustId'] ?? '').toString().isNotEmpty) pw.Text('USt-IdNr.: ${host['ustId']}'),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey700),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Rechnung an', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 6),
                pw.Text((customer['name'] ?? '').toString()),
                pw.Text((customer['street'] ?? '').toString()),
                pw.Text((customer['zipCity'] ?? '').toString()),
                pw.Text((customer['country'] ?? 'Deutschland').toString()),
                if ((customer['email'] ?? '').toString().isNotEmpty) pw.Text('E-Mail: ${customer['email']}'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _meta(Map invoice, Map apartment, DateTime issueDate, DateTime dueDate) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text('Leistung: Vermietung Ferienwohnung', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('Objekt: ${(apartment['name'] ?? '').toString()}'),
            pw.Text('Zeitraum: ${invoice['period']}'),
          ]),
          pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.end, children: [
            pw.Text('Rechnungsdatum: ${formatDate(issueDate)}'),
            pw.Text('Fällig bis: ${formatDate(dueDate)}'),
            pw.Text('MwSt: ${(invoice['vatRate'] as num).toStringAsFixed(2)} %'),
          ]),
        ],
      ),
    );
  }

  static pw.Widget _itemsTable(List<Map> items) {
    final headers = ['Pos.', 'Beschreibung', 'Menge', 'Einzel (Netto)', 'Summe (Netto)'];
    final data = <List<String>>[];
    for (int i = 0; i < items.length; i++) {
      final it = items[i];
      data.add([
        '${i + 1}',
        (it['desc'] ?? '').toString(),
        (it['qty'] ?? '').toString(),
        formatMoney(it['unitNet'] as num),
        formatMoney(it['net'] as num),
      ]);
    }

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
      cellAlignment: pw.Alignment.centerLeft,
      cellStyle: const pw.TextStyle(fontSize: 10),
      columnWidths: {
        0: const pw.FixedColumnWidth(28),
        2: const pw.FixedColumnWidth(50),
        3: const pw.FixedColumnWidth(80),
        4: const pw.FixedColumnWidth(80),
      },
      cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
    );
  }

  static pw.Widget _totals(Map<String, num> totals, double vatRate) {
    return pw.Align(
      alignment: pw.Alignment.centerRight,
      child: pw.Container(
        width: 260,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey700),
          borderRadius: pw.BorderRadius.circular(6),
        ),
        child: pw.Column(
          children: [
            _totalRow('Zwischensumme (Netto)', totals['net']!),
            pw.SizedBox(height: 4),
            _totalRow('MwSt (${vatRate.toStringAsFixed(2)}%)', totals['vat']!),
            pw.Divider(),
            _totalRow('Gesamt (Brutto)', totals['gross']!, bold: true),
          ],
        ),
      ),
    );
  }

  static pw.Widget _totalRow(String label, num amount, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
        pw.Text(formatMoney(amount), style: pw.TextStyle(fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ],
    );
  }

  static pw.Widget _payment(Map host, DateTime dueDate) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text('Zahlungsbedingungen', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.Text('Bitte überweisen Sie den Rechnungsbetrag bis spätestens ${formatDate(dueDate)}.'),
        if ((host['iban'] ?? '').toString().isNotEmpty)
          pw.Text('IBAN: ${host['iban']}   BIC: ${host['bic'] ?? ''}'),
        if ((host['bankName'] ?? '').toString().isNotEmpty) pw.Text('Bank: ${host['bankName']}'),
      ],
    );
  }

  static pw.Widget _foot(Map host) {
    final parts = <String>[];
    if ((host['companyName'] ?? '').toString().isNotEmpty) parts.add(host['companyName'].toString());
    if ((host['street'] ?? '').toString().isNotEmpty) parts.add(host['street'].toString());
    if ((host['zipCity'] ?? '').toString().isNotEmpty) parts.add(host['zipCity'].toString());
    if ((host['ustId'] ?? '').toString().isNotEmpty) parts.add('USt-IdNr. ${host['ustId']}');

    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      child: pw.Text(
        parts.join(' · '),
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
      ),
    );
  }
}
