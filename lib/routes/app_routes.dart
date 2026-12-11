import 'package:flutter/material.dart';
import 'package:odotrack/modules/dashboard/reminder_page.dart';
import 'package:odotrack/modules/main_screen.dart';
import 'package:odotrack/modules/service/service_detail_page.dart';
import 'package:odotrack/modules/service/service_record.dart';
import 'package:odotrack/modules/vehicle/vehicle_detail_page.dart';
import 'package:odotrack/modules/vehicle/vehicle_model.dart';
import 'package:odotrack/services/app_data_store.dart';

/// Named route registry used for regular navigation and push-notification taps.
class AppRoutes {
  AppRoutes._();

  static const String home = '/home';
  static const String vehicleDetail = '/vehicle-detail';
  static const String serviceDetail = '/service-detail';
  static const String reminders = '/reminders';

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case home:
        return MaterialPageRoute<void>(
          builder: (_) => const MainScreen(),
          settings: settings,
        );

      case vehicleDetail:
        final args = settings.arguments;
        if (args is String) {
          final store = AppDataStore.instance;
          final Vehicle? vehicle = store.vehicles
              .cast<Vehicle?>()
              .firstWhere((v) => v?.id == args, orElse: () => null);
          if (vehicle != null) {
            return MaterialPageRoute<void>(
              builder: (_) => VehicleDetailPage(
                vehicle: vehicle.toMap(),
                existingPlates: store.vehicles.map((v) => v.plate).toList(),
              ),
              settings: settings,
            );
          }
          return MaterialPageRoute<void>(
            builder: (_) => _MissingItemScreen(
              title: 'Kendaraan Tidak Ditemukan',
              message: 'Kendaraan dengan id "$args" tidak ada pada data aplikasi.',
            ),
            settings: settings,
          );
        }
        return null;

      case serviceDetail:
        final args = settings.arguments;
        if (args is String) {
          final ServiceRecord? record = AppDataStore.instance.services
              .cast<ServiceRecord?>()
              .firstWhere((s) => s?.id == args, orElse: () => null);
          if (record != null) {
            return MaterialPageRoute<void>(
              builder: (_) => ServiceDetailPage(record: record),
              settings: settings,
            );
          }
          return MaterialPageRoute<void>(
            builder: (_) => _MissingItemScreen(
              title: 'Riwayat Servis Tidak Ditemukan',
              message: 'Data servis dengan id "$args" tidak ada pada data aplikasi.',
            ),
            settings: settings,
          );
        }
        return null;

      case reminders:
        return MaterialPageRoute<void>(
          builder: (_) => const ReminderPage(),
          settings: settings,
        );

      default:
        return null;
    }
  }

  static Route<dynamic> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      builder: (_) => _MissingItemScreen(
        title: 'Halaman Tidak Ditemukan',
        message: 'Route "${settings.name}" tidak terdaftar.',
      ),
      settings: settings,
    );
  }
}

class _MissingItemScreen extends StatelessWidget {
  const _MissingItemScreen({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.search_off, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
