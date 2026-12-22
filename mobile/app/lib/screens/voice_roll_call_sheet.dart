/// Appel vocal (STT) sur l'appareil : le professeur appelle les étudiants par
/// leur nom, l'étudiant répond « présent », la transcription est associée au
/// roster de la séance. Aucun audio n'est enregistré ni conservé ; l'enseignant
/// valide avant l'écriture des présences.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../models/seance.dart';
import '../models/user.dart';
import '../state/app_state.dart';
import '../voice/roll_call_matcher.dart';
import '../voice/speech_errors.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/ui.dart';

const _h20 = EdgeInsets.symmetric(horizontal: 20);

void showVoiceRollCallSheet(
  BuildContext context, {
  required Seance seance,
  required List<User> students,
  SpeechToText? speech,
}) {
  // Opt-in biométrique (Loi 09-08) : seuls les étudiants consentants sont appelés.
  final eligible = students.where((s) => s.biometricConsent).toList();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _VoiceRollCallSheet(
      seance: seance,
      students: eligible,
      speech: speech ?? SpeechToText(),
    ),
  );
}

class _VoiceRollCallSheet extends StatefulWidget {
  final Seance seance;
  final List<User> students;
  final SpeechToText speech;

  const _VoiceRollCallSheet({
    required this.seance,
    required this.students,
    required this.speech,
  });

  @override
  State<_VoiceRollCallSheet> createState() => _VoiceRollCallSheetState();
}

class _VoiceRollCallSheetState extends State<_VoiceRollCallSheet> {
  late final RollCallMatcher _matcher;
  String _committed = '';
  String _live = '';
  String _lastTranscript = '';
  Map<String, VoiceReply> _replies = const {};
  Map<String, double> _scores = const {};
  List<String> _ambiguous = const [];
  final Map<String, bool> _manual = {};
  bool _initializing = true;
  bool _available = false;
  bool _wantListening = false;
  bool _listening = false;
  bool _saving = false;
  bool _closed = false;
  bool _restartTimerActive = false;
  String? _error;
  String? _localeId;

  @override
  void initState() {
    super.initState();
    _matcher = RollCallMatcher({
      for (final s in widget.students) s.id: s.nomComplet,
    });
    _initSpeech();
  }

  @override
  void dispose() {
    _closed = true;
    widget.speech.cancel();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    if (widget.students.isEmpty) {
      setState(() => _initializing = false);
      return;
    }
    try {
      final available = await widget.speech.initialize(
        onStatus: _onStatus,
        onError: _onError,
      );
      if (!mounted) return;
      if (!available) {
        setState(() {
          _initializing = false;
          _available = false;
          _error = 'Reconnaissance vocale indisponible sur cet appareil.';
        });
        return;
      }
      try {
        final locales = await widget.speech.locales();
        if (!mounted) return;
        final french = locales.where(
          (locale) => locale.localeId.toLowerCase().startsWith('fr'),
        );
        _localeId = french.isEmpty ? null : french.first.localeId;
      } catch (_) {
        // Fall back to the system locale.
      }
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _available = true;
        _wantListening = true;
      });
      await _startListening();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _initializing = false;
        _available = false;
        _error = 'Reconnaissance vocale indisponible : $e';
      });
    }
  }

  Future<void> _startListening() async {
    if (_closed || !_available || !_wantListening || widget.speech.isListening) {
      return;
    }
    try {
      await widget.speech.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          localeId: _localeId,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          // Prefer on-device recognition on Android (raw audio stays on phone
          // when the offline language pack is available).
          onDevice: defaultTargetPlatform == TargetPlatform.android,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 6),
        ),
      );
      if (!mounted) return;
      setState(() {
        _listening = true;
        _error = null;
      });
    } on ListenFailedException {
      // Previous session not fully closed yet: try again shortly.
      if (!mounted) return;
      setState(() => _listening = false);
      _scheduleRestart();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _listening = false;
        _wantListening = false;
        _error = 'Micro indisponible : $e';
      });
    }
  }

  void _scheduleRestart() {
    if (_closed || !_wantListening || _restartTimerActive) return;
    _restartTimerActive = true;
    Future<void>.delayed(const Duration(milliseconds: 400), () {
      _restartTimerActive = false;
      if (!mounted || _closed || !_wantListening) return;
      _startListening();
    });
  }

  void _commitLive() {
    final live = _live.trim();
    if (live.isEmpty) return;
    final existing = _committed.trim();
    _committed = existing.isEmpty ? live : '$existing $live';
    _live = '';
    _lastTranscript = _committed;
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted || _closed) return;
    _live = result.recognizedWords;
    final transcript = _committed.trim().isEmpty
        ? _live
        : '${_committed.trim()} $_live';
    _lastTranscript = transcript;
    _applyTranscript(transcript);
    setState(() {});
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

  void _onStatus(String status) {
    if (!mounted || _closed) return;
    if (status == SpeechToText.listeningStatus) {
      if (!_listening) setState(() => _listening = true);
      return;
    }
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _commitLive();
      if (_listening) setState(() => _listening = false);
      _scheduleRestart();
    }
  }

  void _onError(SpeechRecognitionError error) {
    if (!mounted || _closed) return;
    _commitLive();
    switch (classifySpeechError(error.errorMsg)) {
      case SpeechErrorAction.retry:
        if (_listening) setState(() => _listening = false);
        _scheduleRestart();
      case SpeechErrorAction.retrySystemLocale:
        if (_localeId != null) {
          setState(() {
            _localeId = null;
            _listening = false;
          });
          _scheduleRestart();
        } else {
          setState(() {
            _wantListening = false;
            _listening = false;
            _error = 'Langue de reconnaissance indisponible.';
          });
        }
      case SpeechErrorAction.stop:
        setState(() {
          _wantListening = false;
          _listening = false;
          _error = error.errorMsg == 'error_permission'
              ? 'Autorisez le microphone pour utiliser l\'appel vocal.'
              : 'Erreur de reconnaissance vocale : ${error.errorMsg}';
        });
    }
  }

  Future<void> _toggleListening() async {
    if (_saving || !_available) return;
    if (_wantListening) {
      _wantListening = false;
      _commitLive();
      await widget.speech.stop();
      if (!mounted) return;
      setState(() {
        _listening = false;
        _applyTranscript(_committed);
      });
    } else {
      setState(() {
        _wantListening = true;
        _error = null;
      });
      await _startListening();
    }
  }

  Future<void> _retryInit() async {
    setState(() {
      _initializing = true;
      _available = false;
      _error = null;
    });
    await _initSpeech();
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
        modelVersion: 'speech_to_text',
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
    final displayTranscript = _lastTranscript.trim();
    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          SheetHeader(
            title: 'Appel Vocal (STT)',
            subtitle: 'Reconnaissance vocale sur l\'appareil (Français)',
            onClose: () => Navigator.pop(ctx),
          ),
          Padding(
            padding: _h20,
            child: InfoBanner(
              text: _saving
                  ? 'Enregistrement...'
                  : !_available
                  ? 'Reconnaissance vocale indisponible.'
                  : _wantListening
                  ? 'Écoute en cours : appelez chaque étudiant, '
                        'l\'étudiant répond « présent ».'
                  : 'Écoute arrêtée. Appuyez sur « Reprendre l\'écoute ».',
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: scrollCtrl,
              children: [
                if (_initializing)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (students.isEmpty)
                  const EmptyStateWidget(
                    title: 'Aucun consentement',
                    description:
                        'Aucun étudiant n\'a consenti à la biométrie dans '
                        'cette classe.',
                  )
                else if (!_available)
                  Padding(
                    padding: _h20,
                    child: Column(
                      children: [
                        const EmptyStateWidget(
                          title: 'Micro indisponible',
                          description:
                              'La reconnaissance vocale n\'est pas disponible '
                              'sur cet appareil ou le micro est bloqué.',
                        ),
                        if (_error != null)
                          Text(
                            _error!,
                            style: TextStyle(
                              color: cDanger(context),
                              fontSize: 13,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _retryInit,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Réessayer'),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Padding(
                    padding: _h20,
                    child: Text(
                      displayTranscript.isEmpty
                          ? 'Transcription : (en attente de parole…)'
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
                  const SizedBox(height: 8),
                  ...students.map((s) => _voiceRow(context, s)),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                    child: OutlinedButton.icon(
                      onPressed: _saving ? null : _toggleListening,
                      icon: Icon(
                        _wantListening
                            ? Icons.stop_circle_outlined
                            : Icons.mic,
                      ),
                      label: Text(
                        _wantListening
                            ? 'Arrêter l\'écoute'
                            : 'Reprendre l\'écoute',
                      ),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: _h20,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: cDanger(context),
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          _sheetButton(
            'Valider $selectedCount réponse(s) vocale(s)',
            selectedCount == 0 || _saving
                ? null
                : () => _validate(students),
          ),
        ],
      ),
    );
  }
}
