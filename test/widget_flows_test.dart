import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:odotrack/modules/auth/login_page.dart';
import 'package:odotrack/modules/dashboard/dashboard_page.dart';
import 'package:odotrack/modules/dashboard/models/reminder_model.dart';
import 'package:odotrack/modules/dashboard/reminder_page.dart';
import 'package:odotrack/modules/vehicle/vehicle_model.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppDataStore.instance.ensureInitialized();
    AppDataStore.instance.registerUser(
      name: 'Nadila',
      email: 'nadila@gmail.com',
      password: 'password123',
    );
  });

  testWidgets('Dashboard menampilkan empty state saat 0 kendaraan dan tampil motor saat sudah ditambah', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DashboardPage(isEmbedded: true)));

    expect(find.text('Belum Ada Kendaraan'), findsOneWidget);
    expect(find.text('Tambah Motor'), findsOneWidget);

    AppDataStore.instance.addVehicle(Vehicle(
      id: 'v1',
      name: 'Honda Scoopy',
      type: 'Scoopy',
      year: 2022,
      plate: 'BA 1234 XY',
      odometer: 12345,
    ));
    await tester.pump();

    expect(find.text('Honda Scoopy'), findsOneWidget);
    expect(find.text('BA 1234 XY'), findsOneWidget);
    expect(find.text('12.345 km'), findsOneWidget);
  });

  testWidgets('ReminderPage menampilkan tab kategori dan daftar pengingat', (tester) async {
    AppDataStore.instance.addReminder(ReminderModel(
      id: 'r1',
      vehicleId: 'v1',
      title: 'Ganti Oli Mesin',
      category: 'service',
      vehicleName: 'Honda Scoopy (BA 1234 XY)',
      targetKm: 14000,
      currentKm: 12000,
      status: 'safe',
      description: 'Servis berkala rutin',
      isEnabled: true,
    ));

    await tester.pumpWidget(const MaterialApp(home: ReminderPage(isEmbedded: true)));

    expect(find.text('Semua'), findsOneWidget);
    expect(find.text('Servis Berkala'), findsOneWidget);
    expect(find.text('Pajak & STNK'), findsOneWidget);
    expect(find.text('Ganti Oli Mesin'), findsOneWidget);
  });

  testWidgets('LoginPage memvalidasi form kosong dan menampilkan tombol Google Sign-In', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Lanjutkan dengan Google'), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pump();

    expect(find.text('Alamat email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });
}
