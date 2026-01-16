
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../storage/storage.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Map profile;

  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    profile = Map<String, dynamic>.from(Storage.host.get('profile') as Map);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Storage.host.listenable(keys: const ['profile']),
      builder: (context, box, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                _sectionTitle('Gastgeber / Firma'),
                _text('Firmenname', 'companyName'),
                _text('Inhaber (optional)', 'ownerName'),
                _text('Straße & Nr.', 'street'),
                _text('PLZ / Ort', 'zipCity'),
                _text('Land', 'country'),
                _text('USt-IdNr (optional)', 'ustId'),
                const SizedBox(height: 12),
                _sectionTitle('Kontakt'),
                _text('E-Mail', 'email'),
                _text('Telefon', 'phone'),
                const SizedBox(height: 12),
                _sectionTitle('Bank & Zahlung'),
                _text('IBAN', 'iban'),
                _text('BIC', 'bic'),
                _text('Bankname (optional)', 'bankName'),
                _number('Zahlungsziel (Tage)', 'paymentDays'),
                _number('Standard MwSt (%)', 'defaultVatRate'),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () async {
                    if (!_formKey.currentState!.validate()) return;
                    await Storage.host.put('profile', profile);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Gespeichert.')),
                    );
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Speichern'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(String t) => Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(t, style: Theme.of(context).textTheme.titleMedium),
        ),
      );

  Widget _text(String label, String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        initialValue: (profile[key] ?? '').toString(),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        onChanged: (v) => profile[key] = v,
      ),
    );
  }

  Widget _number(String label, String key) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        initialValue: (profile[key] ?? '').toString(),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        keyboardType: TextInputType.number,
        validator: (v) {
          if (v == null || v.trim().isEmpty) return null;
          return num.tryParse(v.replaceAll(',', '.')) == null ? 'Bitte Zahl eingeben' : null;
        },
        onChanged: (v) {
          final parsed = num.tryParse(v.replaceAll(',', '.'));
          if (parsed != null) profile[key] = parsed;
        },
      ),
    );
  }
}
