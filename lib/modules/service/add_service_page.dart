import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:odotrack/modules/service/service_record.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/utils/formatters.dart';
import 'package:odotrack/utils/image_helper.dart';

class AddServicePage extends StatefulWidget {
  final int lastOdometer;
  final ServiceRecord? existingRecord;
  final String? defaultVehicleId;

  const AddServicePage({
    super.key,
    this.lastOdometer = 12450,
    this.existingRecord,
    this.defaultVehicleId,
  });

  @override
  State<AddServicePage> createState() => _AddServicePageState();
}

class _AddServicePageState extends State<AddServicePage> {
  late DateTime _selectedDate;
  late String _selectedVehicleId;
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _typeController = TextEditingController(text: 'Servis Ringan');
  final TextEditingController _kmController = TextEditingController();
  final TextEditingController _costController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String? _notaPhoto; // FR-07: Lampiran Foto Nota / Bukti Servis
  String? _kmErrorText;
  String? _costErrorText;

  bool get isEdit => widget.existingRecord != null;

  @override
  void initState() {
    super.initState();
    final vehicles = AppDataStore.instance.vehicles;
    final candidateId = widget.existingRecord?.vehicleId ??
        widget.defaultVehicleId ??
        AppDataStore.instance.activeVehicleId;
    if (vehicles.any((v) => v.id == candidateId)) {
      _selectedVehicleId = candidateId;
    } else if (vehicles.isNotEmpty) {
      _selectedVehicleId = vehicles.first.id;
    } else {
      _selectedVehicleId = candidateId;
    }

    if (isEdit) {
      final rec = widget.existingRecord!;
      _selectedDate = rec.tanggal;
      _typeController.text = rec.jenisServis;
      _kmController.text = Formatters.number(rec.kilometer);
      _costController.text = Formatters.number(rec.biaya);
      _noteController.text = rec.catatan;
      _notaPhoto = rec.notaImagePath;
    } else {
      _selectedDate = DateTime.now();
    }
    _dateController.text = Formatters.date(_selectedDate);
  }

  @override
  void dispose() {
    _dateController.dispose();
    _typeController.dispose();
    _kmController.dispose();
    _costController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isAfter(now) ? now : _selectedDate,
      firstDate: DateTime(2020),
      lastDate: now,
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
        _dateController.text = Formatters.date(picked);
      });
    }
  }

  void _showServiceTypeSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Pilih Jenis Servis',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(height: 1),
                const SizedBox(height: 8),
                _buildServiceTypeOption('Servis Ringan', Icons.build_outlined),
                _buildServiceTypeOption('Servis Besar', Icons.handyman_outlined),
                _buildServiceTypeOption('Ganti Oli', Icons.oil_barrel_outlined),
                _buildServiceTypeOption('Ganti Suku Cadang', Icons.settings_outlined),
                _buildServiceTypeOption('Lainnya', Icons.more_horiz),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildServiceTypeOption(String title, IconData icon) {
    bool isSelected = _typeController.text == title;
    return InkWell(
      onTap: () {
        setState(() {
          _typeController.text = title;
        });
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 8.0),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primary : Colors.black54,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  color: isSelected ? AppColors.primary : Colors.black87,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }

  /// FR-07: Real image pick for nota photo
  Future<void> _pickNota(ImageSource source) async {
    final base64 = await ImageHelper.pickImageAsBase64(source);
    if (base64 != null) {
      setState(() => _notaPhoto = base64);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto nota berhasil dilampirkan!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// FR-07: Dialog Lampiran Foto Nota / Bukti Servis
  void _showNotaPickerDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Lampirkan Foto Nota Servis',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Unggah bukti nota untuk memudahkan klaim garansi & tracking biaya riil.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, color: AppColors.primary),
                ),
                title: const Text('Foto Nota Langsung (Kamera)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Jepret bukti pembayaran fisik', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickNota(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.receipt_long_outlined, color: AppColors.primary),
                ),
                title: const Text('Pilih File dari Galeri', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Pilih foto kwitansi/nota bengkel', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickNota(ImageSource.gallery);
                },
              ),
              if (_notaPhoto != null)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_outline, color: AppColors.error),
                  ),
                  title: const Text('Hapus Foto Nota', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _notaPhoto = null;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSuccessDialog(ServiceRecord record) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle, color: AppColors.success, size: 54),
                ),
                const SizedBox(height: 18),
                Text(
                  isEdit ? 'Berhasil Diperbarui!' : 'Berhasil!',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(height: 8),
                Text(
                  isEdit
                      ? 'Data riwayat servis Anda telah berhasil diperbarui.'
                      : 'Data riwayat servis Anda telah berhasil disimpan.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(dialogContext);
                      Navigator.pop(context, record);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Lihat Riwayat',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  IconData _getIconForType(String type) {
    if (type.contains('Oli')) return Icons.oil_barrel_outlined;
    if (type.contains('Suku Cadang') || type.contains('Rem')) return Icons.settings_outlined;
    if (type.contains('Besar')) return Icons.handyman_outlined;
    return Icons.build_outlined;
  }

  Future<void> _validateAndSave() async {
    setState(() {
      _kmErrorText = null;
      _costErrorText = null;
    });

    String kmRaw = _kmController.text.trim().replaceAll('.', '').replaceAll(',', '');
    if (kmRaw.isEmpty) {
      setState(() => _kmErrorText = 'Kilometer wajib diisi.');
      return;
    }

    int? km = int.tryParse(kmRaw);
    if (km == null) {
      setState(() => _kmErrorText = 'Format kilometer tidak valid.');
      return;
    }

    final vehicles = AppDataStore.instance.vehicles;
    if (vehicles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tambahkan kendaraan terlebih dahulu sebelum mencatat servis.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final selectedVehicle = vehicles.firstWhere(
      (v) => v.id == _selectedVehicleId,
      orElse: () => vehicles.first,
    );
    final minOdometer = selectedVehicle.odometer;

    // FR-14: Validasi kilometer tidak boleh lebih kecil dari odometer kendaraan terpilih
    if (!isEdit && km < minOdometer) {
      setState(() {
        _kmErrorText = 'Kilometer tidak boleh lebih kecil dari odometer saat ini (${Formatters.number(minOdometer)} km).';
      });
      return;
    }

    String costRaw = _costController.text.trim().replaceAll('.', '').replaceAll(',', '');
    if (costRaw.isEmpty) {
      setState(() => _costErrorText = 'Biaya servis wajib diisi.');
      return;
    }

    int? cost = int.tryParse(costRaw);
    if (cost == null || cost <= 0) {
      setState(() => _costErrorText = 'Biaya servis harus lebih dari Rp 0.');
      return;
    }

    final newRecord = ServiceRecord(
      id: widget.existingRecord?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      vehicleId: _selectedVehicleId,
      jenisServis: _typeController.text,
      tanggal: _selectedDate,
      kilometer: km,
      biaya: cost,
      catatan: _noteController.text.trim().isEmpty ? 'Servis berkala rutin' : _noteController.text.trim(),
      icon: _getIconForType(_typeController.text),
      notaImagePath: _notaPhoto,
    );

    if (!await AppDataStore.instance.requireOnlineForWrite(context)) return;
    if (!mounted) return;

    if (isEdit) {
      AppDataStore.instance.updateService(newRecord);
    } else {
      AppDataStore.instance.addService(newRecord);
    }

    _showSuccessDialog(newRecord);
  }

  @override
  Widget build(BuildContext context) {
    final vehicles = AppDataStore.instance.vehicles;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Text(
          isEdit ? 'Ubah Riwayat Servis' : 'Tambah Riwayat Servis',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Vehicle Selection
            if (vehicles.length > 1) ...[
              _buildLabel('Pilih Kendaraan'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F9FB),
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: vehicles.any((v) => v.id == _selectedVehicleId)
                        ? _selectedVehicleId
                        : vehicles.first.id,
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
              const SizedBox(height: 18),
            ],

            // Field 1: Tanggal Servis
            _buildLabel('Tanggal Servis'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _dateController,
              readOnly: true,
              onTap: () => _selectDate(context),
              decoration: _inputDecoration(
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 18),

            // Field 2: Jenis Servis
            _buildLabel('Jenis Servis'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _typeController,
              readOnly: true,
              onTap: _showServiceTypeSheet,
              decoration: _inputDecoration(
                suffixIcon: const Icon(Icons.keyboard_arrow_down, size: 24, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 18),

            // Field 3: Kilometer Kendaraan
            _buildLabel('Kilometer Kendaraan'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _kmController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) {
                if (_kmErrorText != null) setState(() => _kmErrorText = null);
              },
              decoration: _inputDecoration(
                hint: '12.450',
                suffixText: 'km',
                errorText: _kmErrorText,
              ),
            ),
            const SizedBox(height: 18),

            // Field 4: Biaya Servis
            _buildLabel('Biaya Servis'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _costController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (_) {
                if (_costErrorText != null) setState(() => _costErrorText = null);
              },
              decoration: _inputDecoration(
                prefixText: 'Rp ',
                hint: '250.000',
                errorText: _costErrorText,
              ),
            ),
            const SizedBox(height: 18),

            // Field 5: Catatan Servis
            _buildLabel('Catatan Servis (Opsional)'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              maxLines: 3,
              decoration: _inputDecoration(
                hint: 'Tuliskan catatan teknisi atau pekerjaan yang dilakukan...',
              ),
            ),
            const SizedBox(height: 18),

            // Field 6: Lampiran Foto Nota / Bukti Servis (FR-07)
            _buildLabel('Lampiran Foto Nota / Bukti Servis'),
            const SizedBox(height: 8),
            InkWell(
              onTap: _showNotaPickerDialog,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 100,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: _notaPhoto != null ? AppColors.successLight : const Color(0xFFF9F9FB),
                  border: Border.all(
                    color: _notaPhoto != null ? AppColors.success : Colors.grey.shade300,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _notaPhoto != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(11),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ImageHelper.buildImage(
                              data: _notaPhoto,
                              fallback: Container(
                                color: AppColors.successLight,
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.receipt, color: AppColors.success, size: 36),
                                    SizedBox(height: 6),
                                    Text('Nota Terlampir', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 6,
                              right: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit, color: Colors.white, size: 12),
                                    SizedBox(width: 4),
                                    Text('Ubah/Hapus', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.camera_alt_outlined, size: 26, color: AppColors.primary),
                          SizedBox(height: 6),
                          Text(
                            'Ambil foto nota atau unggah dari galeri',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 32),

            // Tombol Simpan Riwayat
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _validateAndSave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                child: Text(
                  isEdit ? 'Perbarui Riwayat' : 'Simpan Riwayat',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.black87),
    );
  }

  InputDecoration _inputDecoration({
    String? hint,
    Widget? suffixIcon,
    String? suffixText,
    String? prefixText,
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
      filled: true,
      fillColor: const Color(0xFFF9F9FB),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      suffixIcon: suffixIcon,
      suffixText: suffixText,
      prefixText: prefixText,
      prefixStyle: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 14),
      errorText: errorText,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 1.5),
      ),
    );
  }
}
