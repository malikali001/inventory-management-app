import 'package:intl/intl.dart';

class Formatters {
  static final _currencyFormat = NumberFormat('#,##0.00');
  static final _quantityFormat = NumberFormat('#,##0.##');
  static final _dateFormat = DateFormat('yyyy-MM-dd');
  static final _displayDateFormat = DateFormat('MMM dd, yyyy');

  static String currency(double value) => _currencyFormat.format(value);
  static String quantity(double value) => _quantityFormat.format(value);
  static String date(DateTime date) => _dateFormat.format(date);
  static String displayDate(String dateStr) {
    try {
      final d = DateTime.parse(dateStr);
      return _displayDateFormat.format(d);
    } catch (_) {
      return dateStr;
    }
  }

  static String dateForDb(DateTime date) => _dateFormat.format(date);
}
