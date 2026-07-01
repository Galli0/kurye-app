import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  print("👑 MASTER ADMIN OLUŞTURULUYOR...");

  try {
    // 1. Firebase Auth'da kullanıcıyı oluştur
    UserCredential userCredential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: "admin@kurye.com",
      password: "123456",
    );

    // 2. Firestore'a 'admin' yetkisiyle kaydet
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userCredential.user!.uid)
        .set({
      'email': "admin@kurye.com",
      'role': 'admin', // İŞTE SİHİRLİ ANAHTAR BU!
      'university': 'Yönetim Merkezi',
      'createdAt': FieldValue.serverTimestamp(),
    });

    print("✅ BAŞARILI! Giriş Bilgileri:");
    print("Email: admin@kurye.com");
    print("Şifre: 123456");
  } catch (e) {
    if (e.toString().contains('email-already-in-use')) {
      print("⚠️ Bu admin hesabı zaten var. Giriş yapabilirsin.");
      // Eğer zaten varsa, sadece rolünü admin yapalım garanti olsun
      // (Burası biraz karmaşık olur, manuel halledilir. Genelde gerekmez.)
    } else {
      print("❌ HATA: $e");
    }
  }

  runApp(const MaterialApp(
      home: Scaffold(body: Center(child: Text("ADMIN OLUŞTURULDU")))));
}
