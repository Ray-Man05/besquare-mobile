library;

/// Figure 5.4 — Historique des séances du professeur : recherche, filtres et taux de participation.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../mock_data/mock_app_state.dart';
import '../models/seance.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/ui.dart';
import 'class_detail.dart' show attendanceRate;
import '../widgets/app_icons.dart';

class SessionHistory extends StatefulWidget {
  const SessionHistory({super.key});

  @override
  State<SessionHistory> createState() => _SessionHistoryState();
}

class _SessionHistoryState extends State<SessionHistory> {
  String _searchQuery = '';
  String _filter = 'all'; // 'all' | 'ouverte' | 'fermee' | 'week'

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final now = DateTime.now();

    // Un prof ne voit que ses séances ; sans session connectée (tests), toutes.
    final user = state.currentUser;
    final source = user?.role == 'prof'
        ? state.sessionsForProf(user!.id)
        : state.seances;

    final q = _searchQuery.trim().toLowerCase();
    final seances = source.where((s) {
      final classe = state.classById(s.classeId);
      final matchesSearch =
          q.isEmpty ||
          s.titre.toLowerCase().contains(q) ||
          (s.salle?.toLowerCase().contains(q) ?? false) ||
          (classe?.nom.toLowerCase().contains(q) ?? false);

      final matchesFilter = switch (_filter) {
        'ouverte' => s.estOuverte,
        'fermee' => s.estFermee,
        'week' => now.difference(s.debut).inDays <= 7,
        _ => true,
      };
      return matchesSearch && matchesFilter;
    }).toList()..sort((a, b) => b.debut.compareTo(a.debut));

    return Scaffold(
      appBar: AppBar(title: const Text('Historique des Séances')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: const InputDecoration(
                hintText: 'Rechercher titre, salle ou classe…',
                prefixIcon: Icon(AppIcons.magnifyingGlass, size: 20),
              ),
            ),
          ),
          FilterPills(
            options: [
              ('all', 'Toutes (${source.length})'),
              ('week', '7 derniers jours'),
              (
                'ouverte',
                'Ouvertes (${source.where((s) => s.estOuverte).length})',
              ),
              (
                'fermee',
                'Fermées (${source.where((s) => s.estFermee).length})',
              ),
            ],
            selected: _filter,
            onSelected: (k) => setState(() => _filter = k),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: seances.isEmpty
                ? const SingleChildScrollView(
                    child: EmptyStateWidget(
                      title: 'Aucune séance',
                      description: 'Aucune séance ne correspond aux filtres.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: seances.length,
                    itemBuilder: (context, i) => _seanceCard(state, seances[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _seanceCard(MockAppState state, Seance seance) {
    final presences = state.presencesForSession(seance.id);
    final classe = state.classById(seance.classeId);
    final open = seance.estOuverte;
    final soft = cInkSoft(context);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () =>
          Navigator.pushNamed(context, '/session-details', arguments: seance),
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
                      seance.titre,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w300,
                        color: cInk(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${classe?.nom ?? seance.classeId}'
                      '${seance.salle != null ? ' · ${seance.salle}' : ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: soft,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${fmtDate(seance.debut, year: true)} · ${fmtTime(seance.debut)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: kMonoFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.2,
                        color: soft,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  dotTag(
                    open ? 'OUVERTE' : 'FERMÉE',
                    dot: open ? cSuccess(context) : null,
                  ),
                  const SizedBox(height: 6),
                  // Même définition que la participation de SessionDetails : présents + excusés.
                  rateMeter(context, attendanceRate(presences)),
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
}
