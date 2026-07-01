import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import 'student_login_page.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserProfile? _userProfile;
  bool _isLoading = true;
  String _selectedAvatarId = 'avatar_1';

  // Avatar listesi - Asset isimleri
  final List<String> _avatars = [
    'avatar_1',
    'avatar_2',
    'avatar_3',
    'avatar_4',
    'avatar_5',
    'avatar_6',
    'avatar_7',
    'avatar_8'
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    // 1. Önce Cache'den yükle (Hızlı gösterim)
    final prefs = await SharedPreferences.getInstance();
    final cachedAvatar = prefs.getString('cached_avatar_id');
    final cachedName = prefs.getString('cached_display_name');
    final cachedRank = prefs.getString('cached_rank');

    if (cachedAvatar != null || cachedName != null) {
      if (mounted) {
        setState(() {
          if (cachedAvatar != null) _selectedAvatarId = cachedAvatar;

          // Geçici profil oluştur (Cache'den)
          _userProfile = UserProfile(
              uid: '',
              displayName: cachedName ?? 'Öğrenci',
              email: '',
              studentNo: '...',
              university: 'KampüsKurye',
              department: '...',
              avatarId: cachedAvatar ?? 'avatar_1',
              totalOrders: 0,
              rank: cachedRank ?? '-',
              savingsMinutes: 0);
        });
      }
    }

    // 2. Sonra Firestore'dan güncel veriyi çek
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists) {
          final profile = UserProfile.fromFirestore(doc);
          if (mounted) {
            setState(() {
              _userProfile = profile;
              _selectedAvatarId = profile.avatarId;
              _isLoading = false;
            });
            // Cache güncelle
            await prefs.setString('cached_avatar_id', profile.avatarId);
            await prefs.setString('cached_display_name', profile.displayName);
            await prefs.setString('cached_rank', profile.rank);
          }
        }
      } catch (e) {
        debugPrint('Profil yükleme hatası: $e');
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateAvatar(String newAvatarId) async {
    setState(() => _selectedAvatarId = newAvatarId);

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Firestore güncelle
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'avatarId': newAvatarId});
      // Cache güncelle
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('cached_avatar_id', newAvatarId);
    }

    if (mounted) Navigator.pop(context); // Sheet'i kapat
  }

  Future<void> _logout() async {
    await AuthService().logout();
    if (mounted) {
      // Tüm route stack'i temizleyip login sayfasına git
      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const StudentLoginPage()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Profil yüklenene kadar veya boşsa varsayılan değerler
    if (_isLoading && _userProfile == null) {
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final displayProfile = _userProfile ??
        UserProfile(
            uid: '',
            displayName: 'Yükleniyor...',
            email: '',
            studentNo: '...',
            university: 'KampüsKurye',
            department: '...',
            avatarId: _selectedAvatarId,
            totalOrders: 0,
            rank: '-',
            savingsMinutes: 0);

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            // 1. Dijital Kimlik Kartı
            _buildDigitalIdCard(displayProfile),
            const SizedBox(height: 24),

            // 2. İstatistikler
            _buildStatistics(displayProfile),
            const SizedBox(height: 24),

            // 3. Ayarlar Listesi
            _buildSettingsList(),
          ],
        ),
      ),
    );
  }

  Widget _buildDigitalIdCard(UserProfile profile) {
    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade800, Colors.blue.shade400],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Arka plan desenleri
          Positioned(
            right: -30,
            top: -30,
            child: CircleAvatar(
              radius: 60,
              backgroundColor: Colors.white.withOpacity(0.1),
            ),
          ),
          Positioned(
            left: -20,
            bottom: -20,
            child: CircleAvatar(
              radius: 40,
              backgroundColor: Colors.white.withOpacity(0.1),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Üst satır: Üniversite ve Logo
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.university,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Öğrenci Kimliği',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.6),
                            fontSize: 10,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    Icon(Icons.nfc_rounded,
                        color: Colors.white.withOpacity(0.6), size: 30),
                  ],
                ),
                const Spacer(),

                // Orta: Avatar ve İsim
                Row(
                  children: [
                    GestureDetector(
                      // Avatara tıklayınca da değiştirme açılabilir
                      onTap: () => _showAvatarSelectionSheet(),
                      child: CircleAvatar(
                        radius: 35,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.grey.shade200,
                          // Gerçek asset varsa: AssetImage('assets/avatars/${profile.avatarId}.png')
                          // Şimdilik icon placeholder
                          child: Icon(Icons.person,
                              size: 40, color: Colors.grey.shade400),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.displayName.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profile.studentNo,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 14,
                              fontFamily: 'monospace',
                              letterSpacing: 2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Spacer(),

                // Alt: Bölüm ve QR
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        profile.department,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Icon(Icons.qr_code_2,
                          size: 24, color: Colors.black),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatistics(UserProfile profile) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildStatCard('Toplam Sipariş', '${profile.totalOrders}',
            Icons.shopping_bag_outlined, Colors.orange),
        _buildStatCard(
            'Rütbe', profile.rank, Icons.stars_rounded, Colors.purple),
        _buildStatCard('Tasarruf', '${profile.savingsMinutes} dk',
            Icons.timer_outlined, Colors.green),
      ],
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.face_rounded,
            title: 'Avatarımı Değiştir',
            onTap: _showAvatarSelectionSheet,
            color: Colors.blue,
          ),
          const Divider(height: 1, indent: 60),
          _buildSettingsTile(
            icon: Icons.notifications_none_rounded,
            title: 'Bildirim Ayarları',
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Yakında eklenecek...')),
              );
            },
            color: Colors.orange,
          ),
          const Divider(height: 1, indent: 60),
          _buildSettingsTile(
            icon: Icons.logout_rounded,
            title: 'Çıkış Yap',
            onTap: _logout,
            color: Colors.red,
            isDestructive: true,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required Color color,
    bool isDestructive = false,
  }) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: isDestructive ? Colors.red : AppTheme.textPrimary,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }

  void _showAvatarSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Avatarını Seç',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _avatars.length,
              itemBuilder: (context, index) {
                final avatarId = _avatars[index];
                final isSelected = _selectedAvatarId == avatarId;

                return GestureDetector(
                  onTap: () => _updateAvatar(avatarId),
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: AppTheme.primaryColor, width: 3)
                          : null,
                    ),
                    child: CircleAvatar(
                      backgroundColor: Colors.grey.shade100,
                      // Gerçek assetler eklendiğinde: AssetImage('assets/avatars/$avatarId.png')
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color:
                              isSelected ? AppTheme.primaryColor : Colors.grey,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
