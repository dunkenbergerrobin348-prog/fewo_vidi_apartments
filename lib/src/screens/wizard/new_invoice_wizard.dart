import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../pdf/invoice_pdf.dart';
import '../../repo/invoice_repository.dart';
import '../../storage/storage.dart';
import '../../utils/utils.dart';

class NewInvoiceWizard extends StatefulWidget {
  const NewInvoiceWizard({super.key});

  @override
  State<NewInvoiceWizard> createState() => _NewInvoiceWizardState();
}

class _NewInvoiceWizardState extends State<NewInvoiceWizard> {
  final _formKey = GlobalKey<FormState>();

  String? apartmentId;
  String? customerId;

  DateTime checkIn = DateTime.now();
  DateTime checkOut = DateTime.now().add(const Duration(days: 7));

  final nightlyCtrl = TextEditingController(text: '100');
  final cleaningCtrl = TextEditingController(text: '0');
  final cityTaxCtrl = TextEditingController(text: '0');
  final discountCtrl = TextEditingController(text: '0');

  double vatRate = 19.0;

  Uint8List? watermarkBytes;
  String? watermarkName;



  @override
  void initState() {
    super.initState();

    final host = Storage.host.get('profile') as Map?;
    if (host != null) {
      vatRate = ((host['defaultVatRate'] as num?) ?? 19).toDouble();
    }

    // Defaults aus bestehenden Datensätzen
    if (Storage.apartments.isNotEmpty) {
      final first = Storage.apartments.get(Storage.apartments.keys.first);
      if (first is Map) apartmentId = first['id']?.toString();
    }
    if (Storage.customers.isNotEmpty) {
      final first = Storage.customers.get(Storage.customers.keys.first);
      if (first is Map) customerId = first['id']?.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    // StreamBuilder: baut neu, wenn Hive-Boxen Events schicken
    return StreamBuilder<void>(
      stream: _watchAll(),
      builder: (context, snapshot) {
        final host = (Storage.host.get('profile') as Map?) ?? {};

        // Apartments lesen
        final apartments = <Map>[];
        for (final k in Storage.apartments.keys) {
          final v = Storage.apartments.get(k);
          if (v is Map) apartments.add(v);
        }

        // Customers lesen
        final customers = <Map>[];
        for (final k in Storage.customers.keys) {
          final v = Storage.customers.get(k);
          if (v is Map) customers.add(v);
        }

        // Fallback falls nix ausgewählt
        apartmentId ??= apartments.isNotEmpty ? apartments.first['id']?.toString() : null;
        customerId ??= customers.isNotEmpty ? customers.first['id']?.toString() : null;

        Map? selectedApartment;
        for (final a in apartments) {
          if (a['id']?.toString() == apartmentId) {
            selectedApartment = a;
            break;
          }
        }

        Map? selectedCustomer;
        for (final c in customers) {
          if (c['id']?.toString() == customerId) {
            selectedCustomer = c;
            break;
          }
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Neue Rechnung', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),

                DropdownButtonFormField<Map>(
                  value: selectedApartment,
                  decoration: const InputDecoration(
                    labelText: 'Ferienwohnung',
                    border: OutlineInputBorder(),
                  ),
                  items: apartments
                      .map(
                        (a) => DropdownMenuItem<Map>(
                          value: a,
                          child: Text((a['name'] ?? '').toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (m) => setState(() => apartmentId = m?['id']?.toString()),
                ),
                const SizedBox(height: 10),

                DropdownButtonFormField<Map>(
                  value: selectedCustomer,
                  decoration: const InputDecoration(
                    labelText: 'Kunde / Gast',
                    border: OutlineInputBorder(),
                  ),
                  items: customers
                      .map(
                        (c) => DropdownMenuItem<Map>(
                          value: c,
                          child: Text((c['name'] ?? '').toString()),
                        ),
                      )
                      .toList(),
                  onChanged: (m) => setState(() => customerId = m?['id']?.toString()),
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _datePicker(
                        label: 'Check-in',
                        value: checkIn,
                        onChanged: (d) => setState(() => checkIn = d),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _datePicker(
                        label: 'Check-out',
                        value: checkOut,
                        onChanged: (d) => setState(() => checkOut = d),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(child: _moneyField('Preis pro Nacht (Netto)', nightlyCtrl)),
                    const SizedBox(width: 10),
                    Expanded(child: _moneyField('Reinigung (Netto)', cleaningCtrl)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _moneyField('Kurtaxe (Netto)', cityTaxCtrl)),
                    const SizedBox(width: 10),
                    Expanded(child: _moneyField('Rabatt (Netto)', discountCtrl)),
                  ],
                ),

                const SizedBox(height: 10),
                DropdownButtonFormField<double>(
                  value: vatRate,
                  decoration: const InputDecoration(
                    labelText: 'MwSt-Satz (%)',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: 7.0, child: Text('7%')),
                    DropdownMenuItem(value: 19.0, child: Text('19%')),
                    DropdownMenuItem(value: 0.0, child: Text('0% (steuerfrei)')),
                  ],
                  onChanged: (v) => setState(() => vatRate = v ?? vatRate),
                ),

                const SizedBox(height: 14),
                _watermarkCard(),
                const SizedBox(height: 14),
                _previewTotals(),

                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: (apartmentId == null || customerId == null)
                        ? null
                        : () async => _createAndOpenPdf(host, selectedApartment, selectedCustomer),
                    icon: const Icon(Icons.picture_as_pdf),
                    label: const Text('Rechnung erstellen & PDF öffnen'),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Zahlungsziel: ${host['paymentDays'] ?? 14} Tage • Text: „Vermietung Ferienwohnung“ • USt-IdNr optional',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Merged watch streams without extra packages.
  Stream<void> _watchAll() async* {
    // initial build
    yield null;

    // merge 3 streams manually
    final c = StreamController<void>();
    final subs = <StreamSubscription>[
      Storage.apartments.watch().listen((_) => c.add(null)),
      Storage.customers.watch().listen((_) => c.add(null)),
      Storage.host.watch(key: 'profile').listen((_) => c.add(null)),
    ];

    yield* c.stream;

    // ignore: unreachable_from_main
    for (final s in subs) {
      await s.cancel();
    }
    // ignore: unreachable_from_main
    await c.close();
  }

  Widget _watermarkCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.water_drop_outlined),
                const SizedBox(width: 8),
                Text('Wasserzeichen (JPG/PNG)', style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              watermarkBytes == null
                  ? 'Kein Wasserzeichen ausgewählt.'
                  : 'Ausgewählt: ${watermarkName ?? 'Bild'} (wird transparent im PDF als Hintergrund dargestellt)',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: () async {
                    final res = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: const ['jpg', 'jpeg', 'png'],
                      withData: true,
                    );
                    if (res == null || res.files.isEmpty) return;
                    final f = res.files.first;
                    if (f.bytes == null) return;
                    setState(() {
                      watermarkBytes = f.bytes!;
                      watermarkName = f.name;
                    });
                  },
                  icon: const Icon(Icons.image_search),
                  label: const Text('Bild auswählen'),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: watermarkBytes == null
                      ? null
                      : () => setState(() {
                            watermarkBytes = null;
                            watermarkName = null;
                          }),
                  child: const Text('Entfernen'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _previewTotals() {
    final nights = nightsBetween(checkIn, checkOut);
    final nightly = _parseNum(nightlyCtrl.text);
    final cleaning = _parseNum(cleaningCtrl.text);
    final city = _parseNum(cityTaxCtrl.text);
    final disc = _parseNum(discountCtrl.text);

    final net = nights * nightly + cleaning + city - disc;
    final totals = calcTotals(netSum: net, vatRatePercent: vatRate);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Vorschau', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Nächte: $nights'),
            Text('Netto: ${formatMoney(totals['net']!)}'),
            Text('MwSt (${vatRate.toStringAsFixed(2)}%): ${formatMoney(totals['vat']!)}'),
            Text('Brutto: ${formatMoney(totals['gross']!)}'),
          ],
        ),
      ),
    );
  }

  Widget _moneyField(String label, TextEditingController ctrl) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      keyboardType: TextInputType.number,
      validator: (v) {
        if (v == null || v.trim().isEmpty) return null;
        return num.tryParse(v.replaceAll(',', '.')) == null ? 'Bitte Zahl eingeben' : null;
      },
    );
  }

  num _parseNum(String v) => num.tryParse(v.replaceAll(',', '.')) ?? 0;

  Future<void> _createAndOpenPdf(Map host, Map? aptSel, Map? custSel) async {
    if (!_formKey.currentState!.validate()) return;
    if (apartmentId == null || customerId == null) return;

    final apartment = Map<String, dynamic>.from(aptSel ?? (Storage.apartments.get(apartmentId) as Map));
    final customer = Map<String, dynamic>.from(custSel ?? (Storage.customers.get(customerId) as Map));

    final inv = await InvoiceRepository.createInvoice(
      hostProfile: host,
      apartment: apartment,
      customer: customer,
      checkIn: checkIn,
      checkOut: checkOut,
      nightlyRateNet: _parseNum(nightlyCtrl.text),
      cleaningNet: _parseNum(cleaningCtrl.text),
      cityTaxNet: _parseNum(cityTaxCtrl.text),
      discountNet: _parseNum(discountCtrl.text),
      vatRate: vatRate,
      watermarkBytes: watermarkBytes,
    );

    final pdfBytes = await InvoicePdf.buildPdf(
      hostProfile: host,
      apartment: apartment,
      customer: customer,
      invoice: inv,
      watermarkBytes: watermarkBytes,
    );

    await Printing.layoutPdf(onLayout: (_) async => pdfBytes);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Rechnung ${inv['invoiceNo']} gespeichert.')),
    );
  }

  Widget _datePicker({
    required String label,
    required DateTime value,
    required ValueChanged<DateTime> onChanged,
  }) {
    return InkWell(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
          initialDate: value,
        );
        if (picked != null) onChanged(picked);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        child: Text(formatDate(value)),
      ),
    );
  }
}
