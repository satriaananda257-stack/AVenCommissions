import 'package:intl/intl.dart';

final _idrFormat = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp',
  decimalDigits: 0,
);

String formatIDR(dynamic price) {
  if (price == null) return 'Rp0';
  final num value = num.tryParse(price.toString()) ?? 0;
  return _idrFormat.format(value);
}






