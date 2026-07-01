import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'admin_login_page.dart';
import 'admin_screen.dart';
import 'student_login_page.dart';
import 'student_screen.dart';
import '../guards/admin_guard.dart';
import 'smart_dashboard.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late StreamSubscription<List<ConnectivityResult>> _connectivitySubscription;
  bool _isOnline = true;
  bool _isAdmin = false;

  // Kullanıcı Durumu
  bool _isRegistered = false;
  bool _showQuickOrder = false;
  String? _userName;
  String? _userDorm;
  String? _userPhone;

  // Hızlı Sipariş Kontrolcüleri
  final _quickOrderIdController = TextEditingController();
  final _quickDormController = TextEditingController();
  final _quickPhoneController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );
    _controller.forward();
    _startConnectivityListener();
    _checkAdminAccess();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isRegistered = prefs.getBool('isRegistered') ?? false;
        if (_isRegistered) {
          _userName = prefs.getString('userName');
          _userDorm = prefs.getString('userDorm');
          _userPhone = prefs.getString('userPhone');

          // Hızlı sipariş için kayıtlı bilgileri doldur
          _quickDormController.text = _userDorm ?? '';
          _quickPhoneController.text = _userPhone ?? '';
        }
      });
    }
  }

  Future<void> _checkAdminAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final isAdmin = await AdminGuard.checkAdminAccess(user.uid);
      if (mounted) {
        setState(() {
          _isAdmin = isAdmin;
        });
      }
    }
  }

  // Akıllı Adres Güncelleme Mantığı
  Future<void> _handleQuickOrder() async {
    if (_quickOrderIdController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lütfen sipariş kodunu girin.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final currentDormInput = _quickDormController.text.trim();
    final currentPhoneInput = _quickPhoneController.text.trim();

    // Eğer girilen bilgiler kayıtlı olandan farklıysa sor
    final dormChanged = _userDorm != null &&
        currentDormInput.isNotEmpty &&
        currentDormInput != _userDorm;
    final phoneChanged = _userPhone != null &&
        currentPhoneInput.isNotEmpty &&
        currentPhoneInput != _userPhone;

    if (dormChanged || phoneChanged) {
      final shouldUpdate = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Bilgi Değişikliği'),
          content: const Text(
            'Değiştirdiğiniz bilgileri profilinize kaydetmek ister misiniz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hayır', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Evet, Kaydet',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );

      if (shouldUpdate == true) {
        final prefs = await SharedPreferences.getInstance();
        if (dormChanged) {
          await prefs.setString('userDorm', currentDormInput);
        }
        if (phoneChanged) {
          await prefs.setString('userPhone', currentPhoneInput);
        }
        if (mounted) {
          setState(() {
            if (dormChanged) _userDorm = currentDormInput;
            if (phoneChanged) _userPhone = currentPhoneInput;
          });
        }
      }
    }

    // Sipariş İşlemi Simülasyonu
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hızlı sipariş güvenliğe bildirildi!'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
      _quickOrderIdController.clear();
      setState(() => _showQuickOrder = false);
      FocusScope.of(context).unfocus();
    }
  }

  void _startConnectivityListener() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      if (mounted) {
        setState(() {
          _isOnline = results.contains(ConnectivityResult.mobile) ||
              results.contains(ConnectivityResult.wifi) ||
              results.contains(ConnectivityResult.ethernet);
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _connectivitySubscription.cancel();
    _quickOrderIdController.dispose();
    _quickDormController.dispose();
    _quickPhoneController.dispose();
    super.dispose();
  }

  Widget _buildNetworkStatusBadge() {
    if (_isOnline) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      margin: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        color: Colors.redAccent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.wifi_off, color: Colors.white, size: 16),
          SizedBox(width: 8),
          Text(
            'İnternet Bağlantısı Yok',
            style: TextStyle(color: Colors.white, fontSize: 12),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: Container(
        decoration: BoxDecoration(
          // Güvenlik butonu için hala gradient istenip istenmediği belirtilmedi,
          // genel UI "Gradient KULLANMA" dendiği için bunu da düze çeviriyorum.
          color: const Color(0xFF1565C0),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminLoginPage()),
            );
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.security, color: Colors.white),
          label: const Text(
            'Güvenlik',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          // Arka Plan (Solid Renk)
          Container(
            color: const Color(0xFFF5F7FA), // Kırık Beyaz
          ),

          // Dekoratif Daireler (Opaklığı azaltılmış veya kaldırılmış - Modern look için tutuyorum ama pastel)
          Positioned(
            top: -100,
            right: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: -50,
            left: -50,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo ve Başlık
                      _buildHeader(),
                      const SizedBox(height: 30),

                      // Bağlantı Durumu
                      _buildNetworkStatusBadge(),
                      const SizedBox(height: 20),

                      // ANA İÇERİK: Kayıtlı mı Değil mi?
                      if (_isRegistered) ...[
                        // Hızlı Sipariş Butonu
                        _buildQuickOrderButton(),
                        // Açılır Hızlı Sipariş Formu
                        if (_showQuickOrder) ...[
                          const SizedBox(height: 16),
                          _buildQuickOrderCard(),
                        ],
                      ] else ...[
                        _buildStudentButton(),
                      ],

                      const SizedBox(height: 40), // Alt boşluk

                      // Geliştirici Test Menüsü Butonu
                      TextButton(
                        onPressed: () => _showDevMenu(context),
                        child: Text(
                          'Geliştirici Seçenekleri',
                          style: TextStyle(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickOrderCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.grey.shade200),
        // Gölge yok - Modern Flat
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on_rounded,
                  color: Colors.orange.shade700, size: 24),
              const SizedBox(width: 10),
              const Text(
                'Hızlı Sipariş Ver',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Sipariş ID
          _buildModernInput(
            controller: _quickOrderIdController,
            label: 'Sipariş Numarası',
            icon: Icons.numbers_rounded,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 16),

          // Yurt / Blok (Prefilled)
          _buildModernInput(
            controller: _quickDormController,
            label: 'Yurt / Blok',
            icon: Icons.location_city_rounded,
          ),
          const SizedBox(height: 16),

          // Telefon Numarası (Prefilled)
          _buildModernInput(
            controller: _quickPhoneController,
            label: 'Telefon Numarası',
            icon: Icons.phone_rounded,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 24),

          // Aksiyon Butonu
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: _handleQuickOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black, // Modern Siyah buton
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'GÜVENLİĞE BİLDİR',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickOrderButton() {
    return GestureDetector(
      onTap: () {
        setState(() => _showQuickOrder = !_showQuickOrder);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1565C0),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.4),
              blurRadius: 25,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.flash_on_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _userName != null
                        ? 'Merhaba, $_userName!'
                        : 'Hızlı Sipariş',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Hızlı sipariş vermek için dokun',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: AnimatedRotation(
                turns: _showQuickOrder ? 0.25 : 0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(Icons.arrow_forward, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModernInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
        filled: true,
        fillColor: Colors.grey.shade50,
        prefixIcon: Icon(icon, color: Colors.grey.shade400),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.1), // Hafif gölge
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.delivery_dining,
            size: 64,
            color: Color(0xFF1565C0), // Koyu mavi logo
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Kampüs Kurye',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1565C0), // Koyu mavi başlık
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Hızlı, Güvenilir, Kampüs İçi Teslimat',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildStudentButton() {
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (context) => const StudentLoginPage())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF1565C0), // Düz renk (Gradient yok)
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.4),
              blurRadius: 25,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.school, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 20),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Öğrenci Girişi',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Sipariş vermek için giriş yapın',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_forward, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // 🛠️ GELİŞTİRİCİ TEST MENÜSÜ
  // ═══════════════════════════════════════════════════════
  void _showDevMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFF1A1A2E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Üst çizgi
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Başlık
              Row(
                children: [
                  Icon(Icons.developer_mode,
                      color: Colors.red.shade400, size: 24),
                  const SizedBox(width: 10),
                  const Text(
                    'Geliştirici Test Menüsü',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Firebase Auth bypass ile hızlı giriş',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.5), fontSize: 13),
              ),
              const SizedBox(height: 24),

              // 🕵️ Hızlı Öğrenci Girişi
              _buildDevMenuButton(
                context: ctx,
                icon: Icons.school_rounded,
                emoji: '🕵️‍♂️',
                title: 'Hızlı Öğrenci Girişi (Bypass)',
                subtitle: 'Anonim giriş → Student role → StudentScreen',
                color: Colors.blue,
                onTap: () => _devLoginAsStudent(ctx),
              ),
              const SizedBox(height: 12),

              // 👮 Hızlı Güvenlik Girişi
              _buildDevMenuButton(
                context: ctx,
                icon: Icons.shield_rounded,
                emoji: '👮‍♂️',
                title: 'Hızlı Güvenlik Girişi (Bypass)',
                subtitle: 'Anonim giriş → Admin role → AdminScreen',
                color: Colors.indigo,
                onTap: () => _devLoginAsAdmin(ctx),
              ),
              const SizedBox(height: 12),

              // 🚀 Smart Dashboard
              _buildDevMenuButton(
                context: ctx,
                icon: Icons.speed_rounded,
                emoji: '⚡',
                title: 'Smart Dashboard (Performans)',
                subtitle: 'IndexedStack + BottomNav Demo',
                color: Colors.orange,
                onTap: () => _devOpenSmartDashboard(ctx),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDevMenuButton({
    required BuildContext context,
    required IconData icon,
    required String emoji,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 24)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: color, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  /// Bodoslama Öğrenci Girişi — Firebase'e bulaşmadan direkt aç
  Future<void> _devLoginAsStudent(BuildContext ctx) async {
    Navigator.pop(ctx); // Bottom sheet'i kapat
    print("🚀 Web Öğrenci Modu: Direkt giriş yapılıyor...");
    await Future.delayed(const Duration(milliseconds: 100));
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const StudentScreen(isTestMode: true),
        ),
      );
    }
  }

  /// Bodoslama Dal — Firebase'e selam bile vermeden direkt sayfayı aç
  Future<void> _devLoginAsAdmin(BuildContext ctx) async {
    Navigator.pop(ctx); // Bottom sheet'i kapat
    print("🚀 Web Admin Modu: Sayfa açılıyor...");
    await Future.delayed(const Duration(milliseconds: 100));
    if (context.mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => const AdminScreen(isTestMode: true),
        ),
      );
    }
  }

  /// Smart Dashboard'u aç
  Future<void> _devOpenSmartDashboard(BuildContext ctx) async {
    Navigator.pop(ctx);
    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SmartDashboard()),
      );
    }
  }
}
