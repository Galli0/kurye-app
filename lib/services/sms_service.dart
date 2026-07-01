import 'package:flutter/foundation.dart';
import 'package:telephony/telephony.dart';
import '../providers/order_provider.dart';
import '../utils/tracking_number_extractor.dart';
import '../utils/company_detector.dart';
import 'notification_service.dart';

/// SMS dinleyici servisi - Android için otomatik takip numarası yakalama
class SmsService {
  final Telephony telephony = Telephony.instance;
  final OrderProvider orderProvider;

  SmsService({required this.orderProvider});

  /// SMS dinlemeyi başlat
  Future<bool> startListening() async {
    try {
      // SMS izni kontrol et
      final hasPermission = await telephony.requestPhoneAndSmsPermissions;

      if (hasPermission != true) {
        debugPrint('❌ SMS izni reddedildi');
        return false;
      }

      // SMS listener kaydet
      telephony.listenIncomingSms(
        onNewMessage: _onSmsReceived,
        onBackgroundMessage: _onBackgroundSmsReceived,
      );

      debugPrint('📱 SMS dinleyici başlatıldı');
      return true;
    } catch (e) {
      debugPrint('❌ SMS dinleyici hatası: $e');
      return false;
    }
  }

  /// Gelen SMS işle
  void _onSmsReceived(SmsMessage message) {
    _processSms(message.body ?? '', message.address ?? 'Bilinmeyen');
  }

  /// Arka planda gelen SMS işle
  static void _onBackgroundSmsReceived(SmsMessage message) {
    // Arka plan işlemi için statik metot
    debugPrint('📨 Arka plan SMS alındı: ${message.body}');
  }

  /// SMS içeriğini işle ve sipariş oluştur
  Future<void> _processSms(String smsBody, String sender) async {
    try {
      debugPrint('📨 Yeni SMS: $sender - $smsBody');

      // Takip numarası ara
      final trackingNumber =
          TrackingNumberExtractor.extractTrackingNumber(smsBody);

      if (trackingNumber == null) {
        debugPrint('ℹ️ SMS\'te takip numarası bulunamadı');
        return;
      }

      // Firma adını algıla
      final companyName = CompanyDetector.detectCompany(smsBody);

      debugPrint('✅ Takip numarası bulundu: $trackingNumber');
      if (companyName != null) {
        debugPrint('🏢 Firma algılandı: $companyName');
      }

      // Firebase'e otomatik kaydet
      await orderProvider.addOrder(
        studentName: 'SMS ile eklendi', // Kullanıcı daha sonra düzenleyebilir
        phoneNumber:
            '', // SMS gönderenden alınabilir ama güvenlik nedeniyle boş bırakıyoruz
        dormBlock: 'Belirsiz', // Kullanıcı düzenleyecek
        orderNo: trackingNumber,
        note: 'Otomatik SMS yakalama. Gönderen: $sender',
        companyName: companyName,
      );

      debugPrint('🎉 Sipariş otomatik oluşturuldu: $trackingNumber');

      // Bildirim göster
      await NotificationService().showOrderCapturedNotification(
        trackingNumber: trackingNumber,
        companyName: companyName,
        source: 'SMS',
      );
    } catch (e) {
      debugPrint('❌ SMS işleme hatası: $e');
      // Hata durumunda uygulama çökmesin, sadece log tut
    }
  }

  /// SMS dinlemeyi durdur
  void stopListening() {
    debugPrint('📱 SMS dinleyici durduruldu');
  }
}
