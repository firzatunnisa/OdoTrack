import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../modules/dashboard/models/reminder_model.dart';
import '../modules/vehicle/vehicle_model.dart';

class LocalNotificationService {
  LocalNotificationService._internal();
  static final LocalNotificationService instance = LocalNotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (kIsWeb || _initialized) return;
    tz_data.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    } catch (_) {}

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();

    _initialized = true;
  }

  Future<void> _scheduleExactOrInexact({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  /// Tampilkan notifikasi cepat saat odometer mendekati target servis.
  Future<void> showKmAlert({
    required int id,
    required String title,
    required String body,
    bool soundEnabled = true,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    final target = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 1));
    await _scheduleExactOrInexact(
      id: id,
      title: title,
      body: body,
      scheduledDate: target,
      details: _details(soundEnabled: soundEnabled),
    );
  }

  /// Jadwalkan notifikasi pengingat beberapa detik dari sekarang.
  Future<void> scheduleDelayedTestNotification({
    int seconds = 5,
    bool soundEnabled = true,
    String title = 'Pengingat Servis & Pajak OdoTrack',
    String body = 'Jangan lupa cek jadwal servis berkala dan pajak kendaraanmu hari ini.',
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    final target = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    await _scheduleExactOrInexact(
      id: 9999,
      title: title,
      body: body,
      scheduledDate: target,
      details: _details(soundEnabled: soundEnabled),
    );
  }

  NotificationDetails _details({required bool soundEnabled}) {
    final channelId = soundEnabled ? 'odotrack_reminders_sound' : 'odotrack_reminders_silent';
    final channelName = soundEnabled ? 'Pengingat OdoTrack (Suara)' : 'Pengingat OdoTrack (Senyap)';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: 'Pengingat jadwal servis berkala dan jatuh tempo pajak STNK',
        importance: Importance.high,
        priority: Priority.high,
        playSound: soundEnabled,
        enableVibration: soundEnabled,
      ),
    );
  }

  Future<void> syncScheduledNotifications({
    required List<ReminderModel> reminders,
    List<Vehicle> vehicles = const [],
    required bool notifService,
    required bool notifTax,
    required bool notifH30,
    required bool notifH7,
    required bool notifH1,
    required bool soundEnabled,
  }) async {
    if (kIsWeb || !_initialized) return;
    try {
      await _plugin.cancelAll();
      final now = DateTime.now();
      int notifId = 100;

      // 1. Pengingat Pajak & Servis manual
      for (final r in reminders) {
        if (!r.isEnabled) continue;
        if (r.category == 'tax' && !notifTax) continue;
        if (r.category == 'service' && !notifService) continue;

        if (r.dueDate != null) {
          final offsets = <int, bool>{
            30: notifH30,
            7: notifH7,
            1: notifH1,
          };
          for (final entry in offsets.entries) {
            if (!entry.value) continue;
            final scheduleDate = DateTime(
              r.dueDate!.year,
              r.dueDate!.month,
              r.dueDate!.day,
              8,
              0,
            ).subtract(Duration(days: entry.key));

            if (scheduleDate.isAfter(now)) {
              await _scheduleExactOrInexact(
                id: notifId++,
                title: '${r.title} (H-${entry.key})',
                body: '${r.vehicleName}: jatuh tempo dalam ${entry.key} hari.',
                scheduledDate: tz.TZDateTime.from(scheduleDate, tz.local),
                details: _details(soundEnabled: soundEnabled),
              );
            }
          }
        }
      }

      // 2. Estimasi servis berkala otomatis (lastServiceDate + 90 hari)
      if (notifService) {
        for (final v in vehicles) {
          if (!v.isActive || v.lastServiceDate == null) continue;
          final targetDate = v.lastServiceDate!.add(const Duration(days: 90));
          final offsets = <int, bool>{
            30: notifH30,
            7: notifH7,
            1: notifH1,
          };
          for (final entry in offsets.entries) {
            if (!entry.value) continue;
            final scheduleDate = DateTime(
              targetDate.year,
              targetDate.month,
              targetDate.day,
              8,
              0,
            ).subtract(Duration(days: entry.key));

            if (scheduleDate.isAfter(now)) {
              await _scheduleExactOrInexact(
                id: notifId++,
                title: 'Estimasi Servis ${v.name} (H-${entry.key})',
                body: 'Jadwal servis berkala ${v.name} (${v.plate}) tersisa ${entry.key} hari.',
                scheduledDate: tz.TZDateTime.from(scheduleDate, tz.local),
                details: _details(soundEnabled: soundEnabled),
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[LocalNotificationService] sync error: $e');
    }
  }
}
