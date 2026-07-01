import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../data/universities_data.dart';

/// Universities Seeder - Firestore'a üniversite verilerini yükler
/// OWASP A01: Database-backed university validation için veri kaynağı
class UniversitiesSeeder {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Tüm Türk üniversitelerini Firestore'a yükle
  /// Batch processing ile efficient upload
  static Future<void> seedUniversities() async {
    try {
      debugPrint('🌱 Starting universities seeding...');
      debugPrint(
          '📊 Total universities to upload: ${turkishUniversities.length}');

      // Firebase batch limit is 500, we'll use batches of 400 to be safe
      const int batchSize = 400;
      int totalBatches = (turkishUniversities.length / batchSize).ceil();

      for (int i = 0; i < totalBatches; i++) {
        final batch = _firestore.batch();
        final start = i * batchSize;
        final end = (start + batchSize < turkishUniversities.length)
            ? start + batchSize
            : turkishUniversities.length;

        debugPrint(
            '📦 Processing batch ${i + 1}/$totalBatches ($start-${end - 1})');

        for (int j = start; j < end; j++) {
          final university = turkishUniversities[j];
          final docRef = _firestore
              .collection('universities')
              .doc(university['id'] as String);

          batch.set(
            docRef,
            {
              ...university,
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );
        }

        await batch.commit();
        debugPrint('✅ Batch ${i + 1} uploaded successfully');
      }

      debugPrint('🎉 Universities seeding completed successfully!');
      debugPrint(
          '📊 Total universities uploaded: ${turkishUniversities.length}');
    } on FirebaseException catch (e) {
      debugPrint('❌ Firebase error during seeding: ${e.code}');
      debugPrint('   Message: ${e.message}');
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('❌ Unexpected error during seeding: $e');
      debugPrint('   Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Tek bir üniversiteyi ekle veya güncelle
  static Future<void> addOrUpdateUniversity({
    required String id,
    required String name,
    required String domain,
    required String city,
    required String type,
    bool isActive = true,
  }) async {
    try {
      await _firestore.collection('universities').doc(id).set({
        'id': id,
        'name': name,
        'domain': domain,
        'city': city,
        'type': type,
        'isActive': isActive,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      debugPrint('✅ University added/updated: $name');
    } catch (e) {
      debugPrint('❌ Error adding university: $e');
      rethrow;
    }
  }

  /// Bir üniversiteyi deaktif et (silmeden)
  static Future<void> deactivateUniversity(String id) async {
    try {
      await _firestore.collection('universities').doc(id).update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ University deactivated: $id');
    } catch (e) {
      debugPrint('❌ Error deactivating university: $e');
      rethrow;
    }
  }

  /// Bir üniversiteyi aktif et
  static Future<void> activateUniversity(String id) async {
    try {
      await _firestore.collection('universities').doc(id).update({
        'isActive': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ University activated: $id');
    } catch (e) {
      debugPrint('❌ Error activating university: $e');
      rethrow;
    }
  }

  /// Tüm üniversiteleri listele (debug için)
  static Future<void> listAllUniversities() async {
    try {
      final snapshot = await _firestore.collection('universities').get();
      debugPrint('📚 Total universities in Firestore: ${snapshot.docs.length}');

      for (var doc in snapshot.docs) {
        final data = doc.data();
        debugPrint(
            '   - ${data['name']} (${data['domain']}) - ${data['city']} - ${data['isActive'] ? 'Active' : 'Inactive'}');
      }
    } catch (e) {
      debugPrint('❌ Error listing universities: $e');
      rethrow;
    }
  }

  /// Firestore'daki tüm üniversiteleri sil (DANGEROUS - sadece test için)
  static Future<void> clearAllUniversities() async {
    try {
      debugPrint('⚠️ WARNING: Deleting all universities from Firestore...');

      final snapshot = await _firestore.collection('universities').get();
      final batch = _firestore.batch();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      debugPrint('✅ All universities deleted');
    } catch (e) {
      debugPrint('❌ Error clearing universities: $e');
      rethrow;
    }
  }

  /// Seed durumunu kontrol et
  static Future<bool> isSeedingNeeded() async {
    try {
      final snapshot =
          await _firestore.collection('universities').limit(1).get();

      return snapshot.docs.isEmpty;
    } catch (e) {
      debugPrint('❌ Error checking seeding status: $e');
      return true; // Hata durumunda seed etmeyi dene
    }
  }
}
