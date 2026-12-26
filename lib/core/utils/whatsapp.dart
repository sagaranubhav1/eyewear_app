import 'package:url_launcher/url_launcher.dart';

class WhatsApp {
  const WhatsApp._();

  static Future<void> send({
    required String phone,
    required String message,
  }) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse(
      'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static String receipt({
    required String shopName,
    required String invoice,
    required String total,
    required String balance,
  }) {
    return 'Hello from $shopName. Invoice $invoice is ready. Total $total. Balance due $balance.';
  }

  static String ready({
    required String shopName,
    required String job,
    required String balance,
  }) {
    return 'Hello from $shopName. Your glasses $job are ready for collection. Balance due $balance.';
  }

  static String recall({
    required String shopName,
    required String name,
  }) {
    return 'Hello $name, this is $shopName. Your eye test recall is due. Reply to book a slot.';
  }

  static String paymentDue({
    required String shopName,
    required String invoice,
    required String balance,
  }) {
    return 'Hello from $shopName. A balance of $balance is still due on invoice $invoice.';
  }
}
