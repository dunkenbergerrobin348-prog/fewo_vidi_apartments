
import 'dart:typed_data';
import 'package:hive/hive.dart';

import '../storage/storage.dart';
import '../utils/utils.dart';

class InvoiceRepository {
  static Future<List<Map>> listInvoices() async {
    final list = <Map>[];
    for (final key in Storage.invoices.keys) {
      final v = Storage.invoices.get(key);
      if (v is Map) list.add(v);
    }
    list.sort((a, b) => (b['issueDate'] as String).compareTo(a['issueDate'] as String));
    return list;
  }

  static Future<void> upsertInvoice(Map invoice) async {
    await Storage.invoices.put(invoice['id'], invoice);
  }

  static Future<Map> createInvoice({
    required Map hostProfile,
    required Map apartment,
    required Map customer,
    required DateTime checkIn,
    required DateTime checkOut,
    required num nightlyRateNet,
    required num cleaningNet,
    required num cityTaxNet,
    required num discountNet,
    required num vatRate,
    Uint8List? watermarkBytes,
  }) async {
    final invoiceNo = await nextInvoiceNumber();
    final issueDate = DateTime.now();
    final dueDate = addDays(issueDate, (hostProfile['paymentDays'] as int?) ?? 14);

    final nights = nightsBetween(checkIn, checkOut);
    final pos1Net = nights * nightlyRateNet;

    final items = <Map<String, dynamic>>[
      {
        'desc': 'Übernachtung (${nights.toString()} Nächte)',
        'qty': nights,
        'unitNet': nightlyRateNet,
        'net': pos1Net,
      },
    ];

    if (cleaningNet > 0) {
      items.add({'desc': 'Reinigungsgebühr', 'qty': 1, 'unitNet': cleaningNet, 'net': cleaningNet});
    }
    if (cityTaxNet > 0) {
      items.add({'desc': 'Kurtaxe/Ortstaxe', 'qty': 1, 'unitNet': cityTaxNet, 'net': cityTaxNet});
    }
    if (discountNet > 0) {
      items.add({'desc': 'Rabatt', 'qty': 1, 'unitNet': -discountNet, 'net': -discountNet});
    }

    num netSum = 0;
    for (final it in items) netSum += (it['net'] as num);
    final totals = calcTotals(netSum: netSum, vatRatePercent: vatRate);

    final inv = <String, dynamic>{
      'id': 'inv_${DateTime.now().microsecondsSinceEpoch}',
      'invoiceNo': invoiceNo,
      'issueDate': issueDate.toIso8601String(),
      'dueDate': dueDate.toIso8601String(),
      'status': 'Entwurf',
      'apartmentId': apartment['id'],
      'customerId': customer['id'],
      'apartmentSnapshot': apartment,
      'customerSnapshot': customer,
      'period': '${formatDate(checkIn)} - ${formatDate(checkOut)}',
      'vatRate': vatRate,
      'items': items,
      'totalNet': totals['net'],
      'vatAmount': totals['vat'],
      'totalGross': totals['gross'],
      'watermark': watermarkBytes == null ? null : watermarkBytes, // stored as Uint8List
    };

    await upsertInvoice(inv);
    return inv;
  }
}
