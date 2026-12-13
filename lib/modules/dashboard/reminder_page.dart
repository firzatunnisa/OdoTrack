import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models/reminder_model.dart';
import 'widgets/reminder_item_card.dart';
import 'widgets/add_reminder_sheet.dart';
import 'nearby_locations_page.dart';
import '../vehicle/vehicle_list_page.dart';
import '../profile/profile_page.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/services/local_notification_service.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/widgets/app_bottom_nav_bar.dart';
import 'package:odotrack/utils/formatters.dart';

class ReminderPage extends StatefulWidget {
  final bool isEmbedded;
  const ReminderPage({super.key, this.isEmbedded = false});

  @override
  State<ReminderPage> createState() => _ReminderPageState();
}

class _ReminderPageState extends State<ReminderPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedVehicleId = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<bool> _addNewReminder(ReminderModel reminder) async {
    if (!await AppDataStore.instance.requireOnlineForWrite(context)) return false;
    if (!mounted) return false;
    AppDataStore.instance.addReminder(reminder);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Pengingat "${reminder.title}" berhasil ditambahkan!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    return true;
  }

  Future<void> _toggleReminder(String id, bool val) async {
    if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
    HapticFeedback.lightImpact();
    AppDataStore.instance.toggleReminder(id, val);
  }

  void _markDone(ReminderModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Selesai'),
        content: Text('Tandai "${item.title}" sudah dikerjakan/dibayar? Jadwal akan diperbarui ke periode berikutnya.'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
              if (!ctx.mounted) return;
              HapticFeedback.lightImpact();
              Navigator.pop(ctx);
              AppDataStore.instance.markReminderDone(item.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${item.title} selesai! Jadwal diperbarui ke periode berikutnya.'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Ya, Selesai'),
          ),
        ],
      ),
    );
  }

  void _deleteReminder(ReminderModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Pengingat', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Apakah Anda yakin ingin menghapus pengingat "${item.title}"?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              AppDataStore.instance.deleteReminder(item.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Pengingat "${item.title}" berhasil dihapus'),
                  backgroundColor: AppColors.error,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  /// FR-15: Edit sheet with strict past-date validation
  void _showEditSheet(ReminderModel item) {
    final titleCtrl = TextEditingController(text: item.title);
    final descCtrl = TextEditingController(text: item.description);
    final kmCtrl = TextEditingController(text: item.targetKm != null ? item.targetKm.toString() : '');
    DateTime? selectedDate = item.dueDate;
    String? editDateError;

    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: EdgeInsets.only(
                top: 20,
                left: 20,
                right: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Ubah Pengingat',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Judul Pengingat',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (item.category == 'tax') ...[
                      InkWell(
                        onTap: () async {
                          // FR-15: firstDate is today to prevent picking past dates
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: (selectedDate != null && selectedDate!.isAfter(today))
                                ? selectedDate!
                                : today.add(const Duration(days: 30)),
                            firstDate: today,
                            lastDate: today.add(const Duration(days: 365 * 5)),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: const ColorScheme.light(
                                    primary: AppColors.primary,
                                    onPrimary: Colors.white,
                                    onSurface: Colors.black,
                                  ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked != null) {
                            setModalState(() {
                              selectedDate = picked;
                              editDateError = null;
                            });
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: editDateError != null ? AppColors.error : Colors.grey.shade400,
                              width: editDateError != null ? 1.5 : 1.0,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                selectedDate == null
                                    ? 'Pilih Tanggal Jatuh Tempo'
                                    : 'Jatuh Tempo: ${Formatters.date(selectedDate!)}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              const Icon(Icons.calendar_month, color: AppColors.primary),
                            ],
                          ),
                        ),
                      ),
                      if (editDateError != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          editDateError!,
                          style: const TextStyle(color: AppColors.error, fontSize: 12),
                        ),
                      ],
                    ] else ...[
                      TextField(
                        controller: kmCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: InputDecoration(
                          labelText: 'Target Kilometer (KM)',
                          suffixText: 'KM',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Catatan / Deskripsi',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;

                          // FR-15: Validasi tanggal jatuh tempo sudah lewat
                          if (item.category == 'tax') {
                            if (selectedDate == null) {
                              setModalState(() => editDateError = 'Tanggal jatuh tempo wajib dipilih');
                              return;
                            }
                            if (selectedDate!.isBefore(today)) {
                              setModalState(() => editDateError = 'Pesan Error: Tanggal jatuh tempo sudah lewat! Pilih tanggal mendatang.');
                              return;
                            }
                          }

                          if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
                          if (!ctx.mounted) return;

                          final newKm = int.tryParse(kmCtrl.text);
                          final updatedKm = item.category != 'tax' ? (newKm ?? item.targetKm) : null;
                          final updatedDate = item.category == 'tax' ? (selectedDate ?? item.dueDate) : null;

                          String nextStatus = item.status;
                          if (item.category != 'tax' && updatedKm != null) {
                            final diff = updatedKm - (item.currentKm ?? 0);
                            if (diff <= 200) {
                              nextStatus = 'critical';
                            } else if (diff <= 1000) {
                              nextStatus = 'warning';
                            } else {
                              nextStatus = 'safe';
                            }
                          } else if (item.category == 'tax' && updatedDate != null) {
                            final diffDays = updatedDate.difference(today).inDays;
                            if (diffDays <= 1) {
                              nextStatus = 'critical';
                            } else if (diffDays <= 7) {
                              nextStatus = 'warning';
                            } else {
                              nextStatus = 'safe';
                            }
                          }

                          Navigator.pop(ctx);

                          final updated = item.copyWith(
                            title: titleCtrl.text.trim(),
                            description: descCtrl.text.trim(),
                            targetKm: updatedKm,
                            dueDate: updatedDate,
                            status: nextStatus,
                          );

                          AppDataStore.instance.updateReminder(updated);

                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Pengingat "${titleCtrl.text.trim()}" berhasil diperbarui!'),
                              backgroundColor: AppColors.success,
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        },
                        child: const Text('Simpan Perubahan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showAddSheet() {
    if (AppDataStore.instance.vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan kendaraan terlebih dahulu di tab Kendaraan sebelum membuat pengingat.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddReminderSheet(onAdd: _addNewReminder),
    );
  }

  List<ReminderModel> _getFilteredReminders(List<ReminderModel> all, int tabIndex) {
    final byVehicle = _selectedVehicleId == 'all'
        ? all
        : all.where((r) => r.vehicleId == _selectedVehicleId).toList();
    if (tabIndex == 1) {
      return byVehicle.where((r) => r.category == 'service').toList();
    } else if (tabIndex == 2) {
      return byVehicle.where((r) => r.category == 'tax').toList();
    }
    return byVehicle;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppDataStore.instance,
      builder: (context, _) {
        final reminders = AppDataStore.instance.reminders;
        final vehicles = AppDataStore.instance.vehicles;
        if (_selectedVehicleId != 'all' && !vehicles.any((v) => v.id == _selectedVehicleId)) {
          _selectedVehicleId = 'all';
        }
        final criticalCount = reminders.where((r) => r.status == 'critical' && r.isEnabled).length;
        final warningCount = reminders.where((r) => r.status == 'warning' && r.isEnabled).length;

        return Scaffold(
          backgroundColor: AppColors.primaryLight,
          appBar: AppBar(
            title: const Text(
              'Jadwal & Pengingat',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            automaticallyImplyLeading: !widget.isEmbedded,
            elevation: 0,
            actions: [
              IconButton(
                icon: const Icon(Icons.notifications_active_outlined),
                tooltip: 'Kirim Pengingat Notifikasi',
                onPressed: () async {
                  final activeReminder = reminders.where((r) => r.isEnabled).firstOrNull;
                  final notifTitle = activeReminder != null
                      ? 'Pengingat: ${activeReminder.title}'
                      : 'Pengingat Servis & Pajak OdoTrack';
                  final notifBody = activeReminder != null
                      ? '${activeReminder.vehicleName} — ${activeReminder.description}'
                      : 'Jangan lupa cek jadwal servis berkala dan pajak kendaraanmu hari ini.';

                  await LocalNotificationService.instance.scheduleDelayedTestNotification(
                    seconds: 5,
                    soundEnabled: AppDataStore.instance.soundEnabled,
                    title: notifTitle,
                    body: notifBody,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Pengingat notifikasi akan muncul dalam 5 detik.',
                      ),
                      backgroundColor: AppColors.primary,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.near_me_outlined),
                tooltip: 'Cari Bengkel & Samsat',
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const NearbyLocationsPage()),
                  );
                },
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                tooltip: 'Tambah Pengingat',
                onPressed: _showAddSheet,
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              tabs: const [
                Tab(text: 'Semua'),
                Tab(text: 'Servis Berkala'),
                Tab(text: 'Pajak & STNK'),
              ],
            ),
          ),
          body: Column(
            children: [
              // Banner Status (FR-10: Multi-tier summary)
              if (criticalCount > 0 || warningCount > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  color: criticalCount > 0 ? AppColors.errorLight : AppColors.warningLight,
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: criticalCount > 0 ? AppColors.error : AppColors.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          criticalCount > 0
                              ? 'Perhatian: Ada $criticalCount pengingat mendesak (H-1 / kilometer kritis) yang butuh tindakan!'
                              : 'Ada $warningCount pengingat (H-7 / mendekati jadwal) yang perlu dipersiapkan.',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: criticalCount > 0 ? AppColors.error : AppColors.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Vehicle filter chips (when multiple vehicles exist)
              if (vehicles.length > 1)
                Container(
                  width: double.infinity,
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Semua Motor'),
                          selected: _selectedVehicleId == 'all',
                          selectedColor: AppColors.primaryLight,
                          onSelected: (_) => setState(() => _selectedVehicleId = 'all'),
                        ),
                        const SizedBox(width: 8),
                        ...vehicles.map((v) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(v.name),
                                selected: _selectedVehicleId == v.id,
                                selectedColor: AppColors.primaryLight,
                                onSelected: (_) => setState(() => _selectedVehicleId = v.id),
                              ),
                            )),
                      ],
                    ),
                  ),
                ),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildReminderList(_getFilteredReminders(reminders, 0)),
                    _buildReminderList(_getFilteredReminders(reminders, 1)),
                    _buildReminderList(_getFilteredReminders(reminders, 2)),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _showAddSheet,
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.notification_add_outlined),
            label: const Text('Buat Pengingat'),
          ),
          bottomNavigationBar: widget.isEmbedded
              ? null
              : AppBottomNavBar(
                  currentIndex: 2,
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
                    } else if (index == 3) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ProfilePage(),
                        ),
                      );
                    }
                  },
                ),
        );
      },
    );
  }

  Widget _buildReminderList(List<ReminderModel> list) {
    if (list.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () => AppDataStore.instance.refreshFromBackend(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: 320,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_none, size: 64, color: Colors.grey.shade400),
                    const SizedBox(height: 12),
                    Text(
                      'Belum ada pengingat di kategori ini',
                      style: TextStyle(fontSize: 15, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => AppDataStore.instance.refreshFromBackend(),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final item = list[index];
          return ReminderItemCard(
            reminder: item,
            onToggle: (val) => _toggleReminder(item.id, val),
            onMarkDone: () => _markDone(item),
            onEdit: () => _showEditSheet(item),
            onDelete: () => _deleteReminder(item),
          );
        },
      ),
    );
  }
}
