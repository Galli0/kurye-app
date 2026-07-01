import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Simple Universities Seeder - Simplified version for testing
class SimpleSeeder {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Seed just a few test universities first
  static Future<void> seedTestUniversities() async {
    try {
      debugPrint('🌱 Starting TEST seeding (3 universities)...');

      final testUniversities = [
        {
          'id': 'ogu',
          'name': 'Eskişehir Osmangazi Üniversitesi',
          'domain': 'ogu.edu.tr',
          'city': 'Eskişehir',
          'type': 'Devlet',
          'isActive': true,
        },
        {
          'id': 'ankara',
          'name': 'Ankara Üniversitesi',
          'domain': 'ankara.edu.tr',
          'city': 'Ankara',
          'type': 'Devlet',
          'isActive': true,
        },
        {
          'id': 'bogazici',
          'name': 'Boğaziçi Üniversitesi',
          'domain': 'boun.edu.tr',
          'city': 'İstanbul',
          'type': 'Devlet',
          'isActive': true,
        },
      ];

      // Upload one by one with logging
      for (var university in testUniversities) {
        debugPrint('📤 Uploading: ${university['name']}...');

        await _firestore
            .collection('universities')
            .doc(university['id'] as String)
            .set({
          ...university,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        debugPrint('✅ Uploaded: ${university['name']}');
      }

      debugPrint('🎉 TEST seeding completed!');
    } on FirebaseException catch (e) {
      debugPrint('❌ Firebase error: ${e.code} - ${e.message}');
      rethrow;
    } catch (e, stackTrace) {
      debugPrint('❌ Unexpected error: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Seed all 45 universities with better error handling
  static Future<void> seedAllUniversities() async {
    try {
      debugPrint('🌱 Starting FULL seeding (45 universities)...');

      final turkishUniversities = _getAllUniversities();
      int successCount = 0;
      int errorCount = 0;

      for (var university in turkishUniversities) {
        try {
          await _firestore
              .collection('universities')
              .doc(university['id'] as String)
              .set({
            ...university,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          successCount++;
          if (successCount % 10 == 0) {
            debugPrint(
                '📊 Progress: $successCount/${turkishUniversities.length}');
          }
        } catch (e) {
          errorCount++;
          debugPrint('❌ Failed to upload ${university['name']}: $e');
        }
      }

      debugPrint('🎉 Seeding completed!');
      debugPrint('✅ Success: $successCount');
      debugPrint('❌ Errors: $errorCount');
    } catch (e, stackTrace) {
      debugPrint('❌ Critical error: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  static List<Map<String, dynamic>> _getAllUniversities() {
    return [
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
        'id': 'ihsan',
        'name': 'İhsan Doğramacı Bilkent Üniversitesi',
        'domain': 'bilkent.edu.tr',
        'city': 'Ankara',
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
  }
}
