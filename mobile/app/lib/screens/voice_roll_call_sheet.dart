/// Appel vocal libre : l'enseignant appelle les étudiants dans l'ordre de son choix
/// et la reconnaissance vocale suit les réponses. Rien n'est écrit avant la
/// validation de l'enseignant.
library;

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
import '../voice/roll_call.dart';
import '../widgets/app_icons.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';

const _h20 = EdgeInsets.symmetric(horizontal: 20);

/// Ouvre l'appel vocal de [seance] pour ses [students].
void showVoiceRollCallSheet(
  BuildContext context, {
  required Seance seance,
  required List<User> students,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // Fermeture par la croix seulement, qui demande confirmation : un geste
    // malheureux perdrait tout l'appel. Sans glissement, pas de poignée non plus.
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _VoiceRollCallSheet(seance: seance, students: students),
  );
}

// Le micro écoute, redémarre entre deux écoutes, ou s'est arrêté.
enum _Listening { on, starting, off }

class _VoiceRollCallSheet extends StatefulWidget {
  const _VoiceRollCallSheet({required this.seance, required this.students});

  final Seance seance;
  final List<User> students;

  @override
  State<_VoiceRollCallSheet> createState() => _VoiceRollCallSheetState();
}

class _VoiceRollCallSheetState extends State<_VoiceRollCallSheet> {
  final _speech = SpeechToText();
  late final _rollCall = RollCall({
    for (final s in widget.students) s.id: s.nomComplet,
  });
  late final _byId = {for (final s in widget.students) s.id: s};
  late final _sorted = [...widget.students]
    ..sort((a, b) => _sortKey(a).compareTo(_sortKey(b)));
  // État au début de l'écoute en cours, puis ce même état complété par ce qu'elle
  // a transcrit jusqu'ici.
  var _committed = emptyRollCall;
  var _live = emptyRollCall;
  // Corrections de l'enseignant, prioritaires sur la voix ; null : retiré de l'appel.
  final _manual = <String, Reply?>{};
  var _available = false;
  var _listening = _Listening.starting;
  // Écoutes terminées en erreur d'affilée : à trois, la relance attend l'enseignant.
  var _failures = 0;
  var _closed = false;
  var _heard = '';
  String? _notice;
  String? _localeId;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void dispose() {
    _closed = true;
    _speech
      ..statusListener = null
      ..errorListener = null
      ..cancel();
    super.dispose();
  }

  Reply? _replyOf(String id) =>
      _manual.containsKey(id) ? _manual[id] : _live.replies[id];

  // Étudiants appelés ou pointés à la main, le plus récent en tête.
  List<String> get _called => [
    for (final id in {..._live.replies.keys, ..._manual.keys}.toList().reversed)
      if (_replyOf(id) != null) id,
  ];

  Future<void> _start() async {
    try {
      _available = await _speech.initialize();
      if (_available) _localeId = _french(await _speech.locales());
    } on PlatformException {
      _available = false;
    }
    if (!mounted) return;
    if (!_available) {
      setState(() {
        _listening = _Listening.off;
        _notice =
            'Reconnaissance vocale indisponible : autorisez le micro et la '
            'reconnaissance vocale dans les Réglages, ou cochez les étudiants '
            'à la main.';
      });
      return;
    }
    // L'instance est partagée et initialize() ne pose ses écouteurs qu'au premier appel.
    _speech
      ..statusListener = _onStatus
      ..errorListener = _onError;
    _listen();
  }

  Future<void> _listen({bool retry = false}) async {
    if (_closed) return;
    setState(() => _listening = _Listening.starting);
    try {
      await _speech.listen(
        onResult: _onResult,
        listenOptions: SpeechListenOptions(
          localeId: _localeId,
          listenMode: ListenMode.dictation,
          // Une écoute s'arrête après 30 s, ou 8 s de silence, et la suivante
          // repart aussitôt : iOS limite une reconnaissance à une minute environ.
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 8),
          // Le simulateur iOS enregistre à 44,1 kHz quand sa session annonce 48 kHz :
          // sans ce taux, l'écoute y échoue (« Format mismatch »).
          sampleRate: 44100,
          // shortcut: iOS reconnaît en ligne, car speech_to_text 7.5 ne dit pas si le
          // mode local y est possible et un onDevice refusé laisse le micro ouvert ;
          // l'activer sur iOS via hasOnDeviceSupport (speech_to_text 7.6).
          onDevice: defaultTargetPlatform == TargetPlatform.android,
        ),
      );
    } on ListenFailedException {
      // Compté plus bas, comme un refus.
    }
    // La plateforme refuse sans rien dire une écoute tant que la précédente n'est
    // pas tout à fait close (cas normal quand iOS clôt lui-même une écoute
    // silencieuse) : le premier nouvel essai, un peu plus tard, ne compte pas.
    if (!mounted || _closed || _speech.isListening) return;
    if (!retry || ++_failures < 3) {
      Future.delayed(
          const Duration(milliseconds: 500), () => _listen(retry: true));
    } else {
      setState(() => _listening = _Listening.off);
    }
  }

  void _onStatus(String status) {
    if (!mounted || _closed) return;
    if (status == SpeechToText.listeningStatus) {
      setState(() => _listening = _Listening.on);
    } else if (status == SpeechToText.doneStatus) {
      _committed = _live;
      if (_failures < 3) {
        _listen();
      } else {
        setState(() => _listening = _Listening.off);
      }
    }
  }

  // Le silence entre deux appels n'est pas une panne : selon la plateforme, une
  // écoute muette finit en no_match, speech_timeout ou retry (code 203 sur iOS).
  void _onError(SpeechRecognitionError error) {
    const silence = {'error_no_match', 'error_speech_timeout', 'error_retry'};
    if (!silence.contains(error.errorMsg)) _failures++;
  }

  void _onResult(SpeechRecognitionResult result) {
    if (!mounted || _closed) return;
    final live = _rollCall.apply(_committed, result.recognizedWords);
    // L'enseignant regarde la classe, pas l'écran : chaque nom ou réponse compris vibre.
    if (live.current != _live.current ||
        !mapEquals(live.replies, _live.replies)) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _failures = 0;
      _heard = result.recognizedWords;
      _live = live;
      if (result.finalResult) _committed = live;
    });
  }

  void _resume() {
    _failures = 0;
    _listen();
  }

  void _mark(String id, Reply? reply) {
    HapticFeedback.lightImpact();
    setState(() => _manual[id] = reply);
  }

  Future<void> _close() async {
    final pending = _called.length;
    if (pending > 0) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Abandonner l\'appel ?'),
          content: Text('$pending pointage(s) ne seront pas enregistré(s).'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Continuer'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: cDangerSoft(ctx),
                foregroundColor: cDanger(ctx),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Abandonner'),
            ),
          ],
        ),
      );
      if (leave != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  // Sans réponse vaut absent ; les étudiants jamais appelés ne sont pas touchés.
  void _validate() {
    final called = _called;
    final present = {
      for (final id in called)
        if (_replyOf(id) == Reply.present) id: 1.0,
    };
    final absent = [
      for (final id in called)
        if (_replyOf(id) != Reply.present) id,
    ];
    _closed = true;
    _speech.cancel();
    HapticFeedback.lightImpact();
    save(
      context,
      context.read<AppState>().applyBatchPresences(
        seanceId: widget.seance.id,
        validatedStudentScores: present,
        absentStudentIds: absent,
        methode: 'voice',
        modelVersion: 'speech_to_text',
      ),
    );
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Appel vocal enregistré : ${present.length} présent(s), '
          '${absent.length} absent(s).',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final called = _called;
    int count(Reply reply) => called.where((id) => _replyOf(id) == reply).length;
    final uncalled = [
      for (final s in _sorted)
        if (_replyOf(s.id) == null) s,
    ];
    final current = _live.current;
    final currentReply = current == null ? null : _replyOf(current);
    final soft = TextStyle(fontSize: 13, height: 1.4, color: cInkSoft(context));
    final warnings = [
      if (_live.ambiguous case final word?)
        'Plusieurs étudiants répondent à « $word » : dites le nom complet.',
      ?_notice,
    ];
    return PopScope(
      canPop: called.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        expand: false,
        shouldCloseOnMinExtent: false,
        builder: (context, scrollCtrl) => Column(
          children: [
            // La place de la poignée absente, au-dessus du titre.
            const SizedBox(height: 24),
            SheetHeader(
              title: 'Appel Vocal (STT)',
              subtitle:
                  '${count(Reply.present)} présent(s) · '
                  '${count(Reply.absent)} absent(s) · '
                  '${count(Reply.none)} sans réponse',
              onClose: _close,
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                children: [
                  const Padding(
                    padding: _h20,
                    child: InfoBanner(
                      text:
                          'Appelez les étudiants dans l\'ordre de votre choix : '
                          '« présent » les marque présents, « absent » absents.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _listeningStatus(soft),
                  if (current != null && currentReply != null)
                    _currentCard(_byId[current]!, currentReply),
                  for (final warning in warnings)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: InfoBanner(
                        text: warning,
                        color: cWarning(context),
                        background: cWarningSoft(context),
                      ),
                    ),
                  const SizedBox(height: 8),
                  for (final id in called)
                    checkRow(
                      _byId[id]!.nomComplet,
                      _replyOf(id) == Reply.present,
                      _source(id),
                      null,
                      (v) => _mark(id, v == true ? Reply.present : Reply.absent),
                    ),
                  if (uncalled.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                      child: Text('Non appelés (${uncalled.length})', style: soft),
                    ),
                    for (final s in uncalled)
                      checkRow(
                        s.nomComplet,
                        false,
                        'Non appelé',
                        null,
                        (_) => _mark(s.id, Reply.present),
                      ),
                  ],
                ],
              ),
            ),
            if (called.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Text(
                  '${count(Reply.none)} sans réponse enregistré(s) absent(s) · '
                  '${uncalled.length} non appelé(s) inchangé(s)',
                  textAlign: TextAlign.center,
                  style: soft,
                ),
              ),
            sheetButton(
              'Valider ${called.length} étudiant(s)',
              called.isEmpty ? null : _validate,
            ),
          ],
        ),
      ),
    );
  }

  String _source(String id) {
    if (_manual.containsKey(id)) return 'Pointé à la main';
    return switch (_live.replies[id]!) {
      Reply.present => 'Réponse « présent »',
      Reply.absent => 'Déclaré absent',
      Reply.none => 'Sans réponse : compté absent',
    };
  }

  Widget _listeningStatus(TextStyle soft) => Padding(
    padding: _h20,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        switch (_listening) {
          _Listening.on => Tag(
            icon: AppIcons.microphone,
            color: cSuccess(context),
            label: 'Écoute en cours…',
          ),
          _Listening.starting => const Tag(
            icon: AppIcons.microphone,
            label: 'Démarrage de l\'écoute…',
          ),
          _Listening.off => Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Tag(
                icon: AppIcons.warningCircle,
                color: cDanger(context),
                label: 'Écoute arrêtée',
              ),
              if (_available)
                TextButton.icon(
                  onPressed: _resume,
                  icon: const Icon(AppIcons.microphone, size: 18),
                  label: const Text('Reprendre l\'écoute'),
                ),
            ],
          ),
        },
        if (_heard.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '« ${_tail(_heard)} »',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: soft.copyWith(fontFamily: kMonoFont),
            ),
          ),
      ],
    ),
  );

  // Le dernier étudiant appelé, en grand ; la croix le retire si le nom a été mal
  // compris (sinon le « présent » suivant pointerait le mauvais étudiant).
  Widget _currentCard(User student, Reply reply) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                student.nomComplet,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -0.4,
                  color: cInk(context),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                switch (reply) {
                  Reply.present => 'Présent',
                  Reply.absent => 'Absent',
                  Reply.none => 'Appelé, en attente de réponse…',
                },
                style: TextStyle(
                  fontSize: 14,
                  color: switch (reply) {
                    Reply.present => cSuccess(context),
                    Reply.absent => cDanger(context),
                    Reply.none => cWarning(context),
                  },
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Ce n\'est pas cet étudiant',
          icon: const Icon(AppIcons.x),
          onPressed: () => _mark(student.id, null),
        ),
      ],
    ),
  );
}

// Fin de la transcription en cours, sur une ligne.
String _tail(String text) =>
    text.length <= 60 ? text : '…${text.substring(text.length - 60)}';

String _sortKey(User u) => normalize('${u.nom} ${u.prenom}');

// fr-FR sur iOS, fr_FR sur Android ; à défaut, la langue de l'appareil.
String? _french(List<LocaleName> locales) => locales
    .map((l) => l.localeId)
    .where((id) => id.replaceAll('-', '_') == 'fr_FR')
    .firstOrNull;
