// Firebase Console'da universities collection'ı silmek için:
// 1. https://console.firebase.google.com/ → projectkurye
// 2. Firestore Database → universities collection
// 3. Her dokümanda "..." → Delete document
//
// Veya Firebase CLI ile:
// firebase firestore:delete universities --recursive -y

// Alternatif: Flutter'dan silmek için bu kodu çalıştır:
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> clearUniversities() async {
  final firestore = FirebaseFirestore.instance;
  final snapshot = await firestore.collection('universities').get();

  for (var doc in snapshot.docs) {
    await doc.reference.delete();
    print('Deleted: ${doc.id}');
  }

  print('All universities deleted! Restart app to re-seed.');
}
