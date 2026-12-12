import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'about_page.dart';
import '../auth/landing_page.dart';
import '../auth/widgets/google_sign_in_unavailable.dart';
import '../vehicle/vehicle_list_page.dart';
import '../dashboard/nearby_locations_page.dart';
import '../dashboard/reminder_page.dart';
import '../main_screen.dart';
import 'package:odotrack/services/app_data_store.dart';
import '../../theme/app_colors.dart';
import '../../utils/image_helper.dart';
import '../../widgets/app_bottom_nav_bar.dart';

class ProfilePage extends StatefulWidget {
  final bool isEmbedded;
  const ProfilePage({super.key, this.isEmbedded = false});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  void _showAvatarPickerDialog() {
    final store = AppDataStore.instance;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Foto Profil', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.camera_alt, color: AppColors.primary),
                ),
                title: const Text('Ambil Foto dari Kamera'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final photo = await ImageHelper.pickImageAsBase64(ImageSource.camera);
                  if (photo != null && mounted) {
                    final bytes = ImageHelper.decodeBase64(photo);
                    if (bytes != null) _showConfirmPhotoDialog(bytes);
                  }
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.photo_library, color: AppColors.primary),
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final photo = await ImageHelper.pickImageAsBase64(ImageSource.gallery);
                  if (photo != null && mounted) {
                    final bytes = ImageHelper.decodeBase64(photo);
                    if (bytes != null) _showConfirmPhotoDialog(bytes);
                  }
                },
              ),
              if (store.userPhoto != null && store.userPhoto!.isNotEmpty)
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.errorLight,
                    child: Icon(Icons.delete_outline, color: AppColors.error),
                  ),
                  title: const Text('Hapus Foto Profil', style: TextStyle(color: AppColors.error)),
                  onTap: () async {
                    Navigator.pop(ctx);
                    if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
                    store.updateProfilePhoto(null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConfirmPhotoDialog(Uint8List imageBytes) {
    final controller = TransformationController();
    final boundaryKey = GlobalKey();
    double currentScale = 1.0;
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void applyScale(double nextScale) {
            final clamped = nextScale.clamp(0.8, 4.0);
            setDialogState(() {
              currentScale = clamped;
              controller.value = Matrix4.identity()..scaleByDouble(clamped, clamped, 1.0, 1.0);
            });
          }

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text(
              'Atur & Konfirmasi Foto',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Geser atau cubit foto untuk zoom in / zoom out sebelum disimpan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.primary, width: 3),
                    color: Colors.grey.shade100,
                  ),
                  child: ClipOval(
                    child: RepaintBoundary(
                      key: boundaryKey,
                      child: InteractiveViewer(
                        transformationController: controller,
                        minScale: 0.8,
                        maxScale: 4.0,
                        boundaryMargin: const EdgeInsets.all(60),
                        onInteractionEnd: (_) {
                          setDialogState(() {
                            currentScale = controller.value.getMaxScaleOnAxis().clamp(0.8, 4.0);
                          });
                        },
                        child: Image.memory(
                          imageBytes,
                          width: 220,
                          height: 220,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Zoom Out',
                      onPressed: isSaving ? null : () => applyScale(currentScale - 0.3),
                      icon: const Icon(Icons.zoom_out, color: AppColors.primary),
                    ),
                    Text(
                      '${(currentScale * 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    IconButton(
                      tooltip: 'Zoom In',
                      onPressed: isSaving ? null : () => applyScale(currentScale + 0.3),
                      icon: const Icon(Icons.zoom_in, color: AppColors.primary),
                    ),
                    TextButton(
                      onPressed: isSaving ? null : () => applyScale(1.0),
                      child: const Text('Reset', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.spaceBetween,
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: isSaving
                    ? null
                    : () async {
                        setDialogState(() => isSaving = true);
                        if (!await AppDataStore.instance.requireOnlineForWrite(context)) {
                          if (ctx.mounted) setDialogState(() => isSaving = false);
                          return;
                        }
                        String resultBase64 = base64Encode(imageBytes);
                        try {
                          final boundary = boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                          if (boundary != null) {
                            final ui.Image captured = await boundary.toImage(pixelRatio: 2.0);
                            final byteData = await captured.toByteData(format: ui.ImageByteFormat.png);
                            if (byteData != null) {
                              resultBase64 = base64Encode(byteData.buffer.asUint8List());
                            }
                          }
                        } catch (_) {}
                        AppDataStore.instance.updateProfilePhoto(resultBase64);
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Foto profil berhasil diperbarui!'),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Gunakan Foto Ini', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    ).then((_) => controller.dispose());
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar dari Akun', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              signOutGoogleIfInitialized();
              AppDataStore.instance.logoutUser();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LandingPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Keluar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog() {
    final store = AppDataStore.instance;
    final nameController = TextEditingController(text: store.userName);
    final roleController = TextEditingController(text: store.userRole);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Edit Profil',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Perbarui nama dan status kepemilikan Anda:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: 'Nama Lengkap',
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: roleController,
              decoration: InputDecoration(
                labelText: 'Status / Peran',
                prefixIcon: const Icon(Icons.badge_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.length < 2 || !RegExp(r"^[a-zA-Z\s.'-]+$").hasMatch(name)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Nama lengkap minimal 2 huruf dan hanya boleh berisi huruf.'),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }
              if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
              if (!ctx.mounted) return;
              final role = roleController.text.trim().isNotEmpty
                  ? roleController.text.trim()
                  : 'Pemilik Kendaraan Pribadi';
              store.updateProfile(name, role);
              Navigator.pop(ctx);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profil berhasil diperbarui dan tersinkronisasi!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showNotificationSettingsSheet() {
    final store = AppDataStore.instance;
    bool service = store.notifService;
    bool tax = store.notifTax;
    bool h7 = store.notifH7;
    bool h30 = store.notifH30;
    bool h1 = store.notifH1;
    bool sound = store.soundEnabled;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Pengaturan Notifikasi Pengingat (FR-10)',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Atur jenjang notifikasi bertingkat: H-30, H-7, dan H-1.',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Pengingat Servis Odometer',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Beri tahu saat mendekati target kilometer',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: service,
                onChanged: (val) {
                  setSheetState(() => service = val);
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Pengingat Pajak STNK',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Beri tahu saat mendekati jatuh tempo tahunan',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: tax,
                onChanged: (val) {
                  setSheetState(() => tax = val);
                },
              ),
              const Divider(height: 1),
              // FR-10: Tiered Notification (H-30)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Peringatan Awal (H-30)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Notifikasi persiapan 1 bulan sebelum jatuh tempo',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: h30,
                onChanged: (val) {
                  setSheetState(() => h30 = val);
                },
              ),
              const Divider(height: 1),
              // FR-10: Tiered Notification (H-7)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Peringatan Menengah (H-7)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Notifikasi seminggu sebelum jatuh tempo',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: h7,
                onChanged: (val) {
                  setSheetState(() => h7 = val);
                },
              ),
              const Divider(height: 1),
              // FR-10: Tiered Notification (H-1)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Peringatan Kritis (H-1)',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Notifikasi mendesak satu hari sebelum jatuh tempo',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: h1,
                onChanged: (val) {
                  setSheetState(() => h1 = val);
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeTrackColor: AppColors.primary,
                title: const Text(
                  'Suara & Getar',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
                subtitle: const Text(
                  'Nyalakan efek suara untuk pengingat penting',
                  style: TextStyle(fontSize: 12.5),
                ),
                value: sound,
                onChanged: (val) {
                  setSheetState(() => sound = val);
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    store.updateNotificationSettings(
                      service: service,
                      tax: tax,
                      h7: h7,
                      h30: h30,
                      h1: h1,
                      sound: sound,
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pengaturan notifikasi bertingkat berhasil disimpan!'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  child: const Text(
                    'Simpan Pengaturan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppDataStore.instance,
      builder: (context, _) {
        final store = AppDataStore.instance;

        return Scaffold(
          backgroundColor: AppColors.primaryLight,
          body: Column(
            children: [
              // ─── Header & Profile Card Stack ─────────────────────────
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 16,
                      bottom: 60,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        'Profil Akun',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  // Profile Card
                  Positioned(
                    bottom: -36,
                    left: 20,
                    right: 20,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: _showAvatarPickerDialog,
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 52,
                                  height: 52,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryLight,
                                    shape: BoxShape.circle,
                                  ),
                                  child: ImageHelper.buildImage(
                                    data: store.userPhoto,
                                    width: 52,
                                    height: 52,
                                    fallback: const Icon(
                                      Icons.person_outline_rounded,
                                      color: AppColors.primary,
                                      size: 28,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(Icons.camera_alt, size: 11, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),

                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.userName,
                                  style: const TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  store.userRole,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          InkWell(
                            onTap: _showEditProfileDialog,
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: const Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 52),

              // ─── Menu Options ─────────────────────────────────────────
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    const Text(
                      'Pengaturan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildMenuItem(
                      icon: Icons.two_wheeler_outlined,
                      iconBg: const Color(0xFFEFF6FF),
                      iconColor: const Color(0xFF2563EB),
                      title: 'Data Kendaraan Saya',
                      subtitle: 'Kelola daftar & status motor aktif',
                      onTap: () {
                        if (widget.isEmbedded) {
                          MainScreen.switchTab(context, 1);
                        } else {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const VehicleListPage()),
                          );
                        }
                      },
                    ),

                    const SizedBox(height: 10),

                    _buildMenuItem(
                      icon: Icons.place_outlined,
                      iconBg: const Color(0xFFECFDF5),
                      iconColor: const Color(0xFF059669),
                      title: 'Cari Bengkel & Samsat Terdekat',
                      subtitle: 'Radar lokasi dan rute Google Maps',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NearbyLocationsPage(),
                          ),
                        );
                      },
                    ),

                    const SizedBox(height: 10),

                    _buildMenuItem(
                      icon: Icons.notifications_none_rounded,
                      iconBg: const Color(0xFFFFFBEB),
                      iconColor: const Color(0xFFD97706),
                      title: 'Pengaturan Notifikasi Pengingat',
                      subtitle: 'Konfigurasi alert H-30, H-7, dan H-1',
                      onTap: _showNotificationSettingsSheet,
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Tentang Aplikasi',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 10),

                    _buildMenuItem(
                      icon: Icons.info_outline_rounded,
                      iconBg: const Color(0xFFF1F5F9),
                      iconColor: const Color(0xFF475569),
                      title: 'Tentang OdoTrack',
                      subtitle: 'Informasi versi dan pengembang',
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.borderLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'v1.0.0',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const AboutPage()),
                        );
                      },
                    ),

                    const SizedBox(height: 10),

                    _buildMenuItem(
                      icon: Icons.logout_rounded,
                      iconBg: AppColors.errorLight,
                      iconColor: AppColors.error,
                      title: 'Keluar dari Akun',
                      subtitle: 'Selesaikan sesi dan kembali ke awal',
                      titleColor: AppColors.error,
                      onTap: _showLogoutDialog,
                    ),

                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ],
          ),
          bottomNavigationBar: widget.isEmbedded
              ? null
              : AppBottomNavBar(
                  currentIndex: 3,
                  onTap: (index) {
                    if (index == 0) {
                      Navigator.pop(context);
                    } else if (index == 1) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const VehicleListPage(),
                        ),
                      );
                    } else if (index == 2) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ReminderPage(),
                        ),
                      );
                    }
                  },
                ),
        );
      },
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    Color titleColor = const Color(0xFF1E293B),
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: titleColor,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade500,
            ),
          ),
          trailing: trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey,
                size: 20,
              ),
        ),
      ),
    );
  }
}
