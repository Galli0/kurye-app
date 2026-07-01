import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfile {
  final String uid;
  final String displayName;
  final String email;
  final String studentNo;
  final String university;
  final String department;
  final String avatarId;
  final int totalOrders;
  final String rank;
  final int savingsMinutes;

  UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.studentNo,
    required this.university,
    required this.department,
    required this.avatarId,
    required this.totalOrders,
    required this.rank,
    required this.savingsMinutes,
  });

  factory UserProfile.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserProfile(
      uid: doc.id,
      displayName: data['displayName'] ?? 'Öğrenci',
      email: data['email'] ?? '',
      studentNo: data['studentNo'] ?? 'Unknown',
      university: data['university'] ?? 'KampüsKurye',
      department: data['department'] ?? 'Genel',
      avatarId: data['avatarId'] ?? 'avatar_1',
      totalOrders: data['totalOrders'] ?? 0,
      rank: _calculateRank(data['totalOrders'] ?? 0),
      savingsMinutes:
          (data['totalOrders'] ?? 0) * 15, // Her sipariş 15 dk tasarruf
    );
  }

  static String _calculateRank(int orders) {
    if (orders > 50) return 'Efsane';
    if (orders > 20) return 'Usta';
    if (orders > 10) return 'Gurme';
    if (orders > 5) return 'Müdavim';
    return 'Yeni Üye';
  }

  Map<String, dynamic> toMap() {
    return {
      'displayName': displayName,
      'email': email,
      'studentNo': studentNo,
      'university': university,
      'department': department,
      'avatarId': avatarId,
      'totalOrders': totalOrders,
    };
  }
}
