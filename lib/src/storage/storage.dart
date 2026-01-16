
import 'package:hive/hive.dart';

class Storage {
  static const String boxHost = 'host';
  static const String boxApartments = 'apartments';
  static const String boxCustomers = 'customers';
  static const String boxInvoices = 'invoices';
  static const String boxCounters = 'counters';

  static late Box host;
  static late Box apartments;
  static late Box customers;
  static late Box invoices;
  static late Box counters;

  static Future<void> init() async {
    host = await Hive.openBox(boxHost);
    apartments = await Hive.openBox(boxApartments);
    customers = await Hive.openBox(boxCustomers);
    invoices = await Hive.openBox(boxInvoices);
    counters = await Hive.openBox(boxCounters);

    // Seed defaults if empty
    if (host.get('profile') == null) {
      host.put('profile', {
        'companyName': 'FeWo Vidi Apartments',
        'ownerName': '',
        'street': '',
        'zipCity': '',
        'country': 'Deutschland',
        'ustId': '',
        'iban': '',
        'bic': '',
        'bankName': '',
        'email': '',
        'phone': '',
        'paymentDays': 14,
        'defaultVatRate': 19.0,
      });
    }

    if (apartments.isEmpty) {
      await apartments.put('apt_1', {
        'id': 'apt_1',
        'name': 'Apartment 1',
        'street': '',
        'zipCity': '',
        'country': 'Deutschland',
      });
    }

    if (customers.isEmpty) {
      await customers.put('cust_1', {
        'id': 'cust_1',
        'name': 'Max Mustermann',
        'street': '',
        'zipCity': '',
        'country': 'Deutschland',
        'email': '',
      });
    }
  }
}
