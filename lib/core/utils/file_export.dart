import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

class FileExport {
  const FileExport._();

  static Future<void> shareText({
    required String filename,
    required String content,
  }) async {
    await Clipboard.setData(ClipboardData(text: content));
    await SharePlus.instance.share(
      ShareParams(
        text: content,
        subject: filename,
        title: filename,
      ),
    );
  }
}
