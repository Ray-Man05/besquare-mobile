library;

/// Fiche enseignant (admin) : profil, activité, classes et séances.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/kpi_card.dart';
import '../widgets/ui.dart';
import 'class_detail.dart';

class TeacherDetail extends StatelessWidget {
  final User prof;

  const TeacherDetail({super.key, required this.prof});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final p = state.userById(prof.id) ?? prof;
    final seances = state.sessionsForProf(p.id);
    final seanceIds = {for (final s in seances) s.id};
    final rate = attendanceRate([
      for (final s in seances)
        if (s.estFermee) ...state.presencesForSession(s.id),
    ]);
    final pending = state.reclamations
        .where((r) => r.statut == 'pending' && seanceIds.contains(r.seanceId))
        .length;
    final classes = state.classes
        .where((c) => c.profIds.contains(p.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Détail Enseignant')),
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
                      name: p.nomComplet.replaceFirst('Prof. ', ''),
                      size: 64,
                      onGradient: true,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nomComplet,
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
                            p.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ['Enseignant', ?p.matricule].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: kMonoFont,
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              letterSpacing: -0.2,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                heroRate(
                  rate: rate,
                  size: 64,
                  label: 'Participation moyenne',
                  meta: 'Toutes séances · seuil 75%',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Activité'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: KpiCard(
                  title: 'Séances',
                  value: '${seances.length}',
                  subtitle:
                      '${seances.where((s) => s.estOuverte).length} en cours',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KpiCard(
                  title: 'Réclamations',
                  value: '$pending',
                  subtitle: 'En attente',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Classes',
            subtitle: pluralCount(
              classes.length,
              'classe enseignée',
              'classes enseignées',
            ),
          ),
          const SizedBox(height: 12),
          if (classes.isEmpty)
            const EmptyStateWidget(
              title: 'Aucune classe',
              description: 'Cet enseignant n\'est affecté à aucune classe.',
            )
          else
            for (final c in classes)
              DetailRow(
                title: c.nom,
                meta: '${c.code} · ${pluralCount(c.studentIds.length, 'étudiant')}',
                onTap: () =>
                    Navigator.pushNamed(context, '/class-detail', arguments: c),
              ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Séances',
            subtitle: '${seances.length} au total',
          ),
          const SizedBox(height: 12),
          if (seances.isEmpty)
            const EmptyStateWidget(
              title: 'Aucune séance',
              description: 'Cet enseignant n\'a encore créé aucune séance.',
            )
          else
            for (final s in seances)
              seanceRow(context, state, s, showClass: true),
        ],
      ),
    );
  }
}
