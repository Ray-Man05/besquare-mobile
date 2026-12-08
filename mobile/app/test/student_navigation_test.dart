library;

// Navigation et vue étudiant en lecture seule de la fiche séance.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_absence/mock_data/demo_data.dart';
import 'package:smart_absence/mock_data/mock_app_state.dart';
import 'package:smart_absence/models/seance.dart';
import 'package:smart_absence/models/user.dart';
import 'package:smart_absence/screens/session_details.dart';
import 'package:smart_absence/screens/student_detail.dart';
import 'package:smart_absence/screens/student_home.dart';

/// Routes nommées de l'app ; '/class-detail' est un simple placeholder ici.
Widget withRoutes(Widget child, MockAppState state) {
  return ChangeNotifierProvider<MockAppState>.value(
    value: state,
    child: MaterialApp(
      home: child,
      onGenerateRoute: (settings) {
        final Widget page = switch (settings.name) {
          '/session-details' => SessionDetails(
            seance: settings.arguments as Seance?,
          ),
          '/student-detail' => StudentDetail(
            etudiant: settings.arguments as User?,
          ),
          '/class-detail' => Scaffold(
            appBar: AppBar(),
            body: const Text('Placeholder classe'),
          ),
          _ => const Scaffold(body: Text('Route inconnue')),
        };
        return MaterialPageRoute(builder: (_) => page, settings: settings);
      },
    ),
  );
}

MockAppState loggedInStudent() => MockAppState()..login('salmane@example.ma');

void tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
}

void main() {
  testWidgets('student sees a read-only séance view', (tester) async {
    tallView(tester);
    await tester.pumpWidget(
      withRoutes(
        SessionDetails(seance: DemoData.seanceOuverte),
        loggedInStudent(),
      ),
    );

    expect(find.text('Ma présence'), findsOneWidget);
    expect(find.text('Prof. Omar Bourkoukou'), findsOneWidget);
    expect(find.text('Score de confiance'), findsOneWidget);
    expect(find.text('Scan Facial (IA)'), findsNothing);
    expect(find.text('Fermer la séance & notifier les absents'), findsNothing);
    // Aucun autre étudiant de la classe n'est listé.
    expect(find.text('Mohamed Aniss Hach'), findsNothing);
    // Présent : rien à contester.
    expect(find.text('Déposer une réclamation'), findsNothing);
  });

  testWidgets('logged out keeps the teacher tools', (tester) async {
    await tester.pumpWidget(
      withRoutes(
        SessionDetails(seance: DemoData.seanceOuverte),
        MockAppState(),
      ),
    );

    expect(find.text('Scan Facial (IA)'), findsOneWidget);
    expect(find.text('Ma présence'), findsNothing);
  });

  testWidgets('student contests an absence from the séance view', (
    tester,
  ) async {
    tallView(tester);
    final state = loggedInStudent();
    await tester.pumpWidget(
      withRoutes(SessionDetails(seance: DemoData.seanceHist1), state),
    );

    await tester.tap(find.text('Déposer une réclamation'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Envoyer'));
    await tester.pumpAndSettle();

    expect(find.text('Réclamation transmise à l\'enseignant.'), findsOneWidget);
    expect(find.text('En attente'), findsOneWidget);
    expect(find.text('Déposer une réclamation'), findsNothing);
    expect(
      state.reclamationsForStudent('e1').where((r) => r.seanceId == 's3'),
      hasLength(1),
    );
  });

  testWidgets('tapping a présence row in StudentHome opens the séance', (
    tester,
  ) async {
    tallView(tester);
    await tester.pumpWidget(withRoutes(const StudentHome(), loggedInStudent()));

    await tester.tap(find.text('TD Algèbre'));
    await tester.pumpAndSettle();

    expect(find.text('Détails de la séance'), findsOneWidget);
    expect(find.text('Ma présence'), findsOneWidget);
  });

  testWidgets('tapping an absence alert marks it read and opens the séance', (
    tester,
  ) async {
    tallView(tester);
    final state = loggedInStudent();
    await tester.pumpWidget(withRoutes(const StudentHome(), state));

    await tester.tap(find.text('Alertes & Profil').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Absence enregistrée — TD Statistiques'),
    );
    await tester.tap(find.text('Absence enregistrée — TD Statistiques'));
    await tester.pumpAndSettle();

    expect(state.unreadNotificationsCount('e1'), 0);
    expect(find.text('TD Statistiques'), findsOneWidget);
    expect(find.text('Déposer une réclamation'), findsOneWidget);
  });

  testWidgets('teacher row opens the student detail', (tester) async {
    await tester.pumpWidget(
      withRoutes(
        SessionDetails(seance: DemoData.seanceOuverte),
        MockAppState(),
      ),
    );

    await tester.tap(find.text('Salmane Elouzi'));
    await tester.pumpAndSettle();

    expect(find.text('Détail Étudiant'), findsOneWidget);
  });

  testWidgets('student detail links to its class and séances', (tester) async {
    tallView(tester);
    await tester.pumpWidget(
      withRoutes(StudentDetail(etudiant: DemoData.etudiant1), MockAppState()),
    );

    await tester.tap(find.text('L3 Informatique'));
    await tester.pumpAndSettle();
    expect(find.text('Placeholder classe'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('TD Statistiques'));
    await tester.tap(find.text('TD Statistiques'));
    await tester.pumpAndSettle();
    expect(find.text('Détails de la séance'), findsOneWidget);
  });
}
