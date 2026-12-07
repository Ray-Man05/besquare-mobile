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
                      backgroundColor: cNavy(context).withValues(alpha: 0.15),
                      child: Text(
                        student.prenom.isNotEmpty ? student.prenom[0] : '?',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: cNavy(context),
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
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: getInk(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            student.email,
                            style: TextStyle(
                              fontSize: 13,
                              color: getInkSoft(context),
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
                                  cGold(context).withValues(alpha: 0.18),
                                  cNavy(context),
                                ),
                              if (student.matricule != null)
                                _tag(
                                  'Matricule: ${student.matricule}',
                                  cNavy(context).withValues(alpha: 0.12),
                                  cNavy(context),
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
            Text(
              'Statistiques de présence',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: getInk(context),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _statCercle(
                    context,
                    '${(taux * 100).round()}%',
                    'Taux de présence',
                    kNavy,
                    Icons.check_circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCercle(
                    context,
                    '$absences',
                    'Absences',
                    const Color(0xFFC62828),
                    Icons.cancel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCercle(
                    context,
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
                Text(
                  'Progression globale',
                  style: TextStyle(fontSize: 13, color: getInkSoft(context)),
                ),
                Text(
                  '${presences.length} séance(s)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: getInk(context),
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
            Text(
              'Historique des séances',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: getInk(context),
              ),
            ),
            const SizedBox(height: 12),
            if (presences.isEmpty)
              Text(
                'Aucun enregistrement de présence.',
                style: TextStyle(color: cInkSoft(context)),
              )
            else
              ...presences.map((p) => _listePresence(context, state, p)),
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
    BuildContext context,
    String valeur,
    String libelle,
    Color couleur,
    IconData icone,
  ) {
    final effectiveCouleur = (couleur == kNavy) ? cNavy(context) : couleur;
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: effectiveCouleur.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(36),
            border: Border.all(color: effectiveCouleur.withValues(alpha: 0.35)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: effectiveCouleur, size: 20),
              const SizedBox(height: 4),
              Text(
                valeur,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: effectiveCouleur,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          libelle,
          style: TextStyle(fontSize: 11, color: cInkSoft(context)),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _listePresence(BuildContext context, MockAppState state, Presence p) {
    final seance = state.seanceById(p.seanceId);
    final statusColor = hexToColor(p.statutColorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cSurface(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cLine(context)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: statusColor.withValues(alpha: 0.18),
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
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: cInk(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${p.timestamp.day}/${p.timestamp.month} · '
                  '${p.timestamp.hour.toString().padLeft(2, '0')}:${p.timestamp.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(fontSize: 12, color: cInkSoft(context)),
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
                        color: cNavy(context).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        p.methodeLibelle +
                            (p.score != null
                                ? ' · ${(p.score! * 100).round()}%'
                                : ''),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: cNavy(context),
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
