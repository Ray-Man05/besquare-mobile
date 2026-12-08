library;

// Pages de détail classe / enseignant et liens de navigation de l'admin.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:smart_absence/mock_data/demo_data.dart';
import 'package:smart_absence/mock_data/mock_app_state.dart';
import 'package:smart_absence/models/classe.dart';
import 'package:smart_absence/models/user.dart';
import 'package:smart_absence/screens/admin_dashboard.dart';
import 'package:smart_absence/screens/class_detail.dart';
import 'package:smart_absence/screens/student_detail.dart';
import 'package:smart_absence/screens/teacher_detail.dart';

Widget withRoutes(Widget child, {MockAppState? mockState}) {
  return ChangeNotifierProvider<MockAppState>(
    create: (_) => mockState ?? MockAppState(),
    child: MaterialApp(
      home: child,
      onGenerateRoute: (settings) => MaterialPageRoute(
        settings: settings,
        builder: (_) => switch (settings.name) {
          '/class-detail' => ClassDetail(classe: settings.arguments as Classe),
          '/teacher-detail' => TeacherDetail(prof: settings.arguments as User),
          '/student-detail' => StudentDetail(
            etudiant: settings.arguments as User?,
          ),
          _ => Text('route ${settings.name}'),
        },
      ),
    ),
  );
}

void main() {
  testWidgets('ClassDetail shows class, students and séances', (tester) async {
    await tester.pumpWidget(
      withRoutes(ClassDetail(classe: DemoData.classes.first)),
    );

    expect(find.text('L3 Informatique'), findsOneWidget);
    expect(find.text('L3-INFO'), findsOneWidget);
    expect(find.text('Salmane Elouzi'), findsOneWidget);
    // Pas d'admin connecté : pas d'édition de l'effectif.
    expect(find.text('Modifier l\'effectif'), findsNothing);

    await tester.scrollUntilVisible(find.text('Cours de Programmation'), 200);
    expect(find.text('Cours de Programmation'), findsOneWidget);
  });

  testWidgets('ClassDetail lets an admin open the roster sheet', (
    tester,
  ) async {
    final state = MockAppState()..login('admin@example.ma');
    await tester.pumpWidget(
      withRoutes(ClassDetail(classe: DemoData.classes.first), mockState: state),
    );

    await tester.tap(find.text('Modifier l\'effectif'));
    await tester.pumpAndSettle();
    expect(find.text('Effectif — L3 Informatique'), findsOneWidget);
  });

  testWidgets('TeacherDetail shows the prof and their séances', (tester) async {
    await tester.pumpWidget(
      withRoutes(TeacherDetail(prof: DemoData.profBourkoukou)),
    );

    expect(find.text('Prof. Omar Bourkoukou'), findsOneWidget);
    expect(find.text('L3 Mathématiques'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('TD Algèbre'), 200);
    expect(find.text('TD Algèbre'), findsOneWidget);
  });

  testWidgets('Admin users tab: tapping a prof opens TeacherDetail', (
    tester,
  ) async {
    await tester.pumpWidget(withRoutes(const AdminDashboard()));

    await tester.tap(find.text('Utilisateurs').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Prof. Omar Bourkoukou'));
    await tester.pumpAndSettle();

    expect(find.text('Détail Enseignant'), findsOneWidget);
  });

  testWidgets('Admin classes tab: tapping a class opens ClassDetail', (
    tester,
  ) async {
    await tester.pumpWidget(withRoutes(const AdminDashboard()));

    await tester.tap(find.text('Classes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('L3 Informatique (L3-INFO)'));
    await tester.pumpAndSettle();

    expect(find.text('Détail Classe'), findsOneWidget);
  });
}
