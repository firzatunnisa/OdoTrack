import 'package:flutter/material.dart';
import 'package:odotrack/modules/service/service_record.dart';
import 'package:odotrack/modules/service/add_service_page.dart';
import 'package:odotrack/modules/service/service_detail_page.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/utils/formatters.dart';

class ServiceHistoryPage extends StatefulWidget {
  const ServiceHistoryPage({super.key});

  @override
  State<ServiceHistoryPage> createState() => _ServiceHistoryPageState();
}

class _ServiceHistoryPageState extends State<ServiceHistoryPage> {
  String _selectedFilter = 'Semua';
  final List<String> _filters = ['Semua', 'Servis Ringan', 'Ganti Oli', 'Ganti Kampas Rem'];

  Future<void> _openAddService(int lastOdometer) async {
    if (AppDataStore.instance.vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan kendaraan terlebih dahulu di tab Kendaraan sebelum mencatat servis.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    await Navigator.push<ServiceRecord>(
      context,
      MaterialPageRoute(
        builder: (context) => AddServicePage(lastOdometer: lastOdometer),
      ),
    );
  }

  Future<void> _openDetail(ServiceRecord record) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ServiceDetailPage(record: record),
      ),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        String tempFilter = _selectedFilter;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Filter Riwayat', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    const Text('Jenis Servis', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 8),
                    ..._filters.map((filter) {
                      bool isSelected = tempFilter == filter;
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(filter, style: const TextStyle(fontSize: 14)),
                        value: isSelected,
                        activeColor: AppColors.primary,
                        onChanged: (bool? val) {
                          setSheetState(() {
                            tempFilter = filter;
                          });
                        },
                      );
                    }),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() => _selectedFilter = 'Semua');
                              Navigator.pop(sheetContext);
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.grey.shade300),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Reset', style: TextStyle(color: Colors.black87)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() => _selectedFilter = tempFilter);
                              Navigator.pop(sheetContext);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Terapkan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppDataStore.instance,
      builder: (context, _) {
        final hasVehicles = AppDataStore.instance.vehicles.isNotEmpty;
        final records = AppDataStore.instance.services;
        final activeVId = AppDataStore.instance.activeVehicleId;
        final estimate = AppDataStore.instance.calculateNextServiceEstimate(activeVId);

        final targetKm = estimate['targetKm'] as int;
        final targetDate = estimate['targetDate'] as DateTime;
        final remainingKm = estimate['remainingKm'] as int;
        final remainingDays = estimate['remainingDays'] as int;
        final statusLabel = estimate['statusLabel'] as String;
        final statusBgColor = estimate['statusBgColor'] as Color;
        final statusTextColor = estimate['statusTextColor'] as Color;
        final limitingFactor = estimate['limitingFactor'] as String;

        // FR-08: Check H-7 Service Notification flag
        final bool isH7Urgent = remainingDays <= 7 && remainingDays >= 0;
        final bool isKmUrgent = remainingKm <= 200 && remainingKm >= 0;

        final lastOdo = records.isEmpty
            ? (AppDataStore.instance.activeVehicle?.odometer ?? 0)
            : records.map((r) => r.kilometer).reduce((a, b) => a > b ? a : b);

        final totalCost = records.fold(0, (sum, item) => sum + item.biaya);

        final filtered = records.where((r) {
          if (_selectedFilter == 'Semua') return true;
          if (_selectedFilter == 'Ganti Oli') return r.jenisServis.contains('Oli');
          if (_selectedFilter == 'Ganti Kampas Rem') return r.jenisServis.contains('Rem');
          return r.jenisServis == _selectedFilter;
        }).toList();

        return Scaffold(
          backgroundColor: AppColors.primaryLight,
          appBar: AppBar(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
              onPressed: () => Navigator.maybePop(context),
            ),
            title: const Text(
              'Riwayat Servis',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
            ),
            centerTitle: false,
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            children: [
              // FR-08: Banner Notifikasi H-7 Servis jika waktu/kilometer mendekati
              if (hasVehicles && (isH7Urgent || isKmUrgent)) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.errorLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.notifications_active, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isH7Urgent ? 'Peringatan Servis H-$remainingDays!' : 'Peringatan Servis Segera!',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isH7Urgent
                                  ? 'Jadwal servis berkala tersisa $remainingDays hari lagi ($remainingKm km).'
                                  : 'Odometer mendekati batas servis berkala (sisa $remainingKm km).',
                              style: const TextStyle(fontSize: 11.5, color: Colors.black87),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 1. Banner Estimasi Servis Berikutnya (FR-06: hanya tampil jika sudah ada kendaraan)
              if (hasVehicles) ...[
                Container(
                  padding: const EdgeInsets.all(16.0),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.calendar_month, color: AppColors.primary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Estimasi Servis Berikutnya',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Berdasarkan riwayat, servis disarankan pada ${Formatters.date(targetDate)} atau ${Formatters.number(targetKm)} km.',
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: statusBgColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(color: statusTextColor, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Sisa ${Formatters.number(remainingKm)} km / $remainingDays hari (Tercapai duluan: $limitingFactor)',
                              style: TextStyle(color: Colors.grey.shade700, fontSize: 11, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // 2. Kartu Ringkasan (Total Biaya & Jumlah Servis)
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Total Biaya Servis',
                            style: TextStyle(color: Colors.black54, fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            Formatters.rupiah(totalCost),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(14.0),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Jumlah Servis',
                            style: TextStyle(color: Colors.black54, fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${records.length} kali',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3. Header List & Tombol Filter
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Semua Riwayat',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  InkWell(
                    onTap: _showFilterSheet,
                    child: Row(
                      children: const [
                        Icon(Icons.tune, size: 16, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'Filter',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 4. Horizontal Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _filters.map((filter) {
                    bool isSelected = _selectedFilter == filter;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: isSelected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedFilter = filter);
                          }
                        },
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: isSelected ? AppColors.primary : Colors.grey.shade300,
                        ),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // 5. Daftar Riwayat Servis ATAU State Kosong
              if (filtered.isEmpty)
                _buildEmptyState()
              else
                ...filtered.map((record) => Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: _buildServiceCard(record),
                    )),

              const SizedBox(height: 80),
            ],
          ),
          floatingActionButton: FloatingActionButton(
            onPressed: () => _openAddService(lastOdo),
            backgroundColor: AppColors.primary,
            shape: const CircleBorder(),
            child: const Icon(Icons.add, color: Colors.white, size: 28),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40.0),
      alignment: Alignment.center,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.build_circle_outlined, size: 50, color: AppColors.primary),
          ),
          const SizedBox(height: 16),
          const Text(
            'Belum ada riwayat servis',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 6),
          const Text(
            'Catat servis pertama motor Anda dengan menekan\ntombol (+) di bawah.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(ServiceRecord record) {
    final hasNota = record.notaImagePath != null && record.notaImagePath!.isNotEmpty;

    return InkWell(
      onTap: () => _openDetail(record),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(record.icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          record.jenisServis,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (hasNota) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.receipt_outlined, size: 14, color: AppColors.success),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.date(record.tanggal),
                    style: const TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Formatters.rupiah(record.biaya),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.success),
                ),
                const SizedBox(height: 4),
                Text(
                  '${Formatters.number(record.kilometer)} km',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
