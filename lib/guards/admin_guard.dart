import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminGuard {
  static Future<bool> checkAdminAccess(String uid) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return false;

      // ❌ İPTAL EDİLEN KOD: E-posta doğrulaması kontrolünü devre dışı bıraktık
      // if (!user.emailVerified) {
      //   print('AdminGuard: E-posta doğrulanmamış.');
      //   return false;
      // }

      // Sadece veritabanındaki "role: admin" mi diye bakıyoruz
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      if (!doc.exists) {
        print('AdminGuard: Kullanıcı dokümanı bulunamadı.');
        return false;
      }

      final data = doc.data();
      final role = data?['role'];

      // Eğer rol 'admin' ise KAPIYI AÇ
      if (role == 'admin') {
        print('✅ AdminGuard: Erişim ONAYLANDI (Admin)');
        return true;
      } else {
        print('🛑 AdminGuard: Erişim REDDEDİLDİ. Rol: $role');
        return false;
      }
    } catch (e) {
      print('AdminGuard Hatası: $e');
      return false;
    }
  }
}
