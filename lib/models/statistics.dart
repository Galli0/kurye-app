/// İstatistik veri modeli
class Statistics {
  final Map<String, int> companyOrderCounts; // Firma bazlı sayaçlar
  final int totalOrders; // Toplam sipariş sayısı
  final DateTime periodStart; // Dönem başlangıcı
  final DateTime periodEnd; // Dönem bitişi
  final String? topCompany; // En çok sipariş alan firma

  Statistics({
    required this.companyOrderCounts,
    required this.totalOrders,
    required this.periodStart,
    required this.periodEnd,
    this.topCompany,
  });

  /// Boş istatistik
  factory Statistics.empty() {
    final now = DateTime.now();
    return Statistics(
      companyOrderCounts: {},
      totalOrders: 0,
      periodStart: now,
      periodEnd: now,
      topCompany: null,
    );
  }

  /// Firma yüzdesi hesapla
  double getCompanyPercentage(String companyName) {
    if (totalOrders == 0) return 0.0;
    final count = companyOrderCounts[companyName] ?? 0;
    return (count / totalOrders) * 100;
  }

  /// Firma sayısını al
  int getCompanyCount(String companyName) {
    return companyOrderCounts[companyName] ?? 0;
  }

  /// Firma var mı kontrol et
  bool hasCompany(String companyName) {
    return companyOrderCounts.containsKey(companyName);
  }

  /// Tüm firma isimlerini al (sıralı)
  List<String> get sortedCompanyNames {
    final companies = companyOrderCounts.keys.toList();
    companies.sort((a, b) {
      final countA = companyOrderCounts[a] ?? 0;
      final countB = companyOrderCounts[b] ?? 0;
      return countB.compareTo(countA); // Azalan sıralama
    });
    return companies;
  }

  /// Kopyala
  Statistics copyWith({
    Map<String, int>? companyOrderCounts,
    int? totalOrders,
    DateTime? periodStart,
    DateTime? periodEnd,
    String? topCompany,
  }) {
    return Statistics(
      companyOrderCounts: companyOrderCounts ?? this.companyOrderCounts,
      totalOrders: totalOrders ?? this.totalOrders,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      topCompany: topCompany ?? this.topCompany,
    );
  }
}

/// Zaman filtresi enum'u
enum TimePeriod {
  today, // Bugün
  week, // Bu hafta
  month, // Bu ay
  all, // Tümü
}

extension TimePeriodExtension on TimePeriod {
  String get displayName {
    switch (this) {
      case TimePeriod.today:
        return 'Bugün';
      case TimePeriod.week:
        return 'Bu Hafta';
      case TimePeriod.month:
        return 'Bu Ay';
      case TimePeriod.all:
        return 'Tümü';
    }
  }

  /// Dönem tarihlerini hesapla
  DateTimeRange getDateRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (this) {
      case TimePeriod.today:
        return DateTimeRange(
          start: today,
          end: now,
        );

      case TimePeriod.week:
        // Haftanın ilk günü (Pazartesi)
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        return DateTimeRange(
          start: weekStart,
          end: now,
        );

      case TimePeriod.month:
        // Ayın ilk günü
        final monthStart = DateTime(now.year, now.month, 1);
        return DateTimeRange(
          start: monthStart,
          end: now,
        );

      case TimePeriod.all:
        // 1 yıl öncesinden başla
        final yearAgo = DateTime(now.year - 1, now.month, now.day);
        return DateTimeRange(
          start: yearAgo,
          end: now,
        );
    }
  }
}

/// DateTimeRange helper sınıfı
class DateTimeRange {
  final DateTime start;
  final DateTime end;

  DateTimeRange({required this.start, required this.end});
}
