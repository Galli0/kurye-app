// Türkiye Üniversiteleri - Comprehensive JSON Data for Firestore
// OWASP A01: Database-backed university validation

const List<Map<String, dynamic>> turkishUniversities = [
  // ANKARA
  {
    'id': 'ankara',
    'name': 'Ankara Üniversitesi',
    'domain': 'ankara.edu.tr',
    'city': 'Ankara',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'hacettepe',
    'name': 'Hacettepe Üniversitesi',
    'domain': 'hacettepe.edu.tr',
    'city': 'Ankara',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'gazi',
    'name': 'Gazi Üniversitesi',
    'domain': 'gazi.edu.tr',
    'city': 'Ankara',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'metu',
    'name': 'Orta Doğu Teknik Üniversitesi',
    'domain': 'metu.edu.tr',
    'city': 'Ankara',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'bilkent',
    'name': 'Bilkent Üniversitesi',
    'domain': 'bilkent.edu.tr',
    'city': 'Ankara',
    'type': 'Vakıf',
    'isActive': true,
  },

  // İSTANBUL
  {
    'id': 'istanbul',
    'name': 'İstanbul Üniversitesi',
    'domain': 'istanbul.edu.tr',
    'city': 'İstanbul',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'itu',
    'name': 'İstanbul Teknik Üniversitesi',
    'domain': 'itu.edu.tr',
    'city': 'İstanbul',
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
  {
    'id': 'marmara',
    'name': 'Marmara Üniversitesi',
    'domain': 'marmara.edu.tr',
    'city': 'İstanbul',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'ytu',
    'name': 'Yıldız Teknik Üniversitesi',
    'domain': 'yildiz.edu.tr',
    'city': 'İstanbul',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'sabanci',
    'name': 'Sabancı Üniversitesi',
    'domain': 'sabanciuniv.edu.tr',
    'city': 'İstanbul',
    'type': 'Vakıf',
    'isActive': true,
  },
  {
    'id': 'koc',
    'name': 'Koç Üniversitesi',
    'domain': 'ku.edu.tr',
    'city': 'İstanbul',
    'type': 'Vakıf',
    'isActive': true,
  },

  // ESKİŞEHİR
  {
    'id': 'ogu',
    'name': 'Eskişehir Osmangazi Üniversitesi',
    'domain': 'ogu.edu.tr',
    'city': 'Eskişehir',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'anadolu',
    'name': 'Anadolu Üniversitesi',
    'domain': 'anadolu.edu.tr',
    'city': 'Eskişehir',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'estu',
    'name': 'Eskişehir Teknik Üniversitesi',
    'domain': 'estu.edu.tr',
    'city': 'Eskişehir',
    'type': 'Devlet',
    'isActive': true,
  },

  // İZMİR
  {
    'id': 'ege',
    'name': 'Ege Üniversitesi',
    'domain': 'ege.edu.tr',
    'city': 'İzmir',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'deu',
    'name': 'Dokuz Eylül Üniversitesi',
    'domain': 'deu.edu.tr',
    'city': 'İzmir',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'iztech',
    'name': 'İzmir Yüksek Teknoloji Enstitüsü',
    'domain': 'iyte.edu.tr',
    'city': 'İzmir',
    'type': 'Devlet',
    'isActive': true,
  },

  // KONYA
  {
    'id': 'selcuk',
    'name': 'Selçuk Üniversitesi',
    'domain': 'selcuk.edu.tr',
    'city': 'Konya',
    'type': 'Devlet',
    'isActive': true,
  },
  {
    'id': 'necmettin',
    'name': 'Necmettin Erbakan Üniversitesi',
    'domain': 'erbakan.edu.tr',
    'city': 'Konya',
    'type': 'Devlet',
    'isActive': true,
  },

  // BURSA
  {
    'id': 'uludag',
    'name': 'Uludağ Üniversitesi',
    'domain': 'uludag.edu.tr',
    'city': 'Bursa',
    'type': 'Devlet',
    'isActive': true,
  },

  // TRABZON
  {
    'id': 'ktu',
    'name': 'Karadeniz Teknik Üniversitesi',
    'domain': 'ktu.edu.tr',
    'city': 'Trabzon',
    'type': 'Devlet',
    'isActive': true,
  },

  // ADANA
  {
    'id': 'cu',
    'name': 'Çukurova Üniversitesi',
    'domain': 'cu.edu.tr',
    'city': 'Adana',
    'type': 'Devlet',
    'isActive': true,
  },

  // GAZİANTEP
  {
    'id': 'gantep',
    'name': 'Gaziantep Üniversitesi',
    'domain': 'gantep.edu.tr',
    'city': 'Gaziantep',
    'type': 'Devlet',
    'isActive': true,
  },

  // ERZURUM
  {
    'id': 'atauni',
    'name': 'Atatürk Üniversitesi',
    'domain': 'atauni.edu.tr',
    'city': 'Erzurum',
    'type': 'Devlet',
    'isActive': true,
  },

  // DİYARBAKIR
  {
    'id': 'dicle',
    'name': 'Dicle Üniversitesi',
    'domain': 'dicle.edu.tr',
    'city': 'Diyarbakır',
    'type': 'Devlet',
    'isActive': true,
  },

  // KAYSERİ
  {
    'id': 'erciyes',
    'name': 'Erciyes Üniversitesi',
    'domain': 'erciyes.edu.tr',
    'city': 'Kayseri',
    'type': 'Devlet',
    'isActive': true,
  },

  // SİVAS
  {
    'id': 'cumhuriyet',
    'name': 'Cumhuriyet Üniversitesi',
    'domain': 'cumhuriyet.edu.tr',
    'city': 'Sivas',
    'type': 'Devlet',
    'isActive': true,
  },

  // VAN
  {
    'id': 'yuzuncuyil',
    'name': 'Yüzüncü Yıl Üniversitesi',
    'domain': 'yyu.edu.tr',
    'city': 'Van',
    'type': 'Devlet',
    'isActive': true,
  },

  // ELAZIĞ
  {
    'id': 'firat',
    'name': 'Fırat Üniversitesi',
    'domain': 'firat.edu.tr',
    'city': 'Elazığ',
    'type': 'Devlet',
    'isActive': true,
  },

  // SAKARYA
  {
    'id': 'sakarya',
    'name': 'Sakarya Üniversitesi',
    'domain': 'sakarya.edu.tr',
    'city': 'Sakarya',
    'type': 'Devlet',
    'isActive': true,
  },

  // KOCAELİ
  {
    'id': 'kocaeli',
    'name': 'Kocaeli Üniversitesi',
    'domain': 'kocaeli.edu.tr',
    'city': 'Kocaeli',
    'type': 'Devlet',
    'isActive': true,
  },

  // TEKİRDAĞ
  {
    'id': 'nku',
    'name': 'Tekirdağ Namık Kemal Üniversitesi',
    'domain': 'nku.edu.tr',
    'city': 'Tekirdağ',
    'type': 'Devlet',
    'isActive': true,
  },

  // MANİSA
  {
    'id': 'cbu',
    'name': 'Manisa Celal Bayar Üniversitesi',
    'domain': 'cbu.edu.tr',
    'city': 'Manisa',
    'type': 'Devlet',
    'isActive': true,
  },

  // MERSİN
  {
    'id': 'mersin',
    'name': 'Mersin Üniversitesi',
    'domain': 'mersin.edu.tr',
    'city': 'Mersin',
    'type': 'Devlet',
    'isActive': true,
  },

  // ANTALYA
  {
    'id': 'akdeniz',
    'name': 'Akdeniz Üniversitesi',
    'domain': 'akdeniz.edu.tr',
    'city': 'Antalya',
    'type': 'Devlet',
    'isActive': true,
  },

  // HATAY
  {
    'id': 'mku',
    'name': 'Hatay Mustafa Kemal Üniversitesi',
    'domain': 'mku.edu.tr',
    'city': 'Hatay',
    'type': 'Devlet',
    'isActive': true,
  },

  // SAMSUN
  {
    'id': 'omu',
    'name': 'Ondokuz Mayıs Üniversitesi',
    'domain': 'omu.edu.tr',
    'city': 'Samsun',
    'type': 'Devlet',
    'isActive': true,
  },

  // ŞANLIURFA
  {
    'id': 'harran',
    'name': 'Harran Üniversitesi',
    'domain': 'harran.edu.tr',
    'city': 'Şanlıurfa',
    'type': 'Devlet',
    'isActive': true,
  },

  // AYDIN
  {
    'id': 'adu',
    'name': 'Adnan Menderes Üniversitesi',
    'domain': 'adu.edu.tr',
    'city': 'Aydın',
    'type': 'Devlet',
    'isActive': true,
  },
];
