import 'package:shared_preferences/shared_preferences.dart';

/// Authentication Service - Kullanıcı adı/şifre ile giriş
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _keyIsLoggedIn = 'is_logged_in';
  static const String _keyUsername = 'username';

  // Hardcoded güvenlik credentials (demo için)
  // Gerçek projede Firestore'dan alınmalı
  static const String _adminUsername = 'admin';
  static const String _adminPassword = '123456';

  String? _currentUsername;
  String? get currentUsername => _currentUsername;
  bool get isLoggedIn => _currentUsername != null;

  /// Uygulama başladığında session kontrolü
  Future<bool> checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;

    if (isLoggedIn) {
      _currentUsername = prefs.getString(_keyUsername);
      return true;
    }
    return false;
  }

  /// Kullanıcı adı ve şifre ile giriş
  Future<bool> login(String username, String password) async {
    // Basit kontrol (demo için)
    // Gerçek projede Firestore'dan kullanıcı bilgisi çekilmeli
    if (username == _adminUsername && password == _adminPassword) {
      _currentUsername = username;

      // Session'ı kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyIsLoggedIn, true);
      await prefs.setString(_keyUsername, username);

      return true;
    }
    return false;
  }

  /// Çıkış yap
  Future<void> logout() async {
    _currentUsername = null;

    // Session'ı temizle
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyIsLoggedIn);
    await prefs.remove(_keyUsername);
  }
}
