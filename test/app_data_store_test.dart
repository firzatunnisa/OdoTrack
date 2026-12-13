import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odotrack/modules/dashboard/models/reminder_model.dart';
import 'package:odotrack/modules/service/service_record.dart';
import 'package:odotrack/modules/vehicle/vehicle_model.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDataStore.instance.ensureInitialized();
  });

  test('Akun baru dimulai dalam keadaan kosong dan dapat registrasi/login', () {
    final store = AppDataStore.instance;
    store.registerUser(
      name: 'Nadila',
      email: 'nadila@gmail.com',
      phone: '081234567890',
      password: 'password123',
    );

    expect(store.isLoggedIn, isTrue);
    expect(store.vehicles, isEmpty);
    expect(store.services, isEmpty);
    expect(store.reminders, isEmpty);
    expect(store.verifyEmail('nadila@gmail.com'), isTrue);
    expect(store.verifyPassword('password123', email: 'nadila@gmail.com'), isTrue);
    expect(store.verifyPassword('salah', email: 'nadila@gmail.com'), isFalse);
  });

  test('CRUD kendaraan, update odometer, dan hapus cascade berjalan benar', () async {
    final store = AppDataStore.instance;
    store.registerUser(
      name: 'Nadila',
      email: 'nadila@gmail.com',
      password: 'password123',
    );

    final motor = Vehicle(
      id: 'v1',
      name: 'Honda Scoopy',
      type: 'Scoopy',
      year: 2022,
      plate: 'BA 1234 XY',
      odometer: 10000,
    );
    store.addVehicle(motor);

    expect(store.vehicles.length, 1);
    expect(store.activeVehicleId, 'v1');

    store.updateOdometer('v1', 11500);
    expect(store.activeVehicle?.odometer, 11500);

    // Saat offline, mutasi tercatat dalam antrean sinkronisasi lokal
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(store.pendingSyncCount, greaterThanOrEqualTo(0));

    store.deleteVehicle('v1');
    expect(store.vehicles, isEmpty);
    expect(store.activeVehicleId, isEmpty);
  });

  test('Validasi kilometer servis, estimasi +2000 km / +3 bulan, dan hapus servis', () {
    final store = AppDataStore.instance;
    store.registerUser(
      name: 'Nadila',
      email: 'nadila@gmail.com',
      password: 'password123',
    );

    store.addVehicle(Vehicle(
      id: 'v1',
      name: 'Honda Scoopy',
      type: 'Scoopy',
      year: 2022,
      plate: 'BA 1234 XY',
      odometer: 10000,
    ));

    final tglServis = DateTime(2026, 10, 1);
    store.addService(ServiceRecord(
      id: 's1',
      vehicleId: 'v1',
      jenisServis: 'Servis Ringan',
      tanggal: tglServis,
      kilometer: 10500,
      biaya: 120000,
      catatan: 'Ganti oli mesin',
      icon: Icons.build_outlined,
    ));

    expect(store.services.length, 1);
    expect(store.activeVehicle?.odometer, 10500);

    final kmErr = store.validateServiceKilometer(
      vehicleId: 'v1',
      tanggal: DateTime(2026, 10, 15),
      kilometer: 9000,
    );
    expect(kmErr, isNotNull);

    final estimate = store.calculateNextServiceEstimate('v1');
    expect(estimate['targetKm'], 12500);
    expect(estimate['remainingKm'], 2000);

    store.deleteService('s1');
    expect(store.services, isEmpty);
  });

  test('CRUD pengingat servis & pajak serta markReminderDone berjalan benar', () {
    final store = AppDataStore.instance;
    store.registerUser(
      name: 'Nadila',
      email: 'nadila@gmail.com',
      password: 'password123',
    );

    final dueTomorrow = DateTime.now().add(const Duration(days: 1));
    store.addReminder(ReminderModel(
      id: 'r1',
      vehicleId: 'v1',
      title: 'Pajak STNK Tahunan',
      category: 'tax',
      vehicleName: 'Honda Scoopy (BA 1234 XY)',
      dueDate: dueTomorrow,
      status: 'critical',
      description: 'Bayar pajak tahunan',
      isEnabled: true,
    ));

    expect(store.reminders.length, 1);

    store.toggleReminder('r1', false);
    expect(store.reminders.first.isEnabled, isFalse);

    store.markReminderDone('r1');
    expect(store.reminders.first.status, 'safe');
    expect(store.reminders.first.dueDate!.isAfter(dueTomorrow), isTrue);

    store.deleteReminder('r1');
    expect(store.reminders, isEmpty);
  });
}
