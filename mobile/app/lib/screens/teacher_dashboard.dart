/// Figure 5.2 — Dashboard enseignant totalement repensé et garanti sans overflow.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/kpi_card.dart';
import '../widgets/status_badge.dart';
import 'package:flutter_svg/flutter_svg.dart';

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
    final prof = (state.currentUser?.role == 'prof'
            ? state.currentUser
            : routeUser) ??
        DemoData.profBourkoukou;

    final pendingCount = state.pendingReclamationsCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: kGold.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: SvgPicture.asset('assets/icons/custom_icon.svg', color: kGold, width: 20, height: 20),
            ),
            const SizedBox(width: 8),
            const Text(
              'Espace Enseignant',
              style: TextStyle(
                fontFamily: 'Georgia',
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Historique des séances',
            icon: const Icon(Icons.history_edu),
            onPressed: () => Navigator.pushNamed(context, '/session-history'),
          ),
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () {
              state.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
          IconButton(
            tooltip: 'Paramètres',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _homeTab(state, prof),
          _sessionsTab(state, prof),
          _studentsTab(state),
          _reclamationsTab(state, prof),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        selectedItemColor: kNavy,
        unselectedItemColor: kInkSoft,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        onTap: (i) => setState(() => _selectedIndex = i),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Accueil',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.event_outlined),
            activeIcon: Icon(Icons.event),
            label: 'Séances',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people_outline),
            activeIcon: Icon(Icons.people),
            label: 'Étudiants',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.rate_review_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              child: const Icon(Icons.rate_review),
            ),
            label: 'Réclamations',
          ),
        ],
      ),
    );
  }

  // Onglet 1 : Accueil / Séance Active & Métriques (Fig 5.2)
  Widget _homeTab(MockAppState state, User prof) {
    final activeSeance = state.activeSessionForProf(prof.id);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête Enseignant
          Container(
            color: kNavy,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: kGold.withOpacity(0.25),
                      child: Text(
                        prof.prenom.isNotEmpty ? prof.prenom[0] : 'P',
                        style: const TextStyle(
                          color: kGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prof.nomComplet,
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            '${prof.email} · ${prof.matricule ?? 'Enseignant FST'}',
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFFD6E2F0),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kGold,
                        foregroundColor: const Color(0xFF332000),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () => _showCreateSessionDialog(state, prof),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        'Créer',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Carte Séance Active ou Vue Aucune Séance
          Padding(
            padding: const EdgeInsets.all(16),
            child: activeSeance != null
                ? _buildActiveSessionCard(state, prof, activeSeance)
                : _buildNoActiveSessionCard(state, prof),
          ),
        ],
      ),
    );
  }

  Widget _buildNoActiveSessionCard(MockAppState state, User prof) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(
            color: kNavy.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kNavy.withOpacity(0.06),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.event_available, size: 42, color: kNavy),
          ),
          const SizedBox(height: 14),
          Text(
            'Prêt à démarrer un cours ?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: getInk(context),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lancez une nouvelle séance pour enregistrer la présence par Scan Facial IA, Appel Vocal STT, QR Code ou Pointage Manuel.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: kInkSoft),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () => _showCreateSessionDialog(state, prof),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text(
                'Démarrer une séance',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveSessionCard(
    MockAppState state,
    User prof,
    Seance seance,
  ) {
    final classe = state.classById(seance.classeId);
    final students = state.studentsInClass(seance.classeId);
    final presences = state.presencesForSession(seance.id);

    String statusOf(String studentId) {
      for (final p in presences) {
        if (p.etudiantId == studentId) return p.statut;
      }
      return 'absent';
    }

    final presentStudents =
        students.where((s) => statusOf(s.id) == 'present').toList();
    final absentOrLateStudents = students
        .where((s) => statusOf(s.id) == 'absent' || statusOf(s.id) == 'retard')
        .toList();

    final presentsCount = presentStudents.length;
    final absentsCount =
        students.where((s) => statusOf(s.id) == 'absent').length;
    final retardsCount =
        students.where((s) => statusOf(s.id) == 'retard').length;
    final total = students.length;
    final participation = total > 0 ? presentsCount / total : 0.0;

    final startStr =
        '${seance.debut.hour.toString().padLeft(2, '0')}:${seance.debut.minute.toString().padLeft(2, '0')}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête de la séance en cours
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: kNavy,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: kGold,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sensors, size: 12, color: Color(0xFF332000)),
                        SizedBox(width: 4),
                        Text(
                          'SÉANCE EN COURS',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF332000),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    seance.salle ?? 'Amphi A',
                    style: const TextStyle(
                      color: kGold,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                seance.titre,
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${classe?.nom ?? seance.classeId} · Début $startStr '
                '(${seance.ouverteJusquaArret ? 'Jusqu\'à arrêt' : '${seance.dureeMinutes} min'})',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: const TextStyle(color: Color(0xFFD6E2F0), fontSize: 12),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGold,
                    foregroundColor: const Color(0xFF332000),
                  ),
                  onPressed: () {
                    Navigator.pushNamed(
                      context,
                      '/session-details',
                      arguments: seance,
                    );
                  },
                  icon: const Icon(Icons.fact_check, size: 18),
                  label: const Text(
                    'Ouvrir le pointage (Scan Facial / STT / QR)',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Metrics Grid (KpiCards)
        Row(
          children: [
            Expanded(
              child: KpiCard(
                title: 'Présents',
                value: '$presentsCount',
                subtitle: 'sur $total inscrits',
                icon: Icons.check_circle,
                color: const Color(0xFF2E7D32),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: KpiCard(
                title: 'Absents',
                value: '$absentsCount',
                subtitle: 'à relancer',
                icon: Icons.cancel,
                color: const Color(0xFFC62828),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: KpiCard(
                title: 'Retards',
                value: '$retardsCount',
                subtitle: 'marqués',
                icon: Icons.access_time,
                color: const Color(0xFFF57C00),
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Participation progress
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Taux d\'assiduité en direct',
                    style: TextStyle(fontSize: 12, color: kInkSoft),
                  ),
                  Text(
                    '${(participation * 100).round()}% ($presentsCount/$total)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: getInk(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: participation,
                  backgroundColor: kLine,
                  color: kNavy,
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Split List (Fig 5.2) — Présents vs Absents & Retards
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _splitListColumn(
                title: 'Présents ($presentsCount)',
                color: const Color(0xFF2E7D32),
                icon: Icons.check_circle,
                students: presentStudents,
                statusOf: statusOf,
                emptyLabel: 'Aucun présent',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _splitListColumn(
                title: 'Absents/Retards (${absentOrLateStudents.length})',
                color: const Color(0xFFC62828),
                icon: Icons.cancel,
                students: absentOrLateStudents,
                statusOf: statusOf,
                emptyLabel: 'Aucun absent',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _splitListColumn({
    required String title,
    required Color color,
    required IconData icon,
    required List<User> students,
    required String Function(String) statusOf,
    required String emptyLabel,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 15),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 12),
            if (students.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  emptyLabel,
                  style: const TextStyle(fontSize: 11, color: kInkSoft),
                ),
              )
            else
              ...students.map((e) {
                final st = statusOf(e.id);
                return InkWell(
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/student-detail',
                    arguments: e,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: color.withValues(alpha: 0.18),
                          child: Text(
                            e.prenom.isNotEmpty ? e.prenom[0] : '?',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            e.nomComplet,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: cInk(context),
                            ),
                          ),
                        ),
                        StatusBadge(statut: st, isCompact: true),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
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
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Text(
                'Mes Séances',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: cInk(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ChoiceChip(
                        label: const Text('Toutes'),
                        selected: _sessionFilter == 'all',
                        selectedColor: kNavy,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color: _sessionFilter == 'all' ? Colors.white : getInk(context),
                        ),
                        onSelected: (_) => setState(() => _sessionFilter = 'all'),
                      ),
                      const SizedBox(width: 4),
                      ChoiceChip(
                        label: const Text('En cours'),
                        selected: _sessionFilter == 'open',
                        selectedColor: kNavy,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color: _sessionFilter == 'open' ? Colors.white : getInk(context),
                        ),
                        onSelected: (_) => setState(() => _sessionFilter = 'open'),
                      ),
                      const SizedBox(width: 4),
                      ChoiceChip(
                        label: const Text('Fermées'),
                        selected: _sessionFilter == 'closed',
                        selectedColor: kNavy,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color: _sessionFilter == 'closed' ? Colors.white : getInk(context),
                        ),
                        onSelected: (_) => setState(() => _sessionFilter = 'closed'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: sessions.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune séance dans ce filtre.',
                    style: TextStyle(color: kInkSoft),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: sessions.length,
                  itemBuilder: (context, i) {
                    final s = sessions[i];
                    final presences = state.presencesForSession(s.id);
                    final total = presences.length;
                    final presentes = presences
                        .where((p) => p.statut == 'present')
                        .length;
                    final taux = total > 0 ? (presentes / total * 100).round() : 0;
                    final classe = state.classById(s.classeId);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: s.estOuverte
                              ? cGold(context).withValues(alpha: 0.25)
                              : cNavy(context).withValues(alpha: 0.15),
                          child: Icon(
                            s.estOuverte ? Icons.play_circle : Icons.event_available,
                            color: s.estOuverte ? cGold(context) : cNavy(context),
                          ),
                        ),
                        title: Text(
                          s.titre,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: cInk(context),
                          ),
                        ),
                        subtitle: Text(
                          '${classe?.nom ?? s.classeId} · ${s.debut.day}/${s.debut.month} ${s.debut.hour.toString().padLeft(2, '0')}:${s.debut.minute.toString().padLeft(2, '0')}'
                          '${s.salle != null ? ' · ${s.salle}' : ''}',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(fontSize: 12, color: cInkSoft(context)),
                        ),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: s.estOuverte
                                    ? cGold(context).withValues(alpha: 0.25)
                                    : cLine(context).withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.estOuverte ? 'OUVERTE' : 'FERMÉE',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: s.estOuverte
                                      ? cGold(context)
                                      : cInkSoft(context),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$taux% ($presentes/$total)',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: getInk(context),
                              ),
                            ),
                          ],
                        ),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/session-details',
                            arguments: s,
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Onglet 3 : Liste des Étudiants
  Widget _studentsTab(MockAppState state) {
    final classStudentIds = _selectedClassId == 'all'
        ? null
        : state.classById(_selectedClassId)?.studentIds;

    final filtered = state.etudiants.where((e) {
      final inClass =
          classStudentIds == null || classStudentIds.contains(e.id);
      final q = _studentSearch.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          e.nomComplet.toLowerCase().contains(q) ||
          (e.matricule?.toLowerCase().contains(q) ?? false);
      return inClass && matchesSearch;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: TextField(
            onChanged: (v) => setState(() => _studentSearch = v),
            decoration: InputDecoration(
              hintText: 'Rechercher par nom ou matricule...',
              prefixIcon: Icon(Icons.search, color: cNavy(context)),
              isDense: true,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Toutes classes'),
                selected: _selectedClassId == 'all',
                selectedColor: kNavy,
                labelStyle: TextStyle(
                  fontSize: 11,
                  color: _selectedClassId == 'all' ? Colors.white : getInk(context),
                ),
                onSelected: (_) => setState(() => _selectedClassId = 'all'),
              ),
              const SizedBox(width: 6),
              ...state.classes.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(c.nom),
                    selected: _selectedClassId == c.id,
                    selectedColor: kNavy,
                    labelStyle: TextStyle(
                      fontSize: 11,
                      color: _selectedClassId == c.id ? Colors.white : getInk(context),
                    ),
                    onSelected: (_) => setState(() => _selectedClassId = c.id),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Aucun étudiant trouvé.',
                    style: TextStyle(color: kInkSoft),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final e = filtered[i];
                    final taux = (state.tauxPresenceForStudent(e.id) * 100)
                        .round();
                    final abs = state.absencesCountForStudent(e.id);
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: cNavy(context).withValues(alpha: 0.15),
                          child: Text(
                            e.prenom.isNotEmpty ? e.prenom[0] : '?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: cNavy(context),
                            ),
                          ),
                        ),
                        title: Text(
                          e.nomComplet,
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: cInk(context),
                          ),
                        ),
                        subtitle: Text(
                          '${e.groupe ?? ''} · ${e.matricule ?? ''} · $abs abs.',
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                          style: TextStyle(fontSize: 11, color: cInkSoft(context)),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$taux%',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: taux >= 75
                                    ? const Color(0xFF2E7D32)
                                    : const Color(0xFFC62828),
                              ),
                            ),
                            Icon(Icons.chevron_right, color: cInkSoft(context)),
                          ],
                        ),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/student-detail',
                            arguments: e,
                          );
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Onglet 4 : Réclamations
  Widget _reclamationsTab(MockAppState state, User prof) {
    final items = state.reclamations.where((r) {
      if (_reclamationFilter == 'pending') return r.statut == 'pending';
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          child: Row(
            children: [
              Text(
                'Réclamations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: cInk(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ChoiceChip(
                        label: Text('En attente (${state.pendingReclamationsCount})'),
                        selected: _reclamationFilter == 'pending',
                        selectedColor: kNavy,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color:
                              _reclamationFilter == 'pending' ? Colors.white : getInk(context),
                        ),
                        onSelected: (_) =>
                            setState(() => _reclamationFilter = 'pending'),
                      ),
                      const SizedBox(width: 4),
                      ChoiceChip(
                        label: const Text('Toutes'),
                        selected: _reclamationFilter == 'all',
                        selectedColor: kNavy,
                        labelStyle: TextStyle(
                          fontSize: 11,
                          color: _reclamationFilter == 'all' ? Colors.white : getInk(context),
                        ),
                        onSelected: (_) => setState(() => _reclamationFilter = 'all'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune réclamation dans ce filtre.',
                    style: TextStyle(color: kInkSoft),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  itemBuilder: (context, i) =>
                      _reclamationCard(state, prof, items[i]),
                ),
        ),
      ],
    );
  }

  Widget _reclamationCard(MockAppState state, User prof, Reclamation r) {
    final student = state.userById(r.etudiantId);
    final seance = state.seanceById(r.seanceId);

    Color badgeColor;
    String badgeText;
    switch (r.statut) {
      case 'accepted':
        badgeColor = const Color(0xFF2E7D32);
        badgeText = 'Acceptée';
        break;
      case 'rejected':
        badgeColor = const Color(0xFFC62828);
        badgeText = 'Rejetée';
        break;
      default:
        badgeColor = const Color(0xFFF57C00);
        badgeText = 'En attente';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    student?.nomComplet ?? r.etudiantId,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: cInk(context),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${seance?.titre ?? r.seanceId} · ${r.raison ?? 'Réclamation'}',
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: getInk(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              r.text,
              style: TextStyle(fontSize: 13, color: getInk(context)),
            ),
            if (r.reviewReason != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: badgeColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Décision : ${r.reviewReason}',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
            if (r.statut == 'pending') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC62828),
                        side: const BorderSide(color: Color(0xFFC62828)),
                      ),
                      onPressed: () => _showRejectDialog(state, prof, r),
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Rejeter'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2E7D32),
                      ),
                      onPressed: () {
                        state.acceptReclamation(r.id, prof.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Réclamation acceptée — présence corrigée à Présent.',
                            ),
                            backgroundColor: Color(0xFF2E7D32),
                          ),
                        );
                      },
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Accepter'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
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
            hintText: 'Ex: Absents aux deux appels...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC62828),
            ),
            onPressed: () {
              state.rejectReclamation(
                r.id,
                prof.id,
                reviewReason: reasonCtrl.text,
              );
              Navigator.pop(ctx);
            },
            child: const Text('Confirmer le rejet'),
          ),
        ],
      ),
    );
  }

  void _showCreateSessionDialog(MockAppState state, User prof) {
    final titreCtrl = TextEditingController(text: 'TD Algèbre');
    final salleCtrl = TextEditingController(text: 'Amphi B');
    String selectedClassId =
        state.classes.isNotEmpty ? state.classes.first.id : 'cl1';
    int duree = 90;
    bool openUntilStopped = false;
    int maxDuree = 180;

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
                TextField(
                  controller: titreCtrl,
                  decoration: const InputDecoration(labelText: 'Titre de la séance'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: selectedClassId,
                  decoration: const InputDecoration(labelText: 'Classe / Groupe'),
                  items: state.classes
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.nom),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setDialogState(() => selectedClassId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: salleCtrl,
                  decoration: const InputDecoration(labelText: 'Salle / Amphi'),
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Ouverte jusqu\'à arrêt manuel',
                    style: TextStyle(fontSize: 13),
                  ),
                  value: openUntilStopped,
                  onChanged: (v) => setDialogState(() => openUntilStopped = v),
                ),
                const SizedBox(height: 6),
                if (!openUntilStopped)
                  DropdownButtonFormField<int>(
                    value: duree,
                    decoration: const InputDecoration(labelText: 'Durée (minutes)'),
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
                    value: maxDuree,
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
                if (titreCtrl.text.trim().isEmpty) return;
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
              child: const Text('Démarrer la séance'),
            ),
          ],
        ),
      ),
    );
  }
}
