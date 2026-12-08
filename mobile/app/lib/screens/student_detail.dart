library;

/// Figure 5.3 — Détails d'un étudiant avec statistiques, méthodes et historique.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/presence.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import '../widgets/ui.dart';

class StudentDetail extends StatelessWidget {
  final User? etudiant;

  const StudentDetail({super.key, this.etudiant});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final routeUser = ModalRoute.of(context)?.settings.arguments as User?;
    final target =
        etudiant ??
        routeUser ??
        (state.etudiants.isNotEmpty
            ? state.etudiants.first
            : DemoData.etudiant1);
    final student = state.userById(target.id) ?? target;

    final presences = state.presencesForStudent(student.id);
    final taux = state.tauxPresenceForStudent(student.id);
    final soft = Colors.white.withValues(alpha: 0.8);
    final heroMeta = TextStyle(
      fontFamily: kMonoFont,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.2,
      color: soft,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Détail Étudiant')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          HeroCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    InitialAvatar(
                      name: student.nomComplet,
                      size: 64,
                      onGradient: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            student.nomComplet,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w300,
                              letterSpacing: -0.4,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            student.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Métadonnées : groupe (lien), matricule, consentement — espacées, sans séparateur
                // qui resterait orphelin en début de ligne au retour à la ligne.
                Wrap(
                  spacing: 14,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (student.groupe != null)
                      _groupLink(context, state, student.groupe!),
                    if (student.matricule != null)
                      Text('Matricule ${student.matricule}', style: heroMeta),
                    Tag(
                      label: student.biometricConsent
                          ? 'Biométrie autorisée'
                          : 'Opt-out biométrique',
                      icon: student.biometricConsent
                          ? AppIcons.userFocus
                          : AppIcons.eyeSlash,
                      color: student.biometricConsent ? kAccent : soft,
                      textColor: soft,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Statistiques de présence'),
          const SizedBox(height: 12),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    RingMeter(
                      value: taux,
                      size: 88,
                      stroke: 7,
                      threshold: 0.75,
                      semanticsLabel: 'Taux de présence',
                      child: Text(
                        '${(taux * 100).round()}%',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w100,
                          letterSpacing: -0.8,
                          height: 1,
                          color: cInk(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Taux de présence',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w300,
                              color: cInk(context),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${presences.length} séance(s) · seuil 75 %',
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
                  ],
                ),
                const SizedBox(height: 20),
                PresenceBreakdown(
                  counts: {
                    for (final k in ['present', 'absent', 'retard', 'excuse'])
                      k: presences.where((p) => p.statut == k).length,
                  },
                  labels: const {
                    'present': 'présence',
                    'absent': 'absence',
                    'retard': 'retard',
                    'excuse': 'excusée',
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Historique des séances'),
          const SizedBox(height: 12),
          if (presences.isEmpty)
            const EmptyStateWidget(
              title: 'Aucune présence',
              description:
                  'Aucun enregistrement de présence pour cet étudiant.',
            )
          else
            for (final p in presences) _presenceTile(context, state, p),
        ],
      ),
    );
  }

  /// Groupe en lien souligné vers la fiche classe (texte seul si aucune classe ne porte ce nom).
  Widget _groupLink(BuildContext context, MockAppState state, String groupe) {
    final classe = state.classes.where((c) => c.nom == groupe).firstOrNull;
    final soft = Colors.white.withValues(alpha: 0.8);
    final text = Text(
      groupe,
      style: TextStyle(
        fontFamily: kMonoFont,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.2,
        color: classe == null ? soft : Colors.white,
        decoration: classe == null ? null : TextDecoration.underline,
        decorationColor: Colors.white.withValues(alpha: 0.4),
      ),
    );
    if (classe == null) return text;
    return Tooltip(
      message: 'Voir la classe',
      // Material transparent : sinon l'ondulation est peinte sous l'aplat navy.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () =>
              Navigator.pushNamed(context, '/class-detail', arguments: classe),
          // Texte ~15 dp ; la boîte porte la zone tactile à 48 dp.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Align(widthFactor: 1, child: text),
          ),
        ),
      ),
    );
  }

  Widget _presenceTile(BuildContext context, MockAppState state, Presence p) {
    final seance = state.seanceById(p.seanceId);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      onTap: seance == null
          ? null
          : () => Navigator.pushNamed(
              context,
              '/session-details',
              arguments: seance,
            ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  seance?.titre ?? p.seanceId,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  [
                    fmtDateTime(p.timestamp),
                    p.methodeLibelle,
                    if (p.score != null) '${(p.score! * 100).round()}%',
                  ].join(' · '),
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
          const SizedBox(width: 8),
          StatusBadge(statut: p.statut, isCompact: true),
        ],
      ),
    );
  }
}
