import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import '../models/order.dart';
import '../models/history_item.dart';
import '../utils/input_sanitizer.dart';
import '../services/student_auth_service.dart';

/// OrderProvider - Sipariş durumlarını yöneten Provider sınıfı (Firestore entegrasyonu)
class OrderProvider extends ChangeNotifier {
  final List<Order> _orders = [];
  final List<OrderNotification> _notifications = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Firestore referansı
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _ordersSubscription;

  // === GETTERS ===

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  List<OrderNotification> get notifications =>
      List.unmodifiable(_notifications);
  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  /// Bekleyen siparişleri getir (Güvenlik ekranı için)
  List<Order> get pendingOrders =>
      _orders.where((order) => order.status == OrderStatus.bekleniyor).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Kabul edilmiş siparişleri getir
  List<Order> get acceptedOrders =>
      _orders.where((order) => order.status == OrderStatus.kabulEdildi).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Henüz görüntülenmemiş kabul edilmiş siparişler (badge için)
  List<Order> get unviewedAcceptedOrders =>
      _orders.where((order) => order.hasNewNotification).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Görüntülenmemiş kabul edilmiş sipariş sayısı
  int get unviewedAcceptedCount => unviewedAcceptedOrders.length;

  /// Reddedilmiş siparişleri getir
  List<Order> get rejectedOrders =>
      _orders.where((order) => order.status == OrderStatus.reddedildi).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Duruma göre siparişleri getir
  List<Order> ordersByStatus(OrderStatus status) =>
      _orders.where((order) => order.status == status).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// Tüm siparişleri getir
  List<Order> get allOrders => List.unmodifiable(_orders);

  /// Bekleyen sipariş sayısı
  int get pendingCount => pendingOrders.length;

  // === LOADING & ERROR HELPERS ===

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // === FIRESTORE STREAM ===

  /// Firestore'dan siparişleri dinlemeye başla
  /// OWASP A01: Broken Access Control - University filter enforced
  void startListening() async {
    _setLoading(true);

    // Get user's university for filtering (OWASP: Data isolation)
    final userUniversity = await StudentAuthService().getUserUniversity();

    if (userUniversity == null) {
      _setError('Kullanıcı üniversite bilgisi bulunamadı');
      _setLoading(false);
      return;
    }

    _ordersSubscription?.cancel();
    _ordersSubscription = _firestore
        .collection('orders')
        .where('university', isEqualTo: userUniversity) // ENFORCED FILTER
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _orders.clear();
        for (var doc in snapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id; // Firestore document ID'sini ekle
          try {
            _orders.add(Order.fromJson(data));
          } catch (e) {
            debugPrint('⚠️ Sipariş parse hatası');
            // OWASP A09: Don't leak sensitive error info
          }
        }
        _setLoading(false);
        notifyListeners();
        debugPrint(
            '📦 ${_orders.length} sipariş yüklendi (Üniversite: $userUniversity)');
      },
      onError: (error) {
        _setError('Siparişler yüklenirken hata oluştu');
        _setLoading(false);
        // OWASP A09: Log detailed errors server-side only, show generic to user
        debugPrint('❌ Firestore hatası: $error');
      },
    );
  }

  /// Firestore dinlemeyi durdur
  void stopListening() {
    _ordersSubscription?.cancel();
    _ordersSubscription = null;
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }

  // === NOTIFICATION OPERATIONS ===

  void _addNotification({
    required String orderId,
    required String message,
    required NotificationType type,
  }) {
    final notification = OrderNotification(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      orderId: orderId,
      message: message,
      type: type,
      createdAt: DateTime.now(),
    );
    _notifications.insert(0, notification);
    notifyListeners();
  }

  void markNotificationAsRead(String notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index].isRead = true;
      notifyListeners();
    }
  }

  void markAllNotificationsAsRead() {
    for (var notification in _notifications) {
      notification.isRead = true;
    }
    // Aynı zamanda kabul edilmiş siparişleri de görüntülenmiş olarak işaretle
    _markAllAcceptedOrdersAsViewed();
    notifyListeners();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }

  /// Tek bir siparişi görüntülenmiş olarak işaretle (Firestore'a yaz)
  Future<void> markOrderAsViewed(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'isNotificationViewed': true,
      });
      debugPrint('👁️ Sipariş görüntülendi: $orderId');
    } catch (e) {
      debugPrint('❌ Görüntüleme güncellenemedi: $e');
    }
  }

  /// Tüm kabul edilmiş siparişleri görüntülenmiş olarak işaretle
  Future<void> _markAllAcceptedOrdersAsViewed() async {
    final batch = _firestore.batch();

    for (var order in _orders) {
      if (order.status == OrderStatus.kabulEdildi &&
          !order.isNotificationViewed) {
        final docRef = _firestore.collection('orders').doc(order.id);
        batch.update(docRef, {'isNotificationViewed': true});
      }
    }

    try {
      await batch.commit();
      debugPrint('👁️ Tüm bildirimler okundu olarak işaretlendi');
    } catch (e) {
      debugPrint('❌ Toplu güncelleme hatası: $e');
    }
  }

  // === ORDER OPERATIONS (FIRESTORE) ===

  /// Legacy loadOrders - artık startListening kullanılmalı
  Future<void> loadOrders() async {
    startListening();
  }

  /// Yeni sipariş ekle (Firestore'a yaz)
  /// OWASP A03: Injection Prevention - Input sanitization
  Future<void> addOrder({
    required String studentName,
    required String phoneNumber,
    required String dormBlock,
    required String orderNo,
    String note = '',
    String? companyName, // Firma adı (opsiyonel)
    String? studentNo, // Öğrenci numarası (opsiyonel)
  }) async {
    try {
      // OWASP A03: Sanitize and validate all inputs
      final sanitized = InputSanitizer.sanitizeOrderInput(
        studentName: studentName,
        phoneNumber: phoneNumber,
        dormBlock: dormBlock,
        orderNo: orderNo,
        note: note,
      );

      // Get user's university (OWASP A01: Ensure university field is set correctly)
      final userUniversity = await StudentAuthService()
          .getUserUniversity()
          .timeout(const Duration(seconds: 5));

      if (userUniversity == null) {
        _setError('Kullanıcı üniversite bilgisi bulunamadı');
        return;
      }

      final order = Order(
        id: '', // Firestore kendi ID'sini atayacak
        studentName: sanitized['studentName']!,
        phoneNumber: sanitized['phoneNumber']!,
        dormBlock: sanitized['dormBlock']!,
        orderNo: sanitized['orderNo']!,
        note: sanitized['note']!,
        createdAt: DateTime.now(),
        status: OrderStatus.bekleniyor,
        companyName: companyName != null
            ? InputSanitizer.sanitizeText(companyName)
            : null,
      );

      final orderData = order.toJson();
      orderData['university'] =
          userUniversity; // ENFORCED: Add university field

      // Öğrenci numarasını ek olarak kaydet
      if (studentNo != null && studentNo.isNotEmpty) {
        orderData['studentNo'] = InputSanitizer.sanitizeText(studentNo);
      }

      final docRef = await _firestore
          .collection('orders')
          .add(orderData)
          .timeout(const Duration(seconds: 5));

      debugPrint('📦 Yeni sipariş eklendi: ${docRef.id}');
      if (companyName != null) {
        debugPrint('🏢 Firma: $companyName');
      }
    } on TimeoutException {
      _setError('⏱️ Bağlantı zaman aşımına uğradı');
      debugPrint('⏱️ Firestore timeout: Sipariş eklenemedi');
      rethrow; // UI'da yakalanabilmesi için yeniden fırlat
    } on SecurityException catch (e) {
      // OWASP A09: Don't leak security details to user
      _setError('Geçersiz girdi tespit edildi');
      debugPrint('🔒 Security exception: $e');
    } catch (e) {
      _setError('Sipariş eklenirken hata oluştu');
      debugPrint('❌ Sipariş ekleme hatası: $e');
    }
  }

  /// Siparişi düzenle (Firestore'a yaz)
  Future<bool> editOrder({
    required String orderId,
    String? phoneNumber,
    String? note,
  }) async {
    try {
      final updates = <String, dynamic>{
        'isEdited': true,
        'editedAt': DateTime.now().toIso8601String(),
      };

      if (phoneNumber != null) updates['phoneNumber'] = phoneNumber;
      if (note != null) updates['note'] = note;

      await _firestore.collection('orders').doc(orderId).update(updates);
      debugPrint('✏️ Sipariş düzenlendi: $orderId');
      return true;
    } catch (e) {
      _setError('Sipariş düzenlenemedi: $e');
      debugPrint('❌ Düzenleme hatası: $e');
      return false;
    }
  }

  /// Siparişi kabul et (Firestore'a yaz)
  Future<void> acceptOrder(String orderId,
      {bool sendNotification = true}) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'kabulEdildi',
        'confirmedAt': DateTime.now().toIso8601String(),
        'notificationSent': sendNotification,
        'isNotificationViewed': false, // Öğrenci henüz görmedi
      });

      // Local notification ekle (öğrenci için)
      final order = _orders.firstWhere(
        (o) => o.id == orderId,
        orElse: () => Order(
          id: orderId,
          studentName: '',
          phoneNumber: '',
          dormBlock: '',
          orderNo: 'Bilinmiyor',
          createdAt: DateTime.now(),
        ),
      );

      if (sendNotification) {
        _addNotification(
          orderId: orderId,
          message:
              '${order.orderNo} numaralı paketiniz kabul edildi! ✓ Güvenlikten teslim alabilirsiniz.',
          type: NotificationType.kabulEdildi,
        );
      }

      // İşlem geçmişine kaydet
      await _saveToHistory(
        paketAdi: '${order.studentName} - ${order.orderNo}',
        takipNo: order.orderNo,
        firma: order.companyName ?? '',
        islemTipi: 'ONAYLANDI',
        studentName: order.studentName,
        dormBlock: order.dormBlock,
      );

      debugPrint('✅ Sipariş kabul edildi: $orderId');
    } catch (e) {
      _setError('Sipariş kabul edilemedi: $e');
      debugPrint('❌ Kabul hatası: $e');
    }
  }

  /// Siparişi reddet (Firestore'a yaz)
  Future<void> rejectOrder(String orderId, String reason) async {
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': 'reddedildi',
        'rejectionReason': reason,
        'confirmedAt': DateTime.now().toIso8601String(),
      });

      // Local notification ekle
      final order = _orders.firstWhere(
        (o) => o.id == orderId,
        orElse: () => Order(
          id: orderId,
          studentName: '',
          phoneNumber: '',
          dormBlock: '',
          orderNo: 'Bilinmiyor',
          createdAt: DateTime.now(),
        ),
      );

      _addNotification(
        orderId: orderId,
        message:
            '${order.orderNo} numaralı paketiniz reddedildi. Sebep: $reason',
        type: NotificationType.reddedildi,
      );

      // İşlem geçmişine kaydet
      await _saveToHistory(
        paketAdi: '${order.studentName} - ${order.orderNo}',
        takipNo: order.orderNo,
        firma: order.companyName ?? '',
        islemTipi: 'SİLİNDİ',
        studentName: order.studentName,
        dormBlock: order.dormBlock,
        rejectionReason: reason,
      );

      debugPrint('❌ Sipariş reddedildi: $orderId, Sebep: $reason');
    } catch (e) {
      _setError('Sipariş reddedilemedi: $e');
      debugPrint('❌ Reddetme hatası: $e');
    }
  }

  /// Öğrenciye bildirim gönder
  Future<bool> notifyStudent(Order order) async {
    try {
      await Future.delayed(const Duration(milliseconds: 300));

      _addNotification(
        orderId: order.id,
        message: 'Güvenlik görevlisi sizi bekliyor! 📱',
        type: NotificationType.bilgiGuncellendi,
      );

      debugPrint('📱 Bildirim gönderildi: ${order.studentName}');
      return true;
    } catch (e) {
      _setError('Bildirim gönderilemedi: $e');
      return false;
    }
  }

  /// Siparişi sil (Firestore'dan sil)
  Future<void> deleteOrder(String orderId) async {
    try {
      await _firestore.collection('orders').doc(orderId).delete();
      debugPrint('🗑️ Sipariş silindi: $orderId');
    } catch (e) {
      _setError('Sipariş silinemedi: $e');
      debugPrint('❌ Silme hatası: $e');
    }
  }

  /// Tüm siparişleri temizle (dikkatli kullan!)
  Future<void> clearAllOrders() async {
    try {
      final batch = _firestore.batch();
      final snapshots = await _firestore.collection('orders').get();

      for (var doc in snapshots.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint('🗑️ Tüm siparişler silindi');
    } catch (e) {
      _setError('Siparişler silinemedi: $e');
      debugPrint('❌ Toplu silme hatası: $e');
    }
  }

  Order? getOrderById(String orderId) {
    try {
      return _orders.firstWhere((order) => order.id == orderId);
    } catch (e) {
      return null;
    }
  }

  /// İşlem geçmişine kaydet (helper metod)
  Future<void> _saveToHistory({
    required String paketAdi,
    required String takipNo,
    required String firma,
    required String islemTipi,
    required String studentName,
    required String dormBlock,
    String? rejectionReason,
  }) async {
    final historyItem = HistoryItem(
      id: '', // Firestore kendi ID'sini atayacak
      paketAdi: paketAdi,
      takipNo: takipNo,
      firma: firma.isEmpty ? 'Bilinmiyor' : firma,
      islemTipi: islemTipi,
      islemTarihi: DateTime.now(),
      studentName: studentName,
      dormBlock: dormBlock,
      rejectionReason: rejectionReason,
    );

    try {
      await _firestore.collection('history').add(historyItem.toJson());
      debugPrint('📜 Geçmiş kaydı eklendi: $islemTipi - $takipNo');
    } catch (e) {
      debugPrint('⚠️ Geçmiş kaydetme hatası: $e');
      // Geçmiş kaydı hatası sipariş işlemini engellememeli
    }
  }
}
