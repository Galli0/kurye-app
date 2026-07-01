import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import '../models/order.dart';
import '../models/statistics.dart';

/// İstatistik yönetimi provider
class StatisticsProvider extends ChangeNotifier {
  final firestore.FirebaseFirestore _firestore =
      firestore.FirebaseFirestore.instance;

  Statistics _statistics = Statistics.empty();
  TimePeriod _currentPeriod = TimePeriod.all;
  bool _isLoading = false;
  String? _error;

  // Getters
  Statistics get statistics => _statistics;
  TimePeriod get currentPeriod => _currentPeriod;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Zaman filtresini değiştir
  void setTimePeriod(TimePeriod period) {
    if (_currentPeriod == period) return;
    _currentPeriod = period;
    notifyListeners();
    loadStatistics();
  }

  /// İstatistikleri yükle
  Future<void> loadStatistics() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final dateRange = _currentPeriod.getDateRange();

      // Firestore'dan siparişleri çek
      final snapshot = await _firestore
          .collection('orders')
          .where('createdAt',
              isGreaterThanOrEqualTo: dateRange.start.toIso8601String())
          .where('createdAt',
              isLessThanOrEqualTo: dateRange.end.toIso8601String())
          .get();

      // Firma bazlı sayaçları hesapla
      final Map<String, int> companyCounts = {};
      int total = 0;

      for (final doc in snapshot.docs) {
        final order = Order.fromJson(doc.data());
        total++;

        final company = order.companyName ?? 'Bilinmeyen';
        companyCounts[company] = (companyCounts[company] ?? 0) + 1;
      }

      // En çok sipariş alan firmayı bul
      String? topCompany;
      int maxCount = 0;
      companyCounts.forEach((company, count) {
        if (count > maxCount) {
          maxCount = count;
          topCompany = company;
        }
      });

      _statistics = Statistics(
        companyOrderCounts: companyCounts,
        totalOrders: total,
        periodStart: dateRange.start,
        periodEnd: dateRange.end,
        topCompany: topCompany,
      );

      debugPrint('📊 Statistics loaded: $total orders, top: $topCompany');
    } catch (e) {
      _error = 'İstatistikler yüklenirken hata: $e';
      debugPrint('❌ Statistics error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Real-time dinleyici başlat
  void startListening() {
    final dateRange = _currentPeriod.getDateRange();

    _firestore
        .collection('orders')
        .where('createdAt',
            isGreaterThanOrEqualTo: dateRange.start.toIso8601String())
        .where('createdAt',
            isLessThanOrEqualTo: dateRange.end.toIso8601String())
        .snapshots()
        .listen(
      (snapshot) {
        final Map<String, int> companyCounts = {};
        int total = 0;

        for (final doc in snapshot.docs) {
          final order = Order.fromJson(doc.data());
          total++;

          final company = order.companyName ?? 'Bilinmeyen';
          companyCounts[company] = (companyCounts[company] ?? 0) + 1;
        }

        String? topCompany;
        int maxCount = 0;
        companyCounts.forEach((company, count) {
          if (count > maxCount) {
            maxCount = count;
            topCompany = company;
          }
        });

        _statistics = Statistics(
          companyOrderCounts: companyCounts,
          totalOrders: total,
          periodStart: dateRange.start,
          periodEnd: dateRange.end,
          topCompany: topCompany,
        );

        notifyListeners();
      },
      onError: (error) {
        _error = 'İstatistik dinleme hatası: $error';
        debugPrint('❌ Statistics listener error: $error');
        notifyListeners();
      },
    );
  }

  /// En çok sipariş alan firmayı al
  String? getTopCompany() {
    return _statistics.topCompany;
  }

  /// Firma sayısını al
  int getCompanyCount(String companyName) {
    return _statistics.getCompanyCount(companyName);
  }

  /// Firma yüzdesini al
  double getCompanyPercentage(String companyName) {
    return _statistics.getCompanyPercentage(companyName);
  }
}
