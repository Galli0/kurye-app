import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:provider/provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'providers/order_provider.dart';
import 'providers/statistics_provider.dart';
import 'providers/history_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

// import 'services/app_check_service.dart'; // TODO: Enable after pub.dev updates

/// Arka Plan Dinleyicisi (Background Handler)
/// Uygulama kapalıyken veya arka plandayken çalışır.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Arka planda Firebase servislerini kullanmak için initialize etmek gerekebilir
  await Firebase.initializeApp();
  debugPrint("Arka Plan Bildirimi: ${message.notification?.title}");
}

/// İzin ve Token Alma (Init Fonksiyonu)
Future<void> setupPushNotifications() async {
  final fcm = FirebaseMessaging.instance;

  // 1. İzin İste (iOS ve Android 13+)
  NotificationSettings settings = await fcm.requestPermission(
    alert: true,
    badge: true,
    sound: true,
    provisional: false,
  );

  debugPrint('Kullanıcı İzin Durumu: ${settings.authorizationStatus}');

  // 2. Token Al
  try {
    String? token = await fcm.getToken();
    // Token'ı konsola yazdır (Veritabanı kaydı sonradan yapılacak)
    debugPrint("FCM Token: $token");
  } catch (e) {
    debugPrint("FCM Token alma hatası: $e");
  }

  // 3. Ön Plan Dinleyicisi (Foreground)
  // Uygulama açıkken (ekran aktifken) mesaj gelirse:
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint("Ön Plan Bildirimi Geldi: ${message.notification?.title}");
    debugPrint("Mesaj İçeriği: ${message.notification?.body}");
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('tr_TR', null);

  // Firebase'i başlat
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Firestore Offline Persistence (Web için)
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  // OWASP A05: Firebase App Check - Bot/Abuse Protection
  // TODO: Uncomment after resolving dependency conflicts
  // await AppCheckService.initialize();

  // FCM sadece mobil platformlarda çalışır (Web'de devre dışı)
  if (!kIsWeb) {
    // 1. Arka Plan Handler'ı Kaydet
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // 2. Kurulum Fondksiyonunu Çağır
    await setupPushNotifications();

    /*
    // Eski servis kullanımı (geçici olarak pasif)
    // await FCMService().initialize();
    */
  }

  runApp(const KuryeApp());

  // Otomatik University Seeding (NON-BLOCKING - app başladıktan sonra)
  // Don't await - let it run in background
  _autoSeedUniversities();
}

/// Auto-seed universities if collection is empty (runs in background)
Future<void> _autoSeedUniversities() async {
  try {
    debugPrint('🔍 Checking if universities seeding is needed...');
    final firestore = FirebaseFirestore.instance;
    final snapshot = await firestore.collection('universities').limit(1).get();

    if (snapshot.docs.isEmpty) {
      debugPrint('🌱 Universities collection is empty, auto-seeding...');

      final universities = [
        // ANKARA
        {
          'id': 'ankara',
          'name': 'Ankara Üniversitesi',
          'domain': 'ankara.edu.tr',
          'city': 'Ankara',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'hacettepe',
          'name': 'Hacettepe Üniversitesi',
          'domain': 'hacettepe.edu.tr',
          'city': 'Ankara',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'gazi',
          'name': 'Gazi Üniversitesi',
          'domain': 'gazi.edu.tr',
          'city': 'Ankara',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'metu',
          'name': 'Orta Doğu Teknik Üniversitesi',
          'domain': 'metu.edu.tr',
          'city': 'Ankara',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'bilkent',
          'name': 'Bilkent Üniversitesi',
          'domain': 'bilkent.edu.tr',
          'city': 'Ankara',
          'type': 'Vakıf',
          'isActive': true
        },

        // İSTANBUL
        {
          'id': 'istanbul',
          'name': 'İstanbul Üniversitesi',
          'domain': 'istanbul.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'itu',
          'name': 'İstanbul Teknik Üniversitesi',
          'domain': 'itu.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'bogazici',
          'name': 'Boğaziçi Üniversitesi',
          'domain': 'boun.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'marmara',
          'name': 'Marmara Üniversitesi',
          'domain': 'marmara.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'ytu',
          'name': 'Yıldız Teknik Üniversitesi',
          'domain': 'yildiz.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'sabanci',
          'name': 'Sabancı Üniversitesi',
          'domain': 'sabanciuniv.edu.tr',
          'city': 'İstanbul',
          'type': 'Vakıf',
          'isActive': true
        },
        {
          'id': 'koc',
          'name': 'Koç Üniversitesi',
          'domain': 'ku.edu.tr',
          'city': 'İstanbul',
          'type': 'Vakıf',
          'isActive': true
        },

        // ESKİŞEHİR
        {
          'id': 'ogu',
          'name': 'Eskişehir Osmangazi Üniversitesi',
          'domain': 'ogu.edu.tr',
          'city': 'Eskişehir',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'anadolu',
          'name': 'Anadolu Üniversitesi',
          'domain': 'anadolu.edu.tr',
          'city': 'Eskişehir',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'estu',
          'name': 'Eskişehir Teknik Üniversitesi',
          'domain': 'estu.edu.tr',
          'city': 'Eskişehir',
          'type': 'Devlet',
          'isActive': true
        },

        // İZMİR
        {
          'id': 'ege',
          'name': 'Ege Üniversitesi',
          'domain': 'ege.edu.tr',
          'city': 'İzmir',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'deu',
          'name': 'Dokuz Eylül Üniversitesi',
          'domain': 'deu.edu.tr',
          'city': 'İzmir',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'iztech',
          'name': 'İzmir Yüksek Teknoloji Enstitüsü',
          'domain': 'iyte.edu.tr',
          'city': 'İzmir',
          'type': 'Devlet',
          'isActive': true
        },

        // KONYA
        {
          'id': 'selcuk',
          'name': 'Selçuk Üniversitesi',
          'domain': 'selcuk.edu.tr',
          'city': 'Konya',
          'type': 'Devlet',
          'isActive': true
        },
        {
          'id': 'necmettin',
          'name': 'Necmettin Erbakan Üniversitesi',
          'domain': 'erbakan.edu.tr',
          'city': 'Konya',
          'type': 'Devlet',
          'isActive': true
        },

        // BURSA
        {
          'id': 'uludag',
          'name': 'Uludağ Üniversitesi',
          'domain': 'uludag.edu.tr',
          'city': 'Bursa',
          'type': 'Devlet',
          'isActive': true
        },

        // TRABZON
        {
          'id': 'ktu',
          'name': 'Karadeniz Teknik Üniversitesi',
          'domain': 'ktu.edu.tr',
          'city': 'Trabzon',
          'type': 'Devlet',
          'isActive': true
        },

        // ADANA
        {
          'id': 'cu',
          'name': 'Çukurova Üniversitesi',
          'domain': 'cu.edu.tr',
          'city': 'Adana',
          'type': 'Devlet',
          'isActive': true
        },

        // GAZİANTEP
        {
          'id': 'gantep',
          'name': 'Gaziantep Üniversitesi',
          'domain': 'gantep.edu.tr',
          'city': 'Gaziantep',
          'type': 'Devlet',
          'isActive': true
        },

        // ERZURUM
        {
          'id': 'atauni',
          'name': 'Atatürk Üniversitesi',
          'domain': 'atauni.edu.tr',
          'city': 'Erzurum',
          'type': 'Devlet',
          'isActive': true
        },

        // DİYARBAKIR
        {
          'id': 'dicle',
          'name': 'Dicle Üniversitesi',
          'domain': 'dicle.edu.tr',
          'city': 'Diyarbakır',
          'type': 'Devlet',
          'isActive': true
        },

        // KAYSERİ
        {
          'id': 'erciyes',
          'name': 'Erciyes Üniversitesi',
          'domain': 'erciyes.edu.tr',
          'city': 'Kayseri',
          'type': 'Devlet',
          'isActive': true
        },

        // SİVAS
        {
          'id': 'cumhuriyet',
          'name': 'Cumhuriyet Üniversitesi',
          'domain': 'cumhuriyet.edu.tr',
          'city': 'Sivas',
          'type': 'Devlet',
          'isActive': true
        },

        // VAN
        {
          'id': 'yuzuncuyil',
          'name': 'Yüzüncü Yıl Üniversitesi',
          'domain': 'yyu.edu.tr',
          'city': 'Van',
          'type': 'Devlet',
          'isActive': true
        },

        // ELAZIĞ
        {
          'id': 'firat',
          'name': 'Fırat Üniversitesi',
          'domain': 'firat.edu.tr',
          'city': 'Elazığ',
          'type': 'Devlet',
          'isActive': true
        },

        // SAKARYA
        {
          'id': 'sakarya',
          'name': 'Sakarya Üniversitesi',
          'domain': 'sakarya.edu.tr',
          'city': 'Sakarya',
          'type': 'Devlet',
          'isActive': true
        },

        // KOCAELİ
        {
          'id': 'kocaeli',
          'name': 'Kocaeli Üniversitesi',
          'domain': 'kocaeli.edu.tr',
          'city': 'Kocaeli',
          'type': 'Devlet',
          'isActive': true
        },

        // TEKİRDAĞ
        {
          'id': 'nku',
          'name': 'Tekirdağ Namık Kemal Üniversitesi',
          'domain': 'nku.edu.tr',
          'city': 'Tekirdağ',
          'type': 'Devlet',
          'isActive': true
        },

        // MANİSA
        {
          'id': 'cbu',
          'name': 'Manisa Celal Bayar Üniversitesi',
          'domain': 'cbu.edu.tr',
          'city': 'Manisa',
          'type': 'Devlet',
          'isActive': true
        },

        // MERSİN
        {
          'id': 'mersin',
          'name': 'Mersin Üniversitesi',
          'domain': 'mersin.edu.tr',
          'city': 'Mersin',
          'type': 'Devlet',
          'isActive': true
        },

        // ANTALYA
        {
          'id': 'akdeniz',
          'name': 'Akdeniz Üniversitesi',
          'domain': 'akdeniz.edu.tr',
          'city': 'Antalya',
          'type': 'Devlet',
          'isActive': true
        },

        // HATAY
        {
          'id': 'mku',
          'name': 'Hatay Mustafa Kemal Üniversitesi',
          'domain': 'mku.edu.tr',
          'city': 'Hatay',
          'type': 'Devlet',
          'isActive': true
        },

        // SAMSUN
        {
          'id': 'omu',
          'name': 'Ondokuz Mayıs Üniversitesi',
          'domain': 'omu.edu.tr',
          'city': 'Samsun',
          'type': 'Devlet',
          'isActive': true
        },

        // ŞANLIURFA
        {
          'id': 'harran',
          'name': 'Harran Üniversitesi',
          'domain': 'harran.edu.tr',
          'city': 'Şanlıurfa',
          'type': 'Devlet',
          'isActive': true
        },

        // AYDIN
        {
          'id': 'adu',
          'name': 'Adnan Menderes Üniversitesi',
          'domain': 'adu.edu.tr',
          'city': 'Aydın',
          'type': 'Devlet',
          'isActive': true
        },

        // Additional major universities
        {
          'id': 'ybu',
          'name': 'Yeditepe Üniversitesi',
          'domain': 'yeditepe.edu.tr',
          'city': 'İstanbul',
          'type': 'Vakıf',
          'isActive': true
        },
        {
          'id': 'bahcesehir',
          'name': 'Bahçeşehir Üniversitesi',
          'domain': 'bahcesehir.edu.tr',
          'city': 'İstanbul',
          'type': 'Vakıf',
          'isActive': true
        },
        {
          'id': 'tobb',
          'name': 'TOBB Ekonomi ve Teknoloji Üniversitesi',
          'domain': 'etu.edu.tr',
          'city': 'Ankara',
          'type': 'Vakıf',
          'isActive': true
        },
        {
          'id': 'ozyegin',
          'name': 'Özyeğin Üniversitesi',
          'domain': 'ozyegin.edu.tr',
          'city': 'İstanbul',
          'type': 'Vakıf',
          'isActive': true
        },
      ];

      for (var uni in universities) {
        await firestore
            .collection('universities')
            .doc(uni['id'] as String)
            .set({
          ...uni,
          'createdAt': FieldValue.serverTimestamp(),
        });
        debugPrint('✅ Seeded: ${uni['name']}');
      }

      debugPrint(
          '🎉 Auto-seeding completed! ${universities.length} universities added.');
    } else {
      debugPrint('✅ Universities collection already exists, skipping seed.');
    }
  } catch (e) {
    debugPrint('⚠️ Auto-seeding failed (non-critical): $e');
  }
}

class KuryeApp extends StatelessWidget {
  const KuryeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => OrderProvider()),
        ChangeNotifierProvider(create: (context) => StatisticsProvider()),
        ChangeNotifierProvider(create: (context) => HistoryProvider()),
      ],
      child: MaterialApp(
        title: 'KampüsKurye',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );
  }
}
