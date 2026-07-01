import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Firebase App Check Service
/// OWASP A05: Security Misconfiguration - Bot/Abuse Protection
/// Protects backend from unauthorized access, bots, and abuse
class AppCheckService {
  // Private constructor
  AppCheckService._();

  /// Initialize Firebase App Check
  /// Must be called AFTER Firebase.initializeApp() but BEFORE any Firestore calls
  static Future<void> initialize() async {
    try {
      if (kIsWeb) {
        // Web: reCAPTCHA v3
        // TODO: Replace with your actual reCAPTCHA site key from Firebase Console
        // Get it from: https://console.firebase.google.com/project/projectkuryet/appcheck
        await FirebaseAppCheck.instance.activate(
          webProvider: ReCaptchaV3Provider(
              '6LdXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'), // REPLACE THIS
        );
        debugPrint('✅ App Check activated (Web - reCAPTCHA v3)');
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        // Android: Play Integrity API
        await FirebaseAppCheck.instance.activate(
          androidProvider: AndroidProvider.playIntegrity,
        );
        debugPrint('✅ App Check activated (Android - Play Integrity)');
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        // iOS: DeviceCheck
        await FirebaseAppCheck.instance.activate(
          appleProvider: AppleProvider.deviceCheck,
        );
        debugPrint('✅ App Check activated (iOS - DeviceCheck)');
      }

      // Enable debug mode in development (allows local testing)
      if (kDebugMode) {
        debugPrint('⚠️ App Check Debug Mode: Add debug token from console');
        // Debug token will be printed in console on first run
        // Add it to: https://console.firebase.google.com/project/projectkuryet/appcheck
      }
    } catch (e) {
      debugPrint('⚠️ App Check initialization failed: $e');
      // Don't throw - allow app to continue
      // In production, you may want to stop execution here
    }
  }

  /// Get current App Check token (for debugging)
  static Future<String?> getToken() async {
    try {
      final token = await FirebaseAppCheck.instance.getToken();
      return token;
    } catch (e) {
      debugPrint('⚠️ Failed to get App Check token: $e');
      return null;
    }
  }

  /// Verify App Check is active
  static Future<bool> isActive() async {
    try {
      final token = await getToken();
      return token != null;
    } catch (e) {
      return false;
    }
  }
}
