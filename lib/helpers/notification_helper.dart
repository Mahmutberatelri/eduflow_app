import 'dart:async';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'db_helper.dart';

class NotificationHelper {
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/launcher_icon');
    await _notifications.initialize(const InitializationSettings(android: androidSettings));
    
    await _notifications
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> bildirimYolla(int id, String baslik, String icerik) async {
    const details = AndroidNotificationDetails(
      'eduflow_alarm', 
      'EduFlow', 
      importance: Importance.max, 
      priority: Priority.high,
      playSound: true
    );
    await _notifications.show(id, baslik, icerik, const NotificationDetails(android: details));
  }
}

// ARKA PLAN SERVİSİ BAŞLATICISI
Future<void> initializeService() async {
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: false, // Gerçek cihazda sessiz çalışır
    ),
    iosConfiguration: IosConfiguration(),
  );
  service.startService();
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  List<int> gonderilenBildirimler = [];

  // Emülatörün arka plan servisini uyutmaması için 1 dakikalık timer
  Timer.periodic(const Duration(minutes: 1), (timer) async {
    try {
      print("🔍 [ARKA PLAN] 1 dakikalık kontrol başladı...");
      final dersler = await DatabaseHelper.tumDersleriGetirStatik();
      DateTime simdi = DateTime.now();
      
      print("🔍 [ARKA PLAN] Veritabanından çekilen toplam ders sayısı: ${dersler.length}");

      for (var d in dersler) {
        if (d['durum'] == 'Planlandı' && d['tarihSaat'] != null) {
          DateTime dersTarihi = DateTime.parse(d['tarihSaat']);
          
          // Kalan süreyi saniye olarak ölçüyoruz
          int kalanSaniye = dersTarihi.difference(simdi).inSeconds;
          int dersId = d['id'];

          // VS Code terminalinde (Debug Console) saniyeyi canlı izleyelim:
          print("📌 Ders Öğrenci: ${d['adSoyad']} | Kalan Saniye: $kalanSaniye | Hedef Aralık: 1770 - 1830 arası");

          // 30 dakikaya (1800 saniye) 30 saniye kala veya 30 saniye geçe yakalar
          if (kalanSaniye >= 1770 && kalanSaniye <= 1830) {
            if (!gonderilenBildirimler.contains(dersId)) {
               print("🚀 [KOŞUL SAĞLANDI] Bildirim ateşleniyor! Ders ID: $dersId");
               await NotificationHelper.bildirimYolla(
                 dersId + 2000, 
                 "⏰ Ders Hatırlatıcı", 
                 "30 dakika sonra ${d['adSoyad']} ile dersiniz var! Hazırlıkları tamamlamayı unutmayın."
               );
               gonderilenBildirimler.add(dersId);
            }
          }
        }
      }

      // Süresi geçen dersleri hafızadan temizle
      gonderilenBildirimler.removeWhere((id) {
        final targetDers = dersler.firstWhere((element) => element['id'] == id, orElse: () => {});
        if (targetDers.isNotEmpty && targetDers['tarihSaat'] != null) {
          DateTime dersTarihi = DateTime.parse(targetDers['tarihSaat']);
          return dersTarihi.difference(simdi).inSeconds < 0;
        }
        return false;
      });

    } catch (e) { 
      print("❌ [ARKA PLAN HATASI] Kontrol esnasında bir hata oluştu: $e"); 
    }
  });
}