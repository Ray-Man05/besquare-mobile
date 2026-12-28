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
        titre: 'Programmation Mobile Flutter',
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

      expect(pdfBytes, isNotNull);
      expect(pdfBytes.isNotEmpty, isTrue);
      // Format PDF magic numbers: %PDF- (0x25 0x50 0x44 0x46 0x2D)
      expect(pdfBytes[0], 0x25); // '%'
      expect(pdfBytes[1], 0x50); // 'P'
      expect(pdfBytes[2], 0x44); // 'D'
      expect(pdfBytes[3], 0x46); // 'F'
    });
  });
}
