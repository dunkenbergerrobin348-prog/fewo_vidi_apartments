
import 'package:intl/intl.dart';
import 'package:hive/hive.dart';

String formatDate(DateTime d) => DateFormat('dd.MM.yyyy').format(d);
String formatMoney(num v) => NumberFormat.currency(locale: 'de_DE', symbol: '€').format(v);

/// Invoice number: YYYY-0001 ...
Future<String> nextInvoiceNumber() async {
  final now = DateTime.now();
  final year = now.year.toString();
  final box = Hive.box('counters');
  final key = 'invoice_$year';
  final current = (box.get(key) as int?) ?? 0;
  final next = current + 1;
  await box.put(key, next);
  final seq = next.toString().padLeft(4, '0');
  return '$year-$seq';
}

DateTime addDays(DateTime d, int days) => d.add(Duration(days: days));

num nightsBetween(DateTime checkIn, DateTime checkOut) {
  final diff = checkOut.difference(checkIn).inDays;
  return diff <= 0 ? 1 : diff;
}

Map<String, num> calcTotals({
  required num netSum,
  required num vatRatePercent,
}) {
  final vat = netSum * (vatRatePercent / 100.0);
  final gross = netSum + vat;
  return {'net': netSum, 'vat': vat, 'gross': gross};
}
