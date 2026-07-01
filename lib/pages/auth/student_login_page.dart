import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/student_auth_service.dart';
import '../../screens/student_screen.dart';
import '../../screens/admin_screen.dart';
// import 'register_page.dart'; // Gecici olarak kapattik

class StudentLoginPage extends StatefulWidget {
  const StudentLoginPage({super.key});

  @override
  State<StudentLoginPage> createState() => _StudentLoginPageState();
}

class _StudentLoginPageState extends State<StudentLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lütfen tüm alanları doldurun.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      print("1. Firebase Kimlik Doğrulaması başlıyor...");
      final result = await StudentAuthService().signInWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;

      if (result.success && result.user != null) {
        print("2. Şifre Doğru! UID: ${result.user!.uid}");
        print(
            "3. Veritabanından (Firestore) Rol Çekiliyor... (Lütfen interneti kontrol edin)");

        // 🔥 ZAMAN AŞIMI (TIMEOUT) EKLENDİ! 🔥
        // Eğer 7 saniye içinde veritabanından cevap gelmezse sistemi zorla durdurur.
        String role =
            await StudentAuthService().getUserRole(result.user!.uid).timeout(
          const Duration(seconds: 7),
          onTimeout: () {
            throw Exception(
                "Veritabanına ulaşılamadı! İnternet bağlantınızı kontrol edin.");
          },
        );

        print("4. Rol Başarıyla Bulundu: $role");

        if (role == 'admin' || role == 'guard') {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (context) => const AdminScreen()));
        } else {
          Navigator.pushReplacement(context,
              MaterialPageRoute(builder: (context) => const StudentScreen()));
        }
      } else {
        print("❌ Kimlik Hatası: ${result.errorMessage}");
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Giriş Başarısız: ${result.errorMessage}'),
            backgroundColor: Colors.red));
      }
    } catch (e) {
      print("💥 HATA YAKALANDI: $e");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4)));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Giriş yapmış kullanıcı için profil kartı
  Widget _buildProfileCard(String email) {
    // E-posta uzantısına göre üniversite bilgisini al
    String universityName = 'Kayıtlı Üniversite';
    String logoPath = 'assets/logos/default.png';

    final domain = email.split('@').last.toLowerCase();

    if (domain.contains('kocaeli.edu.tr') || domain.contains('kou.edu.tr')) {
      universityName = 'Kocaeli Üniversitesi';
      logoPath = 'assets/logos/kou.png';
    } else if (domain.contains('itu.edu.tr')) {
      universityName = 'İstanbul Teknik Üniversitesi';
      logoPath = 'assets/logos/itu.png';
    }

    return GestureDetector(
      onTap: () {
        // StudentScreen'e yönlendir
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const StudentScreen()),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.orange.shade400, Colors.orange.shade600],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            // Üniversite Logosu
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.asset(
                  logoPath,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.school,
                      size: 40,
                      color: Colors.orange,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 16),
            // Öğrenci Bilgileri
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ömer Yiğit Gençoğlu',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '240204009',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      email,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    universityName,
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withOpacity(0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            // Sağ ok ikonu
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white.withOpacity(0.8),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KuryeProje Giriş'), centerTitle: true),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.delivery_dining,
                  size: 80, color: Colors.orange), // İkonu da kurye yaptık
              const SizedBox(height: 30),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  labelText: 'E-Posta',
                  prefixIcon: const Icon(Icons.email),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Şifre',
                  prefixIcon: const Icon(Icons.lock),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 30),
              // Kullanıcı giriş yapmışsa profil kartı, yapmamışsa giriş butonu göster
              FirebaseAuth.instance.currentUser != null
                  ? _buildProfileCard(
                      FirebaseAuth.instance.currentUser?.email ?? '')
                  : SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text('GİRİŞ YAP',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white)),
                      ),
                    ),
              const SizedBox(height: 20),

              // 🔥 KAYIT OL BUTONU BURADA GEÇİCİ OLARAK KAPATILDI 🔥
              // TextButton(
              //   onPressed: () {
              //     Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterPage()));
              //   },
              //   child: const Text('Hesabın yok mu? Kayıt Ol', style: TextStyle(color: Colors.grey)),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}
