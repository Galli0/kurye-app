import 'package:flutter/services.dart';

/// Türk telefon numarası formatı: 05XX XXX XX XX
class PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Sadece rakamları al
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    // Maksimum 11 rakam (05XX XXX XX XX)
    final truncated = digitsOnly.length > 11 
        ? digitsOnly.substring(0, 11) 
        : digitsOnly;
    
    // Formatla
    final formatted = _formatPhoneNumber(truncated);
    
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _formatPhoneNumber(String digits) {
    if (digits.isEmpty) return '';
    
    final buffer = StringBuffer();
    
    for (int i = 0; i < digits.length; i++) {
      // 4. karakterden sonra boşluk (05XX_)
      if (i == 4) buffer.write(' ');
      // 7. karakterden sonra boşluk (XXX_)
      if (i == 7) buffer.write(' ');
      // 9. karakterden sonra boşluk (XX_)
      if (i == 9) buffer.write(' ');
      
      buffer.write(digits[i]);
    }
    
    return buffer.toString();
  }
}

/// Telefon numarası doğrulama
class PhoneNumberValidator {
  /// Türk telefon numarası formatını doğrula
  static String? validate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Lütfen telefon numaranızı girin';
    }
    
    // Sadece rakamları al
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (digitsOnly.length < 10) {
      return 'Telefon numarası en az 10 haneli olmalıdır';
    }
    
    if (digitsOnly.length > 11) {
      return 'Telefon numarası çok uzun';
    }
    
    // 05 ile başlamalı
    if (!digitsOnly.startsWith('05') && !digitsOnly.startsWith('5')) {
      return 'Telefon numarası 05 ile başlamalıdır';
    }
    
    return null;
  }
}
