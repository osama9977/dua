import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_native_timezone/flutter_native_timezone.dart';
import 'services/notification_service.dart';
import 'services/app_settings.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // This MUST be done before any other notification or timezone-dependent code runs.
  try {
    tz.initializeTimeZones();
    final String timeZoneName = await FlutterNativeTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));
  } catch (e) {
    debugPrint('Failed to initialize timezone: $e');
    // Fallback to UTC to keep app functional even if local timezone fails
    try {
      tz.setLocalLocation(tz.getLocation('UTC'));
      debugPrint('Timezone fallback applied: UTC');
    } catch (ee) {
      debugPrint('Failed to set UTC fallback: $ee');
    }
  }
  // ------------------------------

  // Initialize app settings
  await AppSettings.instance.initialize();

  // Initialize notifications service (permissions requested on Android as needed)
  await NotificationService.instance.initialize();

  // Schedule the weekly Surah Al-Kahf reminder
  await NotificationService.instance.scheduleSurahAlKahfReminder();
  // إنشاء مفتاح للتنقل لعرض النوافذ المنبثقة
  final navigatorKey = GlobalKey<NavigatorState>();

  // Run the app
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ValueNotifier<int>>(
          create: (_) => ValueNotifier<int>(0),
        ),
        Provider<GlobalKey<NavigatorState>>.value(value: navigatorKey),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'بين دعائي',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        locale: const Locale('ar', ''),
        theme: AppTheme.lightTheme().copyWith(
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: <TargetPlatform, PageTransitionsBuilder>{
              TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
              TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
              TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
            },
          ),
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],

        supportedLocales: const [
          Locale(
            'ar',
            '',
          ), // Arabic(available, but not selected since locale is fixed to Arabic)
        ],
        // Ensure RTL directionality explicitly (no behavior change for Arabic)
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: HomeScreen(),
      ),
    ),
  );
}
