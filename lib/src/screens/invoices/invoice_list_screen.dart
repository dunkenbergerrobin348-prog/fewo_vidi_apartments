
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:printing/printing.dart';

import '../../pdf/invoice_pdf.dart';
import '../../storage/storage.dart';
import '../../utils/utils.dart';

class InvoiceListScreen extends StatelessWidget {
  const InvoiceListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Storage.invoices.listenable(),
      builder: (context, box, _) {
        final invoices = <Map>[];
        for (final k in box.keys) {
          final v = box.get(k);
          if (v is Map) invoices.add(v);
        }
        invoices.sort((a, b) => (b['issueDate'] as String).compareTo(a['issueDate'] as String));

        if (invoices.isEmpty) {
          return const Center(child: Text('Noch keine Rechnungen. Tippe auf „Neu“.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: invoices.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final inv = invoices[i];
            final issue = DateTime.parse(inv['issueDate']);
            final gross = inv['totalGross'] as num;
            final status = inv['status'] as String;

            return Card(
              child: ListTile(
                title: Text('${inv['invoiceNo']} • ${formatMoney(gross)}'),
                subtitle: Text('Datum: ${formatDate(issue)} • Status: $status'),
                trailing: PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'pdf') {
                      final host = Storage.host.get('profile') as Map;
                      final apt = (inv['apartmentSnapshot'] as Map);
                      final cust = (inv['customerSnapshot'] as Map);
                      final wm = inv['watermark'];
                      final pdfBytes = await InvoicePdf.buildPdf(
                        hostProfile: host,
                        apartment: apt,
                        customer: cust,
                        invoice: inv,
                        watermarkBytes: wm,
                      );
                      await Printing.layoutPdf(onLayout: (_) async => pdfBytes);
                      return;
                    }
                    if (v.startsWith('status:')) {
                      final newStatus = v.split(':')[1];
                      inv['status'] = newStatus;
                      await Storage.invoices.put(inv['id'], inv);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'pdf', child: Text('PDF öffnen / drucken')),
                    const PopupMenuDivider(),
                    const PopupMenuItem(value: 'status:Entwurf', child: Text('Status: Entwurf')),
                    const PopupMenuItem(value: 'status:Gesendet', child: Text('Status: Gesendet')),
                    const PopupMenuItem(value: 'status:Bezahlt', child: Text('Status: Bezahlt')),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
