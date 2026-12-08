import 'package:intl/intl.dart';
import '../models/currency_amounts.dart';

class EzbaFormatters {
  static final NumberFormat _numberFormat = NumberFormat('#,##0.##', 'en_US');
  static final DateFormat _dateFormat = DateFormat('yyyy/MM/dd', 'ar');

  static String? roundingNotice(String currency) =>
      CurrencyAmounts.usesHundreds(currency)
          ? 'تُقرّب المبالغ لأقرب 100 ر.ي، وهي أصغر فئة معتمدة في الحساب. ويُوزّع فرق التقريب على الحصص حتى يطابق مجموعها إجمالي المصروف.'
          : null;

  static String formatAmount(double amount, [String currency = 'YER']) {
    return _numberFormat.format(CurrencyAmounts.normalize(amount, currency));
  }

  static String formatCurrency(double amount, [String currency = 'YER']) {
    return '${formatAmount(amount, currency)} $currency';
  }

  static String formatAmountForEditing(double amount, String currency) {
    if (CurrencyAmounts.usesHundreds(currency)) {
      return formatAmount(amount, currency);
    }
    final text = amount.toString();
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  static double? parseAmount(String text) {
    final normalized = text
        .trim()
        .replaceAllMapped(RegExp('[٠-٩۰-۹]'), (match) {
          final char = match.group(0)!;
          final eastern = '٠١٢٣٤٥٦٧٨٩'.indexOf(char);
          return (eastern >= 0 ? eastern : '۰۱۲۳۴۵۶۷۸۹'.indexOf(char)).toString();
        })
        .replaceAll('٬', ',')
        .replaceAll('٫', '.');
    if (!RegExp(r'^(?:(?:\d+|\d{1,3}(?:,\d{3})+)(?:\.\d*)?|\.\d+)$').hasMatch(normalized)) {
      return null;
    }
    final value = double.tryParse(normalized.replaceAll(',', ''));
    return value != null && value.isFinite ? value : null;
  }

  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }
}
