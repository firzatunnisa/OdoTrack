import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/utils/image_helper.dart';

class AddVehiclePage extends StatefulWidget {
  final Map<String, dynamic>? vehicle;
  final List<String> existingPlates;

  const AddVehiclePage({super.key, this.vehicle, this.existingPlates = const []});

  @override
  State<AddVehiclePage> createState() => _AddVehiclePageState();
}

/// Formatter that capitalizes the first letter of each word.
class _CapitalizeWordsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;

    final words = text.split(' ');
    final capitalized = words.map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');

    return TextEditingValue(
      text: capitalized,
      selection: TextSelection.collapsed(offset: capitalized.length),
    );
  }
}

/// TextInputFormatter for Indonesian plate numbers.
/// Enforces strict zones: [Letters 1-2] [Digits 1-4] [Letters 1-3]
class _PlatFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final raw = newValue.text.replaceAll(' ', '').toUpperCase();
    if (raw.isEmpty) return const TextEditingValue();

    final buffer = StringBuffer();
    int zone = 0; // 0=prefix letters, 1=digits, 2=suffix letters
    int prefixCount = 0;
    int digitCount = 0;
    int suffixCount = 0;

    for (int i = 0; i < raw.length; i++) {
      final ch = raw[i];
      final isLetter = RegExp(r'[A-Z]').hasMatch(ch);
      final isDigit = RegExp(r'[0-9]').hasMatch(ch);

      if (!isLetter && !isDigit) continue;

      if (zone == 0) {
        if (isLetter && prefixCount < 2) {
          buffer.write(ch);
          prefixCount++;
        } else if (isDigit) {
          if (prefixCount == 0) continue;
          zone = 1;
          buffer.write(' ');
          buffer.write(ch);
          digitCount++;
        }
      } else if (zone == 1) {
        if (isDigit && digitCount < 4) {
          buffer.write(ch);
          digitCount++;
        } else if (isLetter) {
          if (digitCount == 0) continue;
          zone = 2;
          buffer.write(' ');
          buffer.write(ch);
          suffixCount++;
        }
      } else if (zone == 2) {
        if (isLetter && suffixCount < 3) {
          buffer.write(ch);
          suffixCount++;
        }
      }
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class _AddVehiclePageState extends State<AddVehiclePage> {
  final _formKey = GlobalKey<FormState>();

  final _merkController = TextEditingController();
  final _tipeController = TextEditingController();
  final _tahunController = TextEditingController();
  final _nomorPolisiController = TextEditingController();
  final _odometerController = TextEditingController();

  bool get isEdit => widget.vehicle != null;
  bool _isSaving = false;
  bool _isDirty = false;
  String? _selectedPhoto; // FR-02: Base64 or path of vehicle photo

  final _platRegex = RegExp(r'^[A-Z]{1,2}\s\d{1,4}(\s[A-Z]{1,3})?$');

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      _merkController.text = widget.vehicle!['name'].toString().split(' ').first;
      _tipeController.text = widget.vehicle!['type'] ?? '';
      _tahunController.text = widget.vehicle!['year'] ?? '';
      _nomorPolisiController.text = widget.vehicle!['plate'] ?? '';
      _odometerController.text = widget.vehicle!['odometer'] ?? '';
      _selectedPhoto = widget.vehicle!['imagePath'];
    }

    for (final c in [_merkController, _tipeController, _tahunController, _nomorPolisiController, _odometerController]) {
      c.addListener(() {
        if (!_isDirty) setState(() => _isDirty = true);
      });
    }
  }

  @override
  void dispose() {
    _merkController.dispose();
    _tipeController.dispose();
    _tahunController.dispose();
    _nomorPolisiController.dispose();
    _odometerController.dispose();
    super.dispose();
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Keluar tanpa menyimpan?', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
        content: const Text('Perubahan yang belum disimpan akan hilang.', style: TextStyle(fontSize: 14, color: AppColors.textPrimary)),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actionsPadding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Ya, Keluar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final base64 = await ImageHelper.pickImageAsBase64(source);
    if (base64 != null) {
      setState(() {
        _selectedPhoto = base64;
        _isDirty = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto fisik motor berhasil diunggah!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// FR-02: Dialog pemilihan foto kendaraan melalui kamera / galeri
  void _showPhotoPickerDialog() {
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
                'Ambil atau Pilih Foto Motor',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Dokumentasikan tampilan fisik motor Anda untuk profil kendaraan.',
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
                title: const Text('Buka Kamera (Foto Langsung)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Jepret kondisi motor terkini', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                ),
                title: const Text('Pilih dari Galeri', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Pilih file gambar dari penyimpanan', style: TextStyle(fontSize: 12)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickPhoto(ImageSource.gallery);
                },
              ),
              if (_selectedPhoto != null)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_outline, color: AppColors.error),
                  ),
                  title: const Text('Hapus Foto Terpilih', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
                  onTap: () {
                    Navigator.pop(ctx);
                    setState(() {
                      _selectedPhoto = null;
                      _isDirty = true;
                    });
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final canLeave = await _onWillPop();
          if (canLeave && context.mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
            onPressed: () async {
              final canLeave = await _onWillPop();
              if (canLeave && context.mounted) Navigator.pop(context);
            },
          ),
          title: Text(
            isEdit ? 'Ubah Kendaraan' : 'Tambah Kendaraan',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: false,
        ),
        body: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Detail Motor Anda',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Photo upload / camera area (FR-02)
                  InkWell(
                    onTap: _showPhotoPickerDialog,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      height: 140,
                      decoration: BoxDecoration(
                        color: _selectedPhoto != null ? AppColors.successLight : AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selectedPhoto != null ? AppColors.success : AppColors.primary.withValues(alpha: 0.3),
                          width: 1.5,
                        ),
                      ),
                      child: _selectedPhoto != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(15),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  ImageHelper.buildImage(
                                    data: _selectedPhoto,
                                    fallback: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: const BoxDecoration(
                                            color: AppColors.success,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.check, color: Colors.white, size: 28),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          'Foto Fisik Motor Terpasang',
                                          style: TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.7),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.edit, color: Colors.white, size: 14),
                                          SizedBox(width: 4),
                                          Text('Ubah / Hapus', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.camera_alt, color: Colors.white),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  'Ambil atau Unggah Foto Motor\n(Kamera / Galeri)',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Merk
                  _buildTextField(
                    label: 'Merk (Brand)',
                    hint: 'Contoh: Honda',
                    controller: _merkController,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [_CapitalizeWordsFormatter()],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Merk wajib diisi';
                      final trimmed = value.trim();
                      if (trimmed.length < 2) return 'Merk minimal 2 karakter';
                      if (!RegExp(r'^[a-zA-Z\s]+$').hasMatch(trimmed)) {
                        return 'Merk hanya boleh berisi huruf';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Tipe
                  _buildTextField(
                    label: 'Tipe / Model',
                    hint: 'Contoh: Vario 125',
                    controller: _tipeController,
                    textCapitalization: TextCapitalization.words,
                    inputFormatters: [_CapitalizeWordsFormatter()],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Tipe wajib diisi';
                      final trimmed = value.trim();
                      if (trimmed.length < 2) return 'Tipe minimal 2 karakter';
                      if (!RegExp(r'^(?=.*[a-zA-Z])[a-zA-Z0-9\s\-./]+$').hasMatch(trimmed)) {
                        return 'Tipe harus mengandung huruf dan tidak memakai simbol aneh';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Tahun
                  _buildTextField(
                    label: 'Tahun Pembuatan',
                    hint: 'Contoh: 2021',
                    controller: _tahunController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Tahun pembuatan wajib diisi';
                      final year = int.tryParse(value.trim());
                      final currentYear = DateTime.now().year;
                      if (year == null || year < 1980 || year > currentYear + 1) {
                        return 'Tahun harus antara 1980 - ${currentYear + 1}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Nomor Polisi (Plat)
                  _buildTextField(
                    label: 'Nomor Polisi (Plat)',
                    hint: 'Contoh: B 1234 ABC',
                    controller: _nomorPolisiController,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [_PlatFormatter()],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Nomor polisi wajib diisi';
                      final trimmed = value.trim();
                      if (!_platRegex.hasMatch(trimmed)) {
                        return 'Format plat tidak valid (contoh: B 1234 ABC)';
                      }
                      final isDuplicate = widget.existingPlates.any((plate) =>
                          plate.toUpperCase() == trimmed.toUpperCase() &&
                          plate.toUpperCase() != (widget.vehicle?['plate'] ?? '').toString().toUpperCase());
                      if (isDuplicate) return 'Nomor polisi sudah terdaftar';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Odometer
                  _buildTextField(
                    label: 'Odometer (km)',
                    hint: 'Contoh: 15000',
                    controller: _odometerController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(7),
                    ],
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Odometer awal wajib diisi';
                      final odo = int.tryParse(value.trim());
                      if (odo == null || odo < 0) return 'Odometer tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 32),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving
                          ? null
                          : () async {
                              if (_formKey.currentState!.validate()) {
                                setState(() => _isSaving = true);
                                final messenger = ScaffoldMessenger.of(context);
                                final nav = Navigator.of(context);

                                final brand = _merkController.text.trim();
                                final model = _tipeController.text.trim();
                                final fullName = model.toLowerCase().startsWith(brand.toLowerCase())
                                    ? model
                                    : '$brand $model';

                                final newVehicleData = {
                                  'id': isEdit
                                      ? widget.vehicle!['id']
                                      : DateTime.now().millisecondsSinceEpoch.toString(),
                                  'name': fullName,
                                  'type': _tipeController.text.trim(),
                                  'year': _tahunController.text.trim(),
                                  'plate': _nomorPolisiController.text.trim(),
                                  'odometer': _odometerController.text.trim(),
                                  'isActive': isEdit ? widget.vehicle!['isActive'] : true,
                                  'statusMessage': isEdit ? widget.vehicle!['statusMessage'] : 'Aktif',
                                  'lastService': isEdit ? widget.vehicle!['lastService'] : 'Belum pernah servis',
                                  'imagePath': _selectedPhoto,
                                };

                                if (!mounted) return;
                                setState(() => _isDirty = false);

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(isEdit ? 'Kendaraan berhasil diubah!' : 'Kendaraan berhasil ditambahkan!'),
                                    backgroundColor: AppColors.success,
                                  ),
                                );

                                nav.pop(newVehicleData);
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor: AppColors.primarySubtle,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                            )
                          : const Text(
                              'Simpan',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    String? Function(String?)? validator,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textCapitalization: textCapitalization,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
          ),
          validator: validator,
        ),
      ],
    );
  }
}
