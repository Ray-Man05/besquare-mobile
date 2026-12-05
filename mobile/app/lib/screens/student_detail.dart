/// Figure 5.3 — Détails d'un étudiant avec statistiques, méthodes et historique.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/presence.dart';
import '../models/user.dart';
import '../utils/hex_color.dart';
import '../widgets/app_theme.dart';

class StudentDetail extends StatelessWidget {
  final User? etudiant;

  const StudentDetail({super.key, this.etudiant});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final routeUser = ModalRoute.of(context)?.settings.arguments as User?;
    final target = etudiant ??
        routeUser ??
        (state.etudiants.isNotEmpty ? state.etudiants.first : DemoData.etudiant1);
    final student = state.userById(target.id) ?? target;

    final presences = state.presencesForStudent(student.id);
    final taux = state.tauxPresenceForStudent(student.id);
    final absences = state.absencesCountForStudent(student.id);
    final retards = state.retardsCountForStudent(student.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détail Étudiant'),
        actions: [
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () {
              state.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: kNavy.withOpacity(0.1),
                      child: Text(
                        student.prenom.isNotEmpty ? student.prenom[0] : '?',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: kNavy,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.nomComplet,
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: kInk,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            student.email,
                            style: const TextStyle(
                              fontSize: 13,
                              color: kInkSoft,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (student.groupe != null)
                                _tag(
                                  student.groupe!,
                                  kGold.withOpacity(0.18),
                                  kNavy,
                                ),
                              if (student.matricule != null)
                                _tag(
                                  'Matricule: ${student.matricule}',
                                  kBackground,
                                  kInkSoft,
                                ),
                              _tag(
                                student.biometricConsent
                                    ? 'Biométrie autorisée'
                                    : 'Opt-out biométrique',
                                (student.biometricConsent
                                        ? Colors.green
                                        : Colors.grey)
                                    .withOpacity(0.14),
                                student.biometricConsent
                                    ? const Color(0xFF2E7D32)
                                    : kInkSoft,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Statistiques de présence',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _statCercle(
                    '${(taux * 100).round()}%',
                    'Taux de présence',
                    kNavy,
                    Icons.check_circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCercle(
                    '$absences',
                    'Absences',
                    const Color(0xFFC62828),
                    Icons.cancel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCercle(
                    '$retards',
                    'Retards',
                    const Color(0xFFF57C00),
                    Icons.access_time,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progression globale',
                  style: TextStyle(fontSize: 13, color: kInkSoft),
                ),
                Text(
                  '${presences.length} séance(s)',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: kNavy,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: taux,
                backgroundColor: kLine,
                color: kNavy,
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Historique des séances',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: kNavy,
              ),
            ),
            const SizedBox(height: 12),
            if (presences.isEmpty)
              const Text(
                'Aucun enregistrement de présence.',
                style: TextStyle(color: kInkSoft),
              )
            else
              ...presences.map((p) => _listePresence(state, p)),
          ],
        ),
      ),
    );
  }

  Widget _tag(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: fg.withOpacity(0.25)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _statCercle(
    String valeur,
    String libelle,
    Color couleur,
    IconData icone,
  ) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: couleur.withOpacity(0.1),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: couleur.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: couleur, size: 20),
              const SizedBox(height: 4),
              Text(
                valeur,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: couleur,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          libelle,
          style: const TextStyle(fontSize: 11, color: kInkSoft),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _listePresence(MockAppState state, Presence p) {
    final seance = state.seanceById(p.seanceId);
    final statusColor = hexToColor(p.statutColorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kLine),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.15),
            child: Icon(
              p.statut == 'present'
                  ? Icons.check_circle
                  : p.statut == 'absent'
                      ? Icons.cancel
                      : p.statut == 'excuse'
                          ? Icons.verified
                          : Icons.access_time,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  seance?.titre ?? p.seanceId,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: kInk,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${p.timestamp.day}/${p.timestamp.month} · '
                  '${p.timestamp.hour.toString().padLeft(2, '0')}:${p.timestamp.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(fontSize: 12, color: kInkSoft),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: kNavy.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        p.methodeLibelle +
                            (p.score != null
                                ? ' · ${(p.score! * 100).round()}%'
                                : ''),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: kNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              p.statutLibelle.toUpperCase(),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
