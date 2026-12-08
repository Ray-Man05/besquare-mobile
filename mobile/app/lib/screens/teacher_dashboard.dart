library;

/// Figure 5.2 — Tableau de bord enseignant : séance en cours, séances, étudiants, réclamations.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import '../widgets/ui.dart';
import '../widgets/app_icons.dart';

class TeacherDashboard extends StatefulWidget {
  const TeacherDashboard({super.key});

  @override
  State<TeacherDashboard> createState() => _TeacherDashboardState();
}

class _TeacherDashboardState extends State<TeacherDashboard> {
  int _selectedIndex = 0;
  String _studentSearch = '';
  String _selectedClassId = 'all';
  String _reclamationFilter = 'pending'; // 'pending' | 'all'
  String _sessionFilter = 'all'; // 'all' | 'open' | 'closed'

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final routeUser = ModalRoute.of(context)?.settings.arguments as User?;
    final prof =
        (state.currentUser?.role == 'prof' ? state.currentUser : routeUser) ??
        DemoData.profBourkoukou;

    // Uniquement les réclamations portant sur les séances de cet enseignant.
    final reclamations = state.reclamations
        .where((r) => state.seanceById(r.seanceId)?.profId == prof.id)
        .toList();
    final pendingCount = reclamations
        .where((r) => r.statut == 'pending')
        .length;

    Widget reclamationsIcon(IconData icon) => Badge(
      isLabelVisible: pendingCount > 0,
      label: Text('$pendingCount'),
      child: Icon(icon),
    );

    return Scaffold(
      appBar: AppBar(
        // Réduit le titre au lieu de le tronquer sur les écrans de 360 dp.
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Espace Enseignant'),
        ),
        actions: [
          HeaderIconButton(
            icon: AppIcons.clockCounterClockwise,
            tooltip: 'Historique des séances',
            onPressed: () => Navigator.pushNamed(context, '/session-history'),
          ),
          const SizedBox(width: 8),
          HeaderIconButton(
            icon: AppIcons.gearSix,
            tooltip: 'Paramètres',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
          const SizedBox(width: 8),
          HeaderIconButton(
            icon: AppIcons.signOut,
            tooltip: 'Déconnexion',
            onPressed: () {
              state.logout();
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (_) => false,
              );
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _homeTab(state, prof),
          _sessionsTab(state, prof),
          _studentsTab(state),
          _reclamationsTab(state, prof, reclamations, pendingCount),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _selectedIndex,
        onSelected: (i) => setState(() => _selectedIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(AppIcons.house),
            selectedIcon: Icon(AppIcons.houseFill),
            label: 'Accueil',
          ),
          const NavigationDestination(
            icon: Icon(AppIcons.calendarBlank),
            selectedIcon: Icon(AppIcons.calendarBlankFill),
            label: 'Séances',
          ),
          const NavigationDestination(
            icon: Icon(AppIcons.usersThree),
            selectedIcon: Icon(AppIcons.usersThreeFill),
            label: 'Étudiants',
          ),
          NavigationDestination(
            icon: reclamationsIcon(AppIcons.chatCircleText),
            selectedIcon: reclamationsIcon(AppIcons.chatCircleTextFill),
            label: 'Réclamations',
          ),
        ],
      ),
    );
  }

  // Onglet 1 : Accueil / Séance active & métriques (Fig 5.2)
  Widget _homeTab(MockAppState state, User prof) {
    final activeSeance = state.activeSessionForProf(prof.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _profHeader(state, prof),
        const SizedBox(height: 24),
        if (activeSeance != null)
          ..._activeSession(state, activeSeance)
        else
          AppCard(
            padding: EdgeInsets.zero,
            child: EmptyStateWidget(
              title: 'Prêt à démarrer un cours ?',
              description: 'Lancez une séance pour enregistrer la présence par Scan Facial IA, Appel Vocal STT, QR Code ou Pointage Manuel.',
              buttonLabel: 'Démarrer une séance',
              onButtonPressed: () => _showCreateSessionDialog(state, prof),
            ),
          ),
      ],
    );
  }

  Widget _profHeader(MockAppState state, User prof) {
    return Row(
      children: [
        InitialAvatar(
          name: prof.nomComplet.replaceFirst('Prof. ', ''),
          size: 40,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                prof.nomComplet,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -0.3,
                  color: cInk(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${prof.email} · ${prof.matricule ?? 'Enseignant FST'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: kMonoFont,
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: -0.2,
                  color: cInkSoft(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Secondaire : la carte héro porte l'action principale. Zone tactile 48 dp, visuel 40 dp.
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            minimumSize: const Size(0, 40),
            tapTargetSize: MaterialTapTargetSize.padded,
          ),
          onPressed: () => _showCreateSessionDialog(state, prof),
          icon: const Icon(AppIcons.plus, size: 18),
          label: const Text('Créer'),
        ),
      ],
    );
  }

  List<Widget> _activeSession(MockAppState state, Seance seance) {
    final classe = state.classById(seance.classeId);
    final students = state.studentsInClass(seance.classeId);
    final statusById = {
      for (final p in state.presencesForSession(seance.id))
        p.etudiantId: p.statut,
    };
    String statusOf(String studentId) => statusById[studentId] ?? 'absent';

    final presents = students
        .where((s) => statusOf(s.id) == 'present')
        .toList();
    final absentsOrLate = students
        .where((s) => statusOf(s.id) == 'absent' || statusOf(s.id) == 'retard')
        .toList();
    final total = students.length;
    final rate = total > 0 ? presents.length / total : 0.0;
    final soft = Colors.white.withValues(alpha: 0.78);

    return [
      HeroCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                dotTag('SÉANCE EN COURS', dot: kAccent, color: kAccent),
                if (seance.salle != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      seance.salle!,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: soft,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            Text(
              seance.titre,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w300,
                letterSpacing: -0.6,
                height: 1.15,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text.rich(
              TextSpan(
                text: '${classe?.nom ?? seance.classeId} · ',
                children: [
                  TextSpan(
                    text:
                        'Début ${fmtTime(seance.debut)} · '
                        '${seance.ouverteJusquaArret ? 'Jusqu\'à arrêt' : '${seance.dureeMinutes} min'}',
                    style: const TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 12,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: soft,
              ),
            ),
            const SizedBox(height: 20),
            heroRate(
              rate: rate,
              label: 'Taux d\'assiduité en direct',
              meta: '${presents.length}/$total présents · seuil 75%',
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: kPrimary,
                ),
                onPressed: () => Navigator.pushNamed(
                  context,
                  '/session-details',
                  arguments: seance,
                ),
                child: const Text(
                  'Ouvrir le pointage',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Répartition de l\'appel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w300,
                      color: cInk(context),
                    ),
                  ),
                ),
                Text(
                  '$total inscrits',
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: cInkSoft(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            PresenceBreakdown(
              counts: PresenceBreakdown.count(
                students.map((s) => statusOf(s.id)),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 24),
      _studentListCard(
        title: 'Présents',
        students: presents,
        statusOf: statusOf,
        emptyLabel: 'Aucun présent pour le moment.',
      ),
      const SizedBox(height: 12),
      _studentListCard(
        title: 'Absents & retards',
        students: absentsOrLate,
        statusOf: statusOf,
        emptyLabel: 'Aucun absent ni retard.',
      ),
    ];
  }

  Widget _studentListCard({
    required String title,
    required List<User> students,
    required String Function(String) statusOf,
    required String emptyLabel,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
              ),
              Text(
                '${students.length}',
                style: TextStyle(
                  fontFamily: kMonoFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: cInkSoft(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (students.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                emptyLabel,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: cInkSoft(context),
                ),
              ),
            )
          else
            for (final (i, e) in students.indexed) ...[
              if (i > 0) const Divider(),
              InkWell(
                onTap: () => Navigator.pushNamed(
                  context,
                  '/student-detail',
                  arguments: e,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      InitialAvatar(name: e.nomComplet, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          e.nomComplet,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w300,
                            color: cInk(context),
                          ),
                        ),
                      ),
                      // « Présent » serait redondant dans la liste des présents.
                      if (statusOf(e.id) != 'present') ...[
                        const SizedBox(width: 8),
                        StatusBadge(statut: statusOf(e.id), isCompact: true),
                      ],
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }

  // Onglet 2 : Mes Séances
  Widget _sessionsTab(MockAppState state, User prof) {
    final allSessions = state.sessionsForProf(prof.id);
    final sessions = allSessions.where((s) {
      if (_sessionFilter == 'open') return s.estOuverte;
      if (_sessionFilter == 'closed') return s.estFermee;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SectionHeader(
            title: 'Mes Séances',
            subtitle: '${allSessions.length} séance(s) au total',
            large: true,
          ),
        ),
        FilterPills(
          options: const [
            ('all', 'Toutes'),
            ('open', 'En cours'),
            ('closed', 'Fermées'),
          ],
          selected: _sessionFilter,
          onSelected: (k) => setState(() => _sessionFilter = k),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: sessions.isEmpty
              ? const SingleChildScrollView(
                  child: EmptyStateWidget(
                    title: 'Aucune séance',
                    description: 'Aucune séance dans ce filtre.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: sessions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _sessionCard(state, sessions[i]),
                ),
        ),
      ],
    );
  }

  Widget _sessionCard(MockAppState state, Seance s) {
    final presences = state.presencesForSession(s.id);
    final total = presences.length;
    final presentes = presences.where((p) => p.statut == 'present').length;
    final taux = total > 0 ? presentes / total : 0.0;
    final classe = state.classById(s.classeId);

    return AppCard(
      onTap: () =>
          Navigator.pushNamed(context, '/session-details', arguments: s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w300,
                        color: cInk(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        text: '${classe?.nom ?? s.classeId} · ',
                        children: [
                          TextSpan(
                            text: fmtDateTime(s.debut),
                            style: const TextStyle(
                              fontFamily: kMonoFont,
                              fontSize: 11,
                              letterSpacing: -0.2,
                            ),
                          ),
                          if (s.salle != null) TextSpan(text: ' · ${s.salle}'),
                        ],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.35,
                        color: cInkSoft(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  dotTag(
                    s.estOuverte ? 'En cours' : 'Fermée',
                    dot: s.estOuverte ? cSuccess(context) : null,
                  ),
                  const SizedBox(height: 6),
                  rateMeter(context, taux),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          PresenceBreakdown(
            counts: PresenceBreakdown.count(presences.map((p) => p.statut)),
            height: 4,
          ),
        ],
      ),
    );
  }

  // Onglet 3 : Liste des étudiants
  Widget _studentsTab(MockAppState state) {
    final selectedClass = _selectedClassId == 'all'
        ? null
        : state.classById(_selectedClassId);
    final classStudentIds = selectedClass?.studentIds;
    final q = _studentSearch.trim().toLowerCase();

    final filtered = state.etudiants.where((e) {
      final inClass = classStudentIds == null || classStudentIds.contains(e.id);
      final matchesSearch =
          q.isEmpty ||
          e.nomComplet.toLowerCase().contains(q) ||
          (e.matricule?.toLowerCase().contains(q) ?? false);
      return inClass && matchesSearch;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: TextField(
            onChanged: (v) => setState(() => _studentSearch = v),
            decoration: const InputDecoration(
              hintText: 'Rechercher par nom ou matricule…',
              prefixIcon: Icon(AppIcons.magnifyingGlass, size: 20),
            ),
          ),
        ),
        FilterPills(
          options: [
            ('all', 'Toutes classes'),
            for (final c in state.classes) (c.id, c.nom),
          ],
          selected: _selectedClassId,
          onSelected: (k) => setState(() => _selectedClassId = k),
        ),
        const SizedBox(height: 12),
        if (selectedClass != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${selectedClass.code} · ${filtered.length} étudiant(s)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.2,
                      color: cInkSoft(context),
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    '/class-detail',
                    arguments: selectedClass,
                  ),
                  child: const Text('Voir la classe'),
                ),
              ],
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? const SingleChildScrollView(
                  child: EmptyStateWidget(
                    title: 'Aucun étudiant trouvé',
                    description: 'Essayez un autre nom, matricule ou classe.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _studentRow(state, filtered[i]),
                ),
        ),
      ],
    );
  }

  Widget _studentRow(MockAppState state, User e) {
    final abs = state.absencesCountForStudent(e.id);

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () =>
          Navigator.pushNamed(context, '/student-detail', arguments: e),
      child: Row(
        children: [
          InitialAvatar(name: e.nomComplet),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.nomComplet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                    text: e.groupe != null ? '${e.groupe} · ' : null,
                    children: [
                      TextSpan(
                        text: [?e.matricule, '$abs abs.'].join(' · '),
                        style: const TextStyle(
                          fontFamily: kMonoFont,
                          fontSize: 11,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: cInkSoft(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          rateMeter(context, state.tauxPresenceForStudent(e.id)),
        ],
      ),
    );
  }

  // Onglet 4 : Réclamations (séances de cet enseignant uniquement)
  Widget _reclamationsTab(
    MockAppState state,
    User prof,
    List<Reclamation> reclamations,
    int pendingCount,
  ) {
    final items = _reclamationFilter == 'pending'
        ? reclamations.where((r) => r.statut == 'pending').toList()
        : reclamations;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: SectionHeader(
            title: 'Réclamations',
            subtitle: 'Contestations sur vos séances',
            large: true,
          ),
        ),
        FilterPills(
          options: [
            ('pending', 'En attente ($pendingCount)'),
            ('all', 'Toutes (${reclamations.length})'),
          ],
          selected: _reclamationFilter,
          onSelected: (k) => setState(() => _reclamationFilter = k),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: items.isEmpty
              ? const SingleChildScrollView(
                  child: EmptyStateWidget(
                    title: 'Aucune réclamation',
                    description: 'Aucune réclamation dans ce filtre.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) =>
                      _reclamationCard(state, prof, items[i]),
                ),
        ),
      ],
    );
  }

  Widget _reclamationCard(MockAppState state, User prof, Reclamation r) {
    final student = state.userById(r.etudiantId);
    final seance = state.seanceById(r.seanceId);
    final style = reclamationStyle(context, r.statut);
    final name = student?.nomComplet ?? r.etudiantId;
    final danger = cDanger(context);
    final soft = cInkSoft(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: student == null
                ? null
                : () => Navigator.pushNamed(
                    context,
                    '/student-detail',
                    arguments: student,
                  ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  InitialAvatar(name: name, size: 40),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w300,
                            color: cInk(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${seance?.titre ?? r.seanceId} · ${r.raison ?? 'Réclamation'}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w400,
                            color: cInkSoft(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tag(
                    icon: style.icon,
                    color: style.color,
                    label: style.label,
                    dense: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            r.text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              height: 1.45,
              color: cInk(context),
            ),
          ),
          // Décision en texte simple : la pastille porte déjà le statut (pas d'encadré imbriqué).
          if (r.reviewReason != null) ...[
            const SizedBox(height: 8),
            Text(
              'Décision : ${r.reviewReason}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                height: 1.45,
                color: soft,
              ),
            ),
          ],
          if (seance != null) ...[
            const SizedBox(height: 4),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () => Navigator.pushNamed(
                context,
                '/session-details',
                arguments: seance,
              ),
              child: const Text('Voir la séance'),
            ),
          ],
          if (r.statut == 'pending') ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: danger,
                      side: BorderSide(
                        color: danger.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                    ),
                    onPressed: () => _showRejectDialog(state, prof, r),
                    child: const Text('Rejeter'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      state.acceptReclamation(r.id, prof.id);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Réclamation acceptée — présence corrigée à Présent.',
                          ),
                        ),
                      );
                    },
                    child: const Text('Accepter'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _showRejectDialog(MockAppState state, User prof, Reclamation r) {
    final reasonCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rejeter la réclamation'),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Motif du rejet',
            hintText: 'Ex : absent aux deux appels…',
            alignLabelWithHint: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: cDangerSoft(ctx),
              foregroundColor: cDanger(ctx),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              state.rejectReclamation(
                r.id,
                prof.id,
                reviewReason: reasonCtrl.text,
              );
              Navigator.pop(ctx);
            },
            child: const Text('Rejeter'),
          ),
        ],
      ),
    );
  }

  void _showCreateSessionDialog(MockAppState state, User prof) {
    if (state.classes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Aucune classe disponible : demandez à l\'administration d\'en créer une.',
          ),
        ),
      );
      return;
    }

    final titreCtrl = TextEditingController(text: 'TD Algèbre');
    final salleCtrl = TextEditingController(text: 'Amphi B');
    String selectedClassId = state.classes.first.id;
    int duree = 90;
    bool openUntilStopped = false;
    int maxDuree = 180;
    bool titreMissing = false;
    final enCours = state.activeSessionForProf(prof.id);

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Créer une séance'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (enCours != null) ...[
                  InfoBanner(
                    color: cWarning(ctx),
                    background: cWarningSoft(ctx),
                    text:
                        'La séance en cours « ${enCours.titre} » sera fermée '
                        'et ses absents notifiés.',
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: titreCtrl,
                  decoration: InputDecoration(
                    labelText: 'Titre de la séance',
                    errorText: titreMissing
                        ? 'Le titre est obligatoire.'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedClassId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Classe / Groupe',
                  ),
                  items: [
                    for (final c in state.classes)
                      DropdownMenuItem(
                        value: c.id,
                        child: Text(c.nom, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedClassId = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: salleCtrl,
                  decoration: const InputDecoration(labelText: 'Salle / Amphi'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Ouverte jusqu\'à arrêt manuel'),
                  value: openUntilStopped,
                  onChanged: (v) => setDialogState(() => openUntilStopped = v),
                ),
                const SizedBox(height: 8),
                if (!openUntilStopped)
                  DropdownButtonFormField<int>(
                    initialValue: duree,
                    decoration: const InputDecoration(
                      labelText: 'Durée (minutes)',
                    ),
                    items: const [
                      DropdownMenuItem(value: 60, child: Text('60 min')),
                      DropdownMenuItem(value: 90, child: Text('90 min')),
                      DropdownMenuItem(value: 120, child: Text('120 min')),
                      DropdownMenuItem(value: 180, child: Text('180 min')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => duree = v);
                    },
                  )
                else
                  DropdownButtonFormField<int>(
                    initialValue: maxDuree,
                    decoration: const InputDecoration(
                      labelText: 'Limite maximale (minutes)',
                    ),
                    items: const [
                      DropdownMenuItem(value: 180, child: Text('180 min')),
                      DropdownMenuItem(value: 240, child: Text('240 min')),
                      DropdownMenuItem(value: 300, child: Text('300 min')),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => maxDuree = v);
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (titreCtrl.text.trim().isEmpty) {
                  setDialogState(() => titreMissing = true);
                  return;
                }
                HapticFeedback.lightImpact();
                final created = state.createSession(
                  titre: titreCtrl.text,
                  classeId: selectedClassId,
                  profId: prof.id,
                  dureeMinutes: openUntilStopped ? maxDuree : duree,
                  maxDureeMinutes: maxDuree,
                  salle: salleCtrl.text,
                  ouverteJusquaArret: openUntilStopped,
                );
                Navigator.pop(ctx);
                Navigator.pushNamed(
                  context,
                  '/session-details',
                  arguments: created,
                );
              },
              child: const Text('Démarrer'),
            ),
          ],
        ),
      ),
    );
  }
}
