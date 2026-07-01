/// Takip numarası çıkarma için yardımcı sınıf
class TrackingNumberExtractor {
  /// Takip numarası regex pattern'i
  /// Örnekler:
  /// - "Takip no: 123456789"
  /// - "Sipariş #987654321"
  /// - "Takip: 555-444-333"
  /// - "Sipariş numarası: 12345"
  static final RegExp _trackingPattern = RegExp(
    r'(?:takip|siparis|sipariş|no|nolu|numara|numarası)[:\s#-]*(\d{5,15})',
    caseSensitive: false,
  );

  /// SMS veya metin içinden takip numarasını çıkar
  /// Bulunamazsa null döndürür
  static String? extractTrackingNumber(String text) {
    final match = _trackingPattern.firstMatch(text);

    if (match != null && match.groupCount >= 1) {
      return match.group(1); // Sadece rakamları döndür
    }

    return null;
  }

  /// Metinde takip numarası var mı kontrol et
  static bool hasTrackingNumber(String text) {
    return _trackingPattern.hasMatch(text);
  }

  /// Tüm takip numaralarını bul (birden fazla olabilir)
  static List<String> extractAllTrackingNumbers(String text) {
    final matches = _trackingPattern.allMatches(text);
    return matches
        .where((m) => m.groupCount >= 1)
        .map((m) => m.group(1)!)
        .toList();
  }
}
