/// Input Sanitizer Utility
/// OWASP A03: Injection Prevention (XSS, NoSQL)
/// OWASP A04: Insecure Design - Input Validation
/// Enhanced with comprehensive XSS protection

import 'package:flutter/foundation.dart';

class InputSanitizer {
  // Private constructor
  InputSanitizer._();

  /// Email validation - must be .edu.tr domain
  static bool isValidEduEmail(String email) {
    if (email.isEmpty) return false;

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.edu\.tr$',
      caseSensitive: false,
    );

    return emailRegex.hasMatch(email);
  }

  /// ENHANCED: Sanitize text input - Remove XSS, HTML, and dangerous content
  /// Prevents: XSS attacks, Script injection, HTML injection
  static String sanitizeText(String input) {
    if (input.isEmpty) return input;

    return input
        // Remove script tags and content (XSS prevention)
        .replaceAll(
            RegExp(r'<script[^>]*>.*?</script>',
                caseSensitive: false, dotAll: true),
            '')
        // Remove style tags and content
        .replaceAll(
            RegExp(r'<style[^>]*>.*?</style>',
                caseSensitive: false, dotAll: true),
            '')
        // Remove ALL HTML tags
        .replaceAll(RegExp(r'<[^>]*>'), '')
        // Remove javascript: protocol
        .replaceAll(RegExp(r'javascript:', caseSensitive: false), '')
        // Remove event handlers (onclick, onerror, onload, etc)
        .replaceAll(RegExp(r'on\w+\s*=', caseSensitive: false), '')
        // Remove data URIs (can contain base64 scripts)
        .replaceAll(RegExp(r'data:[^,]*,', caseSensitive: false), '')
        // Remove dangerous NoSQL operators
        .replaceAll(RegExp(r'[\${}]'), '')
        // Remove control characters
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        // Trim whitespace
        .trim();
  }

  /// Validate string length
  static bool isValidLength(String str, int minLen, int maxLen) {
    return str.length >= minLen && str.length <= maxLen;
  }

  /// Sanitize phone number - only digits, +, -, (, )
  static String sanitizePhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9+\-() ]'), '');
  }

  /// Check if string contains NoSQL injection patterns
  static bool containsNoSQLInjection(String input) {
    final dangerousPatterns = [
      r'\$ne',
      r'\$gt',
      r'\$lt',
      r'\$gte',
      r'\$lte',
      r'\$in',
      r'\$nin',
      r'\$and',
      r'\$or',
      r'\$not',
      r'\$exists',
      r'\$regex',
      r'\$where',
    ];

    for (var pattern in dangerousPatterns) {
      if (input.contains(RegExp(pattern, caseSensitive: false))) {
        return true;
      }
    }

    return false;
  }

  /// NEW: Validate package description (for courier orders)
  static String? validatePackageDescription(String? description) {
    if (description == null || description.trim().isEmpty) {
      return 'Paket açıklaması gereklidir';
    }

    final sanitized = sanitizeText(description);

    if (sanitized.isEmpty) {
      debugPrint('⚠️ SECURITY: Blocked malicious package description');
      return 'Geçersiz paket açıklaması - zararlı içerik tespit edildi';
    }

    if (sanitized.length > 500) {
      return 'Paket açıklaması 500 karakterden uzun olamaz';
    }

    if (sanitized.length < 3) {
      return 'Paket açıklaması en az 3 karakter olmalıdır';
    }

    // Log if sanitization changed the input
    if (description != sanitized) {
      debugPrint('⚠️ SECURITY: Sanitized package description');
    }

    return null; // Valid
  }

  /// NEW: Validate location/address
  static String? validateLocation(String? location) {
    if (location == null || location.trim().isEmpty) {
      return 'Konum gereklidir';
    }

    final sanitized = sanitizeText(location);

    if (sanitized.isEmpty) {
      debugPrint('⚠️ SECURITY: Blocked malicious location');
      return 'Geçersiz konum - zararlı içerik tespit edildi';
    }

    if (sanitized.length > 200) {
      return 'Konum 200 karakterden uzun olamaz';
    }

    return null; // Valid
  }

  /// NEW: Validate student/user name (Turkish alphabet support)
  static String? validateName(String? name) {
    if (name == null || name.trim().isEmpty) {
      return 'İsim gereklidir';
    }

    final sanitized = sanitizeText(name);

    if (sanitized.isEmpty) {
      debugPrint('⚠️ SECURITY: Blocked malicious name');
      return 'Geçersiz isim - zararlı içerik tespit edildi';
    }

    if (sanitized.length > 100) {
      return 'İsim 100 karakterden uzun olamaz';
    }

    // Turkish alphabet + spaces
    if (!RegExp(r'^[a-zA-ZğüşıöçĞÜŞİÖÇ\s]+$').hasMatch(sanitized)) {
      return 'İsim sadece harf içerebilir';
    }

    return null; // Valid
  }

  /// ENHANCED: Validate and sanitize order input (with XSS protection)
  static Map<String, dynamic> sanitizeOrderInput({
    required String studentName,
    required String phoneNumber,
    required String dormBlock,
    required String orderNo,
    String note = '',
  }) {
    // Check for injection attempts
    if (containsNoSQLInjection(studentName) ||
        containsNoSQLInjection(orderNo) ||
        containsNoSQLInjection(dormBlock) ||
        containsNoSQLInjection(note)) {
      debugPrint('⚠️ SECURITY: NoSQL injection attempt blocked');
      throw SecurityException('Invalid input detected');
    }

    // Sanitize all inputs (now includes XSS protection)
    final sanitized = {
      'studentName': sanitizeText(studentName),
      'phoneNumber': sanitizePhoneNumber(phoneNumber),
      'dormBlock': sanitizeText(dormBlock),
      'orderNo': sanitizeText(orderNo),
      'note': sanitizeText(note),
    };

    // Validate lengths
    if (!isValidLength(sanitized['studentName']!, 2, 100)) {
      throw SecurityException('Student name must be 2-100 characters');
    }

    if (!isValidLength(sanitized['orderNo']!, 1, 50)) {
      throw SecurityException('Order number must be 1-50 characters');
    }

    if (!isValidLength(sanitized['phoneNumber']!, 10, 15)) {
      throw SecurityException('Phone number must be 10-15 characters');
    }

    if (sanitized['note']!.length > 500) {
      throw SecurityException('Note must be less than 500 characters');
    }

    return sanitized;
  }

  /// Get sanitized value (for actual database use)
  static String getSanitized(String input) {
    return sanitizeText(input);
  }
}

/// Custom security exception
class SecurityException implements Exception {
  final String message;

  SecurityException(this.message);

  @override
  String toString() => 'SecurityException: $message';
}
