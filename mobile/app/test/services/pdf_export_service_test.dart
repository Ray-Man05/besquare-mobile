import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_absence/models/classe.dart';
import 'package:smart_absence/models/presence.dart';
import 'package:smart_absence/models/seance.dart';
import 'package:smart_absence/models/user.dart';
import 'package:smart_absence/services/pdf_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PdfExportService Tests', () {
    test('generateSessionReportPdf builds valid PDF document bytes', () async {
      final seance = Seance(
        id: 'seance_1',
        // Apostrophe courbe des claviers iPhone et « œ » : hors Latin-1.
        titre: 'L’art du cœur logiciel',
        classeId: 'classe_lst_1',
        profId: 'prof_1',
        debut: DateTime(2026, 12, 7, 8, 30),
        dureeMinutes: 120,
        salle: 'Amphi A',
        statut: 'fermee',
      );

      final classe = const Classe(
        id: 'classe_lst_1',
        nom: 'LST Informatique',
        code: 'LST-INFO-2026',
        profIds: ['prof_1'],
        studentIds: ['etud_1', 'etud_2'],
      );

      final prof = const User(
        id: 'prof_1',
        nom: 'Benali',
        prenom: 'Amine',
        email: 'a.benali@uca.ac.ma',
        role: 'prof',
      );

      final students = const [
        User(
          id: 'etud_1',
          nom: 'Elouzi',
          prenom: 'Salmane',
          email: 's.elouzi@edu.uca.ac.ma',
          role: 'etudiant',
          matricule: 'G134098123',
        ),
        User(
          id: 'etud_2',
          nom: 'Alami',
          prenom: 'Youssef',
          email: 'y.alami@edu.uca.ac.ma',
          role: 'etudiant',
          matricule: 'G134098124',
        ),
      ];

      final presences = {
        'etud_1': Presence(
          id: 'seance_1_etud_1',
          seanceId: 'seance_1',
          etudiantId: 'etud_1',
          statut: 'present',
          methode: 'face',
          timestamp: DateTime(2026, 12, 7, 8, 32),
        ),
        'etud_2': Presence(
          id: 'seance_1_etud_2',
          seanceId: 'seance_1',
          etudiantId: 'etud_2',
          statut: 'absent',
          methode: 'manuel',
          timestamp: DateTime(2026, 12, 7, 8, 30),
        ),
      };

      final pdfBytes = await PdfExportService.generateSessionReportPdf(
        seance: seance,
        classe: classe,
        prof: prof,
        students: students,
        presences: presences,
      );

      final content = latin1.decode(pdfBytes);
      expect(content, startsWith('%PDF-'));
      // Police de secours embarquée, sinon ces lettres sortent en cases barrées.
      expect(content, contains('/FontFile2'));
    });

    test('rows are sorted by family name and show only real markings', () {
      User student(String id, String nom, String prenom) => User(
        id: id,
        nom: nom,
        prenom: prenom,
        email: '$id@example.ma',
        role: 'etudiant',
      );
      Presence presence(String id, String statut, {required bool human}) =>
          Presence(
            id: 's1_$id',
            seanceId: 's1',
            etudiantId: id,
            statut: statut,
            methode: 'manuel',
            timestamp: DateTime(2026, 12, 7, 8, 32),
            checkedByHuman: human,
          );

      final rows = PdfExportService.attendanceRows(
        [
          student('a', 'Tazi', 'Amine'),
          student('b', 'Alami', 'Youssef'),
          student('c', 'Hach', 'Aniss'),
        ],
        {
          'a': presence('a', 'present', human: true),
          'b': presence('b', 'absent', human: false),
        },
      );

      expect(rows, [
        ['1', '-', 'Alami Youssef', 'Absent', '-', '-'],
        ['2', '-', 'Hach Aniss', 'Absent', '-', '-'],
        ['3', '-', 'Tazi Amine', 'Présent', 'Manuel', '08:32'],
      ]);
    });

    test('file name and duration', () {
      final open = Seance(
        id: 's1',
        titre: 'TD',
        classeId: 'c1',
        profId: 'p1',
        debut: DateTime(2026, 12, 7, 8, 30),
        dureeMinutes: 180,
        ouverteJusquaArret: true,
      );
      final closed = Seance(
        id: 's1',
        titre: 'TD',
        classeId: 'c1',
        profId: 'p1',
        debut: DateTime(2026, 12, 7, 8, 30),
        fin: DateTime(2026, 12, 7, 9, 40),
        dureeMinutes: 180,
        statut: 'fermee',
        ouverteJusquaArret: true,
      );

      expect(PdfExportService.duree(open), "Jusqu'à arrêt");
      expect(PdfExportService.duree(closed), '70 minutes');
      expect(
        PdfExportService.fileName(
          closed,
          const Classe(id: 'c1', nom: 'L3 Info S5/S6', code: 'L3'),
        ),
        'PV_Presence_L3_Info_S5_S6_20261207_0830.pdf',
      );
    });
  });
}
