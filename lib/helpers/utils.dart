import 'package:url_launcher/url_launcher.dart';

class Utils {
  static Future<void> whatsappGonder(String telefon, String mesaj) async {
    String numara = telefon.replaceAll(RegExp(r'[^0-9]'), '');
    if (!numara.startsWith('90') && numara.length == 10) numara = '90$numara';
    final Uri url = Uri.parse("whatsapp://send?phone=$numara&text=${Uri.encodeComponent(mesaj)}");
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      await launchUrl(Uri.parse("https://wa.me/$numara?text=${Uri.encodeComponent(mesaj)}"), mode: LaunchMode.externalApplication);
    }
  }
}