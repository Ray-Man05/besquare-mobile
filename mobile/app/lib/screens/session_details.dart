library;

/// Figure 5.5 — Détails d'une séance : pointage manuel, IA faciale, STT vocal, QR code et fermeture.
import 'dart:isolate';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../face/on_device_face_engine.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../services/ai_service_client.dart';
import '../services/ai_service_models.dart';
import '../services/camera_capture_service.dart';
import '../services/pdf_export_service.dart';
import '../services/video_frame_extractor.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import '../widgets/ui.dart';
import 'complaint_dialog.dart';
import 'voice_roll_call_sheet.dart';
import '../widgets/app_icons.dart';

const _statuts = ['present', 'absent', 'retard', 'excuse'];
const _pluriels = {
  'present': 'Présents',
  'absent': 'Absents',
  'retard': 'Retards',
  'excuse': 'Excusés',
};
const _h20 = EdgeInsets.symmetric(horizontal: 20);

/// Phase du flux de scan facial dans le bottom sheet.
enum _ScanPhase { capture, scanning, results }

/// Calcule les empreintes des cadres dans un isolate de fond.
///
/// Top-level pour ne capturer ni `this` ni le `BuildContext` du State
/// (objets non envoyables dans un message d'isolate).
Future<List<ScanEmbeddingFrame>> _embedFrames(List<Uint8List> frames) async {
  // Calcul YuNet/SFace hors isolate UI : 8 frames peuvent prendre > 5 s
  // sur un téléphone d'entrée de gamme, ce qui provoquait un ANR.
  final modelFiles = await OnDeviceFaceEngine.ensureModelFiles();
  return Isolate.run(() async {
    final engine = OnDeviceFaceEngine();
    try {
      await engine.initWithModelFiles(modelFiles.$1, modelFiles.$2);
      final result = <ScanEmbeddingFrame>[];
      for (var i = 0; i < frames.length; i++) {
        final faces = await engine.detectAndEmbed(frames[i]);
        result.add(ScanEmbeddingFrame(frameIndex: i, faces: faces));
      }
      return result;
    } finally {
      engine.dispose();
    }
  });
}

/// Génère le PV de la séance puis ouvre le partage du système.
Future<void> exportSessionPdf(BuildContext context, Seance seance) async {
  final state = context.read<AppState>();
  final messenger = ScaffoldMessenger.of(context);
  final classe = state.classById(seance.classeId);
  final students = state.studentsInSession(seance);
  if (classe == null || students.isEmpty) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Export impossible : aucun étudiant lisible.'),
      ),
    );
    return;
  }
  messenger.showSnackBar(
    const SnackBar(
      content: Text('Génération du rapport PDF en cours…'),
      duration: Duration(seconds: 1),
    ),
  );
  try {
    await PdfExportService.exportAndPrint(
      seance: seance,
      classe: classe,
      prof: state.userById(seance.profId),
      students: students,
      presences: {
        for (final p in state.presencesForSession(seance.id)) p.etudiantId: p,
      },
    );
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(content: Text('Erreur lors de la création du PDF : $e')),
    );
  }
}

class SessionDetails extends StatefulWidget {
  final Seance seance;

  const SessionDetails({super.key, required this.seance});

  @override
  State<SessionDetails> createState() => _SessionDetailsState();
}

class _SessionDetailsState extends State<SessionDetails> {
  String _statusFilter = 'all'; // 'all' ou une clé de _statuts

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final seance = state.seanceById(widget.seance.id) ?? widget.seance;

    final me = state.currentUser;
    if (me?.role == 'etudiant') return _studentView(state, seance, me!);

    final classe = state.classById(seance.classeId);
    final students = state.studentsInSession(seance);
    final presenceOf = {
      for (final p in state.presencesForSession(seance.id)) p.etudiantId: p,
    };
    // Un étudiant non pointé compte comme absent.
    String statusOf(String id) => presenceOf[id]?.statut ?? 'absent';

    final counts = {
      for (final k in _statuts)
        k: students.where((s) => statusOf(s.id) == k).length,
    };
    final total = students.length;
    final participants = counts['present']! + counts['excuse']!;

    final filteredStudents = _statusFilter == 'all'
        ? students
        : students.where((s) => statusOf(s.id) == _statusFilter).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails de la séance'),
        actions: [
          HeaderIconButton(
            icon: Icons.picture_as_pdf_outlined,
            tooltip: 'Exporter le rapport PDF',
            onPressed: () => exportSessionPdf(context, seance),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(top: 8, bottom: 24),
        children: [
          Padding(
            padding: _h20,
            child: _header(
              seance,
              classe?.nom ?? seance.classeId,
              participants,
              total,
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: _h20,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ToolButton(
                      primary: true,
                      icon: AppIcons.scan,
                      label: 'Scan facial',
                      onPressed: () =>
                          _showFaceScanSheet(state, seance, students),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _ToolButton(
                      icon: AppIcons.microphone,
                      label: 'Appel vocal',
                      onPressed: () => showVoiceRollCallSheet(
                        context,
                        seance: seance,
                        students: students,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _ToolButton(
                      icon: AppIcons.qrCode,
                      label: 'Code QR',
                      onPressed: () => _showQrDialog(state, seance, students),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: _h20,
            child: PresenceBreakdown(counts: counts),
          ),
          const SizedBox(height: 20),
          FilterPills(
            options: [
              ('all', 'Tous'),
              for (final k in _statuts) (k, _pluriels[k]!),
            ],
            selected: _statusFilter,
            onSelected: (k) => setState(() => _statusFilter = k),
          ),
          const SizedBox(height: 12),
          if (filteredStudents.isEmpty)
            const EmptyStateWidget(
              title: 'Aucun étudiant',
              description: 'Aucun étudiant dans cette catégorie.',
            )
          else
            for (final student in filteredStudents)
              _studentRow(
                state,
                seance,
                student,
                statusOf(student.id),
                presenceOf[student.id]?.methodeLibelle ?? 'Manuel',
              ),
        ],
      ),
      bottomNavigationBar: seance.estOuverte
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: cSurface(context),
                border: Border(top: BorderSide(color: cLine(context))),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cDangerSoft(context),
                        foregroundColor: cDanger(context),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                          horizontal: 16,
                        ),
                      ),
                      onPressed: () =>
                          _confirmClose(state, seance, counts['absent']!),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Terminer la séance'),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }

  // Vue étudiant en lecture seule : sa présence et sa réclamation, sans outils
  // de pointage, sans les autres étudiants et sans fermeture de séance.
  Widget _studentView(AppState state, Seance seance, User me) {
    final classe = state.classById(seance.classeId);
    final p = state.presenceFor(seance.id, me.id);
    // Réclamations triées de la plus récente à la plus ancienne.
    final claim = state
        .reclamationsForStudent(me.id)
        .where((r) => r.seanceId == seance.id)
        .firstOrNull;
    // Même règle que le dialogue : pas de doublon d'une réclamation en attente ou acceptée.
    final canClaim =
        p != null &&
        isClaimable(p, seance) &&
        (claim == null || claim.statut == 'rejected');

    return Scaffold(
      appBar: AppBar(title: const Text('Détails de la séance')),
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
                _heroTitle(seance),
                const SizedBox(height: 6),
                _meta(
                  [
                    classe?.nom ?? seance.classeId,
                    fmtDateTime(seance.debut),
                    seance.ouverteJusquaArret
                        ? 'Jusqu\'à arrêt'
                        : '${seance.dureeMinutes} min',
                    if (seance.salle != null) seance.salle!,
                  ].join(' · '),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Ma présence'),
          const SizedBox(height: 12),
          p == null
              ? const InfoBanner(
                  text: 'Aucune présence enregistrée pour le moment.',
                )
              : _myPresenceCard(p),
          const SizedBox(height: 24),
          const SectionHeader(title: 'Réclamation'),
          const SizedBox(height: 12),
          if (claim != null) _claimCard(claim),
          if (claim != null && canClaim) const SizedBox(height: 12),
          if (canClaim)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => showSubmitComplaintDialog(
                  context,
                  student: me,
                  initialSeanceId: seance.id,
                ),
                child: const Text('Déposer une réclamation'),
              ),
            ),
          if (claim == null && !canClaim)
            InfoBanner(
              text: seance.estOuverte
                  ? 'Réclamation possible une fois la séance terminée.'
                  : 'Seules les absences et retards sont contestables.',
            ),
        ],
      ),
    );
  }

  Widget _myPresenceCard(Presence p) {
    final soft = cInkSoft(context);

    Widget line(String label, {String? value, double? ratio}) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w400,
                color: soft,
              ),
            ),
          ),
          if (ratio != null) ...[
            RingMeter(
              value: ratio,
              size: 16,
              stroke: 2.5,
              semanticsLabel: label,
            ),
            const SizedBox(width: 6),
          ],
          if (value != null)
            Text(
              value,
              style: TextStyle(
                fontFamily: kMonoFont,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.2,
                color: cInk(context),
              ),
            ),
        ],
      ),
    );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(statut: p.statut),
          const SizedBox(height: 4),
          line('Méthode', value: p.methodeLibelle),
          line('Enregistrée le', value: fmtDateTime(p.timestamp)),
          if (p.score != null)
            line(
              'Score de confiance',
              value: '${(p.score! * 100).round()}%',
              ratio: p.score,
            ),
          if (p.checkedByHuman) line('Validée par l\'enseignant'),
        ],
      ),
    );
  }

  Widget _claimCard(Reclamation r) {
    final style = reclamationStyle(context, r.statut);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  r.raison ?? 'Réclamation',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tag(
                label: style.label,
                color: style.color,
                icon: style.icon,
                dense: true,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: 'Déposée le ',
              children: [
                TextSpan(
                  text: fmtDate(r.dateReclamation, year: true),
                  style: const TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 12,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: cInkSoft(context),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            r.text,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              height: 1.45,
              color: cInk(context),
            ),
          ),
          if (r.reviewReason != null) ...[
            const SizedBox(height: 12),
            InfoBanner(
              text: 'Décision de l\'enseignant : ${r.reviewReason}',
              color: style.color,
              background: style.bg,
            ),
          ],
        ],
      ),
    );
  }

  static final _headerSoft = Colors.white.withValues(alpha: 0.82);

  // Ligne de métadonnées mono du bandeau navy (éléments joints par « · »).
  Widget _meta(String text) => Text(
    text,
    maxLines: 2,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w400,
      height: 1.35,
      color: _headerSoft,
    ),
  );

  // Statut Ouverte / Fermée (icône + libellé) au-dessus du titre de la séance.
  Widget _heroTitle(Seance seance) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      seance.estOuverte
          ? dotTag('OUVERTE', dot: kAccent, color: kAccent)
          : dotTag('FERMÉE', color: _headerSoft),
      const SizedBox(height: 6),
      Text(
        seance.titre,
        style: const TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w300,
          letterSpacing: -0.6,
          height: 1.15,
          color: Colors.white,
        ),
      ),
    ],
  );

  Widget _header(Seance seance, String classeNom, int participants, int total) {
    final rate = total > 0 ? participants / total : 0.0;

    return HeroCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _heroTitle(seance),
                const SizedBox(height: 6),
                _meta(
                  [
                    classeNom,
                    fmtDateTime(seance.debut),
                    if (seance.salle != null) seance.salle!,
                  ].join(' · '),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          RingMeter(
            value: rate,
            size: 64,
            color: rate < 0.75 ? kDangerDark : kAccent,
            trackColor: Colors.white.withValues(alpha: 0.16),
            tickColor: Colors.white.withValues(alpha: 0.6),
            threshold: 0.75,
            semanticsLabel: 'Taux de participation',
            child: Text(
              '${(rate * 100).round()}%',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w300,
                letterSpacing: -0.4,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _studentRow(
    AppState state,
    Seance seance,
    User student,
    String statutActuel,
    String methodeLabel,
  ) {
    final s = presenceStyle(context, statutActuel);
    // La carte ouvre la fiche étudiant ; le bouton de statut garde son propre menu.
    return AppCard(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      onTap: () =>
          Navigator.pushNamed(context, '/student-detail', arguments: student),
      child: Row(
        children: [
          InitialAvatar(name: student.nomComplet, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  student.nomComplet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    student.matricule ?? student.groupe ?? '',
                    methodeLabel,
                  ].where((t) => t.isNotEmpty).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 11,
                    letterSpacing: -0.2,
                    fontWeight: FontWeight.w400,
                    color: cInkSoft(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PopupMenuButton<String>(
            tooltip: 'Changer le statut',
            borderRadius: BorderRadius.circular(12),
            initialValue: statutActuel,
            onSelected: (newStatut) {
              save(
                context,
                state.setPresence(
                  seanceId: seance.id,
                  etudiantId: student.id,
                  statut: newStatut,
                ),
              );
            },
            itemBuilder: (ctx) => [
              for (final k in _statuts)
                PopupMenuItem(
                  value: k,
                  child: Text(presenceStyle(ctx, k).label),
                ),
            ],
            // Bouton texte sans fond : icône de statut + libellé + chevron, zone tactile 48 dp.
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(s.icon, color: s.color, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    s.label,
                    style: TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.2,
                      color: cInk(context),
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(AppIcons.caretDown, color: cInkSoft(context), size: 14),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClose(AppState state, Seance seance, int absents) async {
    final message = absents == 0
        ? 'Cette action est définitive.'
        : '${pluralCount(absents, 'absent sera notifié', 'absents seront notifiés')}. '
              'Cette action est définitive.';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Terminer la séance ?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: cDangerSoft(ctx),
              foregroundColor: cDanger(ctx),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Terminer'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    save(
      context,
      state.closeSession(seance.id),
      done: absents == 0
          ? 'Séance terminée.'
          : 'Séance terminée. ${pluralCount(absents, 'absent notifié', 'absents notifiés')}.',
    );
  }

  // Ligne cochable du scan facial : source + mini-anneau de confiance.
  Widget _checkRow(
    User student,
    bool value,
    String source,
    double score,
    ValueChanged<bool?> onChanged,
  ) {
    const mono = TextStyle(
      fontFamily: kMonoFont,
      fontSize: 12,
      letterSpacing: -0.2,
    );
    return CheckboxListTile(
      value: value,
      onChanged: onChanged,
      contentPadding: _h20,
      secondary: InitialAvatar(name: student.nomComplet, size: 40),
      title: Text(
        student.nomComplet,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Row(
        children: [
          Flexible(
            child: Text(
              source,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mono,
            ),
          ),
          const SizedBox(width: 10),
          RingMeter(
            value: score,
            size: 16,
            stroke: 2.5,
            semanticsLabel: 'Confiance',
          ),
          const SizedBox(width: 6),
          Text('${(score * 100).round()}%', style: mono),
        ],
      ),
    );
  }

  // Bouton de validation pleine largeur en bas des sheets (dernier ElevatedButton de l'arbre).
  Widget _sheetButton(String label, VoidCallback? onPressed) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(onPressed: onPressed, child: Text(label)),
        ),
      ),
    );
  }

  // Bottom Sheet — Scan Facial IA (appel réel au service Python)
  void _showFaceScanSheet(AppState state, Seance seance, List<User> students) {
    // Étudiants ayant consenti à la biométrie (Loi 09-08)
    final optedInStudents = students.where((s) => s.biometricConsent).toList();

    if (optedInStudents.isEmpty) {
      showModalBottomSheet<void>(
        context: context,
        builder: (ctx) => SheetHeader(
          title: 'Scan facial',
          subtitle: 'Aucun consentement',
          onClose: () => Navigator.pop(ctx),
        ),
      );
      return;
    }

    final client = AiServiceClient(host: state.aiServerHost);
    final captureService = CameraCaptureService();

    // --- État du flux de scan (persiste à travers setSheetState) ---
    var phase = _ScanPhase.capture;
    var proposalById = const <String, Proposal>{};
    final Map<String, bool> selected = {
      for (final s in optedInStudents) s.id: false,
    };
    bool saving = false;
    String? error;

    // Étapes communes à la vidéo et aux photos. [capture] rend null si l'enseignant annule.
    Future<void> runScan(
      BuildContext ctx,
      StateSetter setSheetState,
      Future<List<Uint8List>?> Function() capture,
    ) async {
      void backToCapture(String? message) => setSheetState(() {
        phase = _ScanPhase.capture;
        error = message;
      });

      setSheetState(() => phase = _ScanPhase.scanning);
      try {
        final images = await capture();
        if (!ctx.mounted) return;
        if (images == null) return backToCapture(null);
        if (images.isEmpty) return backToCapture('Aucune image à analyser.');
        final frames = await _embedFrames(images);
        if (!ctx.mounted) return;
        final result = await client.scanEmbeddings(
          sessionId: seance.id,
          classId: seance.classeId,
          studentIds: [for (final s in optedInStudents) s.id],
          modelVersion: OnDeviceFaceEngine.modelVersion,
          frames: frames,
        );
        if (!ctx.mounted) return;
        setSheetState(() {
          proposalById = {for (final p in result.proposals) p.studentId: p};
          // Pré-sélectionner les propositions acceptées
          for (final p in result.proposals) {
            selected[p.studentId] = p.accepted;
          }
          phase = _ScanPhase.results;
        });
      } catch (e) {
        if (ctx.mounted) backToCapture(e.toString());
      }
    }

    Future<List<Uint8List>?> captureVideo() async {
      final path = await captureService.pickVideoFile(maxDurationSeconds: 30);
      if (path == null) return null;
      try {
        return await VideoFrameExtractor().extractFrames(path: path);
      } finally {
        await captureService.deleteVideoFile(path);
      }
    }

    // L'extraction des images d'une vidéo n'existe que côté Android (MainActivity.kt).
    final canScanVideo = defaultTargetPlatform == TargetPlatform.android;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final countSelected = selected.values.where((v) => v).length;

          return DraggableScrollableSheet(
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (ctx, scrollCtrl) => Column(
              children: [
                SheetHeader(
                  title: 'Scan facial',
                  subtitle: pluralCount(optedInStudents.length, 'consentement'),
                  onClose: () => Navigator.pop(ctx),
                  onInfo: () => showInfoDialog(
                    ctx,
                    title: 'Reconnaissance faciale',
                    points: const [
                      'Validation professeur obligatoire avant d\'enregistrer '
                          'les présences.',
                      'Vidéos et photos analysées sur le téléphone ; seules '
                          'les empreintes sont envoyées.',
                      'Conforme CNDP n° 478-2013.',
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView(
                    controller: scrollCtrl,
                    children: [
                      // Phase 1 : Capture (vidéo recommandée, photos en secours)
                      if (phase == _ScanPhase.capture) ...[
                        const SizedBox(height: 16),
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                canScanVideo
                                    ? Icons.videocam
                                    : Icons.camera_alt,
                                size: 64,
                                color: cPrimary(context),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                canScanVideo
                                    ? 'Scanner la classe en vidéo'
                                    : 'Scanner la classe en photos',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                canScanVideo
                                    ? 'Vidéo 30 s max · analyse sur le téléphone'
                                    : 'Analyse sur le téléphone',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (canScanVideo) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () => runScan(
                                      ctx,
                                      setSheetState,
                                      captureVideo,
                                    ),
                                    icon: const Icon(Icons.videocam),
                                    label: const Text('Enregistrer une vidéo'),
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => runScan(
                                    ctx,
                                    setSheetState,
                                    () => captureService.captureMultiple(
                                      count: 8,
                                    ),
                                  ),
                                  icon: const Icon(Icons.camera_alt),
                                  label: const Text('Capturer 8 photos'),
                                ),
                              ),
                              if (error != null) ...[
                                const SizedBox(height: 12),
                                Text(
                                  error!,
                                  style: const TextStyle(
                                    color: Colors.red,
                                    fontSize: 13,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ]
                      // Phase 2 : Scan en cours
                      else if (phase == _ScanPhase.scanning) ...[
                        const SizedBox(height: 40),
                        const Center(
                          child: Column(
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text(
                                'Analyse des visages en cours...',
                                style: TextStyle(fontSize: 16),
                              ),
                            ],
                          ),
                        ),
                      ]
                      // Phase 3 : Résultats pour validation
                      else if (phase == _ScanPhase.results) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: _h20,
                          child: Text(
                            pluralCount(proposalById.length, 'proposition'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Padding(
                          padding: _h20,
                          child: Text(
                            'Cochez les présents, puis validez.',
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...optedInStudents.map((s) {
                          final score = proposalById[s.id]?.bestScore;
                          return _checkRow(
                            s,
                            selected[s.id] ?? false,
                            score == null
                                ? 'Non détecté'
                                : 'Détecté (${(score * 100).round()}%)',
                            score ?? 0,
                            (v) => setSheetState(
                              () => selected[s.id] = v ?? false,
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
                _sheetButton(
                  phase == _ScanPhase.capture
                      ? 'Fermer'
                      : 'Valider · $countSelected',
                  switch (phase) {
                    _ScanPhase.capture => () => Navigator.pop(ctx),
                    _ScanPhase.results when countSelected > 0 && !saving => () async {
                      // Score null : coché à la main, l'IA ne l'a pas reconnu.
                      final validated = <String, double?>{
                        for (final MapEntry(key: id, value: checked)
                            in selected.entries)
                          if (checked) id: proposalById[id]?.bestScore,
                      };
                      final messenger = ScaffoldMessenger.of(context);
                      setSheetState(() => saving = true);
                      try {
                        HapticFeedback.lightImpact();
                        await state.applyBatchPresences(
                          seanceId: seance.id,
                          validatedStudentScores: validated,
                          methode: 'face',
                          modelVersion: OnDeviceFaceEngine.modelVersion,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              validated.length == 1
                                  ? 'Présence enregistrée.'
                                  : '${validated.length} présences enregistrées.',
                            ),
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setSheetState(() => saving = false);
                        }
                        messenger.showSnackBar(
                          SnackBar(content: Text(errorMessage(e))),
                        );
                      }
                    },
                    _ => null,
                  },
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(client.dispose);
  }

  // Dialog Code QR
  void _showQrDialog(AppState state, Seance seance, List<User> students) {
    String? selectedStudentId = students.isNotEmpty ? students.first.id : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text('Code QR — ${seance.titre}'),
          content: SizedBox(
            width: 320,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  decoration: BoxDecoration(
                    color: cSurfaceMuted(ctx),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: cLine(ctx)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.qrCode, size: 148, color: cInk(ctx)),
                      const SizedBox(height: 4),
                      Text(
                        'SEANCE_QR_${seance.id.toUpperCase()}',
                        style: TextStyle(
                          fontFamily: kMonoFont,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.2,
                          color: cInkSoft(ctx),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'À scanner par les étudiants.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedStudentId,
                  isExpanded: true,
                  icon: const Icon(AppIcons.caretDown, size: 18),
                  decoration: const InputDecoration(
                    labelText: 'Simuler le scan pour un étudiant',
                  ),
                  items: [
                    for (final s in students)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text(
                          s.nomComplet,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setDialogState(() => selectedStudentId = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Fermer'),
            ),
            if (selectedStudentId != null)
              ElevatedButton(
                // Compact pour que les deux actions tiennent sur une ligne à 360 dp.
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 12,
                  ),
                ),
                onPressed: () {
                  HapticFeedback.lightImpact();
                  final s = state.userById(selectedStudentId!);
                  save(
                    context,
                    state.setPresence(
                      seanceId: seance.id,
                      etudiantId: selectedStudentId!,
                      statut: 'present',
                      methode: 'qr',
                    ),
                    done:
                        'Présence QR enregistrée pour ${s?.nomComplet ?? 'l\'étudiant'}.',
                  );
                  Navigator.pop(ctx);
                },
                child: const Text('Simuler Scan'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Bouton d'outil de pointage : icône au-dessus du libellé (deux lignes au besoin, tient sur 360 dp).
class _ToolButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    const style = ButtonStyle(
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      ),
    );
    final child = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 18),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            height: 1.2,
          ),
        ),
      ],
    );
    return primary
        ? ElevatedButton(onPressed: onPressed, style: style, child: child)
        : OutlinedButton(onPressed: onPressed, style: style, child: child);
  }
}
