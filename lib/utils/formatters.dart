import 'package:intl/intl.dart';

class EzbaFormatters {
  static final NumberFormat _numberFormat = NumberFormat('#,##0.##', 'en_US');
  static final NumberFormat _displayNumberFormat = NumberFormat('#,##0', 'en_US');
  static final DateFormat _dateFormat = DateFormat('yyyy/MM/dd', 'ar');

  static String formatAmount(double amount) {
    if (amount == amount.roundToDouble()) {
      return NumberFormat('#,##0', 'en_US').format(amount);
    }
    return _numberFormat.format(amount);
  }

  static String formatCurrency(double amount, [String currency = 'YER']) {
    return '${formatAmount(amount)} $currency';
  }

  /// Rounds only the number shown on screen; don't use for input or exports.
  static String formatDisplayAmount(double amount) {
    final rounded = (amount / 100).roundToDouble() * 100;
    return _displayNumberFormat.format(rounded == 0 ? 0 : rounded);
  }

  static String formatDisplayCurrency(double amount, [String currency = 'YER']) {
    return '${formatDisplayAmount(amount)} $currency';
  }

  /// Keeps saved decimal values when a user opens and saves an edit form.
  static String formatAmountForEditing(double amount) {
    final text = amount.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }
}
