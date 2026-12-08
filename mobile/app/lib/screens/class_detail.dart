library;

/// Détail d'une classe : effectif, enseignants, étudiants et séances (admin / enseignant).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../mock_data/mock_app_state.dart';
import '../models/classe.dart';
import '../models/presence.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/ui.dart';

/// Participation : présents + excusés sur le total (même définition que l'historique).
double attendanceRate(Iterable<Presence> records) {
  if (records.isEmpty) return 0.0;
  final attended = records
      .where((p) => p.statut == 'present' || p.statut == 'excuse')
      .length;
  return attended / records.length;
}

/// Ligne de liste des pages de détail : visuel optionnel, titre, méta (mono), valeur à droite.
class DetailRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String meta;
  final Widget? trailing;
  final VoidCallback? onTap;

  const DetailRow({
    super.key,
    this.leading,
    required this.title,
    required this.meta,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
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
                  meta,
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
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Ligne de séance : titre, date et heure, statut et participation.
Widget seanceRow(
  BuildContext context,
  MockAppState state,
  Seance s, {
  bool showClass = false,
  bool canOpen = true,
}) {
  final classe = state.classById(s.classeId);
  final open = s.estOuverte;
  return DetailRow(
    title: s.titre,
    meta: [
      if (showClass) classe?.code ?? s.classeId,
      fmtDate(s.debut, year: true),
      fmtTime(s.debut),
      ?s.salle,
    ].join(' · '),
    trailing: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        dotTag(
          open ? 'En cours' : 'Fermée',
          dot: open ? cSuccess(context) : null,
        ),
        const SizedBox(height: 6),
        rateMeter(context, attendanceRate(state.presencesForSession(s.id))),
      ],
    ),
    onTap: canOpen
        ? () => Navigator.pushNamed(context, '/session-details', arguments: s)
        : null,
  );
}

class ClassDetail extends StatelessWidget {
  final Classe classe;

  const ClassDetail({super.key, required this.classe});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final c = state.classById(classe.id) ?? classe;
    final me = state.currentUser;
    final isAdmin = me?.role == 'admin';
    final profs = [for (final id in c.profIds) ?state.userById(id)];
    final students = [for (final id in c.studentIds) ?state.userById(id)];
    final seances = state.seances.where((s) => s.classeId == c.id).toList()
      ..sort((a, b) => b.debut.compareTo(a.debut));
    final seanceIds = {for (final s in seances) s.id};
    final rate = attendanceRate(
      state.presences.where((p) => seanceIds.contains(p.seanceId)),
    );
    final meta = TextStyle(
      fontFamily: kMonoFont,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.2,
      color: Colors.white.withValues(alpha: 0.8),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Détail Classe')),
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
                Text(
                  c.nom,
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
                // Code seul dans son Text, puis les effectifs : une seule ligne de méta.
                Row(
                  children: [
                    Text(c.code, style: meta),
                    Flexible(
                      child: Text(
                        ' · ${students.length} étudiant${students.length > 1 ? 's' : ''}'
                        ' · ${profs.length} enseignant${profs.length > 1 ? 's' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: meta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                heroRate(
                  rate: rate,
                  size: 80,
                  label: 'Taux de présence',
                  meta: '${seances.length} séance(s) · seuil 75%',
                ),
                if (isAdmin) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: kPrimary,
                      ),
                      onPressed: () => showClassRosterSheet(context, c),
                      child: const Text('Modifier l\'effectif'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Enseignants',
            subtitle: '${profs.length} affecté(s)',
          ),
          const SizedBox(height: 12),
          if (profs.isEmpty)
            const EmptyStateWidget(
              title: 'Aucun enseignant',
              description: 'Aucun enseignant n\'est affecté à cette classe.',
            )
          else
            for (final p in profs)
              DetailRow(
                leading: InitialAvatar(
                  name: p.nomComplet.replaceFirst('Prof. ', ''),
                ),
                title: p.nomComplet,
                meta: [p.email, ?p.matricule].join(' · '),
                // Seul l'admin a une fiche enseignant à consulter.
                onTap: isAdmin
                    ? () => Navigator.pushNamed(
                        context,
                        '/teacher-detail',
                        arguments: p,
                      )
                    : null,
              ),
          const SizedBox(height: 16),
          SectionHeader(
            title: 'Étudiants',
            subtitle: '${students.length} inscrit(s)',
          ),
          const SizedBox(height: 12),
          if (students.isEmpty)
            const EmptyStateWidget(
              title: 'Aucun étudiant',
              description: 'Aucun étudiant n\'est inscrit dans cette classe.',
            )
          else
            for (final e in students)
              DetailRow(
                leading: InitialAvatar(name: e.nomComplet),
                title: e.nomComplet,
                meta: e.matricule ?? e.email,
                trailing: rateMeter(
                  context,
                  state.tauxPresenceForStudent(e.id),
                ),
                onTap: () => Navigator.pushNamed(
                  context,
                  '/student-detail',
                  arguments: e,
                ),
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
              description:
                  'Aucune séance n\'a encore eu lieu pour cette classe.',
            )
          else
            for (final s in seances)
              seanceRow(
                context,
                state,
                s,
                // Un enseignant n'ouvre que le pointage de ses propres séances.
                canOpen: me?.role != 'prof' || s.profId == me!.id,
              ),
        ],
      ),
    );
  }
}

/// Feuille d'affectation (enseignants + étudiants) d'une classe, réservée à l'admin.
void showClassRosterSheet(BuildContext context, Classe classe) {
  final state = context.read<MockAppState>();
  final selectedStudents = Set<String>.from(classe.studentIds);
  final selectedProfs = Set<String>.from(classe.profIds);

  Widget section(BuildContext ctx, String label) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          fontFamily: kMonoFont,
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.2,
          color: cInkSoft(ctx),
        ),
      ),
    );
  }

  Widget tile(
    BuildContext ctx,
    User u,
    String meta,
    Set<String> selection,
    StateSetter setSheetState, {
    String? suffix,
  }) {
    return CheckboxListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      secondary: InitialAvatar(name: u.nomComplet, size: 36),
      title: Text(u.nomComplet, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: meta,
              style: const TextStyle(
                fontFamily: kMonoFont,
                fontSize: 11,
                letterSpacing: -0.2,
              ),
            ),
            if (suffix != null) TextSpan(text: ' · $suffix'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      value: selection.contains(u.id),
      onChanged: (v) => setSheetState(() {
        if (v == true) {
          selection.add(u.id);
        } else {
          selection.remove(u.id);
        }
      }),
    );
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        expand: false,
        builder: (ctx, scrollController) => Column(
          children: [
            SheetHeader(
              title: 'Effectif — ${classe.nom}',
              subtitle:
                  '${selectedStudents.length} étudiant(s) · ${selectedProfs.length} enseignant(s)',
              onClose: () => Navigator.pop(ctx),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                children: [
                  section(ctx, 'Enseignants responsables'),
                  for (final prof in state.profs)
                    tile(ctx, prof, prof.email, selectedProfs, setSheetState),
                  section(ctx, 'Étudiants inscrits'),
                  for (final s in state.etudiants)
                    tile(
                      ctx,
                      s,
                      s.matricule ?? s.id,
                      selectedStudents,
                      setSheetState,
                      suffix: s.groupe,
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      state.updateClassRoster(
                        classe.id,
                        studentIds: selectedStudents.toList(),
                        profIds: selectedProfs.toList(),
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Effectif mis à jour pour ${classe.nom}',
                          ),
                        ),
                      );
                    },
                    child: const Text('Enregistrer l\'effectif'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
