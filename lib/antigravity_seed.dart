import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  print("🚀 ANTIGRAVITY: Veritabanı inşa süreci başladı...");

  // Üniversiteleri seed'le
  await _seedUniversities();

  // Admin kullanıcıyı oluştur
  await _seedAdminUser();

  runApp(MaterialApp(
      home: Scaffold(
          body: Center(
              child: Text(
                  "SİSTEM HAZIR!\n\nAdmin Giriş Bilgileri:\nEmail: admin@ogu.edu.tr\nŞifre: Admin123!",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18))))));
}

/// Üniversiteleri seed'le
Future<void> _seedUniversities() async {
  final List<Map<String, dynamic>> unis = [
    {
      "name": "Kocaeli Üniversitesi",
      "domain": "kocaeli.edu.tr",
      "city": "Kocaeli"
    },
    {
      "name": "İstanbul Teknik Üniversitesi",
      "domain": "itu.edu.tr",
      "city": "İstanbul"
    },
    {
      "name": "Sakarya Üniversitesi",
      "domain": "sakarya.edu.tr",
      "city": "Sakarya"
    },
    {
      "name": "Boğaziçi Üniversitesi",
      "domain": "boun.edu.tr",
      "city": "İstanbul"
    },
  ];

  final batch = FirebaseFirestore.instance.batch();
  for (var uni in unis) {
    var docId = uni['domain'].replaceAll('.', '_');
    batch.set(
        FirebaseFirestore.instance.collection('universities').doc(docId), uni);
  }

  await batch.commit();
  print("✅ İŞLEM TAMAM: Üniversiteler Firebase'e mermi gibi dizildi!");
}

/// Admin kullanıcı oluştur
Future<void> _seedAdminUser() async {
  const String adminEmail = 'admin@ogu.edu.tr';
  const String adminPassword = 'Admin123!';

  try {
    // Önce admin kullanıcıyı Firebase Auth'a ekle
    UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: adminEmail,
      password: adminPassword,
    );

    String uid = userCredential.user!.uid;

    // Firestore'da users collection'ına admin olarak kaydet
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'email': adminEmail,
      'role': 'admin',
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': true,
    });

    print("👑 ADMIN OLUŞTURULDU!");
    print("   Email: $adminEmail");
    print("   Şifre: $adminPassword");
    print("   UID: $uid");
  } on FirebaseAuthException catch (e) {
    if (e.code == 'email-already-in-use') {
      print("ℹ️ Admin kullanıcı zaten mevcut: $adminEmail");
    } else {
      print("❌ Admin oluşturma hatası: ${e.message}");
    }
  } catch (e) {
    print("❌ Beklenmeyen hata: $e");
  }
}
