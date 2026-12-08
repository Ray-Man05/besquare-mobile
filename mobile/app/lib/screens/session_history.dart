/// Figure 5.4 — Historique des sessions du professeur totalement repensé.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/mock_app_state.dart';
import '../models/seance.dart';
import '../widgets/app_theme.dart';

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

    final seances = state.seances.where((s) {
      final q = _searchQuery.trim().toLowerCase();
      final classe = state.classById(s.classeId);
      final matchesSearch = q.isEmpty ||
          s.titre.toLowerCase().contains(q) ||
          (s.salle?.toLowerCase().contains(q) ?? false) ||
          (classe?.nom.toLowerCase().contains(q) ?? false);

      bool matchesFilter = true;
      if (_filter == 'ouverte') {
        matchesFilter = s.estOuverte;
      } else if (_filter == 'fermee') {
        matchesFilter = s.estFermee;
      } else if (_filter == 'week') {
        matchesFilter = now.difference(s.debut).inDays <= 7;
      }
      return matchesSearch && matchesFilter;
    }).toList()
      ..sort((a, b) => b.debut.compareTo(a.debut));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Séances'),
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
      body: Column(
        children: [
          // En-tête Navy compact
          Container(
            color: kNavy,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history_edu, color: kGold, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      '${state.seances.length} séance(s) enregistrée(s)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Rechercher titre, salle ou classe...',
                    prefixIcon: const Icon(Icons.search, color: kNavy),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filtres sous forme de chips
          Container(
            color: Theme.of(context).cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('all', 'Toutes (${state.seances.length})'),
                  const SizedBox(width: 6),
                  _filterChip('week', '7 derniers jours'),
                  const SizedBox(width: 6),
                  _filterChip(
                    'ouverte',
                    'Ouvertes (${state.seances.where((s) => s.estOuverte).length})',
                  ),
                  const SizedBox(width: 6),
                  _filterChip(
                    'fermee',
                    'Fermées (${state.seances.where((s) => s.estFermee).length})',
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1),

          // Liste des cartes de séances
          Expanded(
            child: seances.isEmpty
                ? const Center(
                    child: Text(
                      'Aucune séance ne correspond aux filtres.',
                      style: TextStyle(color: kInkSoft),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: seances.length,
                    itemBuilder: (context, i) => _seanceCard(state, seances[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final active = _filter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.bold : FontWeight.normal,
          color: active ? Colors.white : getInk(context),
        ),
      ),
      selected: active,
      selectedColor: kNavy,
      backgroundColor: Theme.of(context).cardColor,
      side: BorderSide(color: active ? kNavy : Theme.of(context).dividerColor),
      onSelected: (_) => setState(() => _filter = key),
    );
  }

  Widget _seanceCard(MockAppState state, Seance seance) {
    final presences = state.presencesForSession(seance.id);
    final total = presences.length;
    final presentes = presences.where((p) => p.statut == 'present').length;
    final absents = presences.where((p) => p.statut == 'absent').length;
    final retards = presences.where((p) => p.statut == 'retard').length;
    final taux = total > 0 ? (presentes / total * 100).round() : 0;
    final classe = state.classById(seance.classeId);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.pushNamed(context, '/session-details', arguments: seance);
        },
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: seance.estOuverte
                        ? kGold.withOpacity(0.25)
                        : kNavy.withOpacity(0.1),
                    child: Icon(
                      seance.estOuverte ? Icons.play_circle : Icons.event_available,
                      color: seance.estOuverte ? const Color(0xFF6B5310) : kNavy,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          seance.titre,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: getInk(context),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${classe?.nom ?? seance.classeId}'
                          '${seance.salle != null ? ' · Salle ${seance.salle}' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: getInk(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: seance.estOuverte
                          ? kGold.withOpacity(0.25)
                          : kLine.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      seance.estOuverte ? 'OUVERTE' : 'FERMÉE',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: seance.estOuverte
                            ? const Color(0xFF5A440C)
                            : kInkSoft,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18),
              Row(
                children: [
                  Text(
                    '${seance.debut.day}/${seance.debut.month}/${seance.debut.year} · '
                    '${seance.debut.hour.toString().padLeft(2, '0')}:${seance.debut.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(fontSize: 11, color: kInkSoft),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Text(
                        '$presentes P',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$absents A',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFC62828),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$retards R',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFF57C00),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '$taux%',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: kNavy,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
