/// État réactif partagé en mémoire pour la démonstration multi-rôles (Semaine 1).
library;

import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/classe.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import 'demo_data.dart';

class MockAppState extends ChangeNotifier {
  // Dark‑mode flag (persisted only in‑memory for the mock app)
  bool _isDarkMode = false;

  bool get isDarkMode => _isDarkMode;

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  final List<User> _users;
  final List<Classe> _classes;
  final List<Seance> _seances;
  final List<Presence> _presences;
  final List<Reclamation> _reclamations;
  final List<AppNotification> _notifications;
  User? _currentUser;

  MockAppState()
    : _users = DemoData.allUsers.map((u) => u.copyWith()).toList(),
      _classes = DemoData.classes.map((c) => c.copyWith()).toList(),
      _seances = DemoData.seancesProf.map((s) => s.copyWith()).toList(),
      _presences = DemoData.presencesInitiales
          .map((p) => p.copyWith())
          .toList(),
      _reclamations = DemoData.reclamations.map((r) => r.copyWith()).toList(),
      _notifications = DemoData.notifications.map((n) => n.copyWith()).toList();

  // Getters lecture seule
  List<User> get users => List.unmodifiable(_users);
  List<User> get etudiants =>
      _users.where((u) => u.role == 'etudiant').toList();
  List<User> get profs => _users.where((u) => u.role == 'prof').toList();
  List<User> get admins => _users.where((u) => u.role == 'admin').toList();
  List<Classe> get classes => List.unmodifiable(_classes);
  List<Seance> get seances => List.unmodifiable(_seances);
  List<Presence> get presences => List.unmodifiable(_presences);
  List<Reclamation> get reclamations => List.unmodifiable(_reclamations);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  User? get currentUser => _currentUser;

  // Helpers de recherche
  User? userById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  Classe? classById(String id) {
    for (final c in _classes) {
      if (c.id == id) return c;
    }
    return null;
  }

  Seance? seanceById(String id) {
    for (final s in _seances) {
      if (s.id == id) return s;
    }
    return null;
  }

  // Authentification simulée : le compte (et donc son rôle) est retrouvé par email.
  User? login(String email) {
    final normalized = email.trim().toLowerCase();
    for (final u in _users) {
      if (u.email.toLowerCase() == normalized) {
        _currentUser = u;
        notifyListeners();
        return u;
      }
    }
    return null;
  }

  void setCurrentUser(User? user) {
    _currentUser = user;
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  // Statistiques globales (Admin)
  double globalAttendanceRate() {
    if (_presences.isEmpty) return 0.0;
    final attended = _presences
        .where((p) => p.statut == 'present' || p.statut == 'excuse')
        .length;
    return attended / _presences.length;
  }

  int get pendingReclamationsCount =>
      _reclamations.where((r) => r.statut == 'pending').length;

  int get consentedStudentsCount =>
      etudiants.where((e) => e.biometricConsent).length;

  // Gestion Admin — Utilisateurs
  User addUser({
    required String nom,
    required String prenom,
    required String email,
    required String role,
    String? groupe,
    String? matricule,
    bool biometricConsent = false,
  }) {
    final newUser = User(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: email.trim(),
      role: role,
      groupe: role == 'etudiant' ? groupe : null,
      matricule: matricule?.trim().isEmpty == true ? null : matricule?.trim(),
      biometricConsent: biometricConsent,
    );
    _users.add(newUser);
    _syncMembership(newUser);
    notifyListeners();
    return newUser;
  }

  void updateUser(User updated) {
    final idx = _users.indexWhere((u) => u.id == updated.id);
    if (idx == -1) return;
    // Only students carry a groupe (same rule as addUser).
    final user = updated.role == 'etudiant'
        ? updated
        : updated.copyWith(clearGroupe: true);
    _users[idx] = user;
    _syncMembership(user);
    if (_currentUser?.id == user.id) {
      _currentUser = user;
    }
    notifyListeners();
  }

  // Membership follows User.groupe (joined on Classe.nom): a student sits in
  // exactly the class its groupe names, and only profs stay in profIds.
  void _syncMembership(User u) {
    final groupe = u.role == 'etudiant' ? u.groupe : null;
    for (int i = 0; i < _classes.length; i++) {
      final c = _classes[i];
      final studentIds = c.studentIds.where((id) => id != u.id).toList();
      if (c.nom == groupe) studentIds.add(u.id);
      _classes[i] = c.copyWith(
        studentIds: studentIds,
        profIds: u.role == 'prof'
            ? null
            : c.profIds.where((id) => id != u.id).toList(),
      );
    }
  }

  void deleteUser(String userId) {
    _users.removeWhere((u) => u.id == userId);
    for (int i = 0; i < _classes.length; i++) {
      final c = _classes[i];
      if (c.studentIds.contains(userId) || c.profIds.contains(userId)) {
        _classes[i] = c.copyWith(
          studentIds: c.studentIds.where((id) => id != userId).toList(),
          profIds: c.profIds.where((id) => id != userId).toList(),
        );
      }
    }
    // Drop the user's own records; séances of a deleted prof stay as history.
    final recIds = _reclamations
        .where((r) => r.etudiantId == userId)
        .map((r) => r.id)
        .toSet();
    _reclamations.removeWhere((r) => r.etudiantId == userId);
    _presences.removeWhere((p) => p.etudiantId == userId);
    _notifications.removeWhere(
      (n) => n.userId == userId || recIds.contains(n.entityId),
    );
    if (_currentUser?.id == userId) _currentUser = null;
    notifyListeners();
  }

  // Gestion Admin — Classes
  Classe createClass({
    required String nom,
    required String code,
    List<String> profIds = const [],
    List<String> studentIds = const [],
  }) {
    final cleanNom = nom.trim();
    final cleanCode = code.trim().toUpperCase();
    // nom is the join key with User.groupe, so nom and code stay unique:
    // a collision returns the existing class unchanged.
    for (final c in _classes) {
      if (c.nom == cleanNom || c.code == cleanCode) return c;
    }
    final created = Classe(
      id: 'cl_${DateTime.now().microsecondsSinceEpoch}',
      nom: cleanNom,
      code: cleanCode,
      profIds: List<String>.from(profIds),
      createdAt: DateTime.now(),
    );
    _classes.add(created);
    // Initial students go through the roster logic so groupe stays in sync.
    updateClassRoster(created.id, studentIds: studentIds);
    return classById(created.id)!;
  }

  void updateClassRoster(
    String classId, {
    required List<String> studentIds,
    List<String>? profIds,
  }) {
    final idx = _classes.indexWhere((c) => c.id == classId);
    if (idx == -1) return;
    final nom = _classes[idx].nom;
    if (profIds != null) {
      _classes[idx] = _classes[idx].copyWith(
        profIds: List<String>.from(profIds),
      );
    }
    // groupe follows the roster (removed students lose it), then membership
    // follows groupe, which also pulls added students out of their old class.
    for (int i = 0; i < _users.length; i++) {
      final u = _users[i];
      if (u.role != 'etudiant') continue;
      if (studentIds.contains(u.id)) {
        _users[i] = u.copyWith(groupe: nom);
      } else if (u.groupe == nom) {
        _users[i] = u.copyWith(clearGroupe: true);
      }
      _syncMembership(_users[i]);
    }
    notifyListeners();
  }

  // Gestion Enseignant — Séances & Présences
  List<Seance> sessionsForProf(String profId) {
    final list = _seances.where((s) => s.profId == profId).toList();
    list.sort((a, b) => b.debut.compareTo(a.debut));
    return list;
  }

  Seance? activeSessionForProf(String profId) {
    for (final s in _seances) {
      if (s.profId == profId && s.estOuverte) return s;
    }
    return null;
  }

  List<User> studentsInClass(String classId) {
    final c = classById(classId);
    if (c == null) return [];
    return _users
        .where((u) => u.role == 'etudiant' && c.studentIds.contains(u.id))
        .toList();
  }

  List<Presence> presencesForSession(String seanceId) {
    return _presences.where((p) => p.seanceId == seanceId).toList();
  }

  Presence? presenceFor(String seanceId, String etudiantId) {
    for (final p in _presences) {
      if (p.seanceId == seanceId && p.etudiantId == etudiantId) return p;
    }
    return null;
  }

  Seance createSession({
    required String titre,
    required String classeId,
    required String profId,
    int dureeMinutes = 120,
    int maxDureeMinutes = 180,
    String? salle,
    bool ouverteJusquaArret = false,
  }) {
    // One open séance per prof: starting a new one closes the previous ones.
    final stillOpen = _seances.where((s) => s.profId == profId && s.estOuverte);
    for (final s in stillOpen.toList()) {
      closeSession(s.id);
    }
    final now = DateTime.now();
    final created = Seance(
      id: 's_${now.microsecondsSinceEpoch}',
      titre: titre.trim(),
      classeId: classeId,
      profId: profId,
      debut: now,
      dureeMinutes: dureeMinutes,
      maxDureeMinutes: maxDureeMinutes,
      statut: 'ouverte',
      salle: salle?.trim().isEmpty == true ? null : salle?.trim(),
      ouverteJusquaArret: ouverteJusquaArret,
    );
    _seances.insert(0, created);

    // Initialise les étudiants de la classe comme non encore présents (absent par défaut tant que non pointés)
    final students = studentsInClass(classeId);
    for (final student in students) {
      _presences.add(
        Presence(
          id: 'p_${created.id}_${student.id}',
          etudiantId: student.id,
          seanceId: created.id,
          statut: 'absent',
          methode: 'manuel',
          timestamp: now,
          checkedByHuman: false,
        ),
      );
    }

    notifyListeners();
    return created;
  }

  void setPresence({
    required String seanceId,
    required String etudiantId,
    required String statut,
    String methode = 'manuel',
    bool checkedByHuman = true,
    double? score,
    String? modelVersion,
  }) {
    final idx = _presences.indexWhere(
      (p) => p.seanceId == seanceId && p.etudiantId == etudiantId,
    );
    final updated = Presence(
      id: idx != -1 ? _presences[idx].id : 'p_${seanceId}_$etudiantId',
      etudiantId: etudiantId,
      seanceId: seanceId,
      statut: statut,
      methode: methode,
      timestamp: DateTime.now(),
      checkedByHuman: checkedByHuman,
      score: score,
      modelVersion: modelVersion,
    );
    if (idx != -1) {
      _presences[idx] = updated;
    } else {
      _presences.add(updated);
    }
    notifyListeners();
  }

  void applyBatchPresences({
    required String seanceId,
    required Map<String, double> validatedStudentScores,
    required String methode,
    String? modelVersion,
  }) {
    final now = DateTime.now();
    for (final entry in validatedStudentScores.entries) {
      final etudiantId = entry.key;
      final score = entry.value;
      final idx = _presences.indexWhere(
        (p) => p.seanceId == seanceId && p.etudiantId == etudiantId,
      );
      final updated = Presence(
        id: idx != -1 ? _presences[idx].id : 'p_${seanceId}_$etudiantId',
        etudiantId: etudiantId,
        seanceId: seanceId,
        statut: 'present',
        methode: methode,
        timestamp: now,
        checkedByHuman: true,
        score: score,
        modelVersion: modelVersion,
      );
      if (idx != -1) {
        _presences[idx] = updated;
      } else {
        _presences.add(updated);
      }
    }
    notifyListeners();
  }

  void closeSession(String seanceId) {
    final idx = _seances.indexWhere((s) => s.id == seanceId);
    if (idx == -1) return;
    final seance = _seances[idx];
    if (seance.estFermee) return;

    final now = DateTime.now();
    _seances[idx] = seance.copyWith(statut: 'fermee', fin: now);

    // S'assurer que tous les étudiants de la classe ont un enregistrement et notifier les absents
    final students = studentsInClass(seance.classeId);
    for (final student in students) {
      var p = presenceFor(seanceId, student.id);
      if (p == null) {
        p = Presence(
          id: 'p_${seanceId}_${student.id}',
          etudiantId: student.id,
          seanceId: seanceId,
          statut: 'absent',
          methode: 'manuel',
          timestamp: now,
          checkedByHuman: true,
        );
        _presences.add(p);
      }
      if (p.statut == 'absent') {
        _notifications.insert(
          0,
          AppNotification(
            id: 'n_${now.microsecondsSinceEpoch}_${student.id}',
            userId: student.id,
            type: 'absence',
            title: 'Absence enregistrée — ${seance.titre}',
            body:
                'Vous avez été marqué absent lors de la séance ${seance.titre}. Vous pouvez soumettre une réclamation.',
            entityId: seance.id,
            read: false,
            createdAt: now,
          ),
        );
      }
    }
    notifyListeners();
  }

  // Statistiques par étudiant
  List<Presence> presencesForStudent(String studentId) {
    final list = _presences.where((p) => p.etudiantId == studentId).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  double tauxPresenceForStudent(String studentId) {
    final records = presencesForStudent(studentId);
    if (records.isEmpty) return 0.0;
    final attended = records
        .where((p) => p.statut == 'present' || p.statut == 'excuse')
        .length;
    return attended / records.length;
  }

  int absencesCountForStudent(String studentId) {
    return _presences
        .where((p) => p.etudiantId == studentId && p.statut == 'absent')
        .length;
  }

  int retardsCountForStudent(String studentId) {
    return _presences
        .where((p) => p.etudiantId == studentId && p.statut == 'retard')
        .length;
  }

  // Réclamations
  List<Reclamation> reclamationsForStudent(String studentId) {
    final list = _reclamations.where((r) => r.etudiantId == studentId).toList();
    list.sort((a, b) => b.dateReclamation.compareTo(a.dateReclamation));
    return list;
  }

  Reclamation submitReclamation({
    required String etudiantId,
    required String seanceId,
    required String raison,
    required String text,
  }) {
    // One pending réclamation per (student, séance): resubmitting returns it.
    for (final r in _reclamations) {
      if (r.etudiantId == etudiantId &&
          r.seanceId == seanceId &&
          r.statut == 'pending') {
        return r;
      }
    }
    final now = DateTime.now();
    final rec = Reclamation(
      id: 'r_${now.microsecondsSinceEpoch}',
      etudiantId: etudiantId,
      seanceId: seanceId,
      raison: raison.trim(),
      text: text.trim(),
      statut: 'pending',
      dateReclamation: now,
    );
    _reclamations.insert(0, rec);

    final seance = seanceById(seanceId);
    final student = userById(etudiantId);
    if (seance != null) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'n_${now.microsecondsSinceEpoch}_prof',
          userId: seance.profId,
          type: 'complaint',
          title: 'Nouvelle réclamation — ${student?.nomComplet ?? 'Étudiant'}',
          body: 'Séance : ${seance.titre} ($raison)',
          entityId: rec.id,
          read: false,
          createdAt: now,
        ),
      );
    }

    notifyListeners();
    return rec;
  }

  void acceptReclamation(
    String reclamationId,
    String reviewerId, {
    String reviewReason = 'Réclamation acceptée — présence corrigée.',
  }) {
    final idx = _reclamations.indexWhere((r) => r.id == reclamationId);
    // Only pending réclamations can be reviewed (no repeated side effects).
    if (idx == -1 || _reclamations[idx].statut != 'pending') return;
    final now = DateTime.now();
    final updated = _reclamations[idx].copyWith(
      statut: 'accepted',
      reviewedBy: reviewerId,
      reviewedAt: now,
      reviewReason: reviewReason,
    );
    _reclamations[idx] = updated;

    // Auto-correction de la présence à 'present'
    setPresence(
      seanceId: updated.seanceId,
      etudiantId: updated.etudiantId,
      statut: 'present',
      methode: 'manuel',
      checkedByHuman: true,
    );

    final seance = seanceById(updated.seanceId);
    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${now.microsecondsSinceEpoch}_${updated.etudiantId}',
        userId: updated.etudiantId,
        type: 'decision',
        title: 'Réclamation acceptée',
        body:
            'Votre présence pour ${seance?.titre ?? 'la séance'} a été corrigée à Présent.',
        entityId: updated.id,
        read: false,
        createdAt: now,
      ),
    );
    notifyListeners();
  }

  void rejectReclamation(
    String reclamationId,
    String reviewerId, {
    required String reviewReason,
  }) {
    final idx = _reclamations.indexWhere((r) => r.id == reclamationId);
    if (idx == -1 || _reclamations[idx].statut != 'pending') return;
    final now = DateTime.now();
    final updated = _reclamations[idx].copyWith(
      statut: 'rejected',
      reviewedBy: reviewerId,
      reviewedAt: now,
      reviewReason: reviewReason.trim().isEmpty
          ? 'Justificatif insuffisant.'
          : reviewReason.trim(),
    );
    _reclamations[idx] = updated;

    final seance = seanceById(updated.seanceId);
    _notifications.insert(
      0,
      AppNotification(
        id: 'n_${now.microsecondsSinceEpoch}_${updated.etudiantId}',
        userId: updated.etudiantId,
        type: 'decision',
        title: 'Réclamation rejetée',
        body:
            'Votre réclamation pour ${seance?.titre ?? 'la séance'} a été rejetée : ${updated.reviewReason}',
        entityId: updated.id,
        read: false,
        createdAt: now,
      ),
    );
    notifyListeners();
  }

  // Notifications & Consentement biométrique (Loi 09-08)
  List<AppNotification> notificationsForUser(String userId) {
    final list = _notifications.where((n) => n.userId == userId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int unreadNotificationsCount(String userId) {
    return _notifications.where((n) => n.userId == userId && !n.read).length;
  }

  void markNotificationRead(String notificationId) {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1 && !_notifications[idx].read) {
      _notifications[idx] = _notifications[idx].copyWith(read: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead(String userId) {
    bool changed = false;
    for (int i = 0; i < _notifications.length; i++) {
      if (_notifications[i].userId == userId && !_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void toggleBiometricConsent(String userId, bool value) {
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      _users[idx] = _users[idx].copyWith(biometricConsent: value);
      if (_currentUser?.id == userId) {
        _currentUser = _users[idx];
      }
      notifyListeners();
    }
  }
}
