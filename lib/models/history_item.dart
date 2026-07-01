/// İşlem Geçmişi Modeli - Firebase 'history' koleksiyonu için
class HistoryItem {
  final String id; // Firestore document ID
  final String paketAdi; // Paket/Sipariş adı (studentName + orderNo)
  final String takipNo; // Takip numarası (orderNo)
  final String firma; // Firma adı ("Bilinmiyor" if null)
  final String islemTipi; // "ONAYLANDI" veya "SİLİNDİ"
  final DateTime islemTarihi; // İşlem zamanı
  final String studentName; // Öğrenci adı
  final String dormBlock; // Yurt/Blok bilgisi
  final String? rejectionReason; // Red sebebi (sadece SİLİNDİ için)

  HistoryItem({
    required this.id,
    required this.paketAdi,
    required this.takipNo,
    required this.firma,
    required this.islemTipi,
    required this.islemTarihi,
    required this.studentName,
    required this.dormBlock,
    this.rejectionReason,
  });

  /// JSON'a dönüştür (Firestore'a kaydetmek için)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'paketAdi': paketAdi,
      'takipNo': takipNo,
      'firma': firma,
      'islemTipi': islemTipi,
      'islemTarihi': islemTarihi.toIso8601String(),
      'studentName': studentName,
      'dormBlock': dormBlock,
      'rejectionReason': rejectionReason,
    };
  }

  /// JSON'dan oluştur (Firestore'dan okumak için)
  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    return HistoryItem(
      id: json['id'] as String,
      paketAdi: json['paketAdi'] as String,
      takipNo: json['takipNo'] as String,
      firma: json['firma'] as String? ?? 'Bilinmiyor',
      islemTipi: json['islemTipi'] as String,
      islemTarihi: DateTime.parse(json['islemTarihi'] as String),
      studentName: json['studentName'] as String? ?? '',
      dormBlock: json['dormBlock'] as String? ?? '',
      rejectionReason: json['rejectionReason'] as String?,
    );
  }

  /// İşlem tipi onaylandı mı?
  bool get isApproved => islemTipi == 'ONAYLANDI';

  /// İşlem tipi silindi/reddedildi mi?
  bool get isDeleted => islemTipi == 'SİLİNDİ';
}
