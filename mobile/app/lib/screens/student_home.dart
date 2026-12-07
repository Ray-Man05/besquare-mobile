/// Dashboard étudiant avec 3 onglets fonctionnels : Présences, Réclamations, Alertes & Profil.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/kpi_card.dart';
import '../widgets/status_badge.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final routeUser = ModalRoute.of(context)?.settings.arguments as User?;
    final studentTarget = (state.currentUser?.role == 'etudiant'
            ? state.currentUser
            : routeUser) ??
        DemoData.etudiant1;

    final student = state.userById(studentTarget.id) ?? studentTarget;
    final unreadCount = state.unreadNotificationsCount(student.id);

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
              child: const Icon(Icons.school, color: kGold, size: 20),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: const Text(
                'Mon Espace Étudiant',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        actions: [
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
          _presencesTab(state, student),
          _reclamationsTab(state, student),
          _alertsAndProfileTab(state, student),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: kNavy,
        unselectedItemColor: kInkSoft,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        unselectedLabelStyle: const TextStyle(fontSize: 11),
        onTap: (i) => setState(() => _selectedIndex = i),
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.insert_chart_outlined),
            activeIcon: Icon(Icons.insert_chart),
            label: 'Présences',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            activeIcon: Icon(Icons.chat_bubble),
            label: 'Réclamations',
          ),
          BottomNavigationBarItem(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            activeIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications),
            ),
            label: 'Alertes & Profil',
          ),
        ],
      ),
    );
  }

  // Onglet 1 : Présences & Statistiques personnelles
  Widget _presencesTab(MockAppState state, User student) {
    final presences = state.presencesForStudent(student.id);
    final taux = state.tauxPresenceForStudent(student.id);
    final absences = state.absencesCountForStudent(student.id);
    final retards = state.retardsCountForStudent(student.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carte d'accueil étudiant
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kNavy,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: kGold.withOpacity(0.25),
                  child: Text(
                    student.prenom.isNotEmpty ? student.prenom[0] : '?',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: kGold,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bonjour, ${student.prenom}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${student.groupe ?? 'Étudiant FST'} · Matricule: ${student.matricule ?? student.id}',
                        style: const TextStyle(fontSize: 12, color: Color(0xFFD6E2F0)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Statistiques de présence',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: getInk(context),
            ),
          ),
          const SizedBox(height: 10),

          // Grid KPI
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  title: 'Taux de présence',
                  value: '${(taux * 100).round()}%',
                  subtitle: 'Global',
                  icon: Icons.check_circle,
                  color: kNavy,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiCard(
                  title: 'Absences',
                  value: '$absences',
                  subtitle: 'Manquées',
                  icon: Icons.cancel,
                  color: const Color(0xFFC62828),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KpiCard(
                  title: 'Retards',
                  value: '$retards',
                  subtitle: 'Enregistrés',
                  icon: Icons.access_time,
                  color: const Color(0xFFF57C00),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Barre d'assiduité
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
                      'Taux d\'assiduité globale',
                      style: TextStyle(fontSize: 12, color: kInkSoft),
                    ),
                    Text(
                      '${(taux * 100).round()}%',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: taux >= 0.75
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFC62828),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: taux,
                    backgroundColor: cLine(context),
                    color: taux >= 0.75 ? cNavy(context) : const Color(0xFFC62828),
                    minHeight: 8,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Historique des séances',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: getInk(context),
                ),
              ),
              Text(
                '${presences.length} séances',
                style: const TextStyle(fontSize: 12, color: kInkSoft),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (presences.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucune séance enregistrée.',
                  style: TextStyle(color: kInkSoft),
                ),
              ),
            )
          else
            ...presences.map((p) => _presenceRow(state, student, p)),
        ],
      ),
    );
  }

  Widget _presenceRow(MockAppState state, User student, Presence p) {
    final seance = state.seanceById(p.seanceId);
    final needsComplaint = p.statut == 'absent' || p.statut == 'retard';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            StatusBadge(statut: p.statut, isCompact: false),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    seance?.titre ?? p.seanceId,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: cInk(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${p.timestamp.day}/${p.timestamp.month} ${p.timestamp.hour.toString().padLeft(2, '0')}:${p.timestamp.minute.toString().padLeft(2, '0')}'
                    '${seance?.salle != null ? ' · ${seance!.salle}' : ''}',
                    style: TextStyle(fontSize: 11, color: cInkSoft(context)),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: cNavy(context).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Méthode : ${p.methodeLibelle}',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: cNavy(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (needsComplaint)
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: isDarkMode(context) ? const Color(0xFF94A3B8) : kNavy,
                  side: BorderSide(
                    color: isDarkMode(context) ? const Color(0xFF64748B) : kNavy,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => _showSubmitComplaintDialog(
                  state,
                  student,
                  initialSeanceId: p.seanceId,
                ),
                child: const Text(
                  'Réclamer',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Onglet 2 : Réclamations
  Widget _reclamationsTab(MockAppState state, User student) {
    final list = state.reclamationsForStudent(student.id);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Text(
                'Mes Réclamations',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: cInk(context),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showSubmitComplaintDialog(state, student),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nouvelle'),
              ),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const Center(
                  child: Text(
                    'Aucune réclamation soumise.',
                    style: TextStyle(color: kInkSoft),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: list.length,
                  itemBuilder: (context, i) =>
                      _reclamationItem(state, list[i]),
                ),
        ),
      ],
    );
  }

  Widget _reclamationItem(MockAppState state, Reclamation r) {
    final seance = state.seanceById(r.seanceId);

    Color statusColor;
    String statusText;
    switch (r.statut) {
      case 'accepted':
        statusColor = const Color(0xFF2E7D32);
        statusText = 'Acceptée';
        break;
      case 'rejected':
        statusColor = const Color(0xFFC62828);
        statusText = 'Rejetée';
        break;
      default:
        statusColor = const Color(0xFFF57C00);
        statusText = 'En attente';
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
                    seance?.titre ?? r.seanceId,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: cNavy(context),
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Raison : ${r.raison ?? 'Réclamation'} · Date : ${r.dateReclamation.day}/${r.dateReclamation.month}/${r.dateReclamation.year}',
              style: TextStyle(fontSize: 11, color: cInkSoft(context)),
            ),
            const SizedBox(height: 6),
            Text(
              r.text,
              style: TextStyle(fontSize: 13, color: cInk(context)),
            ),
            if (r.reviewReason != null) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Décision de l\'enseignant : ${r.reviewReason}',
                  style: TextStyle(
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Onglet 3 : Alertes & Profil (Notifications + Consentement Loi 09-08)
  Widget _alertsAndProfileTab(MockAppState state, User student) {
    final notifications = state.notificationsForUser(student.id);
    final unreadCount = state.unreadNotificationsCount(student.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carte Profil Étudiant
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: cNavy(context).withValues(alpha: 0.15),
                        child: Text(
                          student.prenom.isNotEmpty ? student.prenom[0] : '?',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: cNavy(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              student.nomComplet,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: cInk(context),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              student.email,
                              style: TextStyle(
                                fontSize: 12,
                                color: cInkSoft(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              children: [
                                if (student.groupe != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: kGold.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      student.groupe!,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF423200),
                                      ),
                                    ),
                                  ),
                                if (student.matricule != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cNavy(context).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      'Matricule: ${student.matricule}',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: cNavy(context),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Carte Consentement Biométrique (Loi 09-08)
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(
                color: student.biometricConsent
                    ? const Color(0xFF2E7D32).withOpacity(0.4)
                    : kLine,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.shield,
                        color: student.biometricConsent
                            ? const Color(0xFF2E7D32)
                            : cNavy(context),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Protection des Données (Loi 09-08)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: cNavy(context),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Conformément à la délibération CNDP n° 478-2013, la reconnaissance faciale est optionnelle. Aucune photo brute n\'est stockée ; seules les empreintes mathématiques 128-D sont traitées.',
                    style: TextStyle(fontSize: 11, color: cInkSoft(context)),
                  ),
                  const Divider(height: 20),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Autoriser le Scan Facial (IA)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      student.biometricConsent
                          ? 'Consentement actif — vous serez proposé lors du scan de classe.'
                          : 'Consentement révoqué — pointage manuel ou par QR Code uniquement.',
                      style: TextStyle(
                        fontSize: 11,
                        color: student.biometricConsent
                            ? const Color(0xFF2E7D32)
                            : cInkSoft(context),
                      ),
                    ),
                    value: student.biometricConsent,
                    onChanged: (val) {
                      state.toggleBiometricConsent(student.id, val);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            val
                                ? 'Consentement biométrique accordé (Loi 09-08).'
                                : 'Consentement biométrique révoqué.',
                          ),
                          backgroundColor: val ? const Color(0xFF2E7D32) : kNavy,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Section Notifications / Alertes
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Centre d\'alertes',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: cNavy(context),
                      ),
                    ),
                    if (unreadCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFC62828),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '$unreadCount non lue(s)',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (unreadCount > 0)
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => state.markAllNotificationsRead(student.id),
                  child: const Text(
                    'Tout marquer lu',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          if (notifications.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Aucune alerte récente.',
                  style: TextStyle(color: kInkSoft),
                ),
              ),
            )
          else
            ...notifications.map((n) => _notificationTile(state, n)),
        ],
      ),
    );
  }

  Widget _notificationTile(MockAppState state, dynamic n) {
    Color iconColor;
    IconData iconData;
    switch (n.type) {
      case 'absence':
        iconColor = const Color(0xFFC62828);
        iconData = Icons.warning_amber_rounded;
        break;
      case 'decision':
        iconColor = const Color(0xFF2E7D32);
        iconData = Icons.check_circle_outline;
        break;
      case 'complaint':
        iconColor = Colors.orange;
        iconData = Icons.chat_bubble_outline;
        break;
      default:
        iconColor = cNavy(context);
        iconData = Icons.info_outline;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: n.read ? cSurface(context) : cGold(context).withValues(alpha: 0.12),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: iconColor.withValues(alpha: 0.18),
          child: Icon(iconData, color: iconColor, size: 20),
        ),
        title: Text(
          n.title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: n.read ? FontWeight.w600 : FontWeight.bold,
            color: cInk(context),
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              n.body,
              style: TextStyle(fontSize: 12, color: cInkSoft(context)),
            ),
            const SizedBox(height: 4),
            Text(
              '${n.createdAt.day}/${n.createdAt.month} ${n.createdAt.hour.toString().padLeft(2, '0')}:${n.createdAt.minute.toString().padLeft(2, '0')}',
              style: TextStyle(fontSize: 10, color: cInkSoft(context)),
            ),
          ],
        ),
        onTap: () {
          if (!n.read) state.markNotificationRead(n.id);
        },
      ),
    );
  }

  // Dialog de soumission de réclamation
  void _showSubmitComplaintDialog(
    MockAppState state,
    User student, {
    String? initialSeanceId,
  }) {
    final studentPresences = state.presencesForStudent(student.id);
    final eligibleSeances = studentPresences
        .where((p) => p.statut == 'absent' || p.statut == 'retard')
        .map((p) => state.seanceById(p.seanceId))
        .whereType<Seance>()
        .toList();

    String? selectedSeanceId = initialSeanceId ??
        (eligibleSeances.isNotEmpty
            ? eligibleSeances.first.id
            : (state.seances.isNotEmpty ? state.seances.first.id : null));

    String raison = 'Oubli du professeur';
    final textCtrl = TextEditingController(
      text: 'J\'étais présent en classe au premier rang mais je n\'ai pas été coché.',
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Déposer une réclamation'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedSeanceId,
                  decoration: const InputDecoration(labelText: 'Séance concernée'),
                  items: (eligibleSeances.isNotEmpty
                          ? eligibleSeances
                          : state.seances)
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(
                            '${s.titre} (${s.debut.day}/${s.debut.month})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedSeanceId = v),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: raison,
                  decoration: const InputDecoration(labelText: 'Motif'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Oubli du professeur',
                      child: Text('Oubli du professeur'),
                    ),
                    DropdownMenuItem(
                      value: 'Retard justifié',
                      child: Text('Retard justifié'),
                    ),
                    DropdownMenuItem(
                      value: 'Problème technique',
                      child: Text('Problème technique (QR / IA)'),
                    ),
                    DropdownMenuItem(
                      value: 'Autre motif',
                      child: Text('Autre motif'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => raison = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Explication détaillée',
                    hintText: 'Précisez les circonstances...',
                  ),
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
              onPressed: selectedSeanceId == null
                  ? null
                  : () {
                      if (textCtrl.text.trim().isEmpty) return;
                      state.submitReclamation(
                        etudiantId: student.id,
                        seanceId: selectedSeanceId!,
                        raison: raison,
                        text: textCtrl.text,
                      );
                      Navigator.pop(ctx);
                      setState(() => _selectedIndex = 1); // aller sur l'onglet Réclamations
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Réclamation transmise à l\'enseignant.',
                          ),
                          backgroundColor: kNavy,
                        ),
                      );
                    },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
  }
}
