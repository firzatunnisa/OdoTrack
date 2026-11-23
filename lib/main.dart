import 'package:flutter/material.dart';
import 'package:odotrack/modules/auth/landing_page.dart';
import 'package:odotrack/modules/main_screen.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDataStore.instance.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OdoTrack',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AppDataStore.instance.isLoggedIn
          ? const MainScreen()
          : const LandingPage(),
    );
  }
}
