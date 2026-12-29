/// État partagé de l'application, synchronisé en temps réel avec Cloud Firestore.
///
/// Après la connexion, AppState écoute les collections utiles au rôle connecté
/// (un étudiant ne reçoit que ses propres présences, réclamations et alertes) et
/// en garde une copie locale : les écrans lisent ces listes de façon synchrone.
///
/// Les profils (`users`) suivent les règles Firestore : l'administration reçoit
/// tous les profils, un étudiant le sien seulement, un enseignant le sien et les
/// étudiants dont `classeId` désigne l'une de ses classes. L'enseignant ouvre donc
/// une écoute par classe affectée, rouverte ou fermée à chaque changement d'affectation.
///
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
  if (error is ArgumentError && error.name == 'groupe') {
    return 'Cette classe n\'existe plus. Rechargez la liste des classes.';
  }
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

/// Écoute des étudiants d'une classe affectée à l'enseignant connecté.
class _ClassFeed {
  late final StreamSubscription<Object?> subscription;
  List<User> students = const [];
}

class AppState extends ChangeNotifier {
  AppState({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance {
    _restoreSession();
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final List<StreamSubscription<Object?>> _subscriptions = [];
  // Enseignant : une écoute des étudiants par classe affectée (clé : id de la classe).
  final Map<String, _ClassFeed> _classFeeds = {};

  bool _sessionRestored = false;
  int _pendingSnapshots = 0;
  // Vrai dès que les premières données sont arrivées : les écoutes ouvertes ensuite
  // (changement d'affectation) ne repassent pas l'application en chargement.
  bool _loaded = false;
  // Pendant la réouverture des écoutes après un changement de rôle.
  bool _reloading = false;
  String? _startedRole;

  User? _currentUser;
  // Étudiant et enseignant : leur propre profil, tel que l'écoute le livre.
  List<User> _ownProfile = const [];
  List<User> _users = const [];
  List<Classe> _classes = const [];
  List<Seance> _seances = const [];
  Map<String, Seance> _seanceById = const {};
  List<Presence> _presences = const [];
  // Regroupées une fois par livraison : les listes demandent un total par ligne.
  Map<String, List<Presence>> _presencesBySession = const {};
  Map<String, List<Presence>> _presencesByStudent = const {};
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

  // Hôte du service IA (préférence en mémoire, modifiable dans Paramètres).
  String _aiServerHost = '192.168.110.249';
  String get aiServerHost => _aiServerHost;

  void setAiServerHost(String host) {
    // L'écran affiche « http://hôte:8000 » : on accepte cette forme et on garde l'hôte.
    final cleaned = host
        .trim()
        .replaceFirst(RegExp(r'^https?://'), '')
        .split(RegExp('[:/]'))
        .first;
    if (cleaned.isEmpty || cleaned == _aiServerHost) return;
    _aiServerHost = cleaned;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Session
  // ---------------------------------------------------------------------------

  /// Vrai quand la session est restaurée et que chaque collection écoutée a
  /// livré ses données une première fois.
  bool get ready => _sessionRestored && !_reloading && _pendingSnapshots == 0;

  User? get currentUser => _currentUser;

  // Une écoute interrompue ne reprend pas seule : sans message, l'écran paraîtrait juste vide.
  String? _syncError;
  String? get syncError => _syncError;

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
    final me = User.fromMap(uid, data);
    _currentUser = me;
    _startedRole = me.role;
    final staff = me.role != 'etudiant';

    if (me.role == 'admin') {
      // L'administration lit tous les profils.
      _listen('users', _usersRef, User.fromMap, (list) {
        _users = list;
        _adoptOwnProfile(uid, userById(uid));
      });
    } else {
      // Les règles n'autorisent un étudiant qu'à lire son propre document (jamais en
      // liste) ; un enseignant y ajoute les étudiants de ses classes (_reconcileClassFeeds).
      _listenTo(
        'users',
        _usersRef.doc(uid).snapshots().map((doc) {
          final data = doc.data();
          return List<User>.unmodifiable([
            if (data != null) User.fromMap(doc.id, data),
          ]);
        }),
        (list) {
          _ownProfile = list;
          _publishUsers();
          _adoptOwnProfile(uid, list.firstOrNull);
        },
      );
    }
    _listen('classes', _classesRef, Classe.fromMap, (l) {
      _classes = l;
      if (_startedRole == 'prof') _reconcileClassFeeds(uid);
    });
    _listen('sessions', _sessionsRef, Seance.fromMap, _setSeances);
    // Les règles limitent un étudiant à ses documents : ses requêtes filtrent sur son uid.
    _listen(
      'attendance',
      staff
          ? _attendanceRef
          : _attendanceRef.where('etudiantId', isEqualTo: uid),
      Presence.fromMap,
      _setPresences,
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

  // Profil de l'utilisateur connecté, tel que l'écoute le voit.
  void _adoptOwnProfile(String uid, User? me) {
    _currentUser = me;
    if (me == null) {
      // Profil supprimé par l'administration : la session s'arrête.
      scheduleMicrotask(signOut);
    } else if (me.role != _startedRole) {
      // Le rôle décide des écoutes ouvertes (et des règles qui les autorisent) : on les rouvre.
      scheduleMicrotask(() => _restart(uid));
    }
  }

  Future<void> _restart(String uid) async {
    // Session arrêtée, ou rôle déjà pris en compte par une réouverture précédente.
    if (_currentUser == null ||
        _currentUser!.id != uid ||
        _currentUser!.role == _startedRole) {
      return;
    }
    _reloading = true;
    notifyListeners();
    _stop();
    try {
      if (!await _start(uid)) await signOut();
    } catch (e) {
      debugPrint('Écoutes non rouvertes : $e');
      await signOut();
    } finally {
      _reloading = false;
      notifyListeners();
    }
  }

  // Enseignant : une requête par classe affectée. Les filtres role + classeId sont ceux que
  // les règles exigent pour autoriser la lecture ; un filtre `in` sur plusieurs classes
  // ne le démontrerait pas. Rappelée à chaque changement de `classes` : une classe quittée
  // est fermée et ses étudiants quittent le cache, une classe nouvelle est ouverte.
  void _reconcileClassFeeds(String uid) {
    final assigned = {
      for (final c in _classes)
        if (c.profIds.contains(uid)) c.id,
    };
    for (final id in _classFeeds.keys.toList()) {
      if (!assigned.contains(id)) _classFeeds.remove(id)!.subscription.cancel();
    }
    for (final id in assigned) {
      if (_classFeeds.containsKey(id)) continue;
      final feed = _ClassFeed();
      _classFeeds[id] = feed;
      feed.subscription = _subscribe(
        'users (classe $id)',
        _snapshots(
          _usersRef
              .where('role', isEqualTo: 'etudiant')
              .where('classeId', isEqualTo: id),
          User.fromMap,
        ),
        (students) {
          feed.students = students;
          _publishUsers();
        },
        // Accès retiré en cours d'écoute (permission-denied) : l'écoute est terminée,
        // ses étudiants quittent le cache. Elle sera rouverte si `classes` change à nouveau.
        onFailed: () {
          feed.subscription.cancel();
          if (identical(_classFeeds[id], feed)) _classFeeds.remove(id);
          _publishUsers();
        },
      );
    }
    _publishUsers();
  }

  // Étudiant et enseignant : profil propre + étudiants des classes écoutées (un étudiant
  // n'est que dans une classe ; en plein transfert il peut apparaître dans deux, une seule fois ici).
  void _publishUsers() {
    final byId = <String, User>{
      for (final feed in _classFeeds.values)
        for (final u in feed.students) u.id: u,
      for (final u in _ownProfile) u.id: u,
    };
    _users = List.unmodifiable(byId.values);
  }

  void _setSeances(List<Seance> list) {
    _seances = list;
    _seanceById = {for (final s in list) s.id: s};
  }

  void _setPresences(List<Presence> list) {
    _presences = list;
    _presencesBySession = {};
    _presencesByStudent = {};
    for (final p in list) {
      (_presencesBySession[p.seanceId] ??= []).add(p);
      (_presencesByStudent[p.etudiantId] ??= []).add(p);
    }
  }

  Stream<List<T>> _snapshots<T>(
    Query<_Json> query,
    T Function(String id, _Json data) fromMap,
  ) {
    return query.snapshots().map(
      (snapshot) => List<T>.unmodifiable([
        for (final doc in snapshot.docs) ?_parse(doc, fromMap),
      ]),
    );
  }

  // Un document mal formé est ignoré : il ne doit pas vider la liste de tout le monde.
  T? _parse<T>(
    QueryDocumentSnapshot<_Json> doc,
    T Function(String id, _Json data) fromMap,
  ) {
    try {
      return fromMap(doc.id, doc.data());
    } catch (e) {
      debugPrint('Document ${doc.reference.path} ignoré : $e');
      return null;
    }
  }

  void _listen<T>(
    String name,
    Query<_Json> query,
    T Function(String id, _Json data) fromMap,
    void Function(List<T> items) onData,
  ) => _listenTo(name, _snapshots(query, fromMap), onData);

  void _listenTo<T>(
    String name,
    Stream<List<T>> source,
    void Function(List<T> items) onData,
  ) => _subscriptions.add(_subscribe(name, source, onData));

  // Écoute une source ; tant que les premières données n'ont pas toutes été livrées,
  // chaque écoute compte dans `ready`. Une erreur compte comme une livraison, pour ne
  // jamais bloquer l'application en chargement.
  StreamSubscription<List<T>> _subscribe<T>(
    String name,
    Stream<List<T>> source,
    void Function(List<T> items) onData, {
    void Function()? onFailed,
  }) {
    var waiting = !_loaded;
    void arrived() {
      if (waiting) {
        _pendingSnapshots--;
        waiting = false;
        if (_pendingSnapshots == 0) _loaded = true;
      }
      notifyListeners();
    }

    if (waiting) _pendingSnapshots++;
    return source.listen(
      (items) {
        onData(items);
        arrived();
      },
      onError: (Object e) {
        debugPrint('Écoute Firestore "$name" interrompue : $e');
        if (onFailed == null) {
          _syncError = errorMessage(e);
        } else {
          onFailed();
        }
        arrived();
      },
    );
  }

  void _stop() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _subscriptions.clear();
    for (final feed in _classFeeds.values) {
      feed.subscription.cancel();
    }
    _classFeeds.clear();
    _pendingSnapshots = 0;
    _loaded = false;
    _startedRole = null;
    _currentUser = null;
    _ownProfile = const [];
    _users = const [];
    _classes = const [];
    _setSeances(const []);
    _setPresences(const []);
    _reclamations = const [];
    _notifications = const [];
    _syncError = null;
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
  Seance? seanceById(String id) => _seanceById[id];

  // Séance ouverte : un étudiant pas encore pointé y est « absent », elle ne compte pas.
  Iterable<Presence> _settled(Iterable<Presence> records) =>
      records.where((p) => seanceById(p.seanceId)?.estOuverte != true);

  double globalAttendanceRate() => attendanceRate(_settled(_presences));

  int get pendingReclamationsCount =>
      _reclamations.where((r) => r.statut == 'pending').length;

  int get consentedStudentsCount =>
      etudiants.where((e) => e.biometricConsent).length;

  List<Seance> sessionsForProf(String profId) =>
      _seances.where((s) => s.profId == profId).toList()
        ..sort((a, b) => b.debut.compareTo(a.debut));

  Seance? activeSessionForProf(String profId) =>
      _seances.where((s) => s.profId == profId && s.estOuverte).firstOrNull;

  /// Étudiants rattachés à la classe (classeId). Un enseignant n'a en cache que les
  /// étudiants de ses classes : pour une autre classe, la liste est vide.
  List<User> studentsInClass(String classId) =>
      etudiants.where((u) => _classeIdOf(u) == classId).toList();

  /// Étudiants d'une séance. Fermée, elle ne garde que ceux qui y ont une présence (la
  /// fermeture en écrit une pour chacun) : un étudiant arrivé depuis n'y est pas absent.
  List<User> studentsInSession(Seance seance) {
    if (seance.estOuverte) return studentsInClass(seance.classeId);
    final marked = {
      for (final p in presencesForSession(seance.id)) p.etudiantId,
    };
    return etudiants.where((u) => marked.contains(u.id)).toList();
  }

  // classeId du profil ; à défaut (profil d'avant la migration), la classe que son groupe nomme.
  String? _classeIdOf(User u) =>
      u.classeId ?? _classes.where((c) => c.nom == u.groupe).firstOrNull?.id;

  // La classe portant ce nom (ce que saisissent les écrans) ; null sans nom.
  // Une classe introuvable est une erreur : mieux vaut échouer que d'écrire un profil
  // sans classeId, que les règles refusent et dont l'enseignant ne verrait pas l'étudiant.
  Classe? _classNamed(String? nom) {
    if (nom == null) return null;
    final classe = _classes.where((c) => c.nom == nom).firstOrNull;
    if (classe == null) {
      throw ArgumentError.value(
        nom,
        'groupe',
        'Aucune classe ne porte ce nom.',
      );
    }
    return classe;
  }

  List<Presence> presencesForSession(String seanceId) =>
      _presencesBySession[seanceId] ?? const [];

  Presence? presenceFor(String seanceId, String etudiantId) =>
      presencesForSession(seanceId)
          .where((p) => p.etudiantId == etudiantId)
          .firstOrNull;

  /// De la séance la plus récente à la plus ancienne : une correction tardive ne
  /// déplace pas la ligne.
  List<Presence> presencesForStudent(String studentId) {
    DateTime dateOf(Presence p) => seanceById(p.seanceId)?.debut ?? p.timestamp;
    return [...?_presencesByStudent[studentId]]
      ..sort((a, b) => dateOf(b).compareTo(dateOf(a)));
  }

  double tauxPresenceForStudent(String studentId) =>
      attendanceRate(_settled(_presencesByStudent[studentId] ?? const []));

  int absencesCountForStudent(String studentId) =>
      _settled(_presencesByStudent[studentId] ?? const [])
          .where((p) => p.statut == 'absent')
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
    // Classe vérifiée avant de créer le compte de connexion : pas de compte sans profil.
    final classe = role == 'etudiant' ? _classNamed(groupe) : null;
    final uid = await _createAccount(email.trim(), password);
    final user = User(
      id: uid,
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: email.trim(),
      role: role,
      groupe: classe?.nom,
      classeId: classe?.id,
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

  /// Met à jour un profil (l'email de connexion ne change pas). Le groupe saisi
  /// désigne la classe : classeId et groupe sont réécrits ensemble, comme l'exigent les règles.
  Future<void> updateUser(User updated) async {
    // Seuls les étudiants ont une classe (même règle qu'à la création).
    final classe = updated.role == 'etudiant'
        ? _classNamed(updated.groupe)
        : null;
    final user = updated.copyWith(
      groupe: classe?.nom,
      clearGroupe: classe == null,
      classeId: classe?.id,
      clearClasseId: classe == null,
    );
    final batch = _db.batch()..set(_usersRef.doc(user.id), user.toMap());
    _syncMembership(batch, user);
    await batch.commit();
  }

  // L'appartenance suit User.classeId : un étudiant est dans exactement la classe qu'il
  // désigne ; seuls les profs restent dans profIds. Classe.studentIds en est le miroir.
  void _syncMembership(WriteBatch batch, User u) {
    final classeId = u.role == 'etudiant' ? u.classeId : null;
    for (final c in _classes) {
      final belongs = c.id == classeId;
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

  /// Fixe l'effectif d'une classe ; classeId et groupe des étudiants suivent.
  Future<void> updateClassRoster(
    String classId, {
    required List<String> studentIds,
    List<String>? profIds,
  }) {
    final classe = classById(classId);
    if (classe == null) return Future.value();
    // Les ajoutés rejoignent cette classe (et quittent l'ancienne), les retirés n'ont plus de classe.
    final classeOf = {
      for (final u in etudiants)
        u.id: classById(
          (studentIds.contains(u.id)
                  ? classId
                  : (_classeIdOf(u) == classId ? null : _classeIdOf(u))) ??
              '',
        ),
    };
    final batch = _db.batch();
    for (final u in etudiants) {
      final target = classeOf[u.id];
      if (target?.id != u.classeId || target?.nom != u.groupe) {
        batch.update(_usersRef.doc(u.id), {
          'classeId': target?.id,
          'groupe': target?.nom,
        });
      }
    }
    // Chaque classe garde exactement les étudiants dont classeId la désigne.
    for (final c in _classes) {
      batch.update(_classesRef.doc(c.id), {
        'studentIds': [
          for (final u in etudiants)
            if (classeOf[u.id]?.id == c.id) u.id,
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
  /// Score null : étudiant coché à la main, que l'IA n'a pas reconnu.
  Future<void> applyBatchPresences({
    required String seanceId,
    required Map<String, double?> validatedStudentScores,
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

  /// Dépose une réclamation (une seule en attente par séance).
  Future<void> submitReclamation({
    required String etudiantId,
    required String seanceId,
    required String raison,
    required String text,
  }) async {
    final alreadyPending = _reclamations.any(
      (r) =>
          r.etudiantId == etudiantId &&
          r.seanceId == seanceId &&
          r.statut == 'pending',
    );
    if (alreadyPending) return;
    final reclamation = Reclamation(
      id: '',
      etudiantId: etudiantId,
      seanceId: seanceId,
      raison: raison.trim(),
      text: text.trim(),
      dateReclamation: DateTime.now(),
    );
    await _complaintsRef.add(reclamation.toMap());
  }

  /// Accepte la réclamation : la présence est corrigée à « Présent ».
  Future<void> acceptReclamation(String reclamationId, String reviewerId) {
    final r = _pending(reclamationId);
    if (r == null) return Future.value();
    final batch = _db.batch();
    _addReview(
      batch,
      r,
      'accepted',
      reviewerId,
      'Réclamation acceptée — présence corrigée.',
    );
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
