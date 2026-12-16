import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart';
import 'core/providers/app_config_provider.dart';
import 'core/theme/app_colors.dart';
import 'screens/welcome_screen.dart';
import 'services/alert_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Enable Immersive Sticky Mode:
  // Hides the 3-button phone navigation bar so it does not overlap with in-app buttons.
  // Swiping from the edge shows the system buttons temporarily without shifting the layout.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  // Route uncaught Flutter framework/widget exceptions to Discord #errors
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AlertService.reportFlutterError(details);
  };

  // Route uncaught asynchronous Dart engine exceptions to Discord #errors
  PlatformDispatcher.instance.onError = (error, stack) {
    AlertService.reportCrash(error, stack);
    return false;
  };

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppConfigProvider()),
      ],
      child: const PlanXApp(),
    ),
  );
}

class PlanXApp extends StatefulWidget {
  const PlanXApp({super.key});

  @override
  State<PlanXApp> createState() => _PlanXAppState();
}

class _PlanXAppState extends State<PlanXApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AppConfigProvider>();
    final isDark = config.isDarkMode;

    return MaterialApp(
      title: 'Kanavu illam',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.light(
          primary: AppColors.amber,
          surface: AppColors.card,
        ),
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: AppColors.deepInk),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.deepInk),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF1B212F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          contentTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF111317),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.amber,
          surface: Color(0xFF1D2128),
        ),
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(0xFFCDD6E0)),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFFCDD6E0)),
        ),
        snackBarTheme: const SnackBarThemeData(
          backgroundColor: Color(0xFF1E293B),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
          contentTextStyle: TextStyle(
            color: Colors.white,
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      builder: (context, child) => ResponsiveBreakpoints.builder(
        child: BouncingScrollWrapper.builder(context, child!),
        breakpoints: [
          const Breakpoint(start: 0, end: 450, name: MOBILE),
          const Breakpoint(start: 451, end: 800, name: TABLET),
          const Breakpoint(start: 801, end: 1920, name: DESKTOP),
          const Breakpoint(start: 1921, end: double.infinity, name: '4K'),
        ],
      ),
      home: const WelcomeScreen(),
    );
  }
}
