import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../guards/admin_guard.dart';
import 'security_screen.dart';
import 'security_history_screen.dart';

/// Admin Panel - Tabbed Layout with BottomNavigationBar
/// Tab 1: Bekleyen Siparişler (SecurityScreen)
/// Tab 2: İşlem Geçmişi (SecurityHistoryScreen)
class AdminScreen extends StatefulWidget {
  final bool isTestMode;

  const AdminScreen({super.key, this.isTestMode = false});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();

    // Sayfa listesini oluştur (Dashboard yok, direkt sipariş listesi)
    _pages = const [
      SecurityScreen(), // 1. Bekleyen Siparişler
      SecurityHistoryScreen(), // 2. İşlem Geçmişi
    ];

    if (widget.isTestMode) {
      // 🛠️ TEST MODU: Firebase kontrolünü atla
      print("🛠️ TEST MODU AÇIK: AdminGuard devre dışı.");
    } else {
      // Gerçek mod: Admin yetkisi kontrol et
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final user = FirebaseAuth.instance.currentUser;
        if (user == null || !await AdminGuard.checkAdminAccess(user.uid)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('🛑 Admin yetkisi yok!'),
                  backgroundColor: Colors.red),
            );
            Navigator.pop(context);
          }
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        selectedItemColor: Colors.indigo,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_rounded),
            label: 'Bekleyenler',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history_rounded),
            label: 'Geçmiş',
          ),
        ],
      ),
    );
  }
}
