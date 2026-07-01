import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/history_item.dart';

/// HistoryProvider - İşlem geçmişini yöneten Provider sınıfı (Firestore entegrasyonu)
class HistoryProvider extends ChangeNotifier {
  final List<HistoryItem> _history = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Firestore referansı
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  StreamSubscription<QuerySnapshot>? _historySubscription;

  // === GETTERS ===

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Tüm geçmişi getir (en yeni en üstte)
  List<HistoryItem> get allHistory => List.unmodifiable(_history);

  /// Onaylanan işlemler
  List<HistoryItem> get approvedHistory =>
      _history.where((item) => item.isApproved).toList();

  /// Silinen/Reddedilen işlemler
  List<HistoryItem> get deletedHistory =>
      _history.where((item) => item.isDeleted).toList();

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

  /// Firestore'dan geçmişi dinlemeye başla
  void startListening() {
    _setLoading(true);

    _historySubscription?.cancel();
    _historySubscription = _firestore
        .collection('history')
        .orderBy('islemTarihi', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _history.clear();
        for (var doc in snapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id; // Firestore document ID'sini ekle
          try {
            _history.add(HistoryItem.fromJson(data));
          } catch (e) {
            debugPrint('⚠️ Geçmiş parse hatası: $e');
          }
        }
        _setLoading(false);
        notifyListeners();
        debugPrint(
            '📜 Firestore\'dan ${_history.length} geçmiş kaydı yüklendi');
      },
      onError: (error) {
        _setError('Geçmiş yüklenirken hata: $error');
        _setLoading(false);
        debugPrint('❌ Firestore hatası: $error');
      },
    );
  }

  /// Firestore dinlemeyi durdur
  void stopListening() {
    _historySubscription?.cancel();
    _historySubscription = null;
  }

  @override
  void dispose() {
    stopListening();
    super.dispose();
  }

  /// Yeni geçmiş kaydı ekle (Firestore'a yaz)
  Future<void> addHistoryItem({
    required String paketAdi,
    required String takipNo,
    required String firma,
    required String islemTipi,
    required String studentName,
    required String dormBlock,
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
    );

    try {
      final docRef =
          await _firestore.collection('history').add(historyItem.toJson());
      debugPrint('📜 Yeni geçmiş kaydı eklendi: ${docRef.id}');
    } catch (e) {
      _setError('Geçmiş kaydı eklenirken hata: $e');
      debugPrint('❌ Geçmiş ekleme hatası: $e');
    }
  }
}
