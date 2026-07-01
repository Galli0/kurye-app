import 'package:flutter/material.dart';

/// Firma tanıma ve görsel eşleştirme için yardımcı sınıf
class CompanyDetector {
  /// Dropdown'da gösterilecek firma seçenekleri
  static const List<String> companyOptions = [
    'Trendyol Yemek',
    'Getir',
    'Yemeksepeti',
    'Migros Hemen',
    'Yerel Restoran/Diğer',
  ];

  /// Metin içerisinden firma adını algıla
  /// Desteklenen firmalar: getir, yemeksepeti, trendyol, migros
  static String? detectCompany(String text) {
    final lowerText = text.toLowerCase();

    if (lowerText.contains('getir')) {
      return 'getir';
    } else if (lowerText.contains('yemeksepeti') ||
        lowerText.contains('yemek sepeti')) {
      return 'yemeksepeti';
    } else if (lowerText.contains('trendyol')) {
      return 'trendyol';
    } else if (lowerText.contains('migros')) {
      return 'migros';
    }

    return null; // Bilinmeyen firma
  }

  /// Firmaya özel ikon döndür
  static IconData getCompanyIcon(String? company) {
    switch (company?.toLowerCase()) {
      case 'getir':
        return Icons.shopping_basket; // Mor renkli sepet
      case 'yemeksepeti':
        return Icons.fastfood; // Pembe/Kırmızı yemek ikonu
      case 'trendyol':
        return Icons.local_mall; // Turuncu alışveriş çantası
      case 'migros':
      case 'migros hemen':
        return Icons.store; // Yeşil market ikonu
      default:
        return Icons.local_shipping_rounded; // Varsayılan kargo aracı
    }
  }

  /// Firmaya özel renk döndür
  static Color getCompanyColor(String? company) {
    switch (company?.toLowerCase()) {
      case 'getir':
        return const Color(0xFF5D3EBC); // Getir mor
      case 'yemeksepeti':
        return const Color(0xFFFF6B6B); // Yemeksepeti kırmızı-pembe
      case 'trendyol':
        return const Color(0xFFF27A1A); // Trendyol turuncu
      case 'migros':
      case 'migros hemen':
        return const Color(0xFFFF6600); // Migros turuncu
      default:
        return const Color(0xFF1565C0); // Varsayılan mavi (app theme)
    }
  }

  /// Firma adını kullanıcı dostu formatta döndür
  static String getCompanyDisplayName(String? company) {
    switch (company?.toLowerCase()) {
      case 'getir':
        return 'Getir';
      case 'yemeksepeti':
        return 'Yemeksepeti';
      case 'trendyol':
        return 'Trendyol';
      case 'migros':
      case 'migros hemen':
        return 'Migros Hemen';
      case 'diğer':
        return 'Diğer';
      default:
        return 'Diğer';
    }
  }
}
