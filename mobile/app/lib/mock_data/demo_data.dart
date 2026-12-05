/// Données de démonstration pour la semaine 1 (pas de réseau, pas de Firebase).
import '../models/app_notification.dart';
import '../models/classe.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';

class DemoData {
  // Administrateur
  static final User admin1 = User(
    id: 'a1',
    nom: 'Scolarité',
    prenom: 'Admin',
    email: 'admin@example.ma',
    role: 'admin',
    matricule: 'ADM-001',
  );

  // Enseignants
  static final User profBourkoukou = User(
    id: 'u1',
    nom: 'Bourkoukou',
    prenom: 'Prof. Omar',
    email: 'prof@example.ma',
    role: 'prof',
    matricule: 'ENS-101',
  );

  static final User profBenbrahim = User(
    id: 'u2',
    nom: 'Benbrahim',
    prenom: 'Prof. Nadia',
    email: 'benbrahim@example.ma',
    role: 'prof',
    matricule: 'ENS-102',
  );

  // Étudiants L3 Informatique
  static final User etudiant1 = User(
    id: 'e1',
    nom: 'Elouzi',
    prenom: 'Salmane',
    email: 'salmane@example.ma',
    role: 'etudiant',
    groupe: 'L3 Informatique',
    matricule: '2026001',
    biometricConsent: true,
  );

  static final User etudiant2 = User(
    id: 'e2',
    nom: 'Hach',
    prenom: 'Mohamed Aniss',
    email: 'aniss@example.ma',
    role: 'etudiant',
    groupe: 'L3 Informatique',
    matricule: '2026002',
    biometricConsent: true,
  );

  static final User etudiant3 = User(
    id: 'e3',
    nom: 'Idrissi Labkhati',
    prenom: 'Walid',
    email: 'walid@example.ma',
    role: 'etudiant',
    groupe: 'L3 Informatique',
    matricule: '2026003',
    biometricConsent: false,
  );

  static final User etudiant4 = User(
    id: 'e4',
    nom: 'Jaouhari',
    prenom: 'Rayane',
    email: 'rayane@example.ma',
    role: 'etudiant',
    groupe: 'L3 Informatique',
    matricule: '2026004',
    biometricConsent: true,
  );

  static final User etudiant5 = User(
    id: 'e5',
    nom: 'Luwi',
    prenom: 'Mafuleti',
    email: 'mafuleti@example.ma',
    role: 'etudiant',
    groupe: 'L3 Informatique',
    matricule: '2026005',
    biometricConsent: true,
  );

  // Étudiants L3 Mathématiques
  static final User etudiant6 = User(
    id: 'e6',
    nom: 'Tazi',
    prenom: 'Fatima Zahra',
    email: 'fatima@example.ma',
    role: 'etudiant',
    groupe: 'L3 Mathématiques',
    matricule: '2026006',
    biometricConsent: true,
  );

  static final User etudiant7 = User(
    id: 'e7',
    nom: 'El Amrani',
    prenom: 'Youssef',
    email: 'youssef@example.ma',
    role: 'etudiant',
    groupe: 'L3 Mathématiques',
    matricule: '2026007',
    biometricConsent: false,
  );

  static final User etudiant8 = User(
    id: 'e8',
    nom: 'Chakib',
    prenom: 'Kenza',
    email: 'kenza@example.ma',
    role: 'etudiant',
    groupe: 'L3 Mathématiques',
    matricule: '2026008',
    biometricConsent: true,
  );

  static final List<User> etudiants = [
    etudiant1,
    etudiant2,
    etudiant3,
    etudiant4,
    etudiant5,
    etudiant6,
    etudiant7,
    etudiant8,
  ];

  static final List<User> allUsers = [
    admin1,
    profBourkoukou,
    profBenbrahim,
    ...etudiants,
  ];

  // Classes
  static const String classeL3Info = 'cl1';
  static const String classeL3Math = 'cl2';

  static final List<String> classeL3InfoEtudiants = [
    'e1',
    'e2',
    'e3',
    'e4',
    'e5',
  ];

  static final DateTime now = DateTime.now();

  static final List<Classe> classes = [
    Classe(
      id: classeL3Info,
      nom: 'L3 Informatique',
      code: 'L3-INFO',
      profIds: ['u1'],
      studentIds: ['e1', 'e2', 'e3', 'e4', 'e5'],
      createdAt: DateTime(now.year, now.month, 1),
    ),
    Classe(
      id: classeL3Math,
      nom: 'L3 Mathématiques',
      code: 'L3-MATH',
      profIds: ['u1', 'u2'],
      studentIds: ['e6', 'e7', 'e8'],
      createdAt: DateTime(now.year, now.month, 1),
    ),
  ];

  // Séances
  static final Seance seanceOuverte = Seance(
    id: 's1',
    titre: 'TD Algèbre',
    classeId: classeL3Info,
    profId: 'u1',
    debut: DateTime(now.year, now.month, now.day, 8, 0),
    dureeMinutes: 120,
    maxDureeMinutes: 180,
    statut: 'ouverte',
    salle: 'Amphi B',
    ouverteJusquaArret: false,
  );

  static final Seance seanceFermee = Seance(
    id: 's2',
    titre: 'Cours de Programmation',
    classeId: classeL3Info,
    profId: 'u1',
    debut: DateTime(now.year, now.month, now.day - 1, 10, 0),
    fin: DateTime(now.year, now.month, now.day - 1, 12, 0),
    dureeMinutes: 120,
    statut: 'fermee',
    salle: 'Salle 12',
  );

  static final Seance seanceHist1 = Seance(
    id: 's3',
    titre: 'TD Statistiques',
    classeId: classeL3Info,
    profId: 'u1',
    debut: DateTime(now.year, now.month, now.day - 3, 14, 0),
    fin: DateTime(now.year, now.month, now.day - 3, 16, 0),
    dureeMinutes: 120,
    statut: 'fermee',
    salle: 'Salle 8',
  );

  static final Seance seanceHist2 = Seance(
    id: 's4',
    titre: 'TP Bases de Données',
    classeId: classeL3Info,
    profId: 'u1',
    debut: DateTime(now.year, now.month, now.day - 5, 9, 0),
    fin: DateTime(now.year, now.month, now.day - 5, 11, 0),
    dureeMinutes: 120,
    statut: 'fermee',
    salle: 'Labo Info 2',
  );

  static final Seance seanceHist3 = Seance(
    id: 's5',
    titre: 'Analyse Numérique',
    classeId: classeL3Math,
    profId: 'u1',
    debut: DateTime(now.year, now.month, now.day - 2, 10, 0),
    fin: DateTime(now.year, now.month, now.day - 2, 11, 30),
    dureeMinutes: 90,
    statut: 'fermee',
    salle: 'Amphi A',
  );

  static final List<Seance> seancesProf = [
    seanceOuverte,
    seanceFermee,
    seanceHist1,
    seanceHist2,
    seanceHist3,
  ];
  static final List<Seance> seancesHistorique = [
    seanceFermee,
    seanceHist3,
    seanceHist1,
    seanceHist2,
  ];

  // Présences multi-séances
  static final List<Presence> presencesInitiales = [
    // Séance s1 (ouverte)
    Presence(
      id: 'p_s1_e1',
      etudiantId: 'e1',
      seanceId: 's1',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day, 8, 4),
      checkedByHuman: true,
      score: 0.95,
      modelVersion: 'face_recognition-v1',
    ),
    Presence(
      id: 'p_s1_e2',
      etudiantId: 'e2',
      seanceId: 's1',
      statut: 'absent',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day, 8, 12),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s1_e3',
      etudiantId: 'e3',
      seanceId: 's1',
      statut: 'present',
      methode: 'qr',
      timestamp: DateTime(now.year, now.month, now.day, 8, 6),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s1_e4',
      etudiantId: 'e4',
      seanceId: 's1',
      statut: 'retard',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day, 8, 22),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s1_e5',
      etudiantId: 'e5',
      seanceId: 's1',
      statut: 'present',
      methode: 'voice',
      timestamp: DateTime(now.year, now.month, now.day, 8, 7),
      checkedByHuman: true,
      score: 0.91,
    ),

    // Séance s2 (fermée)
    Presence(
      id: 'p_s2_e1',
      etudiantId: 'e1',
      seanceId: 's2',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day - 1, 10, 5),
      checkedByHuman: true,
      score: 0.94,
      modelVersion: 'face_recognition-v1',
    ),
    Presence(
      id: 'p_s2_e2',
      etudiantId: 'e2',
      seanceId: 's2',
      statut: 'absent',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 1, 10, 10),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s2_e3',
      etudiantId: 'e3',
      seanceId: 's2',
      statut: 'present',
      methode: 'qr',
      timestamp: DateTime(now.year, now.month, now.day - 1, 10, 8),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s2_e4',
      etudiantId: 'e4',
      seanceId: 's2',
      statut: 'retard',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 1, 10, 25),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s2_e5',
      etudiantId: 'e5',
      seanceId: 's2',
      statut: 'present',
      methode: 'voice',
      timestamp: DateTime(now.year, now.month, now.day - 1, 10, 6),
      checkedByHuman: true,
      score: 0.89,
    ),

    // Séance s3 (fermée)
    Presence(
      id: 'p_s3_e1',
      etudiantId: 'e1',
      seanceId: 's3',
      statut: 'absent',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 3, 14, 15),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s3_e2',
      etudiantId: 'e2',
      seanceId: 's3',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day - 3, 14, 4),
      checkedByHuman: true,
      score: 0.92,
      modelVersion: 'face_recognition-v1',
    ),
    Presence(
      id: 'p_s3_e3',
      etudiantId: 'e3',
      seanceId: 's3',
      statut: 'present',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 3, 14, 5),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s3_e4',
      etudiantId: 'e4',
      seanceId: 's3',
      statut: 'present',
      methode: 'qr',
      timestamp: DateTime(now.year, now.month, now.day - 3, 14, 3),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s3_e5',
      etudiantId: 'e5',
      seanceId: 's3',
      statut: 'retard',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 3, 14, 22),
      checkedByHuman: true,
    ),

    // Séance s4 (fermée)
    Presence(
      id: 'p_s4_e1',
      etudiantId: 'e1',
      seanceId: 's4',
      statut: 'present',
      methode: 'voice',
      timestamp: DateTime(now.year, now.month, now.day - 5, 9, 4),
      checkedByHuman: true,
      score: 0.91,
    ),
    Presence(
      id: 'p_s4_e2',
      etudiantId: 'e2',
      seanceId: 's4',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day - 5, 9, 5),
      checkedByHuman: true,
      score: 0.95,
      modelVersion: 'face_recognition-v1',
    ),
    Presence(
      id: 'p_s4_e3',
      etudiantId: 'e3',
      seanceId: 's4',
      statut: 'excuse',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 5, 9, 10),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s4_e4',
      etudiantId: 'e4',
      seanceId: 's4',
      statut: 'present',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 5, 9, 3),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s4_e5',
      etudiantId: 'e5',
      seanceId: 's4',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day - 5, 9, 6),
      checkedByHuman: true,
      score: 0.90,
      modelVersion: 'face_recognition-v1',
    ),

    // Séance s5 (L3 Mathématiques)
    Presence(
      id: 'p_s5_e6',
      etudiantId: 'e6',
      seanceId: 's5',
      statut: 'present',
      methode: 'face',
      timestamp: DateTime(now.year, now.month, now.day - 2, 10, 4),
      checkedByHuman: true,
      score: 0.93,
      modelVersion: 'face_recognition-v1',
    ),
    Presence(
      id: 'p_s5_e7',
      etudiantId: 'e7',
      seanceId: 's5',
      statut: 'absent',
      methode: 'manuel',
      timestamp: DateTime(now.year, now.month, now.day - 2, 10, 12),
      checkedByHuman: true,
    ),
    Presence(
      id: 'p_s5_e8',
      etudiantId: 'e8',
      seanceId: 's5',
      statut: 'present',
      methode: 'qr',
      timestamp: DateTime(now.year, now.month, now.day - 2, 10, 5),
      checkedByHuman: true,
    ),
  ];

  // Alias rétrocompatible
  static List<Presence> get presencesSeanceFermee => presencesInitiales;

  // Réclamations
  static final List<Reclamation> reclamations = [
    Reclamation(
      id: 'r1',
      etudiantId: 'e2',
      seanceId: 's2',
      text:
          'J\'étais présent à la séance de programmation mais le professeur m\'a oublié.',
      raison: 'Oubli du professeur',
      statut: 'pending',
      dateReclamation: DateTime(now.year, now.month, now.day - 1, 15, 30),
    ),
    Reclamation(
      id: 'r2',
      etudiantId: 'e4',
      seanceId: 's2',
      text: 'J\'avais un retard justifié par un rendez-vous médical.',
      raison: 'Retard justifié',
      statut: 'accepted',
      dateReclamation: DateTime(now.year, now.month, now.day - 2, 9, 15),
      reviewedBy: 'u1',
      reviewedAt: DateTime(now.year, now.month, now.day - 2, 14, 0),
      reviewReason: 'Justificatif médical accepté.',
    ),
    Reclamation(
      id: 'r3',
      etudiantId: 'e1',
      seanceId: 's4',
      text: 'Le QR code ne s\'est pas scanné au premier essai, appel vocal validé.',
      raison: 'Problème technique',
      statut: 'accepted',
      dateReclamation: DateTime(now.year, now.month, now.day - 4, 11, 20),
      reviewedBy: 'u1',
      reviewedAt: DateTime(now.year, now.month, now.day - 4, 16, 0),
      reviewReason: 'Présence confirmée via appel vocal.',
    ),
  ];

  // Notifications
  static final List<AppNotification> notifications = [
    AppNotification(
      id: 'n1',
      userId: 'e1',
      type: 'absence',
      title: 'Absence enregistrée — TD Statistiques',
      body:
          'Vous avez été marqué absent lors de la séance TD Statistiques. Vous pouvez déposer une réclamation si besoin.',
      entityId: 's3',
      read: false,
      createdAt: DateTime(now.year, now.month, now.day - 3, 16, 5),
    ),
    AppNotification(
      id: 'n2',
      userId: 'e1',
      type: 'decision',
      title: 'Réclamation acceptée',
      body:
          'Votre réclamation pour TP Bases de Données a été acceptée par Prof. Omar Bourkoukou.',
      entityId: 'r3',
      read: true,
      createdAt: DateTime(now.year, now.month, now.day - 4, 16, 5),
    ),
    AppNotification(
      id: 'n3',
      userId: 'e2',
      type: 'absence',
      title: 'Absence enregistrée — Cours de Programmation',
      body: 'Vous avez été marqué absent lors de la séance Cours de Programmation.',
      entityId: 's2',
      read: false,
      createdAt: DateTime(now.year, now.month, now.day - 1, 12, 10),
    ),
    AppNotification(
      id: 'n4',
      userId: 'u1',
      type: 'complaint',
      title: 'Nouvelle réclamation — Mohamed Aniss Hach',
      body: 'Réclamation soumise pour Cours de Programmation (Oubli du professeur).',
      entityId: 'r1',
      read: false,
      createdAt: DateTime(now.year, now.month, now.day - 1, 15, 31),
    ),
  ];

  /// Taux de présence pour un étudiant (démo statique).
  static double tauxPresence(String etudiantId) {
    final records =
        presencesInitiales.where((p) => p.etudiantId == etudiantId).toList();
    if (records.isEmpty) return 0.0;
    final presents =
        records.where((p) => p.statut == 'present' || p.statut == 'excuse').length;
    return presents / records.length;
  }

  /// Nombre d'absences pour un étudiant (démo statique).
  static int nbAbsences(String etudiantId) {
    return presencesInitiales
        .where((p) => p.etudiantId == etudiantId && p.statut == 'absent')
        .length;
  }

  /// Nombre de retards pour un étudiant (démo statique).
  static int nbRetards(String etudiantId) {
    return presencesInitiales
        .where((p) => p.etudiantId == etudiantId && p.statut == 'retard')
        .length;
  }
}
