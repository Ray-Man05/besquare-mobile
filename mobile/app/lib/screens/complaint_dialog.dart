library;

/// Dialogue de dépôt de réclamation, partagé par l'espace étudiant et la fiche séance.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';

/// Seules les absences et les retards peuvent être contestés.
bool isClaimable(Presence p) => p.statut == 'absent' || p.statut == 'retard';

/// Réclamations en attente ou acceptées, par séance : une seule réclamation active par séance.
Map<String, Reclamation> activeClaims(AppState state, String studentId) => {
  for (final r in state.reclamationsForStudent(studentId))
    if (r.statut != 'rejected') r.seanceId: r,
};

/// Ouvre le dialogue de réclamation ; renvoie true si une réclamation a été transmise.
Future<bool> showSubmitComplaintDialog(
  BuildContext context, {
  required User student,
  String? initialSeanceId,
}) async {
  final state = context.read<AppState>();
  // Absences / retards sans réclamation active, et uniquement ceux de l'étudiant.
  final claims = activeClaims(state, student.id);
  final eligibleSeances = state
      .presencesForStudent(student.id)
      .where((p) => isClaimable(p) && !claims.containsKey(p.seanceId))
      .map((p) => state.seanceById(p.seanceId))
      .whereType<Seance>()
      .toList();

  String? selectedSeanceId = eligibleSeances.any((s) => s.id == initialSeanceId)
      ? initialSeanceId
      : (eligibleSeances.isEmpty ? null : eligibleSeances.first.id);

  String raison = 'Oubli du professeur';
  String? textError;
  final textCtrl = TextEditingController(
    text: 'J\'étais présent en classe au premier rang mais je n\'ai pas été coché.',
  );

  final sent = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        title: const Text('Déposer une réclamation'),
        content: eligibleSeances.isEmpty
            ? const InfoBanner(
                text: 'Aucune absence ni aucun retard à contester : vos séances sont toutes justifiées ou déjà en cours de traitement.',
              )
            : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selectedSeanceId,
                      isExpanded: true,
                      icon: const Icon(AppIcons.caretDown, size: 18),
                      decoration: const InputDecoration(
                        labelText: 'Séance concernée',
                      ),
                      items: eligibleSeances
                          .map(
                            (s) => DropdownMenuItem(
                              value: s.id,
                              child: Text.rich(
                                TextSpan(
                                  text: '${s.titre} · ',
                                  children: [
                                    TextSpan(
                                      text: fmtDate(s.debut),
                                      style: const TextStyle(
                                        fontFamily: kMonoFont,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) =>
                          setDialogState(() => selectedSeanceId = v),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: raison,
                      isExpanded: true,
                      icon: const Icon(AppIcons.caretDown, size: 18),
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
                    const SizedBox(height: 12),
                    TextField(
                      controller: textCtrl,
                      maxLines: 3,
                      onChanged: (_) {
                        if (textError != null) {
                          setDialogState(() => textError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Explication détaillée',
                        hintText: 'Précisez les circonstances...',
                        errorText: textError,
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
                    if (textCtrl.text.trim().isEmpty) {
                      setDialogState(
                        () =>
                            textError = 'Veuillez préciser les circonstances.',
                      );
                      return;
                    }
                    save(
                      context,
                      state.submitReclamation(
                        etudiantId: student.id,
                        seanceId: selectedSeanceId!,
                        raison: raison,
                        text: textCtrl.text,
                      ),
                    );
                    HapticFeedback.lightImpact();
                    Navigator.pop(ctx, true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Réclamation transmise à l\'enseignant.'),
                      ),
                    );
                  },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    ),
  );
  return sent ?? false;
}
