import 'package:flutter/material.dart';

class UniversityDetector {
  // 🚀 ANTIGRAVITY DATA: En sık kullanılanları buraya ekledik.
  // İnternet olmasa bile anında tanır.
  static final Map<String, String> _universityMap = {
    'kocaeli.edu.tr': 'Kocaeli Üniversitesi',
    'kou.edu.tr': 'Kocaeli Üniversitesi',
    'itu.edu.tr': 'İstanbul Teknik Üniversitesi',
    'yildiz.edu.tr': 'Yıldız Teknik Üniversitesi',
    'sakarya.edu.tr': 'Sakarya Üniversitesi',
    'subu.edu.tr': 'Sakarya Uygulamalı Bilimler Üni',
    'marmara.edu.tr': 'Marmara Üniversitesi',
    'istanbul.edu.tr': 'İstanbul Üniversitesi',
    'boun.edu.tr': 'Boğaziçi Üniversitesi',
    'metu.edu.tr': 'ODTÜ',
    'gazi.edu.tr': 'Gazi Üniversitesi',
    'hacettepe.edu.tr': 'Hacettepe Üniversitesi',
    'ege.edu.tr': 'Ege Üniversitesi',
    'deu.edu.tr': 'Dokuz Eylül Üniversitesi',
    'akdeniz.edu.tr': 'Akdeniz Üniversitesi',
    'anadolu.edu.tr': 'Anadolu Üniversitesi',
    // Test için Gmail'i de ekleyebilirsin istersen:
    'gmail.com': 'Bireysel Test Kullanıcısı',
  };

  /// Mail adresinden üniversiteyi bulur
  static String? detectUniversity(String email) {
    if (email.isEmpty || !email.contains('@')) return null;

    // Maili parçala: ali@kocaeli.edu.tr -> kocaeli.edu.tr
    try {
      final domain = email.split('@')[1].trim().toLowerCase();

      // Listemizde bu domain var mı bakıyoruz
      if (_universityMap.containsKey(domain)) {
        return _universityMap[domain];
      }

      // Eğer listede yoksa ama .edu.tr ise genel bir isim döndür
      if (domain.endsWith('.edu.tr')) {
        return "Diğer Üniversite ($domain)";
      }
    } catch (e) {
      debugPrint("Hata: $e");
    }

    return null; // Tanımlı değilse null döner (Kayıt ekranı uyarı verir)
  }

  /// Validasyon bypass edilmeye devam ediliyor (Test kolaylığı için)
  static bool isValidEduEmail(String email) {
    // Şimdilik her şeye 'true' diyelim ki hata almadan kayıt olabilesin
    if (email.contains('@')) return true;
    return false;
  }
}
