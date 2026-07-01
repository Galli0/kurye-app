import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../providers/order_provider.dart';
import '../utils/tracking_number_extractor.dart';
import '../utils/company_detector.dart';
import 'notification_service.dart';

/// Clipboard monitoring servisi - Pano içeriğini kontrol eder
class ClipboardService {
  final OrderProvider orderProvider;
  String? _lastCheckedClipboard;

  ClipboardService({required this.orderProvider});

  /// Clipboard içeriğini kontrol et ve takip numarası varsa dialog göster
  Future<void> checkClipboard(BuildContext context) async {
    try {
      final clipboardData = await Clipboard.getData(Clipboard.kTextPlain);
      final clipboardText = clipboardData?.text;

      if (clipboardText == null || clipboardText.isEmpty) {
        return;
      }

      // Aynı metni tekrar kontrol etme
      if (clipboardText == _lastCheckedClipboard) {
        return;
      }

      _lastCheckedClipboard = clipboardText;

      // Takip numarası ara
      final trackingNumber =
          TrackingNumberExtractor.extractTrackingNumber(clipboardText);

      if (trackingNumber == null) {
        debugPrint('ℹ️ Clipboard\'ta takip numarası bulunamadı');
        return;
      }

      // Firma adını algıla
      final companyName = CompanyDetector.detectCompany(clipboardText);

      debugPrint('✅ Clipboard\'ta takip numarası bulundu: $trackingNumber');
      if (companyName != null) {
        debugPrint('🏢 Firma algılandı: $companyName');
      }

      // Context hala geçerli mi kontrol et
      if (!context.mounted) return;

      // Onay dialog'u göster
      _showConfirmationDialog(
        context: context,
        trackingNumber: trackingNumber,
        companyName: companyName,
        clipboardText: clipboardText,
      );
    } catch (e) {
      debugPrint('❌ Clipboard kontrol hatası: $e');
      // Hata durumunda uygulama çökmesin
    }
  }

  /// Onay dialog'u göster
  void _showConfirmationDialog({
    required BuildContext context,
    required String trackingNumber,
    required String? companyName,
    required String clipboardText,
  }) {
    if (!context.mounted) return;

    final companyDisplayName = companyName != null
        ? CompanyDetector.getCompanyDisplayName(companyName)
        : 'Bilinmeyen';

    final companyColor = CompanyDetector.getCompanyColor(companyName);
    final companyIcon = CompanyDetector.getCompanyIcon(companyName);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.content_paste, color: companyColor),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Yeni Takip Numarası Bulundu!',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Firma bilgisi
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: companyColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: companyColor.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(companyIcon, color: companyColor, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Takip No: $trackingNumber',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Firma: $companyDisplayName',
                          style: TextStyle(
                            color: companyColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bu siparişi sisteme eklemek ister misiniz?',
              style: TextStyle(fontSize: 14),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              debugPrint('❌ Kullanıcı siparişi iptal etti');
            },
            child: Text(
              'İptal',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.of(context).pop();
              await _addOrderFromClipboard(
                trackingNumber: trackingNumber,
                companyName: companyName,
              );
            },
            icon: const Icon(Icons.check),
            label: const Text('Evet, Ekle'),
            style: ElevatedButton.styleFrom(
              backgroundColor: companyColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// Clipboard'dan sipariş ekle
  Future<void> _addOrderFromClipboard({
    required String trackingNumber,
    required String? companyName,
  }) async {
    try {
      await orderProvider.addOrder(
        studentName: 'Pano ile eklendi', // Kullanıcı daha sonra düzenleyebilir
        phoneNumber: '',
        dormBlock: 'Belirsiz',
        orderNo: trackingNumber,
        note: 'Clipboard\'tan otomatik eklendi',
        companyName: companyName,
      );

      debugPrint('🎉 Sipariş clipboard\'tan eklendi: $trackingNumber');

      // Bildirim göster
      await NotificationService().showOrderCapturedNotification(
        trackingNumber: trackingNumber,
        companyName: companyName,
        source: 'Clipboard',
      );
    } catch (e) {
      debugPrint('❌ Clipboard sipariş ekleme hatası: $e');
    }
  }

  /// Son kontrol edilen clipboard'u sıfırla
  void resetLastChecked() {
    _lastCheckedClipboard = null;
  }
}
