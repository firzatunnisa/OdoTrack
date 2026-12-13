import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../modules/vehicle/vehicle_model.dart';
import '../modules/service/service_record.dart';
import '../modules/dashboard/models/reminder_model.dart';

class ApiService {
  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Menentukan URL backend:
  /// - Produksi / Vercel: --dart-define=API_BASE_URL=https://.../api
  /// - Web / Desktop lokal: http://localhost:3000/api
  /// - Android Emulator: http://10.0.2.2:3000/api
  static String get defaultBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (kIsWeb) return 'http://localhost:3000/api';
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:3000/api'
        : 'http://localhost:3000/api';
  }

  String baseUrl = defaultBaseUrl;
  String? authToken;
  String get serverOrigin => baseUrl.replaceFirst(RegExp(r'/api/?$'), '');
  final Duration timeoutDuration = const Duration(seconds: 4);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (authToken != null && authToken!.isNotEmpty) 'Authorization': 'Bearer $authToken',
      };

  /// Memeriksa apakah backend PostgreSQL aktif (otomatis deteksi USB ADB reverse, Wi-Fi LAN, atau Emulator)
  Future<bool> checkHealth() async {
    final candidateUrls = [
      baseUrl,
      'http://localhost:3000/api',
      'http://192.168.1.4:3000/api',
      'http://10.44.55.223:3000/api',
      'http://10.0.2.2:3000/api',
    ];

    for (final candidate in candidateUrls.toSet()) {
      try {
        final res = await http.get(Uri.parse('$candidate/health')).timeout(const Duration(seconds: 2));
        if (res.statusCode == 200) {
          baseUrl = candidate;
          return true;
        }
      } catch (_) {
        // Coba kandidat berikutnya
      }
    }
    return false;
  }

  // --- AUTH ---
  Future<AuthResult> register({
    String? userId,
    required String name,
    required String email,
    String phone = '',
    String password = '',
  }) {
    return _authRequest('register', {
      if (userId != null && userId.isNotEmpty) 'userId': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
    });
  }

  Future<AuthResult> login(String identifier, {String password = ''}) {
    return _authRequest('login', {
      'identifier': identifier,
      'password': password,
    });
  }

  /// Mengirim request autentikasi dan membedakan tiga kemungkinan hasil:
  /// berhasil, ditolak server (mis. password salah), atau server tidak terjangkau.
  Future<AuthResult> _authRequest(String endpoint, Map<String, dynamic> body) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/$endpoint'),
            headers: _headers,
            body: jsonEncode(body),
          )
          .timeout(timeoutDuration);
      final decoded = jsonDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        if (decoded['token'] != null) {
          authToken = decoded['token'].toString();
        }
        return AuthResult.success(Map<String, dynamic>.from(decoded['data'] as Map));
      }
      if (res.statusCode >= 400 && res.statusCode < 500) {
        return AuthResult.rejected(
          decoded['message']?.toString() ?? 'Permintaan ditolak oleh server.',
        );
      }
    } catch (e) {
      debugPrint('[ApiService] $endpoint error: $e');
    }
    return const AuthResult.offline();
  }

  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/auth/reset-password'),
            headers: _headers,
            body: jsonEncode({
              'email': email,
              'newPassword': newPassword,
            }),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] resetPassword error: $e');
      return false;
    }
  }

  // --- VEHICLES ---
  Future<List<Vehicle>?> fetchVehicles({String userId = 'u_default'}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/vehicles?userId=${Uri.encodeComponent(userId)}'), headers: _headers)
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body)['data'];
        return list.map((item) {
          return Vehicle(
            id: item['id'].toString(),
            name: item['name'] ?? '',
            type: item['type'] ?? '',
            year: int.tryParse(item['year']?.toString() ?? '2021') ?? 2021,
            plate: item['plate'] ?? '',
            odometer: int.tryParse(item['odometer']?.toString() ?? '0') ?? 0,
            isActive: item['is_active'] != false,
            customStatusMessage: item['status_message'],
            lastServiceDate: item['last_service_date'] != null
                ? DateTime.tryParse(item['last_service_date'])
                : null,
            imagePath: item['image_path'],
          );
        }).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] fetchVehicles error: $e');
    }
    return null;
  }

  Future<bool> saveVehicle(Vehicle v, {String userId = 'u_default'}) async {
    try {
      final body = jsonEncode({
        'id': v.id,
        'userId': userId,
        'name': v.name,
        'type': v.type,
        'year': v.year,
        'plate': v.plate,
        'odometer': v.odometer,
        'isActive': v.isActive,
        'statusMessage': v.statusMessage,
        'imagePath': v.imagePath,
      });

      // Try PUT first, fallback to POST
      var res = await http.put(Uri.parse('$baseUrl/vehicles/${v.id}'), headers: _headers, body: body).timeout(timeoutDuration);
      if (res.statusCode == 404) {
        res = await http.post(Uri.parse('$baseUrl/vehicles'), headers: _headers, body: body).timeout(timeoutDuration);
      }
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[ApiService] saveVehicle error: $e');
      return false;
    }
  }

  Future<bool> deleteVehicle(String id) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/vehicles/$id'), headers: _headers).timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] deleteVehicle error: $e');
      return false;
    }
  }

  // --- SERVICES ---
  Future<List<ServiceRecord>?> fetchServices({String? userId}) async {
    try {
      final uri = userId != null && userId.isNotEmpty
          ? Uri.parse('$baseUrl/services?userId=${Uri.encodeComponent(userId)}')
          : Uri.parse('$baseUrl/services');
      final res = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body)['data'];
        return list.map((item) {
          return ServiceRecord(
            id: item['id'].toString(),
            vehicleId: item['vehicle_id']?.toString() ?? '1',
            jenisServis: item['jenis_servis'] ?? '',
            tanggal: DateTime.tryParse(item['tanggal']?.toString() ?? '') ?? DateTime.now(),
            kilometer: int.tryParse(item['kilometer']?.toString() ?? '0') ?? 0,
            biaya: int.tryParse(item['biaya']?.toString() ?? '0') ?? 0,
            catatan: item['catatan'] ?? '',
            notaImagePath: item['nota_image_path'],
          );
        }).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] fetchServices error: $e');
    }
    return null;
  }

  Future<bool> saveService(ServiceRecord s) async {
    try {
      final body = jsonEncode({
        'id': s.id,
        'vehicleId': s.vehicleId,
        'jenisServis': s.jenisServis,
        'tanggal': s.tanggal.toIso8601String().split('T').first,
        'kilometer': s.kilometer,
        'biaya': s.biaya,
        'catatan': s.catatan,
        'notaImagePath': s.notaImagePath,
      });

      var res = await http.put(Uri.parse('$baseUrl/services/${s.id}'), headers: _headers, body: body).timeout(timeoutDuration);
      if (res.statusCode == 404) {
        res = await http.post(Uri.parse('$baseUrl/services'), headers: _headers, body: body).timeout(timeoutDuration);
      }
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[ApiService] saveService error: $e');
      return false;
    }
  }

  Future<bool> deleteService(String id) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/services/$id'), headers: _headers).timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] deleteService error: $e');
      return false;
    }
  }

  // --- REMINDERS ---
  Future<List<ReminderModel>?> fetchReminders({String? userId}) async {
    try {
      final uri = userId != null && userId.isNotEmpty
          ? Uri.parse('$baseUrl/reminders?userId=${Uri.encodeComponent(userId)}')
          : Uri.parse('$baseUrl/reminders');
      final res = await http.get(uri, headers: _headers).timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body)['data'];
        return list.map((item) {
          return ReminderModel(
            id: item['id'].toString(),
            vehicleId: item['vehicle_id']?.toString() ?? '1',
            title: item['title'] ?? '',
            category: item['category'] ?? 'service',
            vehicleName: 'Sepeda Motor',
            targetKm: item['target_km'] != null ? int.tryParse(item['target_km'].toString()) : null,
            currentKm: item['current_km'] != null ? int.tryParse(item['current_km'].toString()) : null,
            dueDate: item['due_date'] != null ? DateTime.tryParse(item['due_date'].toString()) : null,
            status: item['status'] ?? 'safe',
            description: item['description'] ?? '',
            isEnabled: item['is_enabled'] != false,
          );
        }).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] fetchReminders error: $e');
    }
    return null;
  }

  Future<bool> saveReminder(ReminderModel r) async {
    try {
      final body = jsonEncode({
        'id': r.id,
        'vehicleId': r.vehicleId,
        'title': r.title,
        'category': r.category,
        'targetKm': r.targetKm,
        'currentKm': r.currentKm,
        'dueDate': r.dueDate?.toIso8601String().split('T').first,
        'status': r.status,
        'description': r.description,
        'isEnabled': r.isEnabled,
      });

      var res = await http.post(Uri.parse('$baseUrl/reminders'), headers: _headers, body: body).timeout(timeoutDuration);
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (e) {
      debugPrint('[ApiService] saveReminder error: $e');
      return false;
    }
  }

  Future<bool> toggleReminder(String id, bool isEnabled) async {
    try {
      final res = await http
          .patch(
            Uri.parse('$baseUrl/reminders/$id/toggle'),
            headers: _headers,
            body: jsonEncode({'isEnabled': isEnabled}),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] toggleReminder error: $e');
      return false;
    }
  }

  Future<bool> deleteReminder(String id) async {
    try {
      final res = await http.delete(Uri.parse('$baseUrl/reminders/$id'), headers: _headers).timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] deleteReminder error: $e');
      return false;
    }
  }

  // --- PROFILE & SETTINGS ---
  Future<Map<String, dynamic>?> fetchProfile({String userId = 'u_default'}) async {
    try {
      final res = await http
          .get(Uri.parse('$baseUrl/profile?userId=${Uri.encodeComponent(userId)}'), headers: _headers)
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        if (decoded['token'] != null) {
          authToken = decoded['token'].toString();
        }
        return decoded['data'];
      }
    } catch (e) {
      debugPrint('[ApiService] fetchProfile error: $e');
    }
    return null;
  }

  Future<bool> updateProfile(String name, String role, {String userId = 'u_default'}) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/profile'),
            headers: _headers,
            body: jsonEncode({'userId': userId, 'name': name, 'role': role}),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateProfile error: $e');
      return false;
    }
  }

  Future<bool> updateProfilePhoto(String? photo, {String userId = 'u_default'}) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/profile/photo'),
            headers: _headers,
            body: jsonEncode({'userId': userId, 'photo': photo}),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateProfilePhoto error: $e');
      return false;
    }
  }

  Future<bool> updateSettings({
    String userId = 'u_default',
    required bool service,
    required bool tax,
    required bool h7,
    required bool h30,
    required bool h1,
    required bool sound,
  }) async {
    try {
      final res = await http
          .put(
            Uri.parse('$baseUrl/profile/settings'),
            headers: _headers,
            body: jsonEncode({
              'userId': userId,
              'notifService': service,
              'notifTax': tax,
              'notifH7': h7,
              'notifH30': h30,
              'notifH1': h1,
              'soundEnabled': sound,
            }),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateSettings error: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>?> fetchLocations({
    required double lat,
    required double lng,
    String category = 'all',
  }) async {
    try {
      final res = await http
          .get(
            Uri.parse('$baseUrl/locations?lat=$lat&lng=$lng&category=${Uri.encodeComponent(category)}'),
            headers: _headers,
          )
          .timeout(timeoutDuration);
      if (res.statusCode == 200) {
        final List list = jsonDecode(res.body)['data'];
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] fetchLocations error: $e');
    }
    return null;
  }

  Future<bool> registerDeviceToken({
    required String userId,
    required String fcmToken,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/notifications/register-device'),
            headers: _headers,
            body: jsonEncode({'userId': userId, 'fcmToken': fcmToken}),
          )
          .timeout(timeoutDuration);
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] registerDeviceToken error: $e');
      return false;
    }
  }
}

/// Hasil request login/register ke backend.
class AuthResult {
  final Map<String, dynamic>? user;
  final String? errorMessage;
  final bool isOffline;

  const AuthResult.success(Map<String, dynamic> this.user)
      : errorMessage = null,
        isOffline = false;

  const AuthResult.rejected(String this.errorMessage)
      : user = null,
        isOffline = false;

  const AuthResult.offline()
      : user = null,
        errorMessage = null,
        isOffline = true;

  bool get isSuccess => user != null;
}
