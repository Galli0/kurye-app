import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Local push notification servisi
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Bildirim servisini başlat
  Future<bool> initialize() async {
    if (_initialized) return true;

    try {
      // Android ayarları
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS ayarları
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const settings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      final initialized = await _notifications.initialize(
        settings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      if (initialized == true) {
        await _createNotificationChannels();
        _initialized = true;
        debugPrint('✅ Notification service initialized');
        return true;
      }

      return false;
    } catch (e) {
      debugPrint('❌ Notification initialization error: $e');
      return false;
    }
  }

  /// Bildirim channel'larını oluştur (Android)
  Future<void> _createNotificationChannels() async {
    // Yüksek öncelikli channel (SMS/Clipboard yakalama)
    const highPriorityChannel = AndroidNotificationChannel(
      'order_captured',
      'Sipariş Yakalama',
      description:
          'SMS ve clipboard\'tan otomatik sipariş yakalama bildirimleri',
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    // Orta öncelikli channel (Sipariş durumu)
    const mediumPriorityChannel = AndroidNotificationChannel(
      'order_status',
      'Sipariş Durumu',
      description: 'Sipariş kabul ve red bildirimleri',
      importance: Importance.defaultImportance,
      playSound: true,
    );

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(highPriorityChannel);

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(mediumPriorityChannel);
  }

  /// Bildirime tıklanınca
  void _onNotificationTapped(NotificationResponse response) {
    debugPrint('📱 Notification tapped: ${response.payload}');
    // Buraya navigation logic eklenebilir
  }

  /// SMS/Clipboard yakalama bildirimi
  Future<void> showOrderCapturedNotification({
    required String trackingNumber,
    String? companyName,
    required String source, // 'SMS' veya 'Clipboard'
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final companyText = companyName != null ? ' - $companyName' : '';

    const androidDetails = AndroidNotificationDetails(
      'order_captured',
      'Sipariş Yakalama',
      channelDescription: 'Otomatik sipariş yakalama bildirimleri',
      importance: Importance.high,
      priority: Priority.high,
      ticker: 'Yeni sipariş yakalandı',
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // Unique ID
      '📦 Yeni Sipariş Yakalandı',
      '$source$companyText: $trackingNumber',
      details,
      payload: 'order_captured:$trackingNumber',
    );

    debugPrint('🔔 Notification shown: $source - $trackingNumber');
  }

  /// Sipariş kabul bildirimi
  Future<void> showOrderAcceptedNotification({
    required String trackingNumber,
    String? companyName,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final companyText = companyName != null ? ' ($companyName)' : '';

    const androidDetails = AndroidNotificationDetails(
      'order_status',
      'Sipariş Durumu',
      channelDescription: 'Sipariş durum bildirimleri',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '✅ Sipariş Kabul Edildi',
      'Paketiniz$companyText güvenlikte bekliyor: $trackingNumber',
      details,
      payload: 'order_accepted:$trackingNumber',
    );
  }

  /// Sipariş red bildirimi
  Future<void> showOrderRejectedNotification({
    required String trackingNumber,
    String? rejectionReason,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final reasonText = rejectionReason != null ? ': $rejectionReason' : '';

    const androidDetails = AndroidNotificationDetails(
      'order_status',
      'Sipariş Durumu',
      channelDescription: 'Sipariş durum bildirimleri',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      '❌ Sipariş Reddedildi',
      'Paketiniz reddedildi$reasonText - $trackingNumber',
      details,
      payload: 'order_rejected:$trackingNumber',
    );
  }

  /// Paket teslim alındı bildirimi (NEW)
  Future<void> showPackageDeliveredNotification({
    required String orderId,
    required String packageDescription,
    required String dormBlock,
  }) async {
    if (!_initialized) {
      await initialize();
    }

    final androidDetails = AndroidNotificationDetails(
      'package_delivery',
      'Paket Teslim',
      channelDescription: 'Paket teslim alındığında bildirim gönderir',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      orderId.hashCode, // Unique ID based on order
      '📦 Paketiniz Teslim Alındı!',
      '$packageDescription - $dormBlock',
      details,
      payload: 'order_delivered:$orderId',
    );

    debugPrint('✅ Delivery notification sent for: $packageDescription');
  }

  /// Tüm bildirimleri temizle
  Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}
