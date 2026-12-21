/// Appel vocal (STT) via le service IA local (faster-whisper) : le professeur
/// appelle les étudiants par leur nom complet, l'étudiant répond « présent »,
/// l'audio est transcrit sur le PC (même réseau) puis supprimé immédiatement.
/// Aucun audio n'est conservé ; l'enseignant valide avant d'écrire les présences.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/seance.dart';
import '../models/user.dart';
import '../state/app_state.dart';
import '../services/ai_service_client.dart';
import '../services/ai_service_config.dart';
import '../services/ai_service_models.dart';
import '../voice/roll_call_matcher.dart';
import '../voice/voice_recorder.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/ui.dart';

const _h20 = EdgeInsets.symmetric(horizontal: 20);
// 28 s client-side margin below the server's 30 s limit.
const _maxRecording = Duration(seconds: 28);

void showVoiceRollCallSheet(
  BuildContext context, {
  required Seance seance,
  required List<User> students,
  VoiceRecorder? recorder,
  AiServiceClient? client,
}) {
  // Opt-in biométrique (Loi 09-08) : seuls les étudiants consentants sont appelés.
  final eligible = students.where((s) => s.biometricConsent).toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _VoiceRollCallSheet(
      seance: seance,
      students: eligible,
      recorder: recorder,
      client: client,
    ),
  );
}

class _VoiceRollCallSheet extends StatefulWidget {
  final Seance seance;
  final List<User> students;
  final VoiceRecorder? recorder;
  final AiServiceClient? client;

  const _VoiceRollCallSheet({
    required this.seance,
    required this.students,
    this.recorder,
    this.client,
  });

  @override
  State<_VoiceRollCallSheet> createState() => _VoiceRollCallSheetState();
}

class _VoiceRollCallSheetState extends State<_VoiceRollCallSheet> {
  late final RollCallMatcher _matcher;
  late final VoiceRecorder _recorder;
  String _committed = '';
  Map<String, VoiceReply> _replies = const {};
  Map<String, double> _scores = const {};
  List<String> _ambiguous = const [];
  final Map<String, bool> _manual = {};
  bool _starting = false;
  bool _recording = false;
  bool _transcribing = false;
  bool _saving = false;
  bool _closed = false;
  String? _error;
  String? _voiceModelVersion;
  Timer? _maxTimer;
  AiServiceClient? _ownedClient;

  @override
  void initState() {
    super.initState();
    _matcher = RollCallMatcher({
      for (final s in widget.students) s.id: s.nomComplet,
    });
    _recorder = widget.recorder ?? RecordVoiceRecorder();
  }

  @override
  void dispose() {
    _closed = true;
    _maxTimer?.cancel();
    _ownedClient?.dispose();
    _ownedClient = null;
    unawaited(_recorder.dispose());
    super.dispose();
  }

  String _friendlyError(Object e) {
    if (e is AiServiceException) {
      switch (e.code) {
        case 'AUDIO_TOO_LONG':
        case 'AUDIO_TOO_LARGE':
          return 'Extrait audio trop long ou trop volumineux (max 28 s / 1 Mo).';
        case 'VOICE_UNAVAILABLE':
          return 'Service vocal indisponible sur le PC. Vérifiez que le '
              'service IA est démarré et le modèle Whisper installé.';
        case 'INVALID_AUDIO':
          return 'Extrait audio invalide. Réessayez.';
        case 'UNAUTHORIZED':
          return 'Clé API requise ou invalide.';
        case 'INVALID_ROSTER':
          return 'Liste des étudiants invalide.';
        default:
          return 'Erreur du service vocal : ${e.detail}';
      }
    }
    if (e is AiServiceHttpException) {
      return 'Erreur du service IA (${e.statusCode}).';
    }
    return e.toString();
  }

  void _onRecorderError(Object error) {
    if (!mounted || _closed) return;
    _maxTimer?.cancel();
    _maxTimer = null;
    setState(() {
      _recording = false;
      _starting = false;
      _error = 'Micro indisponible : $error';
    });
  }

  void _onRecorderDone() {
    if (!mounted || _closed || !_recording) return;
    _maxTimer?.cancel();
    _maxTimer = null;
    setState(() {
      _recording = false;
      _starting = false;
      _error = 'Enregistrement interrompu. Réessayez.';
    });
  }

  Future<void> _startRecording() async {
    if (_saving || _transcribing || _recording || _starting) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final granted = await _recorder.hasPermission();
      if (!mounted || _closed) {
        if (mounted) setState(() => _starting = false);
        return;
      }
      if (!granted) {
        setState(() {
          _starting = false;
          _error = 'Autorisez le microphone pour utiliser l\'appel vocal.';
        });
        return;
      }
      await _recorder.start(
        onError: _onRecorderError,
        onDone: _onRecorderDone,
      );
      if (!mounted || _closed) {
        // Feuille fermée pendant le démarrage natif : libère le micro.
        unawaited(_recorder.cancel());
        return;
      }
      setState(() {
        _starting = false;
        _recording = true;
        _error = null;
      });
      _maxTimer?.cancel();
      _maxTimer = Timer(_maxRecording, () {
        if (mounted && !_closed) {
          unawaited(_stopAndTranscribe());
        }
      });
    } catch (e) {
      if (!mounted || _closed) return;
      setState(() {
        _starting = false;
        _recording = false;
        _error = 'Micro indisponible : $e';
      });
    }
  }

  Future<void> _stopAndTranscribe() async {
    if (!_recording || _transcribing || _saving) return;
    _maxTimer?.cancel();
    _maxTimer = null;
    setState(() {
      _recording = false;
      _starting = false;
      _transcribing = true;
      _error = null;
    });
    AiServiceClient? ownedClient;
    try {
      final wav = await _recorder.stop();
      if (!mounted || _closed) return;
      if (wav == null || wav.length <= 44) {
        setState(() {
          _transcribing = false;
          _error = 'Enregistrement vide : parlez plus près du microphone.';
        });
        return;
      }
      final AiServiceClient client;
      if (widget.client != null) {
        client = widget.client!;
      } else {
        final state = context.read<AppState>();
        final config = AiServiceConfig.lan(state.aiServerHost);
        ownedClient = AiServiceClient(
          baseUrl: config.baseUrl,
          apiKey: config.apiKey,
        );
        _ownedClient = ownedClient;
        client = ownedClient;
      }
      final result = await client.transcribeVoice(
        wavBytes: wav,
        rosterNames: widget.students.map((s) => s.nomComplet).toList(),
      );
      if (!mounted || _closed) return;
      final text = result.transcript.trim();
      if (text.isEmpty) {
        setState(() {
          _transcribing = false;
          _error = 'Aucune parole reconnue. Réessayez en parlant clairement.';
        });
        return;
      }
      final existing = _committed.trim();
      _committed = existing.isEmpty ? text : '$existing $text';
      _voiceModelVersion = result.model;
      _applyTranscript(_committed);
      setState(() {
        _transcribing = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted || _closed) return;
      setState(() {
        _transcribing = false;
        _error = _friendlyError(e);
      });
    } finally {
      if (ownedClient != null) {
        if (identical(_ownedClient, ownedClient)) _ownedClient = null;
        ownedClient.dispose();
      }
    }
  }

  void _applyTranscript(String transcript) {
    final result = _matcher.match(transcript);
    _replies = {
      for (final entry in result.matches.entries) entry.key: entry.value.reply,
    };
    _scores = {
      for (final entry in result.matches.entries) entry.key: entry.value.score,
    };
    _ambiguous = result.ambiguousNames;
  }

  bool _isSelected(User student) =>
      _manual[student.id] ?? (_replies[student.id] == VoiceReply.present);

  Future<void> _validate(List<User> students) async {
    final validated = <String, double>{};
    for (final s in students) {
      if (_isSelected(s)) {
        validated[s.id] = _scores[s.id] ?? 0.95;
      }
    }
    if (validated.isEmpty) return;
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      HapticFeedback.lightImpact();
      await state.applyBatchPresences(
        seanceId: widget.seance.id,
        validatedStudentScores: validated,
        methode: 'voice',
        modelVersion: _voiceModelVersion ?? 'faster-whisper',
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            '${validated.length} réponse(s) vocale(s) validée(s).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'Erreur lors de l\'enregistrement : $e';
      });
    }
  }

  Widget _voiceRow(BuildContext context, User student) {
    const mono = TextStyle(
      fontFamily: kMonoFont,
      fontSize: 12,
      letterSpacing: -0.2,
    );
    final reply = _replies[student.id] ?? VoiceReply.none;
    final score = _scores[student.id];
    final heard = _scores.containsKey(student.id);
    final source = reply == VoiceReply.present
        ? 'Présent (voix)'
        : reply == VoiceReply.absent
        ? 'Absent (voix)'
        : heard
        ? 'Appelé sans réponse'
        : 'Non détecté';
    return CheckboxListTile(
      value: _isSelected(student),
      onChanged: _saving
          ? null
          : (value) => setState(() => _manual[student.id] = value ?? false),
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
          if (score != null) ...[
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
        ],
      ),
    );
  }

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

  @override
  Widget build(BuildContext context) {
    final students = widget.students;
    final selectedCount = students.where(_isSelected).length;
    final displayTranscript = _committed.trim();
    final unansweredNames = [
      for (final s in students)
        if (_replies[s.id] == VoiceReply.none) s.nomComplet,
    ];
    final busy = _starting || _recording || _transcribing || _saving;
    final bannerText = _saving
        ? 'Enregistrement...'
        : _transcribing
        ? 'Transcription en cours...'
        : _starting
        ? 'Démarrage du microphone...'
        : _recording
        ? 'Enregistrement en cours (28 s max) : appelez un étudiant, '
              'l\'étudiant répond « présent », puis appuyez sur « Arrêter ».'
        : 'Appuyez sur « Parler », appelez un étudiant, l\'étudiant répond '
              '« présent », puis appuyez sur « Arrêter ».';
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          SheetHeader(
            title: 'Appel Vocal (STT)',
            subtitle: 'Reconnaissance via le service IA local (Whisper)',
            onClose: () => Navigator.pop(ctx),
          ),
          Padding(
            padding: _h20,
            child: InfoBanner(text: bannerText),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              children: [
                if (students.isEmpty)
                  const EmptyStateWidget(
                    title: 'Aucun consentement',
                    description:
                        'Aucun étudiant n\'a consenti à la biométrie dans '
                        'cette classe.',
                  )
                else ...[
                  Padding(
                    padding: _h20,
                    child: Text(
                      displayTranscript.isEmpty
                          ? 'Transcription : (aucune transcription pour l\'instant…)'
                          : 'Transcription : $displayTranscript',
                      style: TextStyle(
                        fontSize: 13,
                        color: cInkSoft(context),
                      ),
                    ),
                  ),
                  if (_ambiguous.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Text(
                        'Nom ambigu : ${_ambiguous.join(', ')} — '
                        'cochez manuellement.',
                        style: TextStyle(
                          fontSize: 12,
                          color: cWarning(context),
                        ),
                      ),
                    ),
                  if (unansweredNames.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Text(
                        'Nom reconnu sans réponse « présent » : '
                        '${unansweredNames.join(', ')} — dites « présent » '
                        'ou cochez manuellement.',
                        style: TextStyle(
                          fontSize: 12,
                          color: cWarning(context),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  ...students.map((s) => _voiceRow(context, s)),
                ],
              ],
            ),
          ),
          if (students.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: SizedBox(
                width: double.infinity,
                child: _transcribing
                    ? OutlinedButton.icon(
                        onPressed: null,
                        icon: const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        label: const Text('Transcription en cours...'),
                      )
                    : _recording
                    ? ElevatedButton.icon(
                        onPressed: _saving ? null : _stopAndTranscribe,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: const Text('Arrêter et analyser'),
                      )
                    : _starting
                    ? OutlinedButton.icon(
                        onPressed: null,
                        icon: const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        label: const Text('Démarrage...'),
                      )
                    : ElevatedButton.icon(
                        onPressed: _saving ? null : _startRecording,
                        icon: const Icon(Icons.mic),
                        label: const Text('Parler'),
                      ),
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Text(
                _error!,
                style: TextStyle(
                  color: cDanger(context),
                  fontSize: 13,
                ),
              ),
            ),
          _sheetButton(
            'Valider $selectedCount réponse(s) vocale(s)',
            selectedCount == 0 || busy
                ? null
                : () => _validate(students),
          ),
        ],
      ),
    );
  }
}
