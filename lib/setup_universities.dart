import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart'; // Bu dosyanın olduğundan emin ol

// 🚀 BU SCRİPT SİSTEMİ SIFIRDAN KURAR VE DONMA YAPMAZ.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  print("🔄 Firebase Başlatılıyor...");
  try {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    print("✅ Firebase Bağlandı!");
  } catch (e) {
    print("❌ Firebase Hatası: $e");
    return;
  }

  print("🏗️ Üniversite Veritabanları İnşa Ediliyor...");

  final firestore = FirebaseFirestore.instance;

  // 1. Kurulacak Üniversitelerin Listesi (ID ve İsimler)
  final universities = [
    {
      'id': 'kou',
      'name': 'Kocaeli Üniversitesi',
      'domain': 'kocaeli.edu.tr',
      'city': 'Kocaeli'
    },
    {
      'id': 'itu',
      'name': 'İstanbul Teknik Üniversitesi',
      'domain': 'itu.edu.tr',
      'city': 'İstanbul'
    },
    {
      'id': 'odtu',
      'name': 'Orta Doğu Teknik Üniversitesi',
      'domain': 'metu.edu.tr',
      'city': 'Ankara'
    },
    {
      'id': 'bogazici',
      'name': 'Boğaziçi Üniversitesi',
      'domain': 'boun.edu.tr',
      'city': 'İstanbul'
    },
    {
      'id': 'sakarya',
      'name': 'Sakarya Üniversitesi',
      'domain': 'sakarya.edu.tr',
      'city': 'Sakarya'
    },
    {
      'id': 'gatepass_hq',
      'name': 'GatePass Yönetim Merkezi',
      'domain': 'gatepass.com',
      'city': 'Global'
    },
  ];

  for (var uni in universities) {
    String uniId = uni['id']!;
    print("------------------------------------------------");
    print("🏛️  ${uni['name']} ($uniId) kuruluyor...");

    // A. Üniversite Ana Kaydını Oluştur
    await firestore.collection('universities').doc(uniId).set({
      'name': uni['name'],
      'domain': uni['domain'],
      'city': uni['city'],
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': true,
    });

    // B. Her Üniversiteye Örnek Bir "Güvenlik Noktası" Ekle
    // (Veritabanı boş kalmasın diye)
    await firestore
        .collection('universities')
        .doc(uniId)
        .collection('security_points') // ALT KOLEKSİYON
        .doc('ana_kapi')
        .set({
      'name': 'Ana Kampüs Giriş A',
      'guards_on_duty': 2,
      'status': 'active'
    });

    // C. Her Üniversiteye Örnek Bir "Aktif Sipariş" Ekle
    // (Panelde görebilmek için)
    await firestore
        .collection('universities')
        .doc(uniId)
        .collection('delivery_requests') // ALT KOLEKSİYON (İzole Veri)
        .add({
      'company': 'Getir',
      'orderId': '10${uniId.length}9', // Rastgele numara
      'target': 'Mühendislik Fakültesi',
      'status': 'bekliyor',
      'timestamp': FieldValue.serverTimestamp(),
    });

    print("✅ ${uni['name']} veritabanı yapısı tamamlandı.");
  }

  print("\n🏁 TÜM İŞLEMLER BAŞARIYLA BİTTİ! SİSTEM HAZIR.");
  print(
      "Artık her üniversitenin verisi 'universities/{id}/delivery_requests' altında izole.");

  // Script bitince uygulamayı kapatma komutu (Terminalde durması için)
  // exit(0); // Web için exit çalışmayabilir, o yüzden açık bırakıyoruz.
}
