/// État partagé de l'application, synchronisé en temps réel avec Cloud Firestore.
///
/// Après la connexion, AppState écoute les collections utiles au rôle connecté
/// (un étudiant ne reçoit que ses propres présences, réclamations et alertes) et
/// en garde une copie locale : les écrans lisent ces listes de façon synchrone.
/// Chaque action écrit dans Firestore ; celles qui touchent plusieurs documents
/// passent par un WriteBatch (tout ou rien). Les écoutes renvoient aussitôt les
/// écritures locales, l'écran se met donc à jour sans attendre le serveur.
library;

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide User;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../models/app_notification.dart';
import '../models/classe.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';

/// Participation : présents et excusés sur le nombre de pointages (0 si aucun).
double attendanceRate(Iterable<Presence> records) {
  if (records.isEmpty) return 0;
  final attended = records.where(
    (p) => p.statut == 'present' || p.statut == 'excuse',
  );
  return attended.length / records.length;
}

/// Message lisible d'une erreur Firebase, pour un SnackBar ou un encadré.
String errorMessage(Object error) {
  final code = error is FirebaseException ? error.code : null;
  return switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Email ou mot de passe incorrect.',
    'invalid-email' => 'Adresse email invalide.',
    'email-already-in-use' => 'Cette adresse email est déjà utilisée.',
    'weak-password' => 'Le mot de passe doit contenir au moins 6 caractères.',
    'user-disabled' => 'Ce compte est désactivé.',
    'too-many-requests' =>
      'Trop de tentatives. Réessayez dans quelques minutes.',
    'network-request-failed' ||
    'unavailable' => 'Serveur injoignable. Vérifiez votre connexion.',
    'permission-denied' => 'Action non autorisée pour votre compte.',
    null => 'Une erreur est survenue.',
    _ => 'Une erreur est survenue ($code).',
  };
}

typedef _Json = Map<String, dynamic>;

class AppState extends ChangeNotifier {
  AppState({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance {
    _restoreSession();
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  bool _sessionRestored = false;
  int _pendingSnapshots = 0;

  User? _currentUser;
  List<User> _users = const [];
  List<Classe> _classes = const [];
  List<Seance> _seances = const [];
  List<Presence> _presences = const [];
  List<Reclamation> _reclamations = const [];
  List<AppNotification> _notifications = const [];

  CollectionReference<_Json> get _usersRef => _db.collection('users');
  CollectionReference<_Json> get _classesRef => _db.collection('classes');
  CollectionReference<_Json> get _sessionsRef => _db.collection('sessions');
  CollectionReference<_Json> get _attendanceRef => _db.collection('attendance');
  CollectionReference<_Json> get _complaintsRef => _db.collection('complaints');
  CollectionReference<_Json> get _notificationsRef =>
      _db.collection('notifications');

  // Mode sombre (préférence en mémoire).
  bool _isDarkMode = false;
  bool get isDarkMode => _isDarkMode;

  void toggleDarkMode() {
    _isDarkMode = !_isDarkMode;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  /// Vrai quand la session est restaurée et que chaque collection écoutée a
  /// livré ses données une première fois.
  bool get ready => _sessionRestored && _pendingSnapshots == 0;

  User? get currentUser => _currentUser;

  // Firebase Auth garde la session sur l'appareil : on la reprend au lancement.
  Future<void> _restoreSession() async {
    final authUser = await _auth.authStateChanges().first;
    if (authUser != null) {
      try {
        if (!await _start(authUser.uid)) await _auth.signOut();
      } catch (e) {
        debugPrint('Session non restaurée : $e');
      }
    }
    _sessionRestored = true;
    notifyListeners();
  }

  /// Connexion email / mot de passe. Renvoie un message d'erreur, ou null.
  Future<String?> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (await _start(credential.user!.uid)) return null;
      await _auth.signOut();
      return 'Ce compte n\'a pas de profil BeSquare. Contactez la scolarité.';
    } catch (e) {
      await _auth.signOut();
      return errorMessage(e);
    }
  }

  Future<void> signOut() async {
    _stop();
    notifyListeners();
    await _auth.signOut();
  }

  /// Charge le profil puis ouvre les écoutes ; false si le compte n'a pas de profil.
  Future<bool> _start(String uid) async {
    final profile = await _usersRef.doc(uid).get();
    final data = profile.data();
    if (data == null) return false;
    _currentUser = User.fromMap(uid, data);
    final staff = _currentUser!.role != 'etudiant';

    _listen('users', _usersRef, User.fromMap, (list) {
      _users = list;
      _currentUser = userById(uid);
      // Profil supprimé par l'administration : la session s'arrête.
      if (_currentUser == null) scheduleMicrotask(signOut);
    });
    _listen('classes', _classesRef, Classe.fromMap, (l) => _classes = l);
    _listen('sessions', _sessionsRef, Seance.fromMap, (l) => _seances = l);
    // Les règles limitent un étudiant à ses documents : ses requêtes filtrent sur son uid.
    _listen(
      'attendance',
      staff
          ? _attendanceRef
          : _attendanceRef.where('etudiantId', isEqualTo: uid),
      Presence.fromMap,
      (l) => _presences = l,
    );
    _listen(
      'complaints',
      staff
          ? _complaintsRef
          : _complaintsRef.where('etudiantId', isEqualTo: uid),
      Reclamation.fromMap,
      (l) => _reclamations = l,
    );
    _listen(
      'notifications',
      _notificationsRef.where('userId', isEqualTo: uid),
      AppNotification.fromMap,
      (l) => _notifications = l,
    );
    notifyListeners();
    return true;
  }

  void _listen<T>(
    String name,
    Query<_Json> query,
    T Function(String id, _Json data) fromMap,
    void Function(List<T> items) onData,
  ) {
    var waiting = true;
    void arrived() {
      if (waiting) _pendingSnapshots--;
      waiting = false;
      notifyListeners();
    }

    _pendingSnapshots++;
    _subscriptions.add(
      query.snapshots().listen(
        (snapshot) {
          onData(
            List.unmodifiable([
              for (final doc in snapshot.docs) fromMap(doc.id, doc.data()),
            ]),
          );
          arrived();
        },
        onError: (Object e) {
          debugPrint('Écoute Firestore "$name" interrompue : $e');
          arrived();
        },
      ),
    );
  }

  void _stop() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    _pendingSnapshots = 0;
    _currentUser = null;
    _users = const [];
    _classes = const [];
    _seances = const [];
    _presences = const [];
    _reclamations = const [];
    _notifications = const [];
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Lecture (copie locale synchronisée)
  // ---------------------------------------------------------------------------

  List<User> get users => _users;
  List<User> get etudiants =>
      _users.where((u) => u.role == 'etudiant').toList();
  List<User> get profs => _users.where((u) => u.role == 'prof').toList();
  List<User> get admins => _users.where((u) => u.role == 'admin').toList();
  List<Classe> get classes => _classes;
  List<Seance> get seances => _seances;
  List<Presence> get presences => _presences;
  List<Reclamation> get reclamations => _reclamations;
  List<AppNotification> get notifications => _notifications;

  User? userById(String id) => _users.where((u) => u.id == id).firstOrNull;
  Classe? classById(String id) => _classes.where((c) => c.id == id).firstOrNull;
  Seance? seanceById(String id) =>
      _seances.where((s) => s.id == id).firstOrNull;

  double globalAttendanceRate() => attendanceRate(_presences);

  int get pendingReclamationsCount =>
      _reclamations.where((r) => r.statut == 'pending').length;

  int get consentedStudentsCount =>
      etudiants.where((e) => e.biometricConsent).length;

  List<Seance> sessionsForProf(String profId) =>
      _seances.where((s) => s.profId == profId).toList()
        ..sort((a, b) => b.debut.compareTo(a.debut));

  Seance? activeSessionForProf(String profId) =>
      _seances.where((s) => s.profId == profId && s.estOuverte).firstOrNull;

  List<User> studentsInClass(String classId) {
    final c = classById(classId);
    if (c == null) return [];
    return etudiants.where((u) => c.studentIds.contains(u.id)).toList();
  }

  List<Presence> presencesForSession(String seanceId) =>
      _presences.where((p) => p.seanceId == seanceId).toList();

  Presence? presenceFor(String seanceId, String etudiantId) => _presences
      .where((p) => p.seanceId == seanceId && p.etudiantId == etudiantId)
      .firstOrNull;

  List<Presence> presencesForStudent(String studentId) =>
      _presences.where((p) => p.etudiantId == studentId).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  double tauxPresenceForStudent(String studentId) =>
      attendanceRate(_presences.where((p) => p.etudiantId == studentId));

  int absencesCountForStudent(String studentId) => _presences
      .where((p) => p.etudiantId == studentId && p.statut == 'absent')
      .length;

  List<Reclamation> reclamationsForStudent(String studentId) =>
      _reclamations.where((r) => r.etudiantId == studentId).toList()
        ..sort((a, b) => b.dateReclamation.compareTo(a.dateReclamation));

  List<AppNotification> notificationsForUser(String userId) =>
      _notifications.where((n) => n.userId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int unreadNotificationsCount(String userId) =>
      _notifications.where((n) => n.userId == userId && !n.read).length;

  // ---------------------------------------------------------------------------
  // Administration : comptes et classes
  // ---------------------------------------------------------------------------

  /// Crée le compte de connexion puis le profil `users/{uid}`.
  Future<void> addUser({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    required String role,
    String? groupe,
    String? matricule,
    bool biometricConsent = false,
  }) async {
    final uid = await _createAccount(email.trim(), password);
    final user = User(
      id: uid,
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: email.trim(),
      role: role,
      groupe: role == 'etudiant' ? groupe : null,
      matricule: _clean(matricule),
      biometricConsent: biometricConsent,
    );
    final batch = _db.batch()..set(_usersRef.doc(uid), user.toMap());
    _syncMembership(batch, user);
    await batch.commit();
  }

  // Crée le compte d'un autre utilisateur sans déconnecter l'admin : une seconde
  // instance de l'app Firebase porte l'inscription, puis elle est supprimée.
  Future<String> _createAccount(String email, String password) async {
    final app = await Firebase.initializeApp(
      name: 'account-creation',
      options: Firebase.app().options,
    );
    try {
      final auth = FirebaseAuth.instanceFor(app: app);
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!.uid;
    } finally {
      await app.delete();
    }
  }

  /// Met à jour un profil (l'email de connexion ne change pas).
  Future<void> updateUser(User updated) {
    // Seuls les étudiants ont un groupe (même règle qu'à la création).
    final user = updated.role == 'etudiant'
        ? updated
        : updated.copyWith(clearGroupe: true);
    final batch = _db.batch()..set(_usersRef.doc(user.id), user.toMap());
    _syncMembership(batch, user);
    return batch.commit();
  }

  // L'appartenance suit User.groupe (joint sur Classe.nom) : un étudiant est
  // dans exactement la classe que son groupe nomme ; seuls les profs restent dans profIds.
  void _syncMembership(WriteBatch batch, User u) {
    final groupe = u.role == 'etudiant' ? u.groupe : null;
    for (final c in _classes) {
      final belongs = c.nom == groupe;
      final update = <String, Object>{
        if (belongs != c.studentIds.contains(u.id))
          'studentIds': belongs
              ? FieldValue.arrayUnion([u.id])
              : FieldValue.arrayRemove([u.id]),
        if (u.role != 'prof' && c.profIds.contains(u.id))
          'profIds': FieldValue.arrayRemove([u.id]),
      };
      if (update.isNotEmpty) batch.update(_classesRef.doc(c.id), update);
    }
  }

  /// Supprime le profil et les données de l'utilisateur. Son compte de connexion
  /// reste dans Firebase Auth (suppression depuis la console) mais n'ouvre plus rien.
  Future<void> deleteUser(String userId) async {
    final batch = _db.batch()..delete(_usersRef.doc(userId));
    for (final c in _classes) {
      if (c.studentIds.contains(userId) || c.profIds.contains(userId)) {
        batch.update(_classesRef.doc(c.id), {
          'studentIds': FieldValue.arrayRemove([userId]),
          'profIds': FieldValue.arrayRemove([userId]),
        });
      }
    }
    // Ses présences et réclamations partent ; les séances d'un enseignant restent en historique.
    for (final p in _presences.where((p) => p.etudiantId == userId)) {
      batch.delete(_attendanceRef.doc(p.id));
    }
    final claimIds = [
      for (final r in _reclamations)
        if (r.etudiantId == userId) r.id,
    ];
    for (final id in claimIds) {
      batch.delete(_complaintsRef.doc(id));
    }
    // Les alertes des autres ne sont pas en cache (chacun ne lit que les siennes) : on les cherche.
    final found = await Future.wait([
      _notificationsRef.where('userId', isEqualTo: userId).get(),
      for (final id in claimIds)
        _notificationsRef.where('entityId', isEqualTo: id).get(),
    ]);
    // Une alerte peut sortir des deux requêtes : chaque document n'est supprimé qu'une fois.
    final paths = {
      for (final snapshot in found)
        for (final doc in snapshot.docs) doc.reference.path,
    };
    for (final path in paths) {
      batch.delete(_db.doc(path));
    }
    // shortcut: un lot Firestore accepte 500 écritures ; à découper si un compte dépasse ~450 présences.
    await batch.commit();
  }

  /// Crée une classe ; ne fait rien si le nom ou le code existe déjà.
  Future<void> createClass({
    required String nom,
    required String code,
    List<String> profIds = const [],
  }) async {
    final cleanNom = nom.trim();
    final cleanCode = code.trim().toUpperCase();
    // nom est la clé de jointure avec User.groupe : nom et code restent uniques.
    if (_classes.any((c) => c.nom == cleanNom || c.code == cleanCode)) return;
    final classe = Classe(
      id: '',
      nom: cleanNom,
      code: cleanCode,
      profIds: profIds,
      createdAt: DateTime.now(),
    );
    await _classesRef.add(classe.toMap());
  }

  /// Fixe l'effectif d'une classe ; le groupe des étudiants suit.
  Future<void> updateClassRoster(
    String classId, {
    required List<String> studentIds,
    List<String>? profIds,
  }) {
    final classe = classById(classId);
    if (classe == null) return Future.value();
    // Les ajoutés rejoignent cette classe (et quittent l'ancienne), les retirés n'ont plus de groupe.
    final groupeOf = {
      for (final u in etudiants)
        u.id: studentIds.contains(u.id)
            ? classe.nom
            : (u.groupe == classe.nom ? null : u.groupe),
    };
    final batch = _db.batch();
    for (final u in etudiants) {
      if (groupeOf[u.id] != u.groupe) {
        batch.update(_usersRef.doc(u.id), {'groupe': groupeOf[u.id]});
      }
    }
    // Chaque classe garde exactement les étudiants dont le groupe porte son nom.
    for (final c in _classes) {
      batch.update(_classesRef.doc(c.id), {
        'studentIds': [
          for (final u in etudiants)
            if (groupeOf[u.id] == c.nom) u.id,
        ],
        if (c.id == classId && profIds != null) 'profIds': profIds,
      });
    }
    return batch.commit();
  }

  // ---------------------------------------------------------------------------
  // Enseignant : séances et présences
  // ---------------------------------------------------------------------------

  /// Démarre une séance. Un enseignant n'a qu'une séance ouverte : les
  /// précédentes sont fermées. Les étudiants sont absents tant qu'ils ne sont pas pointés.
  Future<Seance> createSession({
    required String titre,
    required String classeId,
    required String profId,
    int dureeMinutes = 120,
    int maxDureeMinutes = 180,
    String? salle,
    bool ouverteJusquaArret = false,
  }) async {
    final now = DateTime.now();
    final batch = _db.batch();
    for (final open in _seances.where(
      (s) => s.profId == profId && s.estOuverte,
    )) {
      _addClose(batch, open, now);
    }
    final ref = _sessionsRef.doc();
    final seance = Seance(
      id: ref.id,
      titre: titre.trim(),
      classeId: classeId,
      profId: profId,
      debut: now,
      dureeMinutes: dureeMinutes,
      maxDureeMinutes: maxDureeMinutes,
      salle: _clean(salle),
      ouverteJusquaArret: ouverteJusquaArret,
    );
    batch.set(ref, seance.toMap());
    for (final student in studentsInClass(classeId)) {
      _addPresence(batch, seance.id, student.id, 'absent', now, human: false);
    }
    await batch.commit();
    return seance;
  }

  /// Ferme la séance et notifie les absents.
  Future<void> closeSession(String seanceId) {
    final seance = seanceById(seanceId);
    if (seance == null || seance.estFermee) return Future.value();
    final batch = _db.batch();
    _addClose(batch, seance, DateTime.now());
    return batch.commit();
  }

  // Chaque étudiant de la classe reçoit une présence, et chaque absent une alerte.
  void _addClose(WriteBatch batch, Seance seance, DateTime now) {
    batch.update(_sessionsRef.doc(seance.id), {'statut': 'fermee', 'fin': now});
    for (final student in studentsInClass(seance.classeId)) {
      final statut = presenceFor(seance.id, student.id)?.statut;
      if (statut == null) {
        _addPresence(batch, seance.id, student.id, 'absent', now);
      }
      if (statut == null || statut == 'absent') {
        _notify(
          batch,
          userId: student.id,
          type: 'absence',
          title: 'Absence enregistrée — ${seance.titre}',
          body:
              'Vous avez été marqué absent lors de la séance ${seance.titre}. '
              'Vous pouvez soumettre une réclamation.',
          entityId: seance.id,
        );
      }
    }
  }

  /// Pointe un étudiant (menu de statut, code QR).
  Future<void> setPresence({
    required String seanceId,
    required String etudiantId,
    required String statut,
    String methode = 'manuel',
  }) {
    final batch = _db.batch();
    _addPresence(
      batch,
      seanceId,
      etudiantId,
      statut,
      DateTime.now(),
      methode: methode,
    );
    return batch.commit();
  }

  /// Valide d'un coup les propositions (scan facial, appel vocal) cochées par l'enseignant.
  Future<void> applyBatchPresences({
    required String seanceId,
    required Map<String, double> validatedStudentScores,
    required String methode,
    String? modelVersion,
  }) {
    final batch = _db.batch();
    final now = DateTime.now();
    validatedStudentScores.forEach((etudiantId, score) {
      _addPresence(
        batch,
        seanceId,
        etudiantId,
        'present',
        now,
        methode: methode,
        score: score,
        modelVersion: modelVersion,
      );
    });
    return batch.commit();
  }

  void _addPresence(
    WriteBatch batch,
    String seanceId,
    String etudiantId,
    String statut,
    DateTime now, {
    String methode = 'manuel',
    bool human = true,
    double? score,
    String? modelVersion,
  }) {
    final p = Presence(
      id: Presence.idFor(seanceId, etudiantId),
      etudiantId: etudiantId,
      seanceId: seanceId,
      statut: statut,
      methode: methode,
      timestamp: now,
      checkedByHuman: human,
      score: score,
      modelVersion: modelVersion,
    );
    batch.set(_attendanceRef.doc(p.id), p.toMap());
  }

  // ---------------------------------------------------------------------------
  // Réclamations
  // ---------------------------------------------------------------------------

  /// Dépose une réclamation (une seule en attente par séance) et prévient l'enseignant.
  Future<void> submitReclamation({
    required String etudiantId,
    required String seanceId,
    required String raison,
    required String text,
  }) {
    final alreadyPending = _reclamations.any(
      (r) =>
          r.etudiantId == etudiantId &&
          r.seanceId == seanceId &&
          r.statut == 'pending',
    );
    if (alreadyPending) return Future.value();
    final ref = _complaintsRef.doc();
    final reclamation = Reclamation(
      id: ref.id,
      etudiantId: etudiantId,
      seanceId: seanceId,
      raison: raison.trim(),
      text: text.trim(),
      dateReclamation: DateTime.now(),
    );
    final batch = _db.batch()..set(ref, reclamation.toMap());
    final seance = seanceById(seanceId);
    if (seance != null) {
      _notify(
        batch,
        userId: seance.profId,
        type: 'complaint',
        title:
            'Nouvelle réclamation — ${userById(etudiantId)?.nomComplet ?? 'Étudiant'}',
        body: 'Séance : ${seance.titre} ($raison)',
        entityId: ref.id,
      );
    }
    return batch.commit();
  }

  /// Accepte la réclamation : la présence est corrigée à « Présent ».
  Future<void> acceptReclamation(
    String reclamationId,
    String reviewerId, {
    String reviewReason = 'Réclamation acceptée — présence corrigée.',
  }) {
    final r = _pending(reclamationId);
    if (r == null) return Future.value();
    final batch = _db.batch();
    _addReview(batch, r, 'accepted', reviewerId, reviewReason);
    _addPresence(batch, r.seanceId, r.etudiantId, 'present', DateTime.now());
    _notify(
      batch,
      userId: r.etudiantId,
      type: 'decision',
      title: 'Réclamation acceptée',
      body:
          'Votre présence pour ${seanceById(r.seanceId)?.titre ?? 'la séance'} '
          'a été corrigée à Présent.',
      entityId: r.id,
    );
    return batch.commit();
  }

  Future<void> rejectReclamation(
    String reclamationId,
    String reviewerId, {
    required String reviewReason,
  }) {
    final r = _pending(reclamationId);
    if (r == null) return Future.value();
    final reason = reviewReason.trim().isEmpty
        ? 'Justificatif insuffisant.'
        : reviewReason.trim();
    final batch = _db.batch();
    _addReview(batch, r, 'rejected', reviewerId, reason);
    _notify(
      batch,
      userId: r.etudiantId,
      type: 'decision',
      title: 'Réclamation rejetée',
      body:
          'Votre réclamation pour ${seanceById(r.seanceId)?.titre ?? 'la séance'} '
          'a été rejetée : $reason',
      entityId: r.id,
    );
    return batch.commit();
  }

  // Seules les réclamations en attente se décident (pas d'effets répétés).
  Reclamation? _pending(String id) => _reclamations
      .where((r) => r.id == id && r.statut == 'pending')
      .firstOrNull;

  void _addReview(
    WriteBatch batch,
    Reclamation r,
    String statut,
    String reviewerId,
    String reason,
  ) {
    batch.update(_complaintsRef.doc(r.id), {
      'statut': statut,
      'reviewedBy': reviewerId,
      'reviewedAt': DateTime.now(),
      'reviewReason': reason,
    });
  }

  // ---------------------------------------------------------------------------
  // Alertes et consentement biométrique (Loi 09-08)
  // ---------------------------------------------------------------------------

  void _notify(
    WriteBatch batch, {
    required String userId,
    required String type,
    required String title,
    required String body,
    String? entityId,
  }) {
    final ref = _notificationsRef.doc();
    final notification = AppNotification(
      id: ref.id,
      userId: userId,
      type: type,
      title: title,
      body: body,
      entityId: entityId,
      createdAt: DateTime.now(),
    );
    batch.set(ref, notification.toMap());
  }

  Future<void> markNotificationRead(String notificationId) async {
    final unread = _notifications.any((n) => n.id == notificationId && !n.read);
    if (unread) {
      await _notificationsRef.doc(notificationId).update({'read': true});
    }
  }

  Future<void> markAllNotificationsRead(String userId) async {
    final unread = _notifications.where((n) => n.userId == userId && !n.read);
    if (unread.isEmpty) return;
    final batch = _db.batch();
    for (final n in unread) {
      batch.update(_notificationsRef.doc(n.id), {'read': true});
    }
    await batch.commit();
  }

  Future<void> toggleBiometricConsent(String userId, bool value) =>
      _usersRef.doc(userId).update({'biometricConsent': value});
}

String? _clean(String? value) {
  final v = value?.trim();
  return v == null || v.isEmpty ? null : v;
}
