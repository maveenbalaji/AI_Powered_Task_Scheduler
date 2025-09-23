import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/statistics_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/user_data_screen.dart';
import 'screens/task_history_screen.dart';
import 'services/notification_service.dart';
import 'services/database_service.dart';
import 'services/auth_service.dart';
import 'services/user_activity_service.dart';

FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Initialize timezone
    tz.initializeTimeZones();
    print('Timezone initialized');

    // Initialize database
    await DatabaseService.initialize();
    print('Database initialized');

    // Initialize user activity service
    await UserActivityService.initialize();
    print('User activity service initialized');

    // Initialize notifications
    await NotificationService.initialize();
    print('Notification service initialized');

    // Request permissions
    await Permission.notification.request();
    print('Permissions requested');
  } catch (e) {
    print('Initialization error: $e');
    // Continue even if some services fail to initialize
  }

  runApp(const TaskSchedulerApp());
}

class TaskSchedulerApp extends StatelessWidget {
  const TaskSchedulerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Task Scheduler',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.light(
          primary: Color(0xFF3B82F6), // Professional Blue
          primaryContainer: Color(0xFFEBF2FF), // Light Blue
          secondary: Color(0xFF6B7280), // Professional Gray
          secondaryContainer: Color(0xFFF3F4F6), // Light Gray
          tertiary: Color(0xFF10B981), // Success Green
          tertiaryContainer: Color(0xFFECFDF5), // Light Green
          surface: Color(0xFFFFFFFF), // Pure White
          surfaceVariant: Color(0xFFF9FAFB), // Off White
          onPrimary: Colors.black,
          onSecondary: Color(0xFF374151), // Dark Gray
          onSurface: Color(0xFF111827), // Almost Black
          outline: Color(0xFFE5E7EB), // Light Border
          shadow: Color(0x0A000000), // Very Subtle Shadow
        ),
        cardTheme: CardThemeData(
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.05),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF3B82F6),
          foregroundColor: Colors.black,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black,
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF3B82F6),
          foregroundColor: Colors.black,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF3B82F6),
            foregroundColor: Colors.black,
            elevation: 2,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF9FAFB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF3B82F6), width: 2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
          ),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w700,
          ),
          headlineSmall: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w600,
          ),
          titleMedium: TextStyle(
            color: Color(0xFF111827),
            fontWeight: FontWeight.w600,
          ),
          bodyMedium: TextStyle(color: Color(0xFF374151)),
          bodySmall: TextStyle(color: Color(0xFF6B7280)),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFFF8A65),
          secondary: Color(0xFF64DFDF),
          tertiary: Color(0xFF81C784),
          surface: Color(0xFF121212),
          onPrimary: Colors.black,
          onSecondary: Colors.black,
          onSurface: Colors.black,
        ),
      ),
      home: const AuthWrapper(),
      routes: {
        '/statistics': (context) => const StatisticsScreen(),
        '/settings': (context) => const SettingsScreen(),
        '/user_data': (context) => const UserDataScreen(),
        '/task-history': (context) => const TaskHistoryScreen(),
      },
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    // Small delay to ensure everything is initialized
    await Future.delayed(const Duration(milliseconds: 100));

    setState(() {
      _isLoggedIn = AuthService.isLoggedIn;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF3B82F6)),
        ),
      );
    }

    return _isLoggedIn ? const HomeScreen() : const LoginScreen();
  }
}
