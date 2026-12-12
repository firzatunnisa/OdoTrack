import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:odotrack/firebase_options.dart';
import 'package:odotrack/modules/auth/landing_page.dart';
import 'package:odotrack/modules/main_screen.dart';
import 'package:odotrack/routes/app_routes.dart';
import 'package:odotrack/services/app_data_store.dart';
import 'package:odotrack/services/local_notification_service.dart';
import 'package:odotrack/services/notification_service.dart';
import 'package:odotrack/theme/app_colors.dart';
import 'package:odotrack/theme/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final NotificationService notificationService =
    NotificationService(navigatorKey);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppDataStore.instance.ensureInitialized();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await LocalNotificationService.instance.init();
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await notificationService.init();
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OdoTrack',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      theme: AppTheme.lightTheme,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 520) return child;
            return ColoredBox(
              color: AppColors.primaryLight,
              child: Center(
                child: Container(
                  width: 460,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        blurRadius: 32,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: child,
                ),
              ),
            );
          },
        );
      },
      onGenerateRoute: AppRoutes.onGenerateRoute,
      onUnknownRoute: AppRoutes.onUnknownRoute,
      home: AppDataStore.instance.isLoggedIn
          ? const MainScreen()
          : const LandingPage(),
    );
  }
}
