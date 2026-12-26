import 'package:intl/intl.dart';

class Money {
  const Money._();

  static String format(num amount, {String currency = 'INR'}) {
    final symbol = switch (currency) {
      'INR' => '₹',
      'USD' => '\$',
      'GBP' => '£',
      'EUR' => '€',
      'AED' => 'AED ',
      _ => '$currency ',
    };
    final formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: amount % 1 == 0 ? 0 : 2,
    );
    return formatter.format(amount);
  }

  static double round(num value) => (value * 100).round() / 100;
}
