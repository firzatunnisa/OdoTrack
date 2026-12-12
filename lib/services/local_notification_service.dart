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
    _initialized = true;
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
              await _plugin.zonedSchedule(
                id: notifId++,
                title: '${r.title} (H-${entry.key})',
                body: '${r.vehicleName}: jatuh tempo dalam ${entry.key} hari.',
                scheduledDate: tz.TZDateTime.from(scheduleDate, tz.local),
                notificationDetails: _details(soundEnabled: soundEnabled),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
              await _plugin.zonedSchedule(
                id: notifId++,
                title: 'Estimasi Servis ${v.name} (H-${entry.key})',
                body: 'Jadwal servis berkala ${v.name} (${v.plate}) tersisa ${entry.key} hari.',
                scheduledDate: tz.TZDateTime.from(scheduleDate, tz.local),
                notificationDetails: _details(soundEnabled: soundEnabled),
                androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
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
