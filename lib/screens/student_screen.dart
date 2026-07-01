import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/order_provider.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';
import '../utils/phone_formatter.dart';
import '../utils/company_detector.dart'; // Firma algılama
import '../services/clipboard_service.dart'; // Clipboard monitoring
import '../services/sms_service.dart'; // SMS listener
import 'order_history_page.dart';
import '../widgets/keep_alive_wrapper.dart';

class StudentScreen extends StatefulWidget {
  final bool isTestMode;

  const StudentScreen({super.key, this.isTestMode = false});

  @override
  State<StudentScreen> createState() => _StudentScreenState();
}

class _StudentScreenState extends State<StudentScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dormController = TextEditingController();
  final _orderNoController = TextEditingController();
  final _studentNoController = TextEditingController();
  final _noteController = TextEditingController();
  bool _isLoading = false;
  String? _selectedCompany; // Firma seçimi

  // Network status
  bool _isOnline = true;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    // Tab değişikliğinde bildirimleri okundu olarak işaretle
    _tabController.addListener(_onTabChanged);

    // Pulse animasyonu
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Lifecycle observer ekle (clipboard monitoring için)
    WidgetsBinding.instance.addObserver(this);

    if (widget.isTestMode) {
      // 🛠️ TEST MODU: Firebase'e bulaşma, sahte veri doldur
      print("🛠️ Öğrenci Test Modu: Sahte veriler yükleniyor.");
      _studentNoController.text = "240204009";
    } else {
      // Gerçek mod: Firebase'den veri çek
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final provider = context.read<OrderProvider>();
        provider.startListening();

        // SMS servisini başlat (Android için)
        final smsService = SmsService(orderProvider: provider);
        smsService.startListening();

        // Öğrenci numarasını Firestore'dan çek
        _loadStudentNumber();

        // 🌐 İnternet durumunu dinlemeye başla
        _startConnectivityListener();
      });
    }
  }

  /// Firestore'dan öğrenci numarasını çeker ve otomatik doldurur
  Future<void> _loadStudentNumber() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get()
            .timeout(const Duration(seconds: 5));

        if (doc.exists && doc.data()?['studentNo'] != null) {
          if (mounted) {
            setState(() {
              _studentNoController.text = doc.data()!['studentNo'];
            });
          }
        }
      } on TimeoutException {
        // Zaman aşımı - Sessizce devam et, TextField boş kalır
        debugPrint('⏱️ Öğrenci numarası yüklenirken zaman aşımı');
      } catch (e) {
        debugPrint('❌ Öğrenci numarası yüklenirken hata: $e');
      }
    }
  }

  /// İnternet bağlantısını gerçek zamanlı dinler
  void _startConnectivityListener() {
    _connectivitySubscription = Connectivity()
        .onConnectivityChanged
        .listen((List<ConnectivityResult> results) {
      final isConnected = results.any((result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet);

      if (mounted) {
        setState(() {
          _isOnline = isConnected;
        });
      }
    });

    // İlk durumu kontrol et
    Connectivity().checkConnectivity().then((results) {
      final isConnected = results.any((result) =>
          result == ConnectivityResult.mobile ||
          result == ConnectivityResult.wifi ||
          result == ConnectivityResult.ethernet);
      if (mounted) {
        setState(() {
          _isOnline = isConnected;
        });
      }
    });
  }

  void _onTabChanged() {
    // Siparişlerim sekmesine geçildiğinde bildirimleri okundu olarak işaretle
    if (_tabController.index == 1) {
      final provider = Provider.of<OrderProvider>(context, listen: false);
      provider.markAllNotificationsAsRead();
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _pulseController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _dormController.dispose();
    _orderNoController.dispose();
    _studentNoController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Uygulama resumed olduğunda clipboard kontrolü yap
    if (state == AppLifecycleState.resumed && mounted) {
      final provider = Provider.of<OrderProvider>(context, listen: false);
      final clipboardService = ClipboardService(orderProvider: provider);
      clipboardService.checkClipboard(context);
    }
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      if (!mounted) return;

      // Firestore'a sipariş ekle
      await context.read<OrderProvider>().addOrder(
            studentName: _nameController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            dormBlock: _dormController.text.trim(),
            orderNo: _orderNoController.text.trim(),
            note: _noteController.text.trim(),
            studentNo: _studentNoController.text.trim(),
            companyName: _selectedCompany,
          );

      if (!mounted) return;
      _showSuccessDialog();
    } on TimeoutException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              '⏱️ Bağlantı zaman aşımına uğradı, internetinizi kontrol edin.'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Sipariş gönderilemedi: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.successColor,
                size: 50,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Bildirim Gönderildi!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Güvenlik ekranına bildirim iletildi.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop();
                _clearForm();
                _tabController.animateTo(1); // Siparişlerim sekmesine geç
              },
              child: const Text('Tamam'),
            ),
          ),
        ],
      ),
    );
  }

  void _clearForm() {
    _nameController.clear();
    _phoneController.clear();
    _dormController.clear();
    _orderNoController.clear();
    _noteController.clear();
    setState(() {
      _selectedCompany = null;
    });
  }

  /// 2026 Premium Online/Offline Rozet
  Widget _buildNetworkStatusBadge() {
    return Positioned(
      top: 50,
      right: 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _isOnline ? Colors.greenAccent : Colors.redAccent,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: _isOnline
                            ? Colors.greenAccent.withOpacity(0.6)
                            : Colors.redAccent.withOpacity(0.6),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _isOnline ? 'Online' : 'Offline',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Öğrenci Paneli'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          tabs: [
            const Tab(
                text: 'Yeni Bildirim', icon: Icon(Icons.add_circle_outline)),
            Consumer<OrderProvider>(
              builder: (context, provider, _) {
                // Sadece görüntülenmemiş kabul edilmiş siparişler için badge göster
                final unviewedCount = provider.unviewedAcceptedCount;
                return Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.list_alt_rounded),
                      const SizedBox(width: 8),
                      const Text('Siparişlerim'),
                      if (unviewedCount > 0) ...[
                        const SizedBox(width: 6),
                        ScaleTransition(
                          scale: _pulseAnimation,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$unviewedCount',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Kabul edilmiş paket banner'ı
              _buildAcceptedPackageBanner(),

              // Bildirim kartı
              _buildNotificationArea(),

              // Tab içerikleri
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    KeepAliveWrapper(child: _buildNewOrderForm()),
                    KeepAliveWrapper(child: _buildMyOrdersList()),
                  ],
                ),
              ),
            ],
          ),
          // 🌐 Network Status Badge
          _buildNetworkStatusBadge(),
        ],
      ),
    );
  }

  /// Aktif Sipariş Durumu Kartı - Modern ve Zarif
  Widget _buildAcceptedPackageBanner() {
    return Consumer<OrderProvider>(
      builder: (context, provider, _) {
        final unviewedAcceptedOrders = provider.unviewedAcceptedOrders;
        final acceptedOrders = provider.acceptedOrders;
        final pendingOrders = provider.pendingOrders;

        // Görüntülenmemiş kabul edilmiş sipariş yoksa ve bekleyen yoksa gösterme
        if (unviewedAcceptedOrders.isEmpty && pendingOrders.isEmpty) {
          return const SizedBox.shrink();
        }

        return GestureDetector(
          onTap: () {
            // Bildirimleri okundu işaretle
            provider.markAllNotificationsAsRead();
            // OrderHistoryPage'e git - duruma göre uygun sekmeyi aç
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => OrderHistoryPage(
                  initialTabIndex: unviewedAcceptedOrders.isNotEmpty
                      ? 2
                      : 1, // Onaylananlar veya Bekleyenler
                ),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: unviewedAcceptedOrders.isNotEmpty
                    ? AppTheme.successColor.withOpacity(0.3)
                    : AppTheme.warningColor.withOpacity(0.3),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Durum ikonu
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: unviewedAcceptedOrders.isNotEmpty
                        ? AppTheme.successColor.withOpacity(0.12)
                        : AppTheme.warningColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: unviewedAcceptedOrders.isNotEmpty
                      ? ScaleTransition(
                          scale: _pulseAnimation,
                          child: const Icon(
                            Icons.inventory_2_rounded,
                            color: AppTheme.successColor,
                            size: 22,
                          ),
                        )
                      : const Icon(
                          Icons.schedule_rounded,
                          color: AppTheme.warningColor,
                          size: 22,
                        ),
                ),
                const SizedBox(width: 14),

                // Metin
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        unviewedAcceptedOrders.isNotEmpty
                            ? 'Güvenlikte Bekliyor'
                            : 'Onay Bekleniyor',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unviewedAcceptedOrders.isNotEmpty
                            ? '${unviewedAcceptedOrders.length} paket teslim almayı bekliyor'
                            : '${pendingOrders.length} sipariş güvenlik onayında',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),

                // Badge ve ok
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (unviewedAcceptedOrders.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: AppTheme.successColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${unviewedAcceptedOrders.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary.withOpacity(0.5),
                      size: 22,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Bildirim alanı
  Widget _buildNotificationArea() {
    return Consumer<OrderProvider>(
      builder: (context, provider, _) {
        // Sadece bu öğrencinin siparişlerine ait bildirimleri göster
        final myOrderIds = provider.allOrders.map((o) => o.id).toSet();
        final notifications = provider.notifications
            .where((n) => !n.isRead && myOrderIds.contains(n.orderId))
            .toList();

        if (notifications.isEmpty) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.successColor.withOpacity(0.1),
                AppTheme.primaryColor.withOpacity(0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.successColor.withOpacity(0.3),
            ),
          ),
          child: Column(
            children: [
              // Başlık
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withOpacity(0.1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.successColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Bildirimler (${notifications.length})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => provider.markAllNotificationsAsRead(),
                      child: const Text('Tümünü Oku'),
                    ),
                  ],
                ),
              ),

              // Bildirim listesi
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                itemCount: notifications.length > 3 ? 3 : notifications.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _buildNotificationItem(notification, provider);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNotificationItem(
      OrderNotification notification, OrderProvider provider) {
    IconData icon;
    Color color;

    switch (notification.type) {
      case NotificationType.kabulEdildi:
        icon = Icons.check_circle_rounded;
        color = AppTheme.successColor;
        break;
      case NotificationType.reddedildi:
        icon = Icons.cancel_rounded;
        color = AppTheme.errorColor;
        break;
      case NotificationType.bilgiGuncellendi:
        icon = Icons.info_rounded;
        color = AppTheme.secondaryColor;
        break;
    }

    final timeFormat = DateFormat('HH:mm');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.message,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeFormat.format(notification.createdAt),
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => provider.markNotificationAsRead(notification.id),
            icon: Icon(
              Icons.close_rounded,
              size: 18,
              color: AppTheme.textSecondary.withOpacity(0.5),
            ),
          ),
        ],
      ),
    );
  }

  /// Yeni sipariş formu
  Widget _buildNewOrderForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(),
            const SizedBox(height: 32),
            _buildSectionTitle('Kişisel Bilgiler'),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _nameController,
              label: 'Ad Soyad',
              hint: 'Örn: Ahmet Yılmaz',
              icon: Icons.person_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen adınızı ve soyadınızı girin';
                }
                if (value.trim().length < 3) {
                  return 'Ad soyad en az 3 karakter olmalıdır';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            _buildPhoneField(),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _dormController,
              label: 'Yurt / Blok',
              hint: 'Örn: A Blok - 305',
              icon: Icons.apartment_rounded,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Lütfen yurt veya blok bilgisi girin';
                }
                return null;
              },
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('Öğrenci Bilgileri'),
            const SizedBox(height: 16),
            _buildTextField(
              controller: _studentNoController,
              label: 'Öğrenci Numarası',
              hint: 'Örnek: 240204009',
              icon: Icons.badge_outlined,
              validator: (value) {
                // Öğrenci numarası opsiyonel
                return null;
              },
            ),
            const SizedBox(height: 32),
            _buildSectionTitle('Sipariş Bilgileri'),
            const SizedBox(height: 16),
            _buildCompanyDropdown(),
            const SizedBox(height: 20),
            _buildOrderNoField(),
            const SizedBox(height: 20),
            _buildTextField(
              controller: _noteController,
              label: 'Not (Opsiyonel)',
              hint: 'Örn: Kapıda bekleyeceğim',
              icon: Icons.note_alt_rounded,
              maxLines: 2,
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _submitForm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send_rounded, size: 22),
                          SizedBox(width: 12),
                          Text(
                            'Bildir',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Siparişlerim listesi
  Widget _buildMyOrdersList() {
    return Consumer<OrderProvider>(
      builder: (context, provider, _) {
        final orders = provider.allOrders;

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.inbox_rounded,
                    size: 50,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Henüz sipariş yok',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Yeni bir kurye bildirimi oluşturun',
                  style: TextStyle(
                    color: AppTheme.textSecondary.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            return _buildOrderCard(orders[index], provider);
          },
        );
      },
    );
  }

  Widget _buildOrderCard(Order order, OrderProvider provider) {
    final timeFormat = DateFormat('HH:mm');
    final dateFormat = DateFormat('dd MMM', 'tr_TR');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
        // Kırmızı sol kenar reddedilenler için
        border: order.status == OrderStatus.reddedildi
            ? const Border(
                left: BorderSide(
                  color: AppTheme.errorColor,
                  width: 4,
                ),
              )
            : null,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Firma ikonu (yoksa durum ikonu)
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: (order.companyName != null
                            ? CompanyDetector.getCompanyColor(order.companyName)
                            : _getStatusColor(order.status))
                        .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    order.companyName != null
                        ? CompanyDetector.getCompanyIcon(order.companyName)
                        : order.status == OrderStatus.reddedildi
                            ? Icons.error_outline
                            : _getStatusIcon(order.status),
                    color: order.companyName != null
                        ? CompanyDetector.getCompanyColor(order.companyName)
                        : _getStatusColor(order.status),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),

                // Bilgiler
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNo,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.dormBlock} • ${timeFormat.format(order.createdAt)} ${dateFormat.format(order.createdAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),

                // Durum badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _getStatusColor(order.status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.status.displayName,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _getStatusColor(order.status),
                    ),
                  ),
                ),

                // Düzenle butonu (sadece teslim edilmemişler için)
                if (order.canEdit) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _showEditDialog(order, provider),
                    icon: Icon(
                      Icons.edit_rounded,
                      color: AppTheme.primaryColor.withOpacity(0.7),
                      size: 20,
                    ),
                    tooltip: 'Düzenle',
                  ),
                ],
              ],
            ),
          ),

          // Not varsa göster
          if (order.note.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: const BoxDecoration(
                color: AppTheme.backgroundColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.note_alt_rounded,
                    size: 16,
                    color: AppTheme.textSecondary.withOpacity(0.6),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      order.note,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary.withOpacity(0.8),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Red sebebi varsa göster (reddedilenler için)
          if (order.status == OrderStatus.reddedildi &&
              order.rejectionReason != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.08),
                borderRadius: BorderRadius.only(
                  bottomLeft: order.note.isEmpty
                      ? const Radius.circular(16)
                      : Radius.zero,
                  bottomRight: order.note.isEmpty
                      ? const Radius.circular(16)
                      : Radius.zero,
                ),
                border: Border(
                  top: BorderSide(
                    color: AppTheme.errorColor.withOpacity(0.2),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: AppTheme.errorColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Red Sebebi: ${order.rejectionReason}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.errorColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color _getStatusColor(OrderStatus status) {
    switch (status) {
      case OrderStatus.bekleniyor:
        return AppTheme.warningColor;
      case OrderStatus.kabulEdildi:
        return AppTheme.successColor;
      case OrderStatus.reddedildi:
        return AppTheme.errorColor;
    }
  }

  IconData _getStatusIcon(OrderStatus status) {
    switch (status) {
      case OrderStatus.bekleniyor:
        return Icons.hourglass_empty_rounded;
      case OrderStatus.kabulEdildi:
        return Icons.check_circle_rounded;
      case OrderStatus.reddedildi:
        return Icons.cancel_rounded;
    }
  }

  void _showEditDialog(Order order, OrderProvider provider) {
    final phoneController = TextEditingController(text: order.phoneNumber);
    final noteController = TextEditingController(text: order.note);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.edit_rounded,
                color: AppTheme.primaryColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Text('Siparişi Düzenle'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                PhoneNumberFormatter(),
              ],
              decoration: InputDecoration(
                labelText: 'Telefon Numarası',
                prefixIcon: const Icon(Icons.phone_rounded),
                filled: true,
                fillColor: AppTheme.backgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Not',
                prefixIcon: const Icon(Icons.note_alt_rounded),
                filled: true,
                fillColor: AppTheme.backgroundColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              final success = await provider.editOrder(
                orderId: order.id,
                phoneNumber: phoneController.text.trim(),
                note: noteController.text.trim(),
              );

              if (!context.mounted) return;
              Navigator.pop(context);

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    success ? 'Sipariş güncellendi ✓' : 'Güncelleme başarısız',
                  ),
                  backgroundColor:
                      success ? AppTheme.successColor : AppTheme.errorColor,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.all(16),
                ),
              );
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppTheme.secondaryColor.withOpacity(0.15),
            AppTheme.primaryColor.withOpacity(0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppTheme.primaryColor,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kurye Bekliyorsanız',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Bilgilerinizi girin, güvenlik ekranları otomatik güncellenecektir.',
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppTheme.textPrimary,
      ),
    );
  }

  Widget _buildPhoneField() {
    return TextFormField(
      controller: _phoneController,
      keyboardType: TextInputType.phone,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        PhoneNumberFormatter(),
      ],
      validator: PhoneNumberValidator.validate,
      decoration: InputDecoration(
        labelText: 'Telefon Numarası',
        hintText: '05XX XXX XX XX',
        prefixIcon:
            const Icon(Icons.phone_rounded, color: AppTheme.primaryColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.errorColor),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppTheme.primaryColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppTheme.errorColor),
        ),
      ),
    );
  }

  /// Firma seçimi dropdown'u
  Widget _buildCompanyDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedCompany,
      decoration: InputDecoration(
        labelText: 'Firma',
        hintText: 'Siparişiniz hangi firmadan?',
        // Sol taraf: Seçilen firmanın ikonu ve rengi
        prefixIcon: Icon(
          _selectedCompany != null
              ? CompanyDetector.getCompanyIcon(_selectedCompany)
              : Icons.delivery_dining_rounded,
          color: _selectedCompany != null
              ? CompanyDetector.getCompanyColor(_selectedCompany)
              : AppTheme.textSecondary,
          size: 24,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.errorColor),
        ),
      ),
      items: CompanyDetector.companyOptions.map((company) {
        return DropdownMenuItem<String>(
          value: company,
          child: Text(
            company,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
          ),
        );
      }).toList(),
      onChanged: (value) {
        setState(() {
          _selectedCompany = value;
        });
      },
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Lütfen bir firma seçin';
        }
        return null;
      },
      dropdownColor: Colors.white,
      borderRadius: BorderRadius.circular(16),
      // Varsayılan ok ikonu kalsın (icon: parametresi yok)
    );
  }

  /// Sipariş/Takip Numarası giriş alanı
  Widget _buildOrderNoField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _orderNoController,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(15),
          ],
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Lütfen geçerli bir sipariş numarası giriniz';
            }
            if (value.length < 3) {
              return 'Sipariş numarası en az 3 haneli olmalıdır';
            }
            return null;
          },
          decoration: InputDecoration(
            labelText: 'Sipariş/Takip Numarası',
            hintText: 'Örn: 123456789012345',
            prefixIcon: Container(
              margin: const EdgeInsets.all(8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.confirmation_number_rounded,
                color: AppTheme.primaryColor,
                size: 22,
              ),
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide:
                  const BorderSide(color: AppTheme.primaryColor, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppTheme.errorColor),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: AppTheme.textSecondary.withOpacity(0.7),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Lütfen alışveriş yaptığınız sitedeki sipariş numarasını giriniz ki güvenlik paketini tanıyabilsin.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary.withOpacity(0.7),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
