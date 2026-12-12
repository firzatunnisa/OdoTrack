import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:odotrack/modules/vehicle/add_vehicle_page.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/utils/formatters.dart';
import 'package:odotrack/utils/image_helper.dart';

class VehicleDetailPage extends StatefulWidget {
  final Map<String, dynamic> vehicle;
  final List<String> existingPlates;

  const VehicleDetailPage({
    super.key,
    required this.vehicle,
    this.existingPlates = const [],
  });

  @override
  State<VehicleDetailPage> createState() => _VehicleDetailPageState();
}

class _VehicleDetailPageState extends State<VehicleDetailPage> {
  late Map<String, dynamic> currentVehicle;

  @override
  void initState() {
    super.initState();
    currentVehicle = Map.from(widget.vehicle);
  }

  void _showUpdateOdometerDialog() {
    final TextEditingController odometerController =
        TextEditingController(text: currentVehicle['odometer']?.toString() ?? '0');
    final formKey = GlobalKey<FormState>();
    final currentOdoValue = int.tryParse(currentVehicle['odometer']?.toString() ?? '0') ?? 0;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Update Odometer',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Odometer Terakhir (km)', style: TextStyle(fontSize: 14)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: odometerController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                    errorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.error),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.error),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Odometer wajib diisi';
                    }
                    final odo = int.tryParse(value.trim());
                    if (odo == null) {
                      return 'Odometer harus berupa angka';
                    }
                    if (odo < 0) {
                      return 'Odometer tidak boleh negatif';
                    }
                    if (odo <= currentOdoValue) {
                      return 'Harus lebih besar dari odometer saat ini ($currentOdoValue km)';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
                  if (!context.mounted) return;
                  final newOdo = int.parse(odometerController.text.trim());
                  setState(() {
                    currentVehicle['odometer'] = newOdo.toString();
                  });
                  AppDataStore.instance.updateOdometer(currentVehicle['id']?.toString() ?? '1', newOdo);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Odometer berhasil diupdate dan tersinkronisasi!'),
                      backgroundColor: AppColors.success,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Simpan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.all(24),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.warning_rounded, color: AppColors.error, size: 48),
              const SizedBox(height: 16),
              const Text(
                'Hapus Kendaraan?',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                'Apakah Anda yakin ingin menghapus ${currentVehicle['name']}? Semua riwayat servis dan pengingat juga akan ikut terhapus.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
                if (!context.mounted) return;
                final id = currentVehicle['id']?.toString() ?? '';
                AppDataStore.instance.deleteVehicle(id);
                Navigator.pop(context);
                Navigator.pop(context, {'action': 'delete', 'id': id});
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Ya, Hapus', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isActive = currentVehicle['isActive'] ?? true;
    final hasPhoto = currentVehicle['imagePath'] != null && currentVehicle['imagePath'].toString().isNotEmpty;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, {'action': 'update', 'data': currentVehicle});
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
            onPressed: () {
              Navigator.pop(context, {'action': 'update', 'data': currentVehicle});
            },
          ),
          title: const Text(
            'Detail Kendaraan',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          centerTitle: false,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // Photo card (FR-02)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: hasPhoto
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: 180,
                          width: double.infinity,
                          child: ImageHelper.buildImage(
                            data: currentVehicle['imagePath']?.toString(),
                            fallback: Container(
                              color: AppColors.successLight,
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.photo_camera_front, color: AppColors.success, size: 48),
                                  SizedBox(height: 8),
                                  Text('Foto Fisik Terpasang', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.primary.withValues(alpha: 0.2),
                                ),
                              ),
                              child: const Icon(
                                Icons.two_wheeler,
                                color: AppColors.primary,
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Belum Ada Foto Fisik',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Ambil foto motor untuk kemudahan identifikasi',
                                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
              ),

              // Detail Card
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Informasi Motor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              currentVehicle['isActive'] = !isActive;
                              currentVehicle['statusMessage'] = !isActive ? 'Aktif' : 'Tidak aktif';
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: isActive ? AppColors.successLight : AppColors.errorLight,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isActive ? AppColors.success : AppColors.error,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isActive ? Icons.check_circle : Icons.cancel,
                                  size: 13,
                                  color: isActive ? AppColors.success : AppColors.error,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isActive ? 'Aktif' : 'Tidak Aktif',
                                  style: TextStyle(
                                    color: isActive ? AppColors.success : AppColors.error,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.swap_horiz, size: 13, color: isActive ? AppColors.success : AppColors.error),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildDetailRow('Nama Kendaraan', '${currentVehicle['name']} ${currentVehicle['year'] ?? ''}'),
                    const SizedBox(height: 12),
                    _buildDetailRow('Nomor Polisi', currentVehicle['plate'] ?? '-'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Odometer', style: TextStyle(color: Colors.grey, fontSize: 14)),
                        Row(
                          children: [
                            Text(
                              '${Formatters.number(int.tryParse(currentVehicle['odometer']?.toString() ?? '0') ?? 0)} km',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _showUpdateOdometerDialog,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryLight,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.edit, size: 14, color: AppColors.primary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildDetailRow('Terakhir Servis', currentVehicle['lastService'] ?? '-'),
                    const SizedBox(height: 30),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              final otherPlates = widget.existingPlates
                                  .where((p) =>
                                      p.toUpperCase().replaceAll(' ', '') !=
                                      (currentVehicle['plate'] ?? '').toString().toUpperCase().replaceAll(' ', ''))
                                  .toList();

                              final updatedVehicle = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AddVehiclePage(
                                    vehicle: currentVehicle,
                                    existingPlates: otherPlates,
                                  ),
                                ),
                              );

                              if (updatedVehicle != null) {
                                setState(() {
                                  currentVehicle = updatedVehicle;
                                });
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Ubah Data', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _showDeleteConfirmation,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.errorLight,
                              foregroundColor: AppColors.error,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            child: const Text('Hapus', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 14)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ],
    );
  }
}
