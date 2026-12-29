import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/presence.dart';
import 'package:smart_absence/models/seance.dart';
import 'package:smart_absence/screens/complaint_dialog.dart';

void main() {
  Presence presence(String statut) => Presence(
    id: 's1_e1',
    etudiantId: 'e1',
    seanceId: 's1',
    statut: statut,
    methode: 'manuel',
    timestamp: DateTime(2026, 12, 7, 8, 30),
  );
  Seance seance(String statut) => Seance(
    id: 's1',
    titre: 'TD',
    classeId: 'cl1',
    profId: 'p1',
    debut: DateTime(2026, 12, 7, 8, 30),
    dureeMinutes: 90,
    statut: statut,
  );

  test('only an absence or a delay of a closed session can be contested', () {
    expect(isClaimable(presence('absent'), seance('fermee')), isTrue);
    expect(isClaimable(presence('retard'), seance('fermee')), isTrue);
    expect(isClaimable(presence('present'), seance('fermee')), isFalse);
    expect(isClaimable(presence('absent'), seance('ouverte')), isFalse);
    expect(isClaimable(presence('absent'), null), isFalse);
  });
}
