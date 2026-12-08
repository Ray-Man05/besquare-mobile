import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'mock_data/mock_app_state.dart';
import 'models/seance.dart';
import 'models/user.dart';
import 'screens/admin_dashboard.dart';
import 'screens/login_screen.dart';
import 'screens/session_details.dart';
import 'screens/session_history.dart';
import 'screens/student_detail.dart';
import 'screens/student_home.dart';
import 'screens/teacher_dashboard.dart';
import 'widgets/app_theme.dart';
import 'screens/settings_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const SmartAbsenceApp());
}

class SmartAbsenceApp extends StatelessWidget {
  final MockAppState? mockState;

  const SmartAbsenceApp({super.key, this.mockState});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MockAppState>(
      create: (_) => mockState ?? MockAppState(),
      builder: (context, _) => MaterialApp(
        title: 'Gestion des Absences',
        debugShowCheckedModeBanner: false,
        theme: appTheme,
        darkTheme: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: kNavyDark,
            secondary: kGoldDark,
            surface: kSurfaceDark,
            onSurface: kInkDark,
          ),
          scaffoldBackgroundColor: kBackgroundDark,
          cardTheme: const CardThemeData(
            color: kSurfaceDark,
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              side: BorderSide(color: kLineDark),
            ),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: kBackgroundDark,
            foregroundColor: kInkDark,
            elevation: 0,
            centerTitle: true,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: kSurfaceDark,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: kLineDark),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: kLineDark),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: kGoldDark, width: 2),
            ),
            labelStyle: const TextStyle(color: kInkSoftDark),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: kNavyDark,
              foregroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            ),
          ),
          outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
              foregroundColor: kNavyDark,
              side: const BorderSide(color: kNavyDark),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            ),
          ),
        ),
        themeMode: Provider.of<MockAppState>(context).isDarkMode
            ? ThemeMode.dark
            : ThemeMode.light,
        initialRoute: '/login',
        routes: {
          '/login': (context) => const LoginScreen(),
          '/teacher-dashboard': (context) => const TeacherDashboard(),
          '/student-home': (context) => const StudentHome(),
          '/session-history': (context) => const SessionHistory(),
          '/admin-dashboard': (context) => const AdminDashboard(),
          '/settings': (context) => const SettingsScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/session-details') {
            final seance = settings.arguments as Seance?;
            return MaterialPageRoute(
              builder: (context) => SessionDetails(seance: seance),
              settings: settings,
            );
          }
          if (settings.name == '/student-detail') {
            final student = settings.arguments as User?;
            return MaterialPageRoute(
              builder: (context) => StudentDetail(etudiant: student),
              settings: settings,
            );
          }
          return null;
        },
      ),
    );
  }
}
