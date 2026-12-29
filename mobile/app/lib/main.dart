import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/classe.dart';
import 'models/seance.dart';
import 'models/user.dart';
import 'screens/admin_dashboard.dart';
import 'screens/class_detail.dart';
import 'screens/login_screen.dart';
import 'screens/session_details.dart';
import 'screens/session_history.dart';
import 'screens/settings_screen.dart';
import 'screens/student_detail.dart';
import 'screens/student_home.dart';
import 'screens/teacher_dashboard.dart';
import 'screens/teacher_detail.dart';
import 'state/app_state.dart';
import 'widgets/app_theme.dart';
import 'widgets/ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const SmartAbsenceApp());
}

class SmartAbsenceApp extends StatelessWidget {
  const SmartAbsenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(),
      builder: (context, _) {
        final state = context.watch<AppState>();
        return MaterialApp(
          // Une pile de pages par session : rien ne reste ouvert après la déconnexion.
          key: ValueKey(state.currentUser?.id),
          title: 'BeSquare',
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(Brightness.light),
          darkTheme: buildAppTheme(Brightness.dark),
          themeMode: state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          // Respecte la taille de texte système, plafonnée pour ne pas casser les mises en page.
          builder: (context, child) => MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: child!),
                if (state.syncError != null)
                  Material(
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.all(12),
                      child: InfoBanner(
                        color: cWarning(context),
                        background: cWarningSoft(context),
                        text: 'Données non actualisées. ${state.syncError}',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          home: const _AuthGate(),
          routes: {
            '/session-history': (context) => const SessionHistory(),
            '/settings': (context) => const SettingsScreen(),
          },
          onGenerateRoute: (settings) {
            final page = switch (settings.name) {
              '/session-details' => SessionDetails(
                seance: settings.arguments as Seance,
              ),
              '/student-detail' => StudentDetail(
                etudiant: settings.arguments as User,
              ),
              '/class-detail' => ClassDetail(
                classe: settings.arguments as Classe,
              ),
              '/teacher-detail' => TeacherDetail(
                prof: settings.arguments as User,
              ),
              _ => null,
            };
            if (page == null) return null;
            return MaterialPageRoute(builder: (_) => page, settings: settings);
          },
        );
      },
    );
  }
}

/// Premier écran : chargement, connexion, puis l'espace du rôle connecté.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (!state.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return switch (state.currentUser?.role) {
      null => const LoginScreen(),
      'admin' => const AdminDashboard(),
      'prof' => const TeacherDashboard(),
      _ => const StudentHome(),
    };
  }
}
