import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

// Sonuçları döndürmek için yardımcı sınıf
class AuthResult {
  final bool success;
  final String? errorMessage;
  final bool needsEmailVerification;
  final User? user;

  AuthResult({
    required this.success,
    this.errorMessage,
    this.needsEmailVerification = false,
    this.user,
  });
}

class StudentAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================================================
  // 🧠 YARDIMCI FONKSİYON: Mailden Üniversiteyi Bulur
  // ==================================================
  String _detectUniversityFromEmail(String email) {
    if (!email.contains('@')) return 'gatepass_hq'; // Hata koruması
    final domain = email.split('@').last.toLowerCase();

    if (domain.contains('itu.edu.tr')) return 'itu';
    if (domain.contains('kocaeli.edu.tr') || domain.contains('kou.edu.tr'))
      return 'kou';
    if (domain.contains('metu.edu.tr') || domain.contains('odtu.edu.tr'))
      return 'odtu';
    if (domain.contains('boun.edu.tr')) return 'bogazici';
    if (domain.contains('sakarya.edu.tr')) return 'sakarya';

    return 'gatepass_hq';
  }

  // ==================================================
  // 1. KAYIT OLMA (REGISTER)
  // ==================================================
  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email,
            password: password,
          )
          .timeout(const Duration(seconds: 5));

      // 2. Maili analiz et ve Üniversite ID'sini bul
      String detectedUniId = _detectUniversityFromEmail(email);

      // 3. Doğrulama maili gönder (ŞU ANLIK KAPATTIK - BURASI DONDURUYOR OLABİLİR)
      // if (userCredential.user != null && !userCredential.user!.emailVerified) {
      //   await userCredential.user!.sendEmailVerification();
      // }

      // Firestore'a kaydet
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'email': email,
        'role': 'student',
        'universityId': detectedUniId, // 👈 İŞTE SİHİRLİ ANAHTAR BURASI
        'createdAt': FieldValue.serverTimestamp(),
      }).timeout(const Duration(seconds: 5));

      return AuthResult(
          success: true,
          needsEmailVerification: true,
          user: userCredential.user);
    } on TimeoutException {
      return AuthResult(
        success: false,
        errorMessage:
            '⏱️ Bağlantı zaman aşımına uğradı, internetinizi kontrol edin.',
      );
    } catch (e) {
      return AuthResult(success: false, errorMessage: e.toString());
    }
  }

  // ==================================================
  // 2. GİRİŞ YAPMA (LOGIN) - Hem yeni hem eski ismi destekler
  // ==================================================

  // Ana Metod
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth
          .signInWithEmailAndPassword(
            email: email,
            password: password,
          )
          .timeout(const Duration(seconds: 5));

      // E-posta doğrulandı mı kontrol et
      if (userCredential.user != null && !userCredential.user!.emailVerified) {
        return AuthResult(
          success: false,
          errorMessage:
              'Lütfen e-postanızı doğrulayın. Spam klasörünü kontrol etmeyi unutmayın.',
          needsEmailVerification: true,
          user: userCredential.user,
        );
      }

      return AuthResult(success: true, user: userCredential.user);
    } on TimeoutException {
      return AuthResult(
        success: false,
        errorMessage:
            '⏱️ Bağlantı zaman aşımına uğradı, internetinizi kontrol edin.',
      );
    } on FirebaseAuthException catch (e) {
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'Bu e-posta ile kayıtlı kullanıcı bulunamadı.';
          break;
        case 'wrong-password':
          errorMessage = 'Hatalı şifre.';
          break;
        case 'invalid-email':
          errorMessage = 'Geçersiz e-posta formatı.';
          break;
        case 'user-disabled':
          errorMessage = 'Bu hesap devre dışı bırakılmış.';
          break;
        default:
          errorMessage = 'Giriş başarısız: ${e.message}';
      }
      return AuthResult(success: false, errorMessage: errorMessage);
    } catch (e) {
      return AuthResult(
          success: false, errorMessage: 'Bir hata oluştu: ${e.toString()}');
    }
  }

  // ⚠️ KÖPRÜ METODU: Eski kodların kırılmaması için
  Future<AuthResult> loginWithEmail(
      {required String email, required String password}) async {
    return signInWithEmail(email: email, password: password);
  }

  // ==================================================
  // 3. ÇIKIŞ YAPMA (LOGOUT) - Hem yeni hem eski ismi destekler
  // ==================================================

  // Ana Metod
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ⚠️ KÖPRÜ METODU: Eski kodların kırılmaması için
  Future<void> logout() async {
    return signOut();
  }

  // ==================================================
  // 4. MAİL DOĞRULAMA İŞLEMLERİ
  // ==================================================

  // Doğrulama mailini tekrar gönder
  Future<AuthResult> resendEmailVerification() async {
    try {
      User? user = _auth.currentUser;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        return AuthResult(success: true);
      }
      return AuthResult(
          success: false,
          errorMessage: "Kullanıcı bulunamadı veya zaten doğrulanmış.");
    } catch (e) {
      return AuthResult(success: false, errorMessage: e.toString());
    }
  }

  // Şifre sıfırlama maili
  Future<AuthResult> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return AuthResult(success: true);
    } catch (e) {
      return AuthResult(success: false, errorMessage: e.toString());
    }
  }

  // ==================================================
  // 5. KULLANICI BİLGİLERİ VE ROLLER
  // ==================================================

  // Rolü getir (Admin mi Öğrenci mi?)
  Future<String> getUserRole(String uid) async {
    try {
      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 5));

      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['role'] ?? 'student';
      }
      return 'student';
    } on TimeoutException {
      debugPrint('⏱️ getUserRole timeout');
      return 'student';
    } catch (e) {
      debugPrint("❌ Rol çekme hatası: $e");
      return 'student';
    }
  }

  // ⚠️ KÖPRÜ METODU: Eski kodların kırılmaması için
  Future<String> getUserRoleByUid(String uid) async {
    return getUserRole(uid);
  }

  // 🌍 Kullanıcının Üniversite ID'sini getir (Multi-Tenant)
  Future<String?> getCurrentUserUniId() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return null;

      DocumentSnapshot doc =
          await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['universityId'];
      }
      return null;
    } catch (e) {
      debugPrint("Üniversite ID çekme hatası: $e");
      return null;
    }
  }

  // Üniversite bilgisini getir (eski versiyon - isim döndürür)
  Future<String?> getUserUniversity() async {
    try {
      User? user = _auth.currentUser;
      if (user == null) return null;

      DocumentSnapshot doc = await _firestore
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 5));

      if (doc.exists && doc.data() != null) {
        final data = doc.data() as Map<String, dynamic>;
        return data['university'];
      }
      return null;
    } on TimeoutException {
      debugPrint('⏱️ getUserUniversity timeout');
      return null;
    } catch (e) {
      debugPrint('❌ getUserUniversity error: $e');
      return null;
    }
  }

  // Şu anki kullanıcı ID'sini al
  String? get currentUserId => _auth.currentUser?.uid;
}
