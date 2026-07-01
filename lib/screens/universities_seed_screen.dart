import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../utils/simple_seeder.dart';

/// Admin/Development screen for seeding universities
/// This screen should only be accessible during development or by admins
class UniversitiesSeedScreen extends StatefulWidget {
  const UniversitiesSeedScreen({super.key});

  @override
  State<UniversitiesSeedScreen> createState() => _UniversitiesSeedScreenState();
}

class _UniversitiesSeedScreenState extends State<UniversitiesSeedScreen> {
  bool _isLoading = false;
  String _statusMessage = '';
  bool _seedingNeeded = false;

  @override
  void initState() {
    super.initState();
    _checkSeedingStatus();
  }

  Future<void> _checkSeedingStatus() async {
    setState(() {
      _isLoading = true;
      _statusMessage = '🔍 Checking Firestore...';
    });

    try {
      // Simple check - just assume we need seeding for now
      setState(() {
        _seedingNeeded = true;
        _statusMessage = '⚠️ Ready to seed universities';
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error checking status: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _seedTestUniversities() async {
    setState(() {
      _isLoading = true;
      _statusMessage = '🌱 Seeding 3 test universities...';
    });

    try {
      await SimpleSeeder.seedTestUniversities();
      setState(() {
        _statusMessage = '✅ Successfully seeded 3 test universities!';
        _isLoading = false;
        _seedingNeeded = false;
      });

      _showSuccessDialog('3 test universities uploaded!');
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Seeding failed: $e';
        _isLoading = false;
      });

      _showErrorDialog(e.toString());
    }
  }

  Future<void> _seedAllUniversities() async {
    setState(() {
      _isLoading = true;
      _statusMessage = '🌱 Seeding all 45 universities...';
    });

    try {
      await SimpleSeeder.seedAllUniversities();
      setState(() {
        _statusMessage = '✅ Successfully seeded all universities!';
        _isLoading = false;
        _seedingNeeded = false;
      });

      _showSuccessDialog('All 45 universities uploaded!');
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Seeding failed: $e';
        _isLoading = false;
      });

      _showErrorDialog(e.toString());
    }
  }

  Future<void> _clearAllUniversities() async {
    // Confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Uyarı'),
        content: const Text(
          'Firestore\'daki TÜM üniversiteleri silmek istediğinizden emin misiniz?\n\n'
          'Bu işlem geri alınamaz!',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isLoading = true;
      _statusMessage = '🗑️ Deleting all universities...';
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final snapshot = await firestore.collection('universities').get();

      for (var doc in snapshot.docs) {
        await doc.reference.delete();
        debugPrint('Deleted: ${doc.id}');
      }

      setState(() {
        _statusMessage = '✅ All universities deleted! Ready to re-seed.';
        _isLoading = false;
        _seedingNeeded = true;
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✅ ${snapshot.docs.length} üniversite silindi'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Delete failed: $e';
        _isLoading = false;
      });

      _showErrorDialog(e.toString());
    }
  }

  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('✅ Başarılı'),
        content: Text(
          '$message\n\n'
          'Artık kayıt ekranında otomatik üniversite eşleşmesi çalışacak.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context); // Ana ekrana dön
            },
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String error) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('❌ Hata'),
        content: Text('Yükleme başarısız:\n\n$error'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Universities Seeder'),
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.school,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 24),
            const Text(
              'University Database Seeder',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              'This tool uploads 45 Turkish universities to Firestore',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Status Card
            Card(
              color: _seedingNeeded ? Colors.orange[50] : Colors.green[50],
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      'Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _statusMessage,
                      style: const TextStyle(fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Action Buttons
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _seedTestUniversities,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.science),
              label: const Text('Test (3 Universities)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),

            const SizedBox(height: 12),

            ElevatedButton.icon(
              onPressed: _isLoading ? null : _seedAllUniversities,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_upload),
              label: const Text('Seed All (45 Universities)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 16),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _isLoading ? null : _checkSeedingStatus,
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Status'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _isLoading ? null : _clearAllUniversities,
              icon: const Icon(Icons.delete_forever, color: Colors.red),
              label: const Text('Clear All (Delete)',
                  style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: const BorderSide(color: Colors.red),
              ),
            ),

            const SizedBox(height: 24),

            Text(
              '💡 Click CLEAR ALL, then restart app to auto-seed 45 universities',
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue[700],
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
