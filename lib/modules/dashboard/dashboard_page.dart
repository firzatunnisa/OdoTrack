import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'widgets/active_vehicle_card.dart';
import 'widgets/quick_action_button.dart';
import 'widgets/reminder_summary_card.dart';
import 'widgets/service_history_card.dart';
import 'reminder_page.dart';
import '../vehicle/vehicle_list_page.dart';
import '../vehicle/add_vehicle_page.dart';
import '../vehicle/vehicle_model.dart';
import '../service/service_history_page.dart';
import '../profile/profile_page.dart';
import '../main_screen.dart';
import 'models/reminder_model.dart';
import 'package:odotrack/services/app_data_store.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_bottom_nav_bar.dart';
import '../../widgets/device_registration_card.dart';
import '../../utils/formatters.dart';

class DashboardPage extends StatefulWidget {
  final bool isEmbedded;
  const DashboardPage({super.key, this.isEmbedded = false});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _selectedBottomIndex = 0;

  void _showUpdateKmDialog(Vehicle activeVehicle) {
    final controller = TextEditingController(text: activeVehicle.odometer.toString());
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Update Kilometer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Masukkan angka odometer terbaru di speedometer motor Anda:',
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Kilometer Sekarang',
                suffixText: 'KM',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.speed),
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final newKm = int.tryParse(controller.text.replaceAll(RegExp(r'[^0-9]'), ''));
              if (newKm != null && newKm >= activeVehicle.odometer) {
                AppDataStore.instance.updateOdometer(activeVehicle.id, newKm);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Kilometer ${activeVehicle.name} berhasil diupdate menjadi ${Formatters.number(newKm)} KM!'),
                    backgroundColor: AppColors.success,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Kilometer baru tidak boleh lebih kecil dari sebelumnya (${Formatters.number(activeVehicle.odometer)} km).'),
                    backgroundColor: AppColors.error,
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _showSwitchVehicleModal(List<Vehicle> vehicles, String activeId) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pilih Kendaraan Aktif',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              ...vehicles.map((v) {
                final isSelected = v.id == activeId;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isSelected ? AppColors.primary : Colors.grey.shade300,
                    child: Icon(Icons.two_wheeler, color: isSelected ? Colors.white : Colors.grey.shade700),
                  ),
                  title: Text(v.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${v.plate} • ${Formatters.number(v.odometer)} KM'),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle, color: AppColors.success)
                      : null,
                  onTap: () {
                    AppDataStore.instance.setActiveVehicle(v.id);
                    Navigator.pop(ctx);
                  },
                );
              }),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                title: const Text('Tambah Kendaraan Lain',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final plates = vehicles.map((v) => v.plate).toList();
                  final newVehicleData = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => AddVehiclePage(existingPlates: plates)),
                  );
                  if (newVehicleData != null && newVehicleData is Map<String, dynamic>) {
                    final newV = Vehicle.fromMap(newVehicleData);
                    AppDataStore.instance.addVehicle(newV);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// FR-10: Pusat Notifikasi OdoTrack (Notification Center Sheet)
  void _showNotificationCenter() {
    final notifs = AppDataStore.instance.activeNotifications;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active, color: AppColors.primary, size: 22),
                      const SizedBox(width: 8),
                      const Text(
                        'Pusat Notifikasi',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: notifs.isEmpty ? AppColors.successLight : AppColors.errorLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${notifs.length} Aktif',
                      style: TextStyle(
                        color: notifs.isEmpty ? AppColors.success : AppColors.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Pemberitahuan berkala jadwal servis & jatuh tempo pajak STNK.',
                style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              if (notifs.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 30),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(Icons.check_circle_outline, size: 48, color: Colors.green.shade400),
                      const SizedBox(height: 10),
                      const Text(
                        'Semua Jadwal Aman!',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tidak ada jadwal servis atau pajak yang mendesak saat ini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: notifs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final item = notifs[idx];
                      final isCritical = item['priority'] == 'critical';
                      final isWarning = item['priority'] == 'warning';
                      final color = isCritical
                          ? AppColors.error
                          : (isWarning ? AppColors.warning : AppColors.info);
                      final bgColor = isCritical
                          ? AppColors.errorLight
                          : (isWarning ? AppColors.warningLight : AppColors.infoLight);

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: color.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item['type'] == 'tax' ? Icons.assignment_outlined : Icons.build_outlined,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item['title'] as String,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item['body'] as String,
                                    style: const TextStyle(fontSize: 12, color: AppColors.textPrimary, height: 1.3),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (widget.isEmbedded) {
                      MainScreen.switchTab(context, 2);
                    } else {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ReminderPage()),
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Buka Halaman Pengingat',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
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
        final vehicles = store.vehicles;
        final activeVehicle = store.activeVehicle ??
            Vehicle(
              id: '0',
              name: 'Sepeda Motor',
              type: 'Matic',
              year: 2021,
              plate: '-',
              odometer: 0,
            );

        final vehicleSummary = VehicleSummary(
          id: activeVehicle.id,
          name: activeVehicle.name,
          plateNumber: activeVehicle.plate,
          currentKm: activeVehicle.odometer,
          type: activeVehicle.type,
          lastServiceDate: activeVehicle.lastServiceDate != null
              ? Formatters.date(activeVehicle.lastServiceDate!)
              : 'Belum ada servis',
        );

        final estimate = store.calculateNextServiceEstimate(activeVehicle.id);
        final targetKm = estimate['targetKm'] as int;
        final targetDate = estimate['targetDate'] as DateTime;
        final remainingKm = estimate['remainingKm'] as int;
        final remainingDays = estimate['remainingDays'] as int;
        final statusLabel = estimate['statusLabel'] as String;
        final statusBgColor = estimate['statusBgColor'] as Color;
        final statusTextColor = estimate['statusTextColor'] as Color;
        final limitingFactor = estimate['limitingFactor'] as String;

        // Service is urgent if remainingDays <= 7 (including negative/overdue days!) or remainingKm <= 200
        final isServiceUrgent = remainingDays <= 7 || remainingKm <= 200;

        final activeReminders = store.getRemindersForVehicle(activeVehicle.id);
        final displayReminders = activeReminders.isNotEmpty ? activeReminders : store.reminders;

        final activeServices = store.getServicesForVehicle(activeVehicle.id);
        final displayServices = activeServices.isNotEmpty ? activeServices : store.services;

        final notifCount = store.unreadNotificationCount;

        return Scaffold(
          backgroundColor: AppColors.primaryLight,
          body: SafeArea(
            child: Column(
              children: [
                // ─── Header ───────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Greeting & Name (reactive)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Halo, ${store.userName.split(' ').first} 👋',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Yuk, cek kondisi dan jadwal servis motor.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: () async {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Memeriksa koneksi database PostgreSQL...'),
                                    duration: Duration(milliseconds: 1500),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                                await store.refreshFromBackend();
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                decoration: BoxDecoration(
                                  color: store.isBackendConnected
                                      ? const Color(0xFFDCFCE7)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: store.isBackendConnected
                                        ? const Color(0xFF86EFAC)
                                        : const Color(0xFFCBD5E1),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 7,
                                      height: 7,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: store.isBackendConnected
                                            ? const Color(0xFF16A34A)
                                            : const Color(0xFF94A3B8),
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      store.isBackendConnected
                                          ? 'PostgreSQL Terhubung'
                                          : 'Mode Offline (Data Lokal)',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: store.isBackendConnected
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Notification Bell Button (FR-10: Pusat Notifikasi)
                      IconButton(
                        onPressed: _showNotificationCenter,
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(Icons.notifications_outlined, size: 26, color: AppColors.primary),
                            if (notifCount > 0)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$notifCount',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Profile Avatar
                      GestureDetector(
                        onTap: () {
                          if (widget.isEmbedded) {
                            MainScreen.switchTab(context, 3);
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const ProfilePage()),
                            );
                          }
                        },
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              store.userName.isNotEmpty ? store.userName[0].toUpperCase() : 'U',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // ─── Scrollable Body ───────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // FR-04: Alert banner if active vehicle is inactive > 60 days
                        if (activeVehicle.isInactiveAuto) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.errorLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 24),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: const [
                                      Text(
                                        'Kendaraan Tidak Aktif (>60 Hari)',
                                        style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      SizedBox(height: 2),
                                      Text(
                                        'Odometer belum diperbarui dalam 60 hari. Harap perbarui kilometer atau cek mesin.',
                                        style: TextStyle(fontSize: 11.5, color: Colors.black87),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        // 1. Active Vehicle Card (atau Empty State jika belum ada motor)
                        if (vehicles.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.two_wheeler_outlined, size: 44, color: AppColors.primary),
                                const SizedBox(height: 10),
                                const Text(
                                  'Belum Ada Kendaraan',
                                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tambahkan motor pertamamu untuk mulai mencatat servis dan pengingat pajak.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton.icon(
                                  onPressed: () async {
                                    final newV = await Navigator.push<Map<String, dynamic>>(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => const AddVehiclePage(),
                                      ),
                                    );
                                    if (newV != null) {
                                      store.addVehicle(
                                        Vehicle(
                                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                                          name: '${newV['brand']} ${newV['model']}'.trim(),
                                          type: newV['model'] ?? 'Matic',
                                          year: int.tryParse(newV['year']?.toString() ?? '2021') ?? 2021,
                                          plate: newV['plate'] ?? '',
                                          odometer: int.tryParse(newV['odometer']?.toString() ?? '0') ?? 0,
                                          imagePath: newV['imagePath'],
                                        ),
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.add, size: 18),
                                  label: const Text('Tambah Motor'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ActiveVehicleCard(
                            vehicle: vehicleSummary,
                            onUpdateOdo: () => _showUpdateKmDialog(activeVehicle),
                            onSwitchVehicle: () => _showSwitchVehicleModal(vehicles, activeVehicle.id),
                          ),
                        const SizedBox(height: 16),

                        // FR-06 & FR-08: Estimasi Servis & Alert Banner (hanya tampil jika ada kendaraan)
                        if (vehicles.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isServiceUrgent
                                    ? AppColors.error.withValues(alpha: 0.5)
                                    : AppColors.border,
                              ),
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
                                  children: [
                                    Icon(
                                      isServiceUrgent
                                          ? Icons.notifications_active
                                          : Icons.schedule,
                                      size: 18,
                                      color: isServiceUrgent ? AppColors.error : AppColors.primary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      remainingDays < 0
                                          ? 'Peringatan Servis Terlambat!'
                                          : (isServiceUrgent
                                              ? 'Peringatan Servis Dini (H-$remainingDays)'
                                              : 'Estimasi Servis Berikutnya'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isServiceUrgent ? AppColors.error : AppColors.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: statusBgColor,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          color: statusTextColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Target: ${Formatters.number(targetKm)} km atau ${Formatters.date(targetDate)}',
                                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  remainingDays < 0
                                      ? 'Sisa $remainingKm km • Terlambat ${remainingDays.abs()} hari yang lalu!'
                                      : 'Sisa $remainingKm km / $remainingDays hari (Faktor tercepat: $limitingFactor)',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: remainingDays < 0 ? AppColors.error : Colors.grey.shade600,
                                    fontWeight: remainingDays < 0 ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // 2. Aksi Cepat: Exactly 2 equal buttons (Detail Kendaraan & Servis)
                        const Text(
                          'Aksi Cepat',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: QuickActionButton(
                                icon: Icons.two_wheeler,
                                label: 'Detail\nKendaraan',
                                backgroundColor: const Color(0xFFD8B4FE),
                                iconColor: const Color(0xFF6D28D9),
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
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: QuickActionButton(
                                icon: Icons.construction_outlined,
                                label: 'Riwayat\nServis',
                                backgroundColor: const Color(0xFFBBF7D0),
                                iconColor: const Color(0xFF15803D),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const ServiceHistoryPage()),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),

                        // 3. Pengingat Servis (reactive)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Pengingat Servis',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                if (widget.isEmbedded) {
                                  MainScreen.switchTab(context, 2);
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const ReminderPage()),
                                  );
                                }
                              },
                              child: const Text(
                                'Kelola',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (displayReminders.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Text(
                              'Belum ada pengingat servis atau pajak.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          )
                        else
                          ...displayReminders.take(3).map(
                                (r) => ReminderSummaryCard(
                                  reminder: r,
                                  onTap: () {
                                    if (widget.isEmbedded) {
                                      MainScreen.switchTab(context, 2);
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => const ReminderPage()),
                                      );
                                    }
                                  },
                                ),
                              ),
                        const SizedBox(height: 24),

                        // 4. Riwayat Servis Terbaru (reactive)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Riwayat Servis Terbaru',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => const ServiceHistoryPage()),
                                );
                              },
                              child: const Text(
                                'Lihat Semua',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (displayServices.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Text(
                              'Belum ada catatan servis.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, fontSize: 13),
                            ),
                          )
                        else
                          ...displayServices.take(2).map(
                                (s) => ServiceHistoryCard(
                                  serviceType: s.jenisServis,
                                  date: Formatters.date(s.tanggal),
                                  cost: Formatters.rupiah(s.biaya),
                                  icon: s.icon,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const ServiceHistoryPage()),
                                    );
                                  },
                                ),
                              ),
                        const SizedBox(height: 20),
                        const DeviceRegistrationCard(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ─── Bottom Navigation ─────────────────────────────────────
          bottomNavigationBar: widget.isEmbedded
              ? null
              : AppBottomNavBar(
                  currentIndex: _selectedBottomIndex,
                  onTap: (idx) {
                    setState(() => _selectedBottomIndex = idx);
                    if (idx == 1) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const VehicleListPage()),
                      ).then((_) {
                        if (mounted) setState(() => _selectedBottomIndex = 0);
                      });
                    } else if (idx == 2) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ReminderPage()),
                      ).then((_) {
                        if (mounted) setState(() => _selectedBottomIndex = 0);
                      });
                    } else if (idx == 3) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ProfilePage()),
                      ).then((_) {
                        if (mounted) setState(() => _selectedBottomIndex = 0);
                      });
                    }
                  },
                ),
        );
      },
    );
  }
}
