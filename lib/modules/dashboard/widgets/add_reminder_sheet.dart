import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/reminder_model.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/utils/formatters.dart';

class AddReminderSheet extends StatefulWidget {
  final Future<bool> Function(ReminderModel) onAdd;

  const AddReminderSheet({super.key, required this.onAdd});

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _kmController = TextEditingController();

  String _selectedCategory = 'service';
  DateTime? _selectedDate;
  String? _dateError;
  late String _selectedVehicleId;

  @override
  void initState() {
    super.initState();
    _selectedVehicleId = AppDataStore.instance.activeVehicleId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _kmController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? today.add(const Duration(days: 30)),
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
      setState(() {
        _selectedDate = picked;
        _dateError = null;
      });
    }
  }

  Future<void> _submit() async {
    final vehicles = AppDataStore.instance.vehicles;
    if (vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan kendaraan terlebih dahulu sebelum membuat pengingat.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedCategory == 'tax' && _selectedDate == null) {
      setState(() {
        _dateError = 'Tanggal jatuh tempo wajib dipilih!';
      });
      return;
    }

    if (_formKey.currentState!.validate()) {
      final title = _titleController.text.trim();
      final desc = _descController.text.trim();
      final km = int.tryParse(_kmController.text.replaceAll(RegExp(r'[^0-9]'), ''));

      final vehicle = vehicles.firstWhere(
        (v) => v.id == _selectedVehicleId,
        orElse: () => AppDataStore.instance.activeVehicle ?? vehicles.first,
      );

      final currentKm = vehicle.odometer;

      // Status calculation
      String status = 'safe';
      if (_selectedCategory == 'service' && km != null) {
        final diff = km - currentKm;
        if (diff <= 200) {
          status = 'critical';
        } else if (diff <= 1000) {
          status = 'warning';
        }
      } else if (_selectedCategory == 'tax' && _selectedDate != null) {
        final now = DateTime.now();
        final diffDays = _selectedDate!.difference(DateTime(now.year, now.month, now.day)).inDays;
        if (diffDays <= 1) {
          status = 'critical';
        } else if (diffDays <= 7) {
          status = 'warning';
        }
      }

      final newReminder = ReminderModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        vehicleId: vehicle.id,
        title: title,
        category: _selectedCategory,
        vehicleName: '${vehicle.name} (${vehicle.plate})',
        targetKm: _selectedCategory == 'service' ? (km ?? (currentKm + 3000)) : null,
        currentKm: currentKm,
        dueDate: _selectedCategory == 'tax' ? _selectedDate : null,
        status: status,
        description: desc.isEmpty ? 'Jadwal servis / pajak rutin' : desc,
        isEnabled: true,
      );

      final saved = await widget.onAdd(newReminder);
      if (saved && mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = AppDataStore.instance.vehicles;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle Bar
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

              // Title
              const Text(
                'Buat Pengingat Baru',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              // Vehicle selector
              if (vehicles.length > 1) ...[
                const Text(
                  'Pilih Motor',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border.all(color: Colors.grey.shade300),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedVehicleId,
                      items: vehicles
                          .map((v) => DropdownMenuItem(
                                value: v.id,
                                child: Text('${v.name} (${v.plate})', style: const TextStyle(fontSize: 14)),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedVehicleId = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Category Selector
              Row(
                children: [
                  Expanded(
                    child: _buildCategoryOption('Servis & Sparepart', 'service', Icons.build_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCategoryOption('Pajak & STNK', 'tax', Icons.assignment_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Title Field
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Judul Pengingat',
                  hintText: _selectedCategory == 'service' ? 'Contoh: Ganti Oli Mesin' : 'Contoh: Pajak STNK Tahunan',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.title, color: AppColors.primary),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Judul pengingat wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Dynamic Target: Target KM for Service, Due Date for Tax
              if (_selectedCategory == 'service') ...[
                TextFormField(
                  controller: _kmController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Target Kilometer (KM)',
                    hintText: 'Contoh: 15000',
                    suffixText: 'KM',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.speed, color: AppColors.primary),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Target kilometer wajib diisi';
                    }
                    final parsed = int.tryParse(val.replaceAll(RegExp(r'[^0-9]'), ''));
                    if (parsed == null) {
                      return 'Masukkan angka kilometer valid';
                    }
                    final selectedVehicle = vehicles.isNotEmpty
                        ? vehicles.firstWhere(
                            (v) => v.id == _selectedVehicleId,
                            orElse: () => AppDataStore.instance.activeVehicle ?? vehicles.first,
                          )
                        : null;
                    if (selectedVehicle != null && parsed <= selectedVehicle.odometer) {
                      return 'Target KM harus lebih besar dari odometer (${Formatters.number(selectedVehicle.odometer)} km)';
                    }
                    return null;
                  },
                ),
              ] else ...[
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: _dateError != null ? AppColors.error : Colors.grey.shade400,
                        width: _dateError != null ? 1.5 : 1.0,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedDate == null
                              ? 'Pilih Tanggal Jatuh Tempo'
                              : 'Jatuh Tempo: ${Formatters.date(_selectedDate!)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: _selectedDate == null ? Colors.grey.shade600 : AppColors.textPrimary,
                            fontWeight: _selectedDate == null ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        const Icon(Icons.calendar_month, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
                if (_dateError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    _dateError!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ],
              ],
              const SizedBox(height: 14),

              // Description
              TextFormField(
                controller: _descController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Keterangan Tambahan (Opsional)',
                  hintText: 'Contoh: Gunakan oli standar SAE 10W-30',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  prefixIcon: const Icon(Icons.notes, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 24),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Simpan Pengingat',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryOption(String label, String value, IconData icon) {
    final isSelected = _selectedCategory == value;
    return InkWell(
      onTap: () => setState(() => _selectedCategory = value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : Colors.grey.shade600, size: 22),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? AppColors.primary : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
