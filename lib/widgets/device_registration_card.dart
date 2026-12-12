import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../main.dart';
import '../theme/app_colors.dart';

/// Menampilkan status izin notifikasi dan Firebase Installation ID (FID)
/// agar mudah disalin ke Firebase Console untuk pengujian notifikasi.
class DeviceRegistrationCard extends StatelessWidget {
  const DeviceRegistrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.notifications_active_outlined, size: 18, color: AppColors.primary),
              SizedBox(width: 8),
              Text(
                'Status Perangkat FCM',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (kIsWeb || defaultTargetPlatform != TargetPlatform.android)
            Text(
              'Notifikasi push FCM hanya aktif di perangkat Android.',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
            )
          else ...[
            ValueListenableBuilder<AuthorizationStatus?>(
            valueListenable: notificationService.authorizationStatus,
            builder: (context, status, _) {
              return Text(
                'Izin notifikasi: ${status?.name ?? "belum diketahui"}',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
              );
            },
          ),
          const SizedBox(height: 10),
          ValueListenableBuilder<String?>(
            valueListenable: notificationService.installationId,
            builder: (context, id, _) {
              if (id == null) {
                return const Row(
                  children: [
                    SizedBox(
                      height: 14,
                      width: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Mendaftarkan perangkat ke FCM...',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Firebase Installation ID (FID):',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    id,
                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: id));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Installation ID berhasil disalin'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin Installation ID'),
                  ),
                ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
