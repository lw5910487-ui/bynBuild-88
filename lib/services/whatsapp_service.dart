import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';

class WhatsappService {
  static String statusLabel(String status) {
    switch (status) {
      case 'absent':
        return 'غائب';
      case 'late':
        return 'متأخر';
      default:
        return 'حاضر';
    }
  }

  /// تجهيز رسالة واتساب وفتحها مباشرة على رقم ولي الأمر
  static Future<bool> sendToParent({
    required String phone,
    required String studentName,
    required String date,
    required String status,
    required SchoolSettings settings,
  }) async {
    final message = settings.whatsappTemplate
        .replaceAll('{name}', studentName)
        .replaceAll('{date}', date)
        .replaceAll('{status}', statusLabel(status));
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$digits?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(uri)) {
      return launchUrl(uri, mode: LaunchMode.externalApplication);
    }
    return false;
  }
}
