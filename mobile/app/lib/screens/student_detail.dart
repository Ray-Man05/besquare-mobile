library;

/// Figure 5.3 — Détails d'un étudiant avec statistiques, méthodes et historique.
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/presence.dart';
import '../models/user.dart';
import '../face/on_device_face_engine.dart';
import '../services/ai_service_client.dart';
import '../services/ai_service_models.dart';
import '../services/camera_capture_service.dart';
import '../widgets/app_theme.dart';
import '../widgets/app_icons.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import '../widgets/ui.dart';

/// Calcule les empreintes d'inscription dans un isolate de fond.
///
/// Fonction top-level volontairement : une closure créée dans une méthode
/// `State` capture `this` (State → BuildContext → RenderObject), ce qui est
/// interdit dans un message d'isolate (« Illegal argument in isolate message »).
Future<List<List<double>>> _computeEnrollmentEmbeddings({
  required List<Uint8List> images,
  required String yunetPath,
  required String sfacePath,
}) {
  return Isolate.run(() async {
    final engine = OnDeviceFaceEngine();
    try {
      await engine.initWithModelFiles(yunetPath, sfacePath);
      final result = <List<double>>[];
      for (final image in images) {
        final embedding = await engine.embedSingleFace(image);
        if (embedding != null) result.add(embedding);
      }
      return result;
    } finally {
      engine.dispose();
    }
  });
}

class StudentDetail extends StatelessWidget {
  final User etudiant;

  const StudentDetail({super.key, required this.etudiant});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final student = state.userById(etudiant.id) ?? etudiant;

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
          const SectionHeader(title: 'Reconnaissance faciale'),
          const SizedBox(height: 12),
          _FaceEnrollmentCard(student: student),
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
                            '${pluralCount(presences.length, 'séance')} · seuil 75 %',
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
  Widget _groupLink(BuildContext context, AppState state, String groupe) {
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

  Widget _presenceTile(BuildContext context, AppState state, Presence p) {
    final seance = state.seanceById(p.seanceId);
    final me = state.currentUser;
    // Un enseignant n'ouvre que le pointage de ses propres séances.
    final canOpen =
        seance != null && (me?.role != 'prof' || seance.profId == me!.id);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      onTap: canOpen
          ? () => Navigator.pushNamed(
              context,
              '/session-details',
              arguments: seance,
            )
          : null,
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
                    fmtDateTime(seance?.debut ?? p.timestamp),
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

/// Efface les empreintes du service IA : compte supprimé ou consentement retiré.
/// Si le service est éteint elles y restent, et l'utilisateur doit le savoir.
Future<void> eraseFaceData(BuildContext context, String studentId) async {
  final messenger = ScaffoldMessenger.of(context);
  final client = AiServiceClient(host: context.read<AppState>().aiServerHost);
  try {
    await client.deleteFace(studentId);
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Service IA injoignable : empreintes faciales non effacées.',
        ),
      ),
    );
  } finally {
    client.dispose();
  }
}

/// Carte d'inscription biométrique : statut + capture de 2–5 photos → /face/enroll.
/// Les empreintes restent dans la base du service IA (jamais dans Firestore).
class _FaceEnrollmentCard extends StatefulWidget {
  final User student;

  const _FaceEnrollmentCard({required this.student});

  @override
  State<_FaceEnrollmentCard> createState() => _FaceEnrollmentCardState();
}

class _FaceEnrollmentCardState extends State<_FaceEnrollmentCard> {
  FaceStatusResponse? _status;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatus());
  }

  AiServiceClient _client(AppState state) {
    return AiServiceClient(host: state.aiServerHost);
  }

  Future<void> _refreshStatus() async {
    final state = context.read<AppState>();
    final client = _client(state);
    try {
      final status = await client.faceStatus(widget.student.id);
      if (!mounted) return;
      setState(() {
        _status = status;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    } finally {
      client.dispose();
    }
  }

  Future<void> _enroll() async {
    if (!widget.student.biometricConsent) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final client = _client(state);
    try {
      final images = await CameraCaptureService().captureMultiple(count: 3);
      if (!mounted) return;
      if (images.length < 2) {
        setState(() {
          _busy = false;
          _error = 'Prenez au moins 2 photos pour inscrire le visage.';
        });
        return;
      }
      // Calcul YuNet/SFace hors isolate UI pour ne pas figer l'application.
      final modelFiles = await OnDeviceFaceEngine.ensureModelFiles();
      final embeddings = await _computeEnrollmentEmbeddings(
        images: images,
        yunetPath: modelFiles.$1,
        sfacePath: modelFiles.$2,
      );
      if (!mounted) return;
      final rejected = images.length - embeddings.length;
      if (embeddings.length < 2) {
        setState(() {
          _busy = false;
          _error =
              'Au moins 2 photos avec un seul visage net sont nécessaires.';
        });
        return;
      }
      final result = await client.enrollEmbeddings(
        studentId: widget.student.id,
        consentVersion: 'v1',
        modelVersion: OnDeviceFaceEngine.modelVersion,
        embeddings: embeddings,
      );
      if (!mounted) return;
      setState(() => _busy = false);
      final acceptedLabel = pluralCount(
        result.accepted,
        'photo acceptée',
        'photos acceptées',
      );
      final rejectedLabel = rejected > 0
          ? ', ${pluralCount(rejected, 'rejetée', 'rejetées')}'
          : '';
      final msg = result.accepted > 0
          ? '$acceptedLabel$rejectedLabel.'
          : 'Aucune photo utilisable.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      await _refreshStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    } finally {
      client.dispose();
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer les données faciales ?'),
        content: const Text(
          'Les empreintes seront supprimées définitivement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final client = _client(state);
    try {
      await client.deleteFace(widget.student.id);
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Données faciales supprimées.')),
      );
      await _refreshStatus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.toString();
      });
    } finally {
      client.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ),
            )
          else ...[
            Row(
              children: [
                Icon(
                  AppIcons.userFocus,
                  size: 20,
                  color: _status?.enrolled == true
                      ? cSuccess(context)
                      : cInkSoft(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _status?.enrolled == true
                        ? 'Visage inscrit · ${pluralCount(_status!.templateCount, 'empreinte')}'
                        : 'Aucune empreinte faciale',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w400,
                      color: cInk(context),
                    ),
                  ),
                ),
              ],
            ),
            if (_status?.updatedAt != null) ...[
              const SizedBox(height: 4),
              Text(
                'Mis à jour le ${fmtDateTime(_status!.updatedAt!.toLocal())}',
                style: TextStyle(
                  fontFamily: kMonoFont,
                  fontSize: 11,
                  color: cInkSoft(context),
                ),
              ),
            ],
            if (!widget.student.biometricConsent) ...[
              const SizedBox(height: 8),
              Text(
                'Consentement requis pour l\'inscription.',
                style: TextStyle(
                  fontSize: 13,
                  color: cInkSoft(context),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(fontSize: 13, color: cDanger(context)),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (widget.student.biometricConsent)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _enroll,
                      icon: const Icon(Icons.camera_alt, size: 18),
                      label: Text(
                        _status?.enrolled == true
                            ? 'Réinscrire le visage'
                            : 'Inscrire le visage',
                      ),
                    ),
                  ),
                if (_status?.enrolled == true) ...[
                  if (widget.student.biometricConsent)
                    const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(AppIcons.trash, size: 18),
                      label: const Text('Supprimer'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
