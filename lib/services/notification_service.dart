import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../routes/app_routes.dart';
import 'api_service.dart';
import 'app_data_store.dart';

/// Handler untuk pesan yang tiba saat aplikasi berada di background
/// atau sudah ditutup (terminated).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Pesan background diterima: ${message.messageId}');
  debugPrint('Data: ${message.data}');
}

/// Mengatur izin notifikasi, registrasi perangkat (FID), dan penanganan FCM.
class NotificationService {
  NotificationService(this.navigatorKey);

  final GlobalKey<NavigatorState> navigatorKey;
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  /// Firebase Installation ID perangkat ini, dipakai untuk kirim uji dari Firebase Console.
  final ValueNotifier<String?> installationId = ValueNotifier<String?>(null);

  /// Status izin notifikasi yang diberikan pengguna.
  final ValueNotifier<AuthorizationStatus?> authorizationStatus =
      ValueNotifier<AuthorizationStatus?>(null);

  StreamSubscription<String>? _registrationSubscription;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedAppSubscription;

  Future<void> init() async {
    await _requestPermission();
    _listenRegistration();
    await _messaging.register();
    _listenMessages();
    await _handleInitialMessage();
  }

  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission();
    authorizationStatus.value = settings.authorizationStatus;
    debugPrint('Status izin: ${settings.authorizationStatus}');
  }

  /// Berlangganan stream onRegistered SEBELUM memanggil register(),
  /// agar Firebase Installation ID yang dikirim tidak terlewat.
  void _listenRegistration() {
    _registrationSubscription = _messaging.onRegistered.listen(
      (String id) {
        installationId.value = id;
        debugPrint('Firebase Installation ID: $id');
        final uid = AppDataStore.instance.userId;
        if (uid.isNotEmpty) {
          ApiService.instance.registerDeviceToken(userId: uid, fcmToken: id);
        }
      },
      onError: (Object error) {
        debugPrint('Gagal registrasi ke FCM: $error');
      },
    );
  }

  void _listenMessages() {
    _foregroundSubscription = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Pesan foreground: ${message.messageId}');
      debugPrint('Data pesan: ${message.data}');
      _showInAppBanner(message);
    });

    _openedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
  }

  Future<void> _handleInitialMessage() async {
    final RemoteMessage? initialMessage = await _messaging.getInitialMessage();
    if (initialMessage == null) return;

    if (navigatorKey.currentState != null) {
      _handleMessageTap(initialMessage);
      return;
    }

    // Pastikan Navigator sudah terpasang setelah runApp() ketika dibuka dari terminated state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleMessageTap(initialMessage);
    });
  }

  void _showInAppBanner(RemoteMessage message) {
    final overlayContext = navigatorKey.currentState?.overlay?.context;
    if (overlayContext == null) return;

    final title = message.notification?.title ?? 'Notifikasi baru';
    final body = message.notification?.body;
    final hasNavData = _canNavigate(message.data);

    ScaffoldMessenger.of(overlayContext).showSnackBar(
      SnackBar(
        content: Text(body != null && body.isNotEmpty ? '$title — $body' : title),
        duration: const Duration(seconds: 6),
        action: !hasNavData
            ? null
            : SnackBarAction(
                label: 'Lihat',
                onPressed: () => _handleMessageTap(message),
              ),
      ),
    );
  }

  bool _canNavigate(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    final vehicleId = data['vehicleId'] ?? data['itemId'];
    final serviceId = data['serviceId'];
    if ((type == 'vehicle_detail' || type == 'service_reminder' || type == 'detail') &&
        vehicleId != null) {
      return true;
    }
    if (type == 'service_detail' && serviceId != null) {
      return true;
    }
    if (type == 'reminder') {
      return true;
    }
    return false;
  }

  void _handleMessageTap(RemoteMessage message) {
    final String? type = message.data['type']?.toString();
    final String? vehicleId =
        (message.data['vehicleId'] ?? message.data['itemId'])?.toString();
    final String? serviceId = message.data['serviceId']?.toString();

    if ((type == 'vehicle_detail' || type == 'service_reminder' || type == 'detail') &&
        vehicleId != null &&
        vehicleId.isNotEmpty) {
      navigatorKey.currentState?.pushNamed(
        AppRoutes.vehicleDetail,
        arguments: vehicleId,
      );
      return;
    }

    if (type == 'service_detail' && serviceId != null && serviceId.isNotEmpty) {
      navigatorKey.currentState?.pushNamed(
        AppRoutes.serviceDetail,
        arguments: serviceId,
      );
      return;
    }

    if (type == 'reminder') {
      navigatorKey.currentState?.pushNamed(AppRoutes.reminders);
      return;
    }

    debugPrint('Notifikasi tanpa data navigasi: ${message.data}');
  }

  void dispose() {
    _registrationSubscription?.cancel();
    _foregroundSubscription?.cancel();
    _openedAppSubscription?.cancel();
    installationId.dispose();
    authorizationStatus.dispose();
  }
}
