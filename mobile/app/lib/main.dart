import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
import 'package:responsive_framework/responsive_framework.dart';
import 'screens/settings_screen.dart';

void main() {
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
            primary: kNavy,
            secondary: kGold,
          ),
          scaffoldBackgroundColor: Colors.grey[900],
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
