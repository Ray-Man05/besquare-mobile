library;

/// Dashboard étudiant avec 3 onglets fonctionnels : Présences, Réclamations, Alertes & Profil.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../services/ai_client.dart';
import '../state/app_state.dart';
import '../models/app_notification.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/status_badge.dart';
import '../widgets/ui.dart';
import 'complaint_dialog.dart';
import '../widgets/app_icons.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  int _selectedIndex = 0;

  void _openSeance(Seance seance) =>
      Navigator.pushNamed(context, '/session-details', arguments: seance);

  Future<void> _complain(User student, {String? initialSeanceId}) async {
    final sent = await showSubmitComplaintDialog(
      context,
      student: student,
      initialSeanceId: initialSeanceId,
    );
    // aller sur l'onglet Réclamations
    if (sent && mounted) setState(() => _selectedIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final student = state.currentUser!;
    final unreadCount = state.unreadNotificationsCount(student.id);

    return Scaffold(
      appBar: AppBar(
        // Réduit le titre plutôt que de le tronquer sur les écrans de 360 dp.
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text('Mon Espace Étudiant'),
        ),
        actions: [
          HeaderIconButton(
            icon: AppIcons.gearSix,
            tooltip: 'Paramètres',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
          const SizedBox(width: 8),
          HeaderIconButton(
            icon: AppIcons.signOut,
            tooltip: 'Déconnexion',
            onPressed: state.signOut,
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _presencesTab(state, student),
          _reclamationsTab(state, student),
          _alertsAndProfileTab(state, student),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _selectedIndex,
        onSelected: (i) => setState(() => _selectedIndex = i),
        destinations: [
          const NavigationDestination(
            icon: Icon(AppIcons.chartDonut),
            selectedIcon: Icon(AppIcons.chartDonutFill),
            label: 'Présences',
          ),
          const NavigationDestination(
            icon: Icon(AppIcons.chatCircleText),
            selectedIcon: Icon(AppIcons.chatCircleTextFill),
            label: 'Réclamations',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(AppIcons.bell),
            ),
            selectedIcon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(AppIcons.bellFill),
            ),
            label: 'Alertes & Profil',
          ),
        ],
      ),
    );
  }

  // Onglet 1 : Présences & Statistiques personnelles
  Widget _presencesTab(AppState state, User student) {
    final presences = state.presencesForStudent(student.id);
    final taux = state.tauxPresenceForStudent(student.id);
    final claims = activeClaims(state, student.id);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        _greetingCard(student, taux),
        const SizedBox(height: 24),
        const SectionHeader(title: 'Statistiques de présence'),
        const SizedBox(height: 12),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${presences.length}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w100,
                      letterSpacing: -0.6,
                      height: 1,
                      color: cInk(context),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'séances au total',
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
              const SizedBox(height: 16),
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
            title: 'Aucune séance',
            description: 'Aucune séance enregistrée pour le moment.',
          )
        else
          for (final p in presences)
            _presenceRow(state, student, p, claims[p.seanceId]),
      ],
    );
  }

  Widget _greetingCard(User student, double taux) {
    final ok = taux >= 0.75;
    final muted = Colors.white.withValues(alpha: 0.8);
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialAvatar(
                name: student.nomComplet,
                size: 48,
                onGradient: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bonjour, ${student.prenom}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${student.groupe ?? 'Étudiant FST'} · Matricule ${student.matricule ?? student.id}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: kMonoFont,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.2,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              RingMeter(
                value: taux,
                size: 88,
                stroke: 7,
                color: ok ? kAccent : kDangerDark,
                trackColor: Colors.white.withValues(alpha: 0.16),
                tickColor: Colors.white.withValues(alpha: 0.6),
                threshold: 0.75,
                semanticsLabel: 'Taux d\'assiduité',
                child: Text(
                  '${(taux * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w100,
                    letterSpacing: -0.8,
                    height: 1,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Taux d\'assiduité',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Tag(
                      label: ok ? 'Objectif atteint' : 'Sous le seuil',
                      icon: ok ? AppIcons.sealCheck : AppIcons.warningCircle,
                      color: ok ? kAccent : kDangerDark,
                      textColor: Colors.white,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Seuil minimum requis : 75 %',
                      style: TextStyle(
                        fontFamily: kMonoFont,
                        fontSize: 11,
                        fontWeight: FontWeight.w400,
                        letterSpacing: -0.2,
                        color: muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _presenceRow(
    AppState state,
    User student,
    Presence p,
    Reclamation? claim,
  ) {
    final seance = state.seanceById(p.seanceId);
    final claimStyle = claim == null
        ? null
        : reclamationStyle(context, claim.statut);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: seance == null ? null : () => _openSeance(seance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  seance?.titre ?? p.seanceId,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(statut: p.statut, isCompact: true),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  [
                    fmtDateTime(p.timestamp),
                    if (seance?.salle != null) seance!.salle!,
                    p.methodeLibelle,
                  ].join(' · '),
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.2,
                    color: cInkSoft(context),
                  ),
                ),
              ),
              // Réclamation déjà en cours ou acceptée : pas de doublon.
              if (claimStyle == null && isClaimable(p)) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () =>
                      _complain(student, initialSeanceId: p.seanceId),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: const Text('Réclamer', style: TextStyle(fontSize: 13)),
                ),
              ],
            ],
          ),
          if (claimStyle != null) ...[
            const SizedBox(height: 8),
            Tag(
              label: 'Réclamation ${claimStyle.label.toLowerCase()}',
              color: claimStyle.color,
              icon: claimStyle.icon,
              dense: true,
            ),
          ],
        ],
      ),
    );
  }

  // Onglet 2 : Réclamations
  Widget _reclamationsTab(AppState state, User student) {
    final list = state.reclamationsForStudent(student.id);
    final pending = list.where((r) => r.statut == 'pending').length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        SectionHeader(
          large: true,
          title: 'Mes Réclamations',
          subtitle: '${list.length} au total · $pending en attente',
          // Sans icône pour laisser la place au titre sur 360 dp.
          trailing: ElevatedButton(
            onPressed: () => _complain(student),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: const Text('Nouvelle'),
          ),
        ),
        const SizedBox(height: 16),
        if (list.isEmpty)
          const EmptyStateWidget(
            title: 'Aucune réclamation',
            description: 'Vous pouvez contester une absence ou un retard depuis l\'historique de vos séances.',
          )
        else
          for (final r in list) _reclamationItem(state, r),
      ],
    );
  }

  Widget _reclamationItem(AppState state, Reclamation r) {
    final seance = state.seanceById(r.seanceId);
    final style = reclamationStyle(context, r.statut);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: seance == null ? null : () => _openSeance(seance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  seance?.titre ?? r.seanceId,
                  style: TextStyle(
                    fontSize: 16,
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
              text: '${r.raison ?? 'Réclamation'} · ',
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

  // Onglet 3 : Alertes & Profil (Notifications + Consentement Loi 09-08)
  Widget _alertsAndProfileTab(AppState state, User student) {
    final notifications = state.notificationsForUser(student.id);
    final unreadCount = state.unreadNotificationsCount(student.id);
    final consent = student.biometricConsent;
    final soft = cInkSoft(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        // Carte Profil Étudiant
        AppCard(
          child: Row(
            children: [
              InitialAvatar(name: student.nomComplet, size: 56),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.nomComplet,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w300,
                        letterSpacing: -0.3,
                        color: cInk(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      student.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: soft,
                      ),
                    ),
                    if (student.groupe != null ||
                        student.matricule != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        [
                          ?student.groupe,
                          if (student.matricule != null)
                            'Matricule ${student.matricule}',
                        ].join(' · '),
                        style: TextStyle(
                          fontFamily: kMonoFont,
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.2,
                          color: soft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Carte Consentement Biométrique (Loi 09-08)
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Protection des Données (Loi 09-08)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w300,
                  color: cInk(context),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Conformément à la délibération CNDP n° 478-2013, la reconnaissance faciale est optionnelle. Aucune photo brute n\'est stockée ; seules les empreintes mathématiques 128-D sont traitées.',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                  height: 1.45,
                  color: soft,
                ),
              ),
              const Divider(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Autoriser le Scan Facial (IA)'),
                subtitle: Text(
                  consent
                      ? 'Consentement actif — vous serez proposé lors du scan de classe.'
                      : 'Consentement révoqué — pointage manuel ou par QR Code uniquement.',
                  style: const TextStyle(fontSize: 14, height: 1.45),
                ),
                value: consent,
                onChanged: (val) => _setConsent(state, student.id, val),
              ),
              if (consent) ...[
                const Divider(height: 24),
                _FaceEnrollment(studentId: student.id),
              ],
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Section Notifications / Alertes
        SectionHeader(
          title: 'Centre d\'alertes',
          subtitle: unreadCount > 0
              ? '$unreadCount non lue(s)'
              : 'Vous êtes à jour',
          trailing: unreadCount > 0
              ? TextButton(
                  onPressed: () =>
                      save(context, state.markAllNotificationsRead(student.id)),
                  child: const Text('Tout marquer lu'),
                )
              : null,
        ),
        const SizedBox(height: 12),

        if (notifications.isEmpty)
          const EmptyStateWidget(
            title: 'Aucune alerte',
            description: 'Aucune alerte récente.',
          )
        else
          for (final n in notifications) _notificationTile(state, n),
      ],
    );
  }

  // Le retrait efface aussi les empreintes du service IA ; si cet effacement échoue,
  // le consentement reste retiré et l'étudiant relance l'effacement.
  Future<void> _setConsent(AppState state, String studentId, bool value) async {
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await state.toggleBiometricConsent(studentId, value);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            value
                ? 'Consentement biométrique accordé (Loi 09-08).'
                : 'Consentement biométrique révoqué.',
          ),
        ),
      );
    } on AiException catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Consentement révoqué, mais vos empreintes faciales n\'ont pas pu '
            'être effacées. ${e.message}',
          ),
          action: SnackBarAction(
            label: 'Réessayer',
            onPressed: () {
              if (mounted) _setConsent(state, studentId, false);
            },
          ),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorMessage(e))));
    }
  }

  Reclamation? _reclamationOf(AppState state, AppNotification n) => state
      .reclamationsForStudent(n.userId)
      .where((r) => r.id == n.entityId)
      .firstOrNull;

  /// Séance liée : « absence » → id de séance, « decision » → id de réclamation.
  Seance? _seanceOf(AppState state, AppNotification n) {
    final seanceId = switch (n.type) {
      'absence' => n.entityId,
      'decision' => _reclamationOf(state, n)?.seanceId,
      _ => null,
    };
    return seanceId == null ? null : state.seanceById(seanceId);
  }

  Widget _notificationTile(AppState state, AppNotification n) {
    final soft = cInkSoft(context);
    final unread = !n.read;
    final seance = _seanceOf(state, n);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      onTap: unread || seance != null
          ? () {
              save(context, state.markNotificationRead(n.id));
              if (seance != null) _openSeance(seance);
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  n.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: unread ? FontWeight.w500 : FontWeight.w300,
                    color: cInk(context),
                  ),
                ),
              ),
              if (unread) ...[
                const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: cPrimary(context),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2),
          Text(
            n.body,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w300,
              height: 1.45,
              color: soft,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            fmtDateTime(n.createdAt),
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
    );
  }
}

/// Inscription du visage auprès du service IA, consentement actif : trois photos de
/// face, puis le statut renvoyé par le service.
class _FaceEnrollment extends StatefulWidget {
  const _FaceEnrollment({required this.studentId});

  final String studentId;

  @override
  State<_FaceEnrollment> createState() => _FaceEnrollmentState();
}

class _FaceEnrollmentState extends State<_FaceEnrollment> {
  static const _photos = 3;
  final _picker = ImagePicker();
  late final _ai = context.read<AppState>().ai;
  bool? _enrolled;
  var _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    if (_ai.isConfigured) _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final enrolled = await _ai.status(widget.studentId);
      if (mounted) setState(() => _enrolled = enrolled);
    } catch (e) {
      if (mounted) setState(() => _message = errorMessage(e));
    }
  }

  // [pick] remplit la liste et renvoie faux si l'étudiant abandonne. Les photos sont
  // effacées du téléphone dans tous les cas.
  Future<void> _enroll(Future<bool> Function(List<XFile> photos) pick) async {
    final photos = <XFile>[];
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (!await pick(photos)) return;
      final result = await _ai.enroll(
        widget.studentId,
        [for (final p in photos) p.path],
        consentVersion: 'v1',
      );
      if (!mounted) return;
      setState(() {
        _enrolled = true;
        _message = [
          '${result.accepted} photo(s) retenue(s) sur ${photos.length}.',
          ..._refusals(result.reasons),
        ].join('\n');
      });
    } on AiException catch (e) {
      if (mounted) {
        setState(
          () => _message = [e.message, ..._refusals(e.reasons)].join('\n'),
        );
      }
    } catch (e) {
      if (mounted) setState(() => _message = errorMessage(e));
    } finally {
      _discard(photos);
      if (mounted) setState(() => _busy = false);
    }
  }

  // maxWidth et imageQuality : photos allégées, toujours en JPEG (jamais en HEIC).
  Future<bool> _takeSelfies(List<XFile> photos) async {
    for (var i = 0; i < _photos; i++) {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1280,
        imageQuality: 90,
      );
      if (photo == null) return false;
      photos.add(photo);
    }
    return true;
  }

  Future<bool> _choosePhotos(List<XFile> photos) async {
    photos.addAll(
      await _picker.pickMultiImage(
        maxWidth: 1280,
        imageQuality: 90,
        limit: _photos,
        requestFullMetadata: false,
      ),
    );
    return photos.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final soft = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w300,
      height: 1.45,
      color: cInkSoft(context),
    );
    if (!_ai.isConfigured) {
      return Text('Service IA non configuré.', style: soft);
    }
    final enrolled = _enrolled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (enrolled != null) ...[
          Tag(
            icon: enrolled ? AppIcons.sealCheck : AppIcons.userFocus,
            color: enrolled ? cSuccess(context) : null,
            label: enrolled ? 'Visage enregistré' : 'Aucun visage enregistré',
          ),
          const SizedBox(height: 8),
        ],
        Text(
          'Prenez $_photos photos de face, bien éclairées. Elles sont effacées '
          'du téléphone après l\'envoi.',
          style: soft,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _enroll(_takeSelfies),
          icon: const Icon(AppIcons.userFocus, size: 18),
          label: Text(_busy ? 'Envoi en cours…' : 'Enregistrer mon visage'),
        ),
        TextButton(
          onPressed: _busy ? null : () => _enroll(_choosePhotos),
          child: const Text('Choisir des photos'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 4),
          InfoBanner(text: _message!),
        ],
      ],
    );
  }
}

// Motifs de refus par photo, dans l'ordre d'envoi (« Photo 2 : photo floue »).
List<String> _refusals(List<List<String>> reasons) => [
  for (final (i, codes) in reasons.indexed)
    if (codes.isNotEmpty)
      'Photo ${i + 1} : ${codes.map((c) => faceReasonLabels[c] ?? c).join(', ')}',
];

// Les photos du visage ne restent pas sur l'appareil une fois envoyées.
void _discard(Iterable<XFile> files) {
  for (final file in files) {
    File(file.path).delete().ignore();
  }
}
