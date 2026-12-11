import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../modules/vehicle/vehicle_model.dart';
import '../modules/service/service_record.dart';
import '../modules/dashboard/models/reminder_model.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'api_service.dart';

/// Centralized state management for OdoTrack.
/// Synchronizes Vehicles, Service Records, Reminders, and User Profile
/// across Dashboard, Kendaraan, Servis, Pengingat, and Akun pages.
/// Mendukung Offline-First Persistence (SharedPreferences) & PostgreSQL Backend Synchronization!
class AppDataStore extends ChangeNotifier {
  static final AppDataStore instance = AppDataStore._internal();
  AppDataStore._internal() {
    _initDefaultData();
    _loadFromPreferences();
    _syncWithBackend();
  }

  bool _isInitialized = false;
  Future<void> ensureInitialized() async {
    if (_isInitialized) return;
    _initDefaultData();
    await _loadFromPreferences();
    _isInitialized = true;
    _syncWithBackend();
  }

  // Session & Auth State (Auto-Login)
  bool isLoggedIn = false;

  // Backend Connection State
  bool isBackendConnected = false;

  // User Profile
  String userId = 'u_default';
  String userName = 'Nadila';
  String userEmail = 'nadila@gmail.com';
  String userPhone = '081234567890';
  String userRole = 'Pemilik Kendaraan Pribadi';
  String userPassword = '123456';

  // Notification Preferences
  bool notifService = true;
  bool notifTax = true;
  bool notifH7 = true;
  bool notifH30 = true;
  bool notifH1 = true;
  bool soundEnabled = true;

  // Active Vehicle ID
  String _activeVehicleId = '1';
  String get activeVehicleId => _activeVehicleId;

  // Data Collections
  final List<Vehicle> _vehicles = [];
  final List<ServiceRecord> _services = [];
  final List<ReminderModel> _reminders = [];
  final List<Map<String, dynamic>> _pendingSync = [];

  int get pendingSyncCount => _pendingSync.length;

  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);
  List<ServiceRecord> get services => List.unmodifiable(_services);
  List<ReminderModel> get reminders => List.unmodifiable(_reminders);

  Vehicle? get activeVehicle {
    final idx = _vehicles.indexWhere((v) => v.id == _activeVehicleId);
    if (idx != -1) return _vehicles[idx];
    return _vehicles.isNotEmpty ? _vehicles.first : null;
  }

  void _initDefaultData() {
    _vehicles.clear();
    _services.clear();
    _reminders.clear();

    // Default Vehicles
    _vehicles.addAll([
      Vehicle(
        id: '1',
        name: 'Honda Scoopy',
        type: 'Scoopy',
        year: 2021,
        plate: 'BA 4321 KZ',
        odometer: 12450,
        isActive: true,
        lastServiceDate: DateTime(2026, 8, 12),
        lastUpdatedDate: DateTime.now(),
      ),
      Vehicle(
        id: '2',
        name: 'Yamaha NMAX',
        type: 'Maxi',
        year: 2022,
        plate: 'BA 5678 XY',
        odometer: 18200,
        isActive: true,
        lastServiceDate: DateTime(2026, 7, 20),
        lastUpdatedDate: DateTime.now(),
      ),
      Vehicle(
        id: '3',
        name: 'Honda Beat',
        type: 'Beat',
        year: 2019,
        plate: 'BA 9911 ZZ',
        odometer: 42300,
        isActive: false,
        customStatusMessage: 'Nonaktif',
        lastServiceDate: DateTime(2025, 11, 01),
        lastUpdatedDate: DateTime.now().subtract(const Duration(days: 75)),
      ),
    ]);

    // Default Service Records
    _services.addAll([
      ServiceRecord(
        id: '1',
        vehicleId: '1',
        jenisServis: 'Servis Ringan & Ganti Oli Mesin',
        tanggal: DateTime(2026, 8, 12),
        kilometer: 12450,
        biaya: 150000,
        catatan: 'Ganti oli MPX 2 dan pembersihan CVT berkala.',
        icon: Icons.build_outlined,
      ),
      ServiceRecord(
        id: '2',
        vehicleId: '1',
        jenisServis: 'Ganti Oli & Filter Oli',
        tanggal: DateTime(2026, 5, 15),
        kilometer: 9500,
        biaya: 85000,
        catatan: 'Ganti oli mesin synthetic dan filter oli baru.',
        icon: Icons.oil_barrel_outlined,
      ),
      ServiceRecord(
        id: '3',
        vehicleId: '1',
        jenisServis: 'Ganti Kampas Rem',
        tanggal: DateTime(2026, 2, 10),
        kilometer: 6500,
        biaya: 120000,
        catatan: 'Ganti kampas rem depan original.',
        icon: Icons.settings_outlined,
      ),
    ]);

    // Default Reminders
    _reminders.addAll([
      ReminderModel(
        id: '1',
        vehicleId: '1',
        title: 'Ganti Oli Mesin',
        category: 'service',
        vehicleName: 'Honda Scoopy (BA 4321 KZ)',
        targetKm: 14450,
        currentKm: 12450,
        status: 'warning',
        description: 'Gunakan oli AHM Oil SPX 2 10W-30 (0.8L) untuk performa optimal.',
        isEnabled: true,
      ),
      ReminderModel(
        id: '2',
        vehicleId: '1',
        title: 'Pajak STNK Tahunan',
        category: 'tax',
        vehicleName: 'Honda Scoopy (BA 4321 KZ)',
        dueDate: DateTime.now().add(const Duration(days: 6)),
        status: 'critical',
        description: 'Jatuh tempo pembayaran PKB & SWDKLLJ di Samsat terdekat atau aplikasi Signal.',
        isEnabled: true,
      ),
      ReminderModel(
        id: '3',
        vehicleId: '1',
        title: 'Pemeriksaan CVT & Filter Udara',
        category: 'service',
        vehicleName: 'Honda Scoopy (BA 4321 KZ)',
        targetKm: 15000,
        currentKm: 12450,
        status: 'safe',
        description: 'Bersihkan saringan udara dan periksa roller CVT.',
        isEnabled: true,
      ),
      ReminderModel(
        id: '4',
        vehicleId: '1',
        title: 'Pajak STNK 5 Tahunan & Ganti Plat',
        category: 'tax',
        vehicleName: 'Honda Scoopy (BA 4321 KZ)',
        dueDate: DateTime.now().add(const Duration(days: 350)),
        status: 'safe',
        description: 'Cek fisik kendaraan di Samsat Induk untuk perpanjangan masa berlaku STNK 5 tahun.',
        isEnabled: true,
      ),
    ]);
  }

  // --- PERSISTENCE (LOCAL STORAGE VIA SHAREDPREFERENCES) ---

  Future<void> _saveToPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('odotrack_isLoggedIn', isLoggedIn);
      await prefs.setString('odotrack_userId', userId);
      await prefs.setString('odotrack_userName', userName);
      await prefs.setString('odotrack_userEmail', userEmail);
      await prefs.setString('odotrack_userPhone', userPhone);
      await prefs.setString('odotrack_userRole', userRole);
      await prefs.setString('odotrack_userPassword', userPassword);
      await prefs.setString('odotrack_activeVehicleId', _activeVehicleId);

      // Notification settings
      await prefs.setBool('odotrack_notifService', notifService);
      await prefs.setBool('odotrack_notifTax', notifTax);
      await prefs.setBool('odotrack_notifH7', notifH7);
      await prefs.setBool('odotrack_notifH30', notifH30);
      await prefs.setBool('odotrack_notifH1', notifH1);
      await prefs.setBool('odotrack_soundEnabled', soundEnabled);

      // Collections
      final vehiclesJson = jsonEncode(_vehicles.map((v) => v.toMap()).toList());
      await prefs.setString('odotrack_vehicles', vehiclesJson);

      final servicesJson = jsonEncode(_services.map((s) => s.toMap()).toList());
      await prefs.setString('odotrack_services', servicesJson);

      final remindersJson = jsonEncode(_reminders.map((r) => r.toMap()).toList());
      await prefs.setString('odotrack_reminders', remindersJson);

      await prefs.setString('odotrack_pendingSync', jsonEncode(_pendingSync));
      if (ApiService.instance.authToken != null) {
        await prefs.setString('odotrack_authToken', ApiService.instance.authToken!);
      } else {
        await prefs.remove('odotrack_authToken');
      }
    } catch (e) {
      debugPrint('[AppDataStore] Save to preferences error: $e');
    }
  }

  Future<void> _loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      isLoggedIn = prefs.getBool('odotrack_isLoggedIn') ?? false;
      userId = prefs.getString('odotrack_userId') ?? userId;
      ApiService.instance.authToken = prefs.getString('odotrack_authToken');
      if (prefs.containsKey('odotrack_userName')) {
        final savedName = prefs.getString('odotrack_userName');
        userName = (savedName == null || savedName == 'Sheva') ? 'Nadila' : savedName;
        final savedEmail = prefs.getString('odotrack_userEmail');
        userEmail = (savedEmail == null || savedEmail == 'sheva@gmail.com') ? 'nadila@gmail.com' : savedEmail;
        userPhone = prefs.getString('odotrack_userPhone') ?? userPhone;
        userRole = prefs.getString('odotrack_userRole') ?? userRole;
        userPassword = prefs.getString('odotrack_userPassword') ?? userPassword;
        _activeVehicleId = prefs.getString('odotrack_activeVehicleId') ?? _activeVehicleId;

        notifService = prefs.getBool('odotrack_notifService') ?? notifService;
        notifTax = prefs.getBool('odotrack_notifTax') ?? notifTax;
        notifH7 = prefs.getBool('odotrack_notifH7') ?? notifH7;
        notifH30 = prefs.getBool('odotrack_notifH30') ?? notifH30;
        notifH1 = prefs.getBool('odotrack_notifH1') ?? notifH1;
        soundEnabled = prefs.getBool('odotrack_soundEnabled') ?? soundEnabled;

        final vehiclesStr = prefs.getString('odotrack_vehicles');
        if (vehiclesStr != null && vehiclesStr.isNotEmpty) {
          final List list = jsonDecode(vehiclesStr);
          _vehicles.clear();
          _vehicles.addAll(list.map((m) => Vehicle.fromMap(m)));
        }

        final servicesStr = prefs.getString('odotrack_services');
        if (servicesStr != null && servicesStr.isNotEmpty) {
          final List list = jsonDecode(servicesStr);
          _services.clear();
          _services.addAll(list.map((m) => ServiceRecord.fromMap(m)));
        }

        final remindersStr = prefs.getString('odotrack_reminders');
        if (remindersStr != null && remindersStr.isNotEmpty) {
          final List list = jsonDecode(remindersStr);
          _reminders.clear();
          _reminders.addAll(list.map((m) => ReminderModel.fromMap(m)));
        }

        final pendingStr = prefs.getString('odotrack_pendingSync');
        if (pendingStr != null && pendingStr.isNotEmpty) {
          final List list = jsonDecode(pendingStr);
          _pendingSync.clear();
          _pendingSync.addAll(list.map((m) => Map<String, dynamic>.from(m as Map)));
        }

        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AppDataStore] Load from preferences error: $e');
    }
  }

  // --- POSTGRESQL BACKEND SYNCHRONIZATION (TWO-WAY OFFLINE-FIRST) ---

  void _enqueueSync(String action, Map<String, dynamic> payload) {
    _pendingSync.add({
      'action': action,
      'payload': payload,
      'queuedAt': DateTime.now().toIso8601String(),
    });
    _saveToPreferences();
  }

  Future<void> _syncOrQueue(
    Future<bool> Function() remoteCall,
    String action,
    Map<String, dynamic> payload,
  ) async {
    final ok = await remoteCall();
    if (!ok) {
      isBackendConnected = false;
      _enqueueSync(action, payload);
      notifyListeners();
    } else if (!isBackendConnected) {
      isBackendConnected = true;
      notifyListeners();
    }
  }

  Future<void> _flushPendingSync() async {
    if (_pendingSync.isEmpty) return;
    final remaining = <Map<String, dynamic>>[];
    for (final item in List<Map<String, dynamic>>.from(_pendingSync)) {
      final action = item['action']?.toString() ?? '';
      final payload = Map<String, dynamic>.from((item['payload'] as Map?) ?? {});
      bool ok = false;
      try {
        switch (action) {
          case 'saveVehicle':
            ok = await ApiService.instance.saveVehicle(
              Vehicle.fromMap(Map<String, dynamic>.from(payload['vehicle'] as Map)),
              userId: payload['userId']?.toString() ?? userId,
            );
            break;
          case 'deleteVehicle':
            ok = await ApiService.instance.deleteVehicle(payload['id'].toString());
            break;
          case 'saveService':
            ok = await ApiService.instance.saveService(
              ServiceRecord.fromMap(Map<String, dynamic>.from(payload['service'] as Map)),
            );
            break;
          case 'deleteService':
            ok = await ApiService.instance.deleteService(payload['id'].toString());
            break;
          case 'saveReminder':
            ok = await ApiService.instance.saveReminder(
              ReminderModel.fromMap(Map<String, dynamic>.from(payload['reminder'] as Map)),
            );
            break;
          case 'deleteReminder':
            ok = await ApiService.instance.deleteReminder(payload['id'].toString());
            break;
          case 'toggleReminder':
            ok = await ApiService.instance.toggleReminder(
              payload['id'].toString(),
              payload['enabled'] == true,
            );
            break;
          case 'updateProfile':
            ok = await ApiService.instance.updateProfile(
              payload['name'].toString(),
              payload['role'].toString(),
              userId: payload['userId']?.toString() ?? userId,
            );
            break;
          case 'updateSettings':
            ok = await ApiService.instance.updateSettings(
              userId: payload['userId']?.toString() ?? userId,
              service: payload['service'] == true,
              tax: payload['tax'] == true,
              h7: payload['h7'] == true,
              h30: payload['h30'] == true,
              h1: payload['h1'] == true,
              sound: payload['sound'] == true,
            );
            break;
          default:
            ok = true;
        }
      } catch (_) {
        ok = false;
      }
      if (!ok) {
        remaining.add(item);
      }
    }
    _pendingSync
      ..clear()
      ..addAll(remaining);
    await _saveToPreferences();
  }

  Future<void> _syncWithBackend() async {
    try {
      final online = await ApiService.instance.checkHealth();
      isBackendConnected = online;

      // Data hanya bisa ditarik setelah login, karena semua endpoint butuh JWT.
      if (online && isLoggedIn) {
        // 0. Pastikan JWT token tersedia bila user sedang login
        if (!_hasAuthToken) {
          final loginResult = await ApiService.instance.login(userEmail, password: userPassword);
          if (!loginResult.isSuccess && !loginResult.isOffline) {
            // Akun dibuat saat offline dan belum ada di server: daftarkan sekarang.
            await ApiService.instance.register(
              userId: userId,
              name: userName,
              email: userEmail,
              phone: userPhone,
              password: userPassword,
            );
          }
          await _saveToPreferences();
        }
        if (!_hasAuthToken) return;

        // 1. Kirim perubahan lokal yang tertunda saat offline ke PostgreSQL terlebih dahulu
        await _flushPendingSync();

        // 2. Tarik data terbaru dari PostgreSQL sesuai userId aktif
        final remoteVehicles = await ApiService.instance.fetchVehicles(userId: userId);
        if (remoteVehicles != null && remoteVehicles.isNotEmpty) {
          _vehicles.clear();
          _vehicles.addAll(remoteVehicles);
        }

        // Tarik data servis dari PostgreSQL sesuai userId aktif
        final remoteServices = await ApiService.instance.fetchServices(userId: userId);
        if (remoteServices != null && remoteServices.isNotEmpty) {
          _services.clear();
          _services.addAll(remoteServices);
        }

        // Tarik data pengingat dari PostgreSQL sesuai userId aktif
        final remoteReminders = await ApiService.instance.fetchReminders(userId: userId);
        if (remoteReminders != null && remoteReminders.isNotEmpty) {
          _reminders.clear();
          _reminders.addAll(remoteReminders);
        }

        // Tarik profil pengguna dari PostgreSQL
        final profileData = await ApiService.instance.fetchProfile(userId: userId);
        if (profileData != null && profileData['profile'] != null) {
          final p = profileData['profile'];
          if (p['name'] != null && p['name'].toString().trim().isNotEmpty) {
            userName = p['name'].toString().trim();
          }
          if (p['email'] != null && p['email'].toString().trim().isNotEmpty) {
            userEmail = p['email'].toString().trim();
          }
          if (p['role'] != null && p['role'].toString().trim().isNotEmpty) {
            userRole = p['role'].toString().trim();
          }
        }

        _saveToPreferences();
        notifyListeners();
      }
    } catch (e) {
      debugPrint('[AppDataStore] Backend sync error: $e');
    }
  }

  Future<void> refreshFromBackend() async {
    await _syncWithBackend();
  }

  bool get _hasAuthToken {
    final token = ApiService.instance.authToken;
    return token != null && token.isNotEmpty;
  }

  /// Menerapkan data akun yang dikembalikan server setelah login/register.
  /// Bila akunnya berbeda dari akun yang tersimpan di perangkat, data lokal
  /// akun sebelumnya dibersihkan agar tidak tercampur atau ikut tersinkron.
  void _applyRemoteUser(Map<String, dynamic> user, String password) {
    final remoteId = user['id']?.toString() ?? '';
    if (remoteId.isNotEmpty && remoteId != userId) {
      _vehicles.clear();
      _services.clear();
      _reminders.clear();
      _pendingSync.clear();
      _activeVehicleId = '';
      userId = remoteId;
    }
    String? field(String key) {
      final value = user[key]?.toString().trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    userName = field('name') ?? userName;
    userEmail = field('email') ?? userEmail;
    userPhone = field('phone') ?? userPhone;
    userRole = field('role') ?? userRole;
    userPassword = password.trim();
    isLoggedIn = true;
    isBackendConnected = true;
  }

  /// Login lewat backend PostgreSQL. Bila server tidak bisa dihubungi,
  /// akun yang tersimpan di perangkat dipakai sebagai cadangan (offline).
  /// Mengembalikan pesan error, atau null bila login berhasil.
  Future<String?> login(String identifier, String password) async {
    final trimmed = identifier.trim();
    if (await ApiService.instance.checkHealth()) {
      final result = await ApiService.instance.login(trimmed, password: password);
      if (result.isSuccess) {
        _applyRemoteUser(result.user!, password);
        await _saveToPreferences();
        notifyListeners();
        await _syncWithBackend();
        return null;
      }
      if (!result.isOffline) return result.errorMessage;
    }

    // Server tidak aktif: cocokkan dengan akun yang tersimpan di perangkat.
    if (!verifyEmail(trimmed)) {
      return 'Server tidak dapat dihubungi dan email "$trimmed" belum pernah login di perangkat ini.';
    }
    if (!verifyPassword(password, email: trimmed)) {
      return 'Password salah! Silakan periksa kembali password Anda.';
    }
    loginUser(trimmed, password: password);
    return null;
  }

  /// Registrasi lewat backend PostgreSQL. Bila server tidak bisa dihubungi,
  /// akun dibuat di perangkat dan didaftarkan ke server saat sinkronisasi berikutnya.
  /// Mengembalikan pesan error, atau null bila registrasi berhasil.
  Future<String?> register({
    required String name,
    required String email,
    String phone = '',
    String password = '',
  }) async {
    if (await ApiService.instance.checkHealth()) {
      final result = await ApiService.instance.register(
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        password: password,
      );
      if (result.isSuccess) {
        _applyRemoteUser(result.user!, password);
        await _saveToPreferences();
        notifyListeners();
        return null;
      }
      if (!result.isOffline) return result.errorMessage;
    }

    registerUser(name: name, email: email, phone: phone, password: password);
    return null;
  }

  // --- USER PROFILE & AUTH SYNC ---

  void registerUser({
    required String name,
    required String email,
    String phone = '',
    String password = '',
  }) {
    userId = 'u_${DateTime.now().millisecondsSinceEpoch}';
    userName = name.trim();
    userEmail = email.trim();
    userPhone = phone.trim();
    if (password.trim().isNotEmpty) {
      userPassword = password.trim();
    }
    userRole = 'Pemilik Kendaraan Pribadi';
    isLoggedIn = true;
    _vehicles.clear();
    _services.clear();
    _reminders.clear();
    _pendingSync.clear();
    _activeVehicleId = '';
    _saveToPreferences();
    notifyListeners();

    // Sync to PostgreSQL backend & persist returned JWT
    ApiService.instance
        .register(
          userId: userId,
          name: name,
          email: email,
          phone: phone,
          password: password,
        )
        .then((_) => _saveToPreferences());
  }

  bool verifyEmail(String inputEmail) {
    final input = inputEmail.trim().toLowerCase();
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(input)) return false;

    // Email terdaftar atau akun bawaan Nadila
    final registered = userEmail.trim().toLowerCase();
    return input == registered || input == 'nadila@gmail.com';
  }

  bool verifyPassword(String inputPassword, {String? email}) {
    final entered = inputPassword.trim();
    if (entered.isEmpty) return false;
    final targetEmail = (email ?? userEmail).trim().toLowerCase();
    if (targetEmail == 'nadila@gmail.com' && userEmail.trim().toLowerCase() != 'nadila@gmail.com') {
      return entered == '123456';
    }
    if (userPassword.isEmpty) return false;
    return entered == userPassword;
  }

  bool resetPassword(String email, String newPassword) {
    if (!verifyEmail(email)) return false;
    final trimmedPass = newPassword.trim();
    if (trimmedPass.length < 6) return false;
    userPassword = trimmedPass;
    _saveToPreferences();
    notifyListeners();
    ApiService.instance.resetPassword(email: email.trim(), newPassword: trimmedPass);
    return true;
  }

  void loginUser(String identifier, {String password = ''}) {
    final trimmed = identifier.trim();
    if (trimmed.isNotEmpty) {
      if (trimmed.toLowerCase() == 'nadila@gmail.com' &&
          userEmail.trim().toLowerCase() != 'nadila@gmail.com') {
        userId = 'u_default';
        userName = 'Nadila';
        userEmail = 'nadila@gmail.com';
        userPassword = '123456';
        _initDefaultData();
      } else if (trimmed.contains('@')) {
        userEmail = trimmed;
        final prefix = trimmed.split('@').first;
        if (prefix.isNotEmpty && (userName.isEmpty || userName == 'Sheva')) {
          userName = prefix[0].toUpperCase() + prefix.substring(1);
        }
      } else {
        userPhone = trimmed;
      }
      isLoggedIn = true;
      _saveToPreferences();
      notifyListeners();

      // Sync to PostgreSQL backend & persist returned JWT
      ApiService.instance.login(identifier, password: password).then((_) => _saveToPreferences());
    }
  }

  void logoutUser() {
    isLoggedIn = false;
    ApiService.instance.authToken = null;
    _saveToPreferences();
    notifyListeners();
  }

  void updateProfile(String name, String role) {
    userName = name.trim();
    userRole = role.trim();
    _saveToPreferences();
    notifyListeners();

    // Sync to PostgreSQL backend (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.updateProfile(name, role, userId: userId),
      'updateProfile',
      {'userId': userId, 'name': name, 'role': role},
    );
  }

  void updateNotificationSettings({
    bool? service,
    bool? tax,
    bool? h7,
    bool? h30,
    bool? h1,
    bool? sound,
  }) {
    if (service != null) notifService = service;
    if (tax != null) notifTax = tax;
    if (h7 != null) notifH7 = h7;
    if (h30 != null) notifH30 = h30;
    if (h1 != null) notifH1 = h1;
    if (sound != null) soundEnabled = sound;

    _saveToPreferences();
    notifyListeners();

    // Sync to PostgreSQL backend (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.updateSettings(
        userId: userId,
        service: notifService,
        tax: notifTax,
        h7: notifH7,
        h30: notifH30,
        h1: notifH1,
        sound: soundEnabled,
      ),
      'updateSettings',
      {
        'userId': userId,
        'service': notifService,
        'tax': notifTax,
        'h7': notifH7,
        'h30': notifH30,
        'h1': notifH1,
        'sound': soundEnabled,
      },
    );
  }

  // --- NOTIFICATION CALCULATOR ---

  List<Map<String, dynamic>> get activeNotifications {
    final List<Map<String, dynamic>> notifs = [];
    final activeV = activeVehicle;
    if (activeV == null) return notifs;

    // 1. Service Estimate Notification
    final estimate = calculateNextServiceEstimate(activeV.id);
    final remainingDays = estimate['remainingDays'] as int;
    final remainingKm = estimate['remainingKm'] as int;

    if (notifService) {
      if (remainingDays < 0) {
        notifs.add({
          'type': 'service',
          'priority': 'critical',
          'title': 'Servis Berkala Terlambat!',
          'body': 'Jadwal servis motor ${activeV.name} sudah lewat ${remainingDays.abs()} hari (${Formatters.date(estimate['targetDate'])}).',
          'date': estimate['targetDate'],
        });
      } else if (remainingDays <= 1) {
        notifs.add({
          'type': 'service',
          'priority': 'critical',
          'title': 'Servis Berkala: H-1 Besok!',
          'body': 'Jadwal servis motor ${activeV.name} jatuh tempo besok atau sisa $remainingKm km.',
          'date': estimate['targetDate'],
        });
      } else if (remainingDays <= 7 && notifH7) {
        notifs.add({
          'type': 'service',
          'priority': 'warning',
          'title': 'Peringatan Servis: H-$remainingDays',
          'body': 'Jadwal servis berkala motor ${activeV.name} tersisa $remainingDays hari lagi (target ${Formatters.number(estimate['targetKm'])} km).',
          'date': estimate['targetDate'],
        });
      } else if (remainingDays <= 30 && notifH30) {
        notifs.add({
          'type': 'service',
          'priority': 'info',
          'title': 'Persiapan Servis: H-$remainingDays',
          'body': 'Servis berkala disarankan pada ${Formatters.date(estimate['targetDate'])}.',
          'date': estimate['targetDate'],
        });
      }
    }

    // 2. Reminders Notifications (Tax & Specific Services)
    for (final r in _reminders) {
      if (!r.isEnabled) continue;
      if (r.category == 'tax' && notifTax && r.dueDate != null) {
        final days = r.remainingDays ?? 0;
        if (days < 0) {
          notifs.add({
            'type': 'tax',
            'priority': 'critical',
            'title': '${r.title} Terlambat!',
            'body': 'Pajak motor ${r.vehicleName} sudah lewat ${days.abs()} hari sejak ${Formatters.date(r.dueDate!)}.',
            'date': r.dueDate,
          });
        } else if (days <= 1 && notifH1) {
          notifs.add({
            'type': 'tax',
            'priority': 'critical',
            'title': '${r.title}: H-1 Besok!',
            'body': 'Jatuh tempo pembayaran pajak kendaraan Anda besok! Segera bayar di Samsat atau aplikasi Signal.',
            'date': r.dueDate,
          });
        } else if (days <= 7 && notifH7) {
          notifs.add({
            'type': 'tax',
            'priority': 'warning',
            'title': '${r.title}: H-$days Lagi',
            'body': 'Jatuh tempo pembayaran pajak dalam $days hari (${Formatters.date(r.dueDate!)}).',
            'date': r.dueDate,
          });
        } else if (days <= 30 && notifH30) {
          notifs.add({
            'type': 'tax',
            'priority': 'info',
            'title': '${r.title}: H-$days Peringatan',
            'body': 'Persiapkan berkas STNK untuk pembayaran dalam $days hari.',
            'date': r.dueDate,
          });
        }
      }
    }

    return notifs;
  }

  int get unreadNotificationCount => activeNotifications.length;

  // --- VEHICLE ACTIONS ---

  void setActiveVehicle(String id) {
    if (_activeVehicleId != id) {
      _activeVehicleId = id;
      _saveToPreferences();
      notifyListeners();
    }
  }

  void addVehicle(Vehicle vehicle) {
    _vehicles.add(vehicle);
    if (_vehicles.length == 1) {
      _activeVehicleId = vehicle.id;
    }
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.saveVehicle(vehicle, userId: userId),
      'saveVehicle',
      {'vehicle': vehicle.toMap(), 'userId': userId},
    );
  }

  void updateVehicle(Vehicle vehicle) {
    final idx = _vehicles.indexWhere((v) => v.id == vehicle.id);
    if (idx != -1) {
      _vehicles[idx] = vehicle;
      for (int i = 0; i < _reminders.length; i++) {
        if (_reminders[i].vehicleId == vehicle.id) {
          _reminders[i] = _reminders[i].copyWith(
            vehicleName: '${vehicle.name} (${vehicle.plate})',
            currentKm: vehicle.odometer,
          );
        }
      }
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      _syncOrQueue(
        () => ApiService.instance.saveVehicle(vehicle, userId: userId),
        'saveVehicle',
        {'vehicle': vehicle.toMap(), 'userId': userId},
      );
    }
  }

  void deleteVehicle(String id) {
    _vehicles.removeWhere((v) => v.id == id);
    _services.removeWhere((s) => s.vehicleId == id);
    _reminders.removeWhere((r) => r.vehicleId == id);
    if (_activeVehicleId == id) {
      _activeVehicleId = _vehicles.isNotEmpty ? _vehicles.first.id : '';
    }
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.deleteVehicle(id),
      'deleteVehicle',
      {'id': id},
    );
  }

  void updateOdometer(String vehicleId, int newKm) {
    final idx = _vehicles.indexWhere((v) => v.id == vehicleId);
    if (idx != -1) {
      final updated = _vehicles[idx].copyWith(
        odometer: newKm,
        lastUpdatedDate: DateTime.now(),
      );
      _vehicles[idx] = updated;

      for (int i = 0; i < _reminders.length; i++) {
        if (_reminders[i].vehicleId == vehicleId) {
          final target = _reminders[i].targetKm;
          String newStatus = _reminders[i].status;
          if (target != null) {
            final diff = target - newKm;
            if (diff <= 200) {
              newStatus = 'critical';
            } else if (diff <= 1000) {
              newStatus = 'warning';
            } else {
              newStatus = 'safe';
            }
          }
          _reminders[i] = _reminders[i].copyWith(
            currentKm: newKm,
            status: newStatus,
          );
        }
      }
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      _syncOrQueue(
        () => ApiService.instance.saveVehicle(updated, userId: userId),
        'saveVehicle',
        {'vehicle': updated.toMap(), 'userId': userId},
      );
    }
  }

  // --- SERVICE ACTIONS ---

  List<ServiceRecord> getServicesForVehicle(String vehicleId) {
    return _services.where((s) => s.vehicleId == vehicleId).toList();
  }

  void addService(ServiceRecord record) {
    _services.insert(0, record);

    final vIdx = _vehicles.indexWhere((v) => v.id == record.vehicleId);
    if (vIdx != -1) {
      final currentV = _vehicles[vIdx];
      final newOdo = record.kilometer > currentV.odometer ? record.kilometer : currentV.odometer;
      _vehicles[vIdx] = currentV.copyWith(
        odometer: newOdo,
        lastServiceDate: record.tanggal,
        lastUpdatedDate: DateTime.now(),
      );
    }
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.saveService(record),
      'saveService',
      {'service': record.toMap()},
    );
  }

  void updateService(ServiceRecord record) {
    final idx = _services.indexWhere((s) => s.id == record.id);
    if (idx != -1) {
      _services[idx] = record;
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      _syncOrQueue(
        () => ApiService.instance.saveService(record),
        'saveService',
        {'service': record.toMap()},
      );
    }
  }

  void deleteService(String id) {
    _services.removeWhere((s) => s.id == id);
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.deleteService(id),
      'deleteService',
      {'id': id},
    );
  }

  // --- REMINDER ACTIONS ---

  List<ReminderModel> getRemindersForVehicle(String vehicleId) {
    return _reminders.where((r) => r.vehicleId == vehicleId).toList();
  }

  void addReminder(ReminderModel reminder) {
    _reminders.insert(0, reminder);
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.saveReminder(reminder),
      'saveReminder',
      {'reminder': reminder.toMap()},
    );
  }

  void updateReminder(ReminderModel reminder) {
    final idx = _reminders.indexWhere((r) => r.id == reminder.id);
    if (idx != -1) {
      _reminders[idx] = reminder;
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      _syncOrQueue(
        () => ApiService.instance.saveReminder(reminder),
        'saveReminder',
        {'reminder': reminder.toMap()},
      );
    }
  }

  void deleteReminder(String id) {
    _reminders.removeWhere((r) => r.id == id);
    _saveToPreferences();
    notifyListeners();

    // Async sync to PostgreSQL (or queue if offline)
    _syncOrQueue(
      () => ApiService.instance.deleteReminder(id),
      'deleteReminder',
      {'id': id},
    );
  }

  void toggleReminder(String id, bool enabled) {
    final idx = _reminders.indexWhere((r) => r.id == id);
    if (idx != -1) {
      _reminders[idx] = _reminders[idx].copyWith(isEnabled: enabled);
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      _syncOrQueue(
        () => ApiService.instance.toggleReminder(id, enabled),
        'toggleReminder',
        {'id': id, 'enabled': enabled},
      );
    }
  }

  void markReminderDone(String id) {
    final idx = _reminders.indexWhere((r) => r.id == id);
    if (idx != -1) {
      final item = _reminders[idx];
      if (item.category == 'tax') {
        _reminders[idx] = item.copyWith(
          dueDate: (item.dueDate ?? DateTime.now()).add(const Duration(days: 365)),
          status: 'safe',
        );
      } else {
        final current = item.currentKm ?? 0;
        _reminders[idx] = item.copyWith(
          targetKm: current + 4000,
          status: 'safe',
        );
      }
      _saveToPreferences();
      notifyListeners();

      // Async sync to PostgreSQL (or queue if offline)
      final updatedReminder = _reminders[idx];
      _syncOrQueue(
        () => ApiService.instance.saveReminder(updatedReminder),
        'saveReminder',
        {'reminder': updatedReminder.toMap()},
      );
    }
  }

  // --- CALCULATION HELPERS ---

  int get totalCostAllServices => _services.fold(0, (sum, s) => sum + s.biaya);

  int totalCostForVehicle(String vehicleId) {
    return _services
        .where((s) => s.vehicleId == vehicleId)
        .fold(0, (sum, s) => sum + s.biaya);
  }

  Map<String, dynamic> calculateNextServiceEstimate(String vehicleId) {
    final v = _vehicles.firstWhere(
      (veh) => veh.id == vehicleId,
      orElse: () => Vehicle(
        id: '1',
        name: 'Honda Scoopy',
        type: 'Scoopy',
        year: 2021,
        plate: 'BA 4321 KZ',
        odometer: 12450,
      ),
    );

    final vServices = _services.where((s) => s.vehicleId == vehicleId).toList();

    int targetKm;
    DateTime targetDate;

    if (vServices.isEmpty) {
      targetKm = v.odometer + 2000;
      targetDate = DateTime.now().add(const Duration(days: 90));
    } else {
      final highestServiceKm = vServices.map((s) => s.kilometer).reduce((a, b) => a > b ? a : b);
      targetKm = (highestServiceKm > v.odometer ? highestServiceKm : v.odometer) + 2000;

      final latestDate = vServices.map((s) => s.tanggal).reduce((a, b) => a.isAfter(b) ? a : b);
      targetDate = DateTime(latestDate.year, latestDate.month + 3, latestDate.day);
    }

    final remainingKm = targetKm - v.odometer;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(targetDate.year, targetDate.month, targetDate.day);
    final remainingDays = targetDay.difference(today).inDays;

    final isKmUrgent = remainingKm <= 500;
    final isDaysUrgent = remainingDays <= 14;

    String statusLabel;
    Color statusBgColor;
    Color statusTextColor;

    if (remainingKm <= 0 || remainingDays <= 0) {
      statusLabel = 'Segera Servis';
      statusBgColor = AppColors.errorLight;
      statusTextColor = AppColors.error;
    } else if (isKmUrgent || isDaysUrgent) {
      statusLabel = 'Mendekati';
      statusBgColor = AppColors.warningLight;
      statusTextColor = AppColors.warning;
    } else {
      statusLabel = 'Aman';
      statusBgColor = AppColors.successLight;
      statusTextColor = AppColors.success;
    }

    return {
      'targetKm': targetKm,
      'targetDate': targetDate,
      'remainingKm': remainingKm,
      'remainingDays': remainingDays,
      'statusLabel': statusLabel,
      'statusBgColor': statusBgColor,
      'statusTextColor': statusTextColor,
      'limitingFactor': remainingKm / 2000 < remainingDays / 90 ? 'Kilometer' : 'Waktu',
    };
  }
}
