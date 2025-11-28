import 'package:url_launcher/url_launcher.dart';
import '../models/user_settings.dart';

class MessageService {
  Future<bool> sendMessage(ContactChannel channel, String message) async {
    Uri uri;
    switch (channel.type) {
      case ContactType.sms:
        // SMS body encoding can be tricky across platforms
        uri = Uri(
          scheme: 'sms',
          path: channel.value,
          queryParameters: {'body': message},
        );
        break;
      case ContactType.whatsapp:
        // WhatsApp format: https://wa.me/number?text=encodedtext
        // Number should be in international format without + or 00
        String phone = channel.value.replaceAll(RegExp(r'[^\d]'), '');
        uri = Uri.parse(
          'https://wa.me/$phone?text=${Uri.encodeComponent(message)}',
        );
        break;
      case ContactType.email:
        uri = Uri(
          scheme: 'mailto',
          path: channel.value,
          queryParameters: {'subject': 'Status Update', 'body': message},
        );
        break;
      case ContactType.telegram:
        // Telegram share link
        uri = Uri.parse(
          'https://t.me/share/url?url=&text=${Uri.encodeComponent(message)}',
        );
        break;
      case ContactType.signal:
        // Signal custom scheme (may not work on all devices/web)
        uri = Uri.parse('signal://send?text=${Uri.encodeComponent(message)}');
        break;
    }

    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      // Fallback for some web cases or specific schemes
      try {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e) {
        return false;
      }
    }
  }
}
