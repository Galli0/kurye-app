import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// University Validator - Database-backed university validation
/// OWASP A01: Access Control - Ensures only valid universities are allowed
/// OWASP A03: Injection - Prevents arbitrary university data
class UniversityValidator {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Validate university domain against Firestore database
  /// Returns ValidationResult with university name if valid
  static Future<ValidationResult> validateUniversity(String email) async {
    try {
      // Extract domain from email
      if (!email.contains('@')) {
        return ValidationResult.invalid('Geçersiz e-posta formatı');
      }

      final domain = email.split('@').last.toLowerCase();

      // OWASP A01: Query only active universities
      final querySnapshot = await _firestore
          .collection('universities')
          .where('domain', isEqualTo: domain)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        debugPrint('🔒 Invalid university domain: $domain');
        return ValidationResult.invalid(
          'Bu e-posta adresi kayıtlı bir üniversiteye ait değil',
        );
      }

      final universityData = querySnapshot.docs.first.data();
      final universityName = universityData['name'] as String;

      debugPrint('✅ Valid university: $universityName ($domain)');
      return ValidationResult.valid(universityName);
    } on FirebaseException catch (e) {
      // OWASP A10: Don't expose Firebase errors to user
      debugPrint('❌ Firebase error during university validation: ${e.code}');
      return ValidationResult.error('Doğrulama sırasında bir hata oluştu');
    } catch (e, stackTrace) {
      // OWASP A10: Log detailed errors, return generic message
      debugPrint('❌ University validation error: $e');
      debugPrint('Stack trace: $stackTrace');
      return ValidationResult.error('Beklenmeyen bir hata oluştu');
    }
  }

  /// Check if a university domain exists and is active
  static Future<bool> isDomainValid(String domain) async {
    try {
      final querySnapshot = await _firestore
          .collection('universities')
          .where('domain', isEqualTo: domain.toLowerCase())
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint('❌ Domain validation error: $e');
      return false;
    }
  }

  /// Get university name from domain
  static Future<String?> getUniversityName(String domain) async {
    try {
      final querySnapshot = await _firestore
          .collection('universities')
          .where('domain', isEqualTo: domain.toLowerCase())
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) return null;

      return querySnapshot.docs.first.data()['name'] as String?;
    } catch (e) {
      debugPrint('❌ Get university name error: $e');
      return null;
    }
  }

  /// Seed universities collection (for initial setup)
  /// Should be called once during app setup or from Firebase Console
  static Future<void> seedUniversities() async {
    try {
      final universities = [
        {
          'id': 'ogu',
          'name': 'Eskişehir Osmangazi Üniversitesi',
          'domain': 'ogu.edu.tr',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'anadolu',
          'name': 'Anadolu Üniversitesi',
          'domain': 'anadolu.edu.tr',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
        {
          'id': 'estu',
          'name': 'Eskişehir Teknik Üniversitesi',
          'domain': 'estu.edu.tr',
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        },
      ];

      final batch = _firestore.batch();

      for (var university in universities) {
        final docRef = _firestore
            .collection('universities')
            .doc(university['id'] as String);
        batch.set(docRef, university, SetOptions(merge: true));
      }

      await batch.commit();
      debugPrint('✅ Universities collection seeded successfully');
    } catch (e) {
      debugPrint('❌ Failed to seed universities: $e');
      rethrow;
    }
  }
}

/// Validation result wrapper
class ValidationResult {
  final bool isValid;
  final String? universityName;
  final String? errorMessage;
  final ValidationStatus status;

  ValidationResult._({
    required this.isValid,
    this.universityName,
    this.errorMessage,
    required this.status,
  });

  factory ValidationResult.valid(String universityName) {
    return ValidationResult._(
      isValid: true,
      universityName: universityName,
      status: ValidationStatus.valid,
    );
  }

  factory ValidationResult.invalid(String message) {
    return ValidationResult._(
      isValid: false,
      errorMessage: message,
      status: ValidationStatus.invalid,
    );
  }

  factory ValidationResult.error(String message) {
    return ValidationResult._(
      isValid: false,
      errorMessage: message,
      status: ValidationStatus.error,
    );
  }
}

/// Validation status enum
enum ValidationStatus {
  valid,
  invalid,
  error,
}
