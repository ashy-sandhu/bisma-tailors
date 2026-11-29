import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/api/auth_service.dart';
import 'core/notifications/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'providers/customer_provider.dart';
import 'providers/order_provider.dart';
import 'providers/settings_provider.dart';
import 'views/auth/login_screen.dart';
import 'views/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Protect system navigation and status bars across swipe and 3-button devices
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Protect against unhandled widget and asynchronous errors during startup
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('Flutter Error caught: ${details.exceptionAsString()}');
  };

  // 1. Initialize offline local notifications safely
  try {
    await NotificationService.instance.init();
  } catch (e, stack) {
    debugPrint('NotificationService init warning (safe fallback): $e\n$stack');
  }

  // 2. Initialize secure auth service and persistent device identity safely
  try {
    await AuthService.instance.initialize();
  } catch (e, stack) {
    debugPrint('AuthService init warning (safe fallback): $e\n$stack');
  }

  runApp(const BismaTailorsApp());
}

class BismaTailorsApp extends StatelessWidget {
  const BismaTailorsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: AuthService.instance),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => CustomerProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
      ],
      child: Consumer<AuthService>(
        builder: (context, auth, _) {
          return MaterialApp(
            title: 'Bisma Tailors',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            builder: (context, child) {
              // Zero-break layout protection: clamp text scaler to prevent breaking UI
              final mediaQuery = MediaQuery.of(context);
              final clampedTextScaler = mediaQuery.textScaler.clamp(
                minScaleFactor: 0.85,
                maxScaleFactor: 1.25,
              );

              return MediaQuery(
                data: mediaQuery.copyWith(textScaler: clampedTextScaler),
                child: child ?? const SizedBox(),
              );
            },
            home: auth.isAuthenticated
                ? const MainNavigationScreen()
                : const LoginScreen(),
          );
        },
      ),
    );
  }
}
