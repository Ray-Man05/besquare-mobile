import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_absence/screens/admin_dashboard.dart';
import 'package:smart_absence/state/app_state.dart';
import 'package:smart_absence/widgets/app_theme.dart';

class _FakeAuth extends Fake implements fb.FirebaseAuth {
  _FakeAuth(this.uid);

  final String uid;

  @override
  Stream<fb.User?> authStateChanges() =>
      Stream<fb.User?>.value(_FakeAuthUser(uid));

  @override
  Future<void> signOut() async {}
}

class _FakeAuthUser extends Fake implements fb.User {
  _FakeAuthUser(this.uid);

  @override
  final String uid;
}

/// Charge les polices de l'application pour mesurer les textes comme sur l'appareil
/// (sans cela, flutter_test utilise Ahem, dont les glyphes sont bien plus larges).
Future<void> _loadAppFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await load('Urbanist', const [
    'assets/fonts/Urbanist-Thin.ttf',
    'assets/fonts/Urbanist-Light.ttf',
    'assets/fonts/Urbanist-Regular.ttf',
    'assets/fonts/Urbanist-Medium.ttf',
  ]);
  await load('GeistMono', const [
    'assets/fonts/GeistMono-Regular.ttf',
    'assets/fonts/GeistMono-Medium.ttf',
  ]);
}

Future<void> _seed(FakeFirebaseFirestore db) async {
  await db.collection('users').doc('admin').set({
    'nom': 'Elouzi',
    'prenom': 'Salmane',
    'email': 'admin@example.ma',
    'role': 'admin',
    'groupe': null,
    'classeId': null,
    'matricule': null,
    'biometricConsent': false,
  });
  await db.collection('users').doc('prof').set({
    'nom': 'Bourkoukou',
    'prenom': 'Outmane',
    'email': 'prof@example.ma',
    'role': 'prof',
    'groupe': null,
    'classeId': null,
    'matricule': 'ENS-1042',
    'biometricConsent': false,
  });
  await db.collection('users').doc('stu').set({
    'nom': 'Hach',
    'prenom': 'Mohamed Aniss',
    'email': 'etudiant@example.ma',
    'role': 'etudiant',
    'groupe': 'L3 Informatique',
    'classeId': 'cl1',
    'matricule': '2023123456',
    'biometricConsent': true,
  });
  await db.collection('classes').doc('cl1').set({
    'nom': 'L3 Informatique',
    'code': 'L3-INFO',
    'profIds': ['prof'],
    'studentIds': ['stu'],
    'createdAt': DateTime.utc(2026, 9, 1),
  });
}

Future<AppState> _readyAdminState(
  WidgetTester tester,
  FakeFirebaseFirestore db,
) async {
  late AppState state;
  await tester.runAsync(() async {
    state = AppState(auth: _FakeAuth('admin'), firestore: db);
    for (var i = 0; i < 200 && !state.ready; i++) {
      await pumpEventQueue(times: 5);
    }
  });
  expect(state.ready, isTrue);
  return state;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadAppFonts();
  });

  testWidgets('admin overview grids fit a 320 dp screen at 1.3x text scale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 740);
    addTearDown(tester.view.reset);

    final db = FakeFirebaseFirestore();
    await _seed(db);
    final state = await _readyAdminState(tester, db);
    addTearDown(state.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: const AdminDashboard(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'KPI grid overflowed');

    // Fait défiler jusqu'à la grille d'actions rapides et la construit.
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
    expect(find.text('Créer une filière'), findsOneWidget);
    expect(
      tester.takeException(),
      isNull,
      reason: 'quick-action grid overflowed',
    );
  });
}
