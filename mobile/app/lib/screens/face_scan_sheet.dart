/// Scan facial d'une séance : l'enseignant photographie la salle, le service IA
/// propose les étudiants reconnus, l'enseignant coche puis valide.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/seance.dart';
import '../models/user.dart';
import '../services/ai_client.dart';
import '../state/app_state.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/ui.dart';

// Limite du service par analyse (POST /face/scan).
const _maxFrames = 8;
const _h20 = EdgeInsets.symmetric(horizontal: 20);

/// Ouvre le scan facial de [seance] pour les étudiants consentants de [students].
void showFaceScanSheet(
  BuildContext context, {
  required Seance seance,
  required List<User> students,
}) {
  if (!context.read<AppState>().ai.isConfigured) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Service IA non configuré.')),
    );
    return;
  }
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _FaceScanSheet(seance: seance, students: students),
  );
}

class _FaceScanSheet extends StatefulWidget {
  const _FaceScanSheet({required this.seance, required this.students});

  final Seance seance;
  final List<User> students;

  @override
  State<_FaceScanSheet> createState() => _FaceScanSheetState();
}

class _FaceScanSheetState extends State<_FaceScanSheet> {
  final _picker = ImagePicker();
  late final _optedIn = widget.students
      .where((s) => s.biometricConsent)
      .toList();
  final _frames = <XFile>[];
  ScanResult? _result;
  // Seules les propositions d'étudiants envoyés au service sont affichées et validables.
  var _matches = <(User, FaceProposal)>[];
  final _checked = <String, bool>{};
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _discard(_frames);
    super.dispose();
  }

  Future<void> _add(Future<List<XFile>> picking) async {
    setState(() => _error = null);
    try {
      final picked = await picking;
      final keep = mounted ? _maxFrames - _frames.length : 0;
      _discard(picked.skip(keep));
      if (keep > 0) setState(() => _frames.addAll(picked.take(keep)));
    } on PlatformException catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    }
  }

  // imageQuality garde la pleine résolution mais impose le JPEG (pas de HEIC) et
  // évite les fichiers de qualité maximale, trop lourds pour le service (8 Mo).
  void _takePhoto() => _add(
    _picker
        .pickImage(source: ImageSource.camera, imageQuality: 90)
        .then((photo) => [?photo]),
  );

  void _choosePhotos() => _add(
    _picker.pickMultiImage(
      imageQuality: 90,
      limit: _maxFrames - _frames.length,
      // Sans métadonnées : pas d'accès à la photothèque ni de position envoyée au service.
      requestFullMetadata: false,
    ),
  );

  Future<void> _analyze() async {
    final ai = context.read<AppState>().ai;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ai.scan(
        sessionId: widget.seance.id,
        classId: widget.seance.classeId,
        studentIds: [for (final s in _optedIn) s.id],
        framePaths: [for (final f in _frames) f.path],
      );
      _discard(_frames);
      if (!mounted) return;
      final byId = {for (final s in _optedIn) s.id: s};
      setState(() {
        _frames.clear();
        _result = result;
        _matches = [
          for (final p in result.proposals)
            if (byId[p.studentId] case final student?) (student, p),
        ];
        _checked
          ..clear()
          ..addAll({for (final (s, p) in _matches) s.id: p.accepted});
      });
    } catch (e) {
      if (mounted) setState(() => _error = errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _restart() => setState(() {
    _result = null;
    _matches = [];
    _checked.clear();
  });

  void _validate() {
    final validated = {
      for (final (s, p) in _matches)
        if (_checked[s.id] ?? false) s.id: p.bestScore,
    };
    HapticFeedback.lightImpact();
    save(
      context,
      context.read<AppState>().applyBatchPresences(
        seanceId: widget.seance.id,
        validatedStudentScores: validated,
        methode: 'face',
        modelVersion: _result!.modelVersion,
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${validated.length} étudiant(s) marqués présents via Scan Facial (IA).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final count = _checked.values.where((v) => v).length;
    final canAdd = !_busy && _frames.length < _maxFrames;
    final soft = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w300,
      height: 1.4,
      color: cInkSoft(context),
    );
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollCtrl) => Column(
        children: [
          SheetHeader(
            title: 'Scan Facial (IA)',
            subtitle:
                '${_optedIn.length} étudiant(s) avec consentement biométrique',
            onClose: () => Navigator.pop(context),
          ),
          const Padding(
            padding: _h20,
            child: InfoBanner(
              text:
                  'Validation enseignante obligatoire (checked_by_human = true). '
                  'Conforme CNDP n° 478-2013.',
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: InfoBanner(
                text: _error!,
                color: cDanger(context),
                background: cDangerSoft(context),
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              children: [
                if (_optedIn.isEmpty)
                  const EmptyStateWidget(
                    title: 'Aucun consentement',
                    description:
                        'Aucun étudiant n\'a consenti à la biométrie dans cette classe.',
                  )
                else if (result == null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Photographiez la salle, visages de face et bien '
                          'éclairés : jusqu\'à $_maxFrames photos.',
                          style: soft,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: canAdd ? _takePhoto : null,
                          icon: const Icon(AppIcons.scan, size: 18),
                          label: const Text('Prendre une photo'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: canAdd ? _choosePhotos : null,
                          icon: const Icon(AppIcons.plus, size: 18),
                          label: const Text('Choisir des photos'),
                        ),
                      ],
                    ),
                  )
                else if (_matches.isEmpty)
                  EmptyStateWidget(
                    title: 'Aucun étudiant reconnu',
                    description:
                        '${result.faces} visage(s) détecté(s) sur '
                        '${result.framesProcessed} photo(s). Reprenez des photos '
                        'plus nettes, visages de face.',
                    buttonLabel: 'Reprendre des photos',
                    onButtonPressed: _restart,
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                    child: Text(
                      '${result.faces} visage(s) détecté(s) sur '
                      '${result.framesProcessed} photo(s) · '
                      '${_matches.where((m) => m.$2.accepted).length} reconnu(s)',
                      style: TextStyle(
                        fontFamily: kMonoFont,
                        fontSize: 12,
                        color: cInkSoft(context),
                      ),
                    ),
                  ),
                  for (final (s, p) in _matches)
                    checkRow(
                      s.nomComplet,
                      _checked[s.id] ?? false,
                      p.accepted
                          ? 'Visage reconnu'
                          : 'Correspondance incertaine, à vérifier',
                      p.bestScore,
                      (v) => setState(() => _checked[s.id] = v ?? false),
                    ),
                ],
              ],
            ),
          ),
          if (result == null)
            sheetButton(
              _busy
                  ? 'Analyse en cours…'
                  : 'Analyser ${_frames.length} photo(s)',
              _busy || _frames.isEmpty ? null : _analyze,
            )
          else
            sheetButton(
              'Valider $count visage(s)',
              count == 0 ? null : _validate,
            ),
        ],
      ),
    );
  }
}

// Les photos de la salle ne restent pas sur l'appareil une fois envoyées ou abandonnées.
void _discard(Iterable<XFile> files) {
  for (final file in files) {
    File(file.path).delete().ignore();
  }
}
