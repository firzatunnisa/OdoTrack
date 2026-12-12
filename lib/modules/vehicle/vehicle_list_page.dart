import 'package:flutter/material.dart';
import 'package:odotrack/modules/vehicle/add_vehicle_page.dart';
import 'package:odotrack/modules/vehicle/vehicle_detail_page.dart';
import 'package:odotrack/modules/vehicle/vehicle_model.dart';
import 'package:odotrack/modules/dashboard/reminder_page.dart';
import 'package:odotrack/modules/profile/profile_page.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/widgets/app_bottom_nav_bar.dart';
import 'package:odotrack/utils/formatters.dart';
import 'package:odotrack/utils/image_helper.dart';

class VehicleListPage extends StatefulWidget {
  final bool isEmbedded;
  const VehicleListPage({super.key, this.isEmbedded = false});

  @override
  State<VehicleListPage> createState() => _VehicleListPageState();
}

class _VehicleListPageState extends State<VehicleListPage> {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppDataStore.instance,
      builder: (context, _) {
        final vehicles = AppDataStore.instance.vehicles;
        final allPlates = vehicles.map((v) => v.plate).toList();
        final activeId = AppDataStore.instance.activeVehicleId;

        return Scaffold(
          backgroundColor: AppColors.primaryLight,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            toolbarHeight: 56,
            automaticallyImplyLeading: !widget.isEmbedded,
            title: const Text(
              'Daftar Kendaraan',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: false,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.centerLeft,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Kelola daftar & status motor aktifmu',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${vehicles.length} Motor',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          body: Stack(
            children: [
              vehicles.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.two_wheeler,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Belum Ada Kendaraan',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tambahkan kendaraan pertama kamu\nuntuk mulai memantau servis & odometer.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: () => AppDataStore.instance.refreshFromBackend(),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 100),
                        itemCount: vehicles.length,
                        itemBuilder: (context, index) {
                          final vehicle = vehicles[index];
                          final isCurrentlyActive = vehicle.id == activeId;
                          return _buildVehicleCard(vehicle, index, allPlates, isCurrentlyActive);
                        },
                      ),
                    ),
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
                    if (!context.mounted) return;
                    final newVehicleData = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddVehiclePage(
                          existingPlates: allPlates,
                        ),
                      ),
                    );

                    if (newVehicleData != null && newVehicleData is Map<String, dynamic>) {
                      final newV = Vehicle.fromMap(newVehicleData);
                      AppDataStore.instance.addVehicle(newV);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'Tambah Kendaraan Baru',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: widget.isEmbedded
              ? null
              : AppBottomNavBar(
                  currentIndex: 1,
                  onTap: (index) {
                    if (index == 0) {
                      Navigator.pop(context);
                    } else if (index == 2) {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ReminderPage(),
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

  Widget _buildVehicleCard(Vehicle vehicle, int index, List<String> allPlates, bool isSelectedActive) {
    // FR-04: automatic inactivity if > 60 days
    final bool isOperational = vehicle.isActive && !vehicle.isInactiveAuto;
    final bool hasPhoto = vehicle.imagePath != null && vehicle.imagePath!.isNotEmpty;

    Color cardColor = isOperational ? Colors.white : const Color(0xFFFFF7ED);
    Color borderColor = isSelectedActive
        ? AppColors.primary
        : (isOperational ? AppColors.border : AppColors.warning.withValues(alpha: 0.5));

    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VehicleDetailPage(
              vehicle: vehicle.toMap(),
              existingPlates: allPlates,
            ),
          ),
        );

        if (result != null && result is Map<String, dynamic>) {
          if (result['action'] == 'update' && result['data'] != null) {
            final updatedMap = result['data'] as Map<String, dynamic>;
            final updatedVehicle = vehicle.copyWith(
              name: updatedMap['name']?.toString() ?? vehicle.name,
              type: updatedMap['type']?.toString() ?? vehicle.type,
              year: int.tryParse(updatedMap['year']?.toString() ?? '') ?? vehicle.year,
              plate: updatedMap['plate']?.toString() ?? vehicle.plate,
              odometer: int.tryParse(updatedMap['odometer']?.toString() ?? '') ?? vehicle.odometer,
              isActive: updatedMap['isActive'] == true,
              imagePath: updatedMap['imagePath']?.toString(),
            );
            AppDataStore.instance.updateVehicle(updatedVehicle);
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: isSelectedActive ? 2.0 : 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 60,
                height: 60,
                color: hasPhoto ? AppColors.successLight : AppColors.primaryLight,
                child: ImageHelper.buildImage(
                  data: vehicle.imagePath,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  fallback: Icon(
                    Icons.two_wheeler,
                    color: AppColors.primary,
                    size: 28,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          vehicle.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isOperational ? AppColors.successLight : AppColors.warningLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isOperational ? 'Aktif' : (vehicle.isInactiveAuto ? 'Nonaktif >60 hr' : 'Tidak Aktif'),
                          style: TextStyle(
                            color: isOperational ? AppColors.success : AppColors.warning,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        vehicle.plate,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        '${Formatters.number(vehicle.odometer)} km',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (vehicle.isInactiveAuto) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 14),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Kendaraan tidak aktif > 60 hari. Harap cek servis/odometer!',
                              style: TextStyle(color: AppColors.error, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (isSelectedActive) ...[
                    const SizedBox(height: 8),
                    const Row(
                      children: [
                        Icon(Icons.check_circle, color: AppColors.primary, size: 13),
                        SizedBox(width: 4),
                        Text(
                          'Kendaraan Utama Saat Ini',
                          style: TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
