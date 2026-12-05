// Widget tests for all screens and all roles — Week 1 Flutter maquettes.
// These tests verify that each screen builds, provider state works, and key interactions succeed.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_absence/main.dart';
import 'package:smart_absence/models/user.dart';
import 'package:smart_absence/models/seance.dart';
import 'package:smart_absence/models/presence.dart';
import 'package:smart_absence/models/reclamation.dart';
import 'package:smart_absence/mock_data/demo_data.dart';
import 'package:smart_absence/mock_data/mock_app_state.dart';
import 'package:smart_absence/screens/login_screen.dart';
import 'package:smart_absence/screens/session_details.dart';
import 'package:smart_absence/screens/session_history.dart';
import 'package:smart_absence/screens/student_detail.dart';
import 'package:smart_absence/screens/student_home.dart';
import 'package:smart_absence/screens/teacher_dashboard.dart';
import 'package:smart_absence/screens/admin_dashboard.dart';

/// Wrapper that provides full routing & MockAppState for standalone screen tests.
Widget withRoutes(Widget child, {MockAppState? mockState}) {
  return ChangeNotifierProvider<MockAppState>(
    create: (_) => mockState ?? MockAppState(),
    child: MaterialApp(
      home: child,
      routes: {
        '/login': (context) => const LoginScreen(),
        '/teacher-dashboard': (context) => const TeacherDashboard(),
        '/student-home': (context) => const StudentHome(),
        '/student-detail': (context) => const StudentDetail(),
        '/session-history': (context) => const SessionHistory(),
        '/session-details': (context) => const SessionDetails(),
        '/admin-dashboard': (context) => const AdminDashboard(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/session-details') {
          final seance = settings.arguments as Seance?;
          return MaterialPageRoute(
            builder: (context) =>
                SessionDetails(seance: seance ?? DemoData.seanceOuverte),
          );
        }
        if (settings.name == '/student-detail') {
          final student = settings.arguments as User?;
          return MaterialPageRoute(
            builder: (context) => StudentDetail(etudiant: student),
          );
        }
        return null;
      },
    ),
  );
}

void main() {
  group('LoginScreen — all roles', () {
    testWidgets('shows role selection buttons and quick fill chips', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const SmartAbsenceApp());

      expect(find.text('Connexion'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Enseignant'), findsOneWidget);
      expect(find.text('Étudiant'), findsOneWidget);
      expect(find.text('Démo Admin'), findsOneWidget);
      expect(find.text('Démo Prof'), findsOneWidget);
      expect(find.text('Démo Étudiant'), findsOneWidget);
    });

    testWidgets('quick fill Admin navigates to admin dashboard', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const SmartAbsenceApp());

      await tester.tap(find.text('Démo Admin'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Se connecter'));
      await tester.tap(find.text('Se connecter'), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Administration'), findsOneWidget);
      expect(find.text('Utilisateurs').first, findsOneWidget);
    });

    testWidgets('quick fill Prof navigates to teacher dashboard', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const SmartAbsenceApp());

      await tester.tap(find.text('Démo Prof'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Se connecter'));
      await tester.tap(find.text('Se connecter'), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Espace Enseignant'), findsOneWidget);
    });

    testWidgets('quick fill Étudiant navigates to student home', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const SmartAbsenceApp());

      await tester.tap(find.text('Démo Étudiant'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Se connecter'));
      await tester.tap(find.text('Se connecter'), warnIfMissed: false);
      await tester.pumpAndSettle(const Duration(seconds: 2));

      expect(find.text('Mon Espace Étudiant'), findsOneWidget);
      expect(find.text('Bonjour, Salmane'), findsOneWidget);
    });
  });

  group('TeacherDashboard', () {
    testWidgets('displays dashboard tabs and active session', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const TeacherDashboard()));

      expect(find.text('Espace Enseignant'), findsOneWidget);
      expect(find.text('SÉANCE EN COURS').first, findsOneWidget);
      expect(find.text('TD Algèbre').first, findsOneWidget);

      // Switch to Séances tab
      await tester.tap(find.text('Séances').last);
      await tester.pumpAndSettle();
      expect(find.text('Mes Séances'), findsOneWidget);

      // Switch to Étudiants tab
      await tester.tap(find.text('Étudiants').last);
      await tester.pumpAndSettle();
      expect(find.text('Salmane Elouzi'), findsOneWidget);

      // Switch to Réclamations tab
      await tester.tap(find.byIcon(Icons.rate_review_outlined).last);
      await tester.pumpAndSettle();
      expect(find.text('Réclamations').first, findsOneWidget);
    });
  });

  group('SessionDetails', () {
    testWidgets('displays session details with live KPIs and pointage tools', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const SessionDetails()));

      expect(find.text('TD Algèbre').first, findsOneWidget);
      expect(find.text('Scan Facial (IA)'), findsOneWidget);
      expect(find.text('Appel Vocal (STT)'), findsOneWidget);
      expect(find.text('Code QR'), findsOneWidget);
      expect(find.text('Salmane Elouzi').first, findsOneWidget);
    });

    testWidgets('opens facial scan sheet and validates candidate', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const SessionDetails()));

      await tester.tap(find.text('Scan Facial (IA)'));
      await tester.pumpAndSettle();

      expect(find.text('Scan Facial (IA) — Simulation'), findsOneWidget);
      expect(find.text('Salmane Elouzi'), findsAtLeast(1));

      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pumpAndSettle();
    });
  });

  group('StudentHome', () {
    testWidgets('displays student tabs, presences, reclamations and alertes', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const StudentHome()));

      expect(find.text('Mon Espace Étudiant'), findsOneWidget);
      expect(find.text('Bonjour, Salmane'), findsOneWidget);
      expect(find.text('Statistiques de présence'), findsOneWidget);

      // Switch to Réclamations tab
      await tester.tap(find.text('Réclamations').last);
      await tester.pumpAndSettle();
      expect(find.text('Mes Réclamations'), findsOneWidget);

      // Switch to Alertes & Profil tab
      await tester.tap(find.text('Alertes & Profil').last);
      await tester.pumpAndSettle();
      expect(find.text('Protection des Données (Loi 09-08)'), findsOneWidget);
    });
  });

  group('StudentDetail', () {
    testWidgets('displays student detail page', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const StudentDetail()));

      expect(find.text('Détail Étudiant'), findsOneWidget);
      expect(find.text('Salmane Elouzi'), findsOneWidget);
      expect(find.text('Statistiques de présence'), findsOneWidget);
    });
  });

  group('SessionHistory', () {
    testWidgets('displays history and filters', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const SessionHistory()));

      expect(find.text('Historique des Séances'), findsOneWidget);
      expect(find.text('TD Algèbre').first, findsOneWidget);

      await tester.tap(find.text('7 derniers jours'));
      await tester.pumpAndSettle();
    });
  });

  group('AdminDashboard', () {
    testWidgets('displays admin overview, users and classes', (WidgetTester tester) async {
      await tester.pumpWidget(withRoutes(const AdminDashboard()));

      expect(find.text('Administration'), findsOneWidget);
      expect(find.text('Tableau de bord Administrateur'), findsOneWidget);

      // Switch to Users tab
      await tester.tap(find.text('Utilisateurs').last);
      await tester.pumpAndSettle();
      expect(find.text('Utilisateurs').first, findsOneWidget);
      expect(find.text('Salmane Elouzi'), findsOneWidget);

      // Switch to Classes tab
      await tester.tap(find.text('Classes').last);
      await tester.pumpAndSettle();
      expect(find.text('Classes & Filières'), findsOneWidget);
      expect(find.text('L3 Informatique (L3-INFO)'), findsOneWidget);
    });
  });

  group('Models', () {
    test('User creation and serialization', () {
      final user = User(
        id: 'e1',
        nom: 'Elouzi',
        prenom: 'Salmane',
        email: 'salmane@example.ma',
        role: 'etudiant',
        groupe: 'L3 Informatique',
        matricule: '2026001',
        biometricConsent: true,
      );
      expect(user.nomComplet, 'Salmane Elouzi');
      expect(user.role, 'etudiant');
      expect(user.biometricConsent, true);

      final map = user.toMap();
      final restored = User.fromMap(map);
      expect(restored.id, user.id);
      expect(restored.nomComplet, user.nomComplet);
      expect(restored.matricule, '2026001');
    });

    test('Seance creation and serialization', () {
      final seance = Seance(
        id: 's1',
        titre: 'TD Algèbre',
        classeId: 'cl1',
        profId: 'u1',
        debut: DateTime(2026, 12, 7, 8, 0),
        dureeMinutes: 120,
        salle: 'Amphi B',
        ouverteJusquaArret: true,
      );
      expect(seance.estOuverte, true);
      expect(seance.salle, 'Amphi B');
      expect(seance.ouverteJusquaArret, true);

      final map = seance.toMap();
      final restored = Seance.fromMap(map);
      expect(restored.id, 's1');
      expect(restored.salle, 'Amphi B');
    });

    test('Presence statut color hex and libelles', () {
      final present = Presence(
        id: 'p1',
        etudiantId: 'e1',
        seanceId: 's1',
        statut: 'present',
        methode: 'face',
        timestamp: DateTime.now(),
      );
      expect(present.statutColorHex, '#2E7D32');
      expect(present.methodeLibelle, 'Face');

      final absent = Presence(
        id: 'p2',
        etudiantId: 'e2',
        seanceId: 's1',
        statut: 'absent',
        methode: 'manuel',
        timestamp: DateTime.now(),
      );
      expect(absent.statutColorHex, '#C62828');
    });

    test('Reclamation creation and copyWith', () {
      final rec = Reclamation(
        id: 'r1',
        etudiantId: 'e1',
        seanceId: 's1',
        text: 'Test reclamation',
        raison: 'Oubli du professeur',
        statut: 'pending',
        dateReclamation: DateTime.now(),
      );
      expect(rec.statut, 'pending');

      final accepted = rec.copyWith(statut: 'accepted', reviewReason: 'Validé');
      expect(accepted.statut, 'accepted');
      expect(accepted.reviewReason, 'Validé');
    });
  });

  group('DemoData & MockAppState', () {
    test('provides etudiants list', () {
      expect(DemoData.etudiants.length, 8);
      expect(DemoData.etudiants[0].nomComplet, 'Salmane Elouzi');
    });

    test('MockAppState reactive updates work', () {
      final state = MockAppState();
      final initialPending = state.pendingReclamationsCount;
      expect(initialPending, greaterThanOrEqualTo(1));

      final firstPending =
          state.reclamations.firstWhere((r) => r.statut == 'pending');
      state.acceptReclamation(firstPending.id, 'u1');

      expect(state.pendingReclamationsCount, initialPending - 1);
    });
  });
}
