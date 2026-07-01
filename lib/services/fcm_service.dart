import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';

/// FCM Service - Push notification yönetimi
class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get token => _fcmToken;

  /// FCM servisini başlat
  Future<void> initialize() async {
    // Notification izni iste (iOS ve Android 13+)
    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint('🔔 FCM İzin durumu: ${settings.authorizationStatus}');

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // FCM token'ı al
      _fcmToken = await _firebaseMessaging.getToken();
      debugPrint('📱 FCM Token: $_fcmToken');

      // Token yenilendiğinde dinle
      _firebaseMessaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        debugPrint('🔄 FCM Token yenilendi: $newToken');
        // TODO: Yeni token'ı Firestore'a kaydet
      });

      // Local notifications'ı başlat
      await _initializeLocalNotifications();

      // Foreground mesajları dinle
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Background/Terminated mesajları dinle
      FirebaseMessaging.onMessageOpenedApp.listen(_handleBackgroundMessage);
    }
  }

  /// Local notifications'ı başlat
  Future<void> _initializeLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@drawable/ic_notification');
    const iosSettings = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _handleNotificationTap,
    );

    // Android notification channel oluştur
    const channel = AndroidNotificationChannel(
      'kurye_notifications',
      'Kurye Bildirimleri',
      description: 'Paket onay ve red bildirimleri',
      importance: Importance.high,
      enableVibration: true,
      playSound: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Foreground mesajları ele al (uygulama açıkken)
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('📨 Foreground mesaj geldi: ${message.notification?.title}');

    // Local notification göster
    _showLocalNotification(message);
  }

  /// Background mesajları ele al (notification tıklandığında)
  void _handleBackgroundMessage(RemoteMessage message) {
    debugPrint('📬 Background mesaj açıldı: ${message.notification?.title}');
    // TODO: Sipariş detay ekranına yönlendir
  }

  /// Notification tıklandığında
  void _handleNotificationTap(NotificationResponse response) {
    debugPrint('👆 Notification tıklandı: ${response.payload}');
    // TODO: İlgili ekrana yönlendir
  }

  /// Local notification göster
  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    const androidDetails = AndroidNotificationDetails(
      'kurye_notifications',
      'Kurye Bildirimleri',
      channelDescription: 'Paket onay ve red bildirimleri',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@drawable/ic_notification',
      enableVibration: true,
      playSound: true,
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

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      details,
      payload: message.data.toString(),
    );
  }
}

/// Background message handler (top-level function olmalı)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('🔇 Background mesaj: ${message.notification?.title}');
  // Firebase başlatılmış olmalı
}
