/// Sipariş durumu enum'u - Sadeleştirilmiş 3 durum
enum OrderStatus {
  bekleniyor, // Sipariş yeni bildirildi, güvenlik onayı bekliyor
  kabulEdildi, // Güvenlik kabul etti
  reddedildi, // Güvenlik reddetti
}

/// OrderStatus için extension metodları
extension OrderStatusExtension on OrderStatus {
  /// Kullanıcı dostu görüntü adı
  String get displayName {
    switch (this) {
      case OrderStatus.bekleniyor:
        return 'Bekleniyor';
      case OrderStatus.kabulEdildi:
        return 'Kabul Edildi';
      case OrderStatus.reddedildi:
        return 'Reddedildi';
    }
  }

  /// String'den OrderStatus'a dönüştür (Firebase için)
  static OrderStatus fromString(String value) {
    return OrderStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => OrderStatus.bekleniyor,
    );
  }
}

/// Bildirim tipi
enum NotificationType {
  kabulEdildi,
  reddedildi,
  bilgiGuncellendi,
}

/// Bildirim modeli
class OrderNotification {
  final String id;
  final String orderId;
  final String message;
  final NotificationType type;
  final DateTime createdAt;
  bool isRead;

  OrderNotification({
    required this.id,
    required this.orderId,
    required this.message,
    required this.type,
    required this.createdAt,
    this.isRead = false,
  });
}

class Order {
  final String id;
  final String studentName;
  final String phoneNumber;
  final String dormBlock;
  final String orderNo;
  final String note;
  final DateTime createdAt;
  OrderStatus status;
  DateTime? confirmedAt;
  bool isEdited;
  DateTime? editedAt;
  String? rejectionReason;
  bool notificationSent;
  bool isNotificationViewed; // Öğrenci bildirimi görüntüledi mi?
  String? companyName; // Firma adı (getir, yemeksepeti, trendyol, null)
  String? fcmToken; // Firebase Cloud Messaging token

  Order({
    required this.id,
    required this.studentName,
    required this.phoneNumber,
    required this.dormBlock,
    required this.orderNo,
    this.note = '',
    required this.createdAt,
    this.status = OrderStatus.bekleniyor,
    this.confirmedAt,
    this.isEdited = false,
    this.editedAt,
    this.rejectionReason,
    this.notificationSent = false,
    this.isNotificationViewed = false,
    this.companyName,
    this.fcmToken,
  });

  /// Bekleyen sipariş mi? (henüz kabul veya red edilmemiş)
  bool get isPending => status == OrderStatus.bekleniyor;

  /// Düzenlenebilir mi? (sadece bekleyen siparişler)
  bool get canEdit => status == OrderStatus.bekleniyor;

  /// Yeni bildirim var mı? (kabul edilmiş ve henüz görüntülenmemiş)
  bool get hasNewNotification =>
      status == OrderStatus.kabulEdildi && !isNotificationViewed;

  /// Telefon numarasını arama için temizle (sadece rakamlar)
  String get phoneNumberRaw => phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');

  // JSON'a dönüştür (Firebase için hazırlık)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'studentName': studentName,
      'phoneNumber': phoneNumber,
      'dormBlock': dormBlock,
      'orderNo': orderNo,
      'note': note,
      'createdAt': createdAt.toIso8601String(),
      'status': status.name,
      'confirmedAt': confirmedAt?.toIso8601String(),
      'isEdited': isEdited,
      'editedAt': editedAt?.toIso8601String(),
      'rejectionReason': rejectionReason,
      'notificationSent': notificationSent,
      'isNotificationViewed': isNotificationViewed,
      'companyName': companyName,
      'fcmToken': fcmToken,
    };
  }

  // JSON'dan oluştur
  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      id: json['id'] as String,
      studentName: json['studentName'] as String,
      phoneNumber: json['phoneNumber'] as String? ?? '',
      dormBlock: json['dormBlock'] as String,
      orderNo: json['orderNo'] as String,
      note: json['note'] as String? ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
      status: OrderStatusExtension.fromString(
          json['status'] as String? ?? 'bekleniyor'),
      confirmedAt: json['confirmedAt'] != null
          ? DateTime.parse(json['confirmedAt'] as String)
          : null,
      isEdited: json['isEdited'] as bool? ?? false,
      editedAt: json['editedAt'] != null
          ? DateTime.parse(json['editedAt'] as String)
          : null,
      rejectionReason: json['rejectionReason'] as String?,
      notificationSent: json['notificationSent'] as bool? ?? false,
      isNotificationViewed: json['isNotificationViewed'] as bool? ?? false,
      companyName: json['companyName'] as String?,
      fcmToken: json['fcmToken'] as String?,
    );
  }

  // Kopyala ve güncelle
  Order copyWith({
    String? id,
    String? studentName,
    String? phoneNumber,
    String? dormBlock,
    String? orderNo,
    String? note,
    DateTime? createdAt,
    OrderStatus? status,
    DateTime? confirmedAt,
    bool? isEdited,
    DateTime? editedAt,
    String? rejectionReason,
    bool? notificationSent,
    bool? isNotificationViewed,
    String? companyName,
  }) {
    return Order(
      id: id ?? this.id,
      studentName: studentName ?? this.studentName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      dormBlock: dormBlock ?? this.dormBlock,
      orderNo: orderNo ?? this.orderNo,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      confirmedAt: confirmedAt ?? this.confirmedAt,
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      notificationSent: notificationSent ?? this.notificationSent,
      isNotificationViewed: isNotificationViewed ?? this.isNotificationViewed,
      companyName: companyName ?? this.companyName,
    );
  }
}
