/// Figure 5.5 — Détails d'une session avec pointage manuel, IA faciale, STT vocal, QR code et fermeture.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/demo_data.dart';
import '../mock_data/mock_app_state.dart';
import '../models/seance.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';

class SessionDetails extends StatefulWidget {
  final Seance? seance;

  const SessionDetails({super.key, this.seance});

  @override
  State<SessionDetails> createState() => _SessionDetailsState();
}

class _SessionDetailsState extends State<SessionDetails> {
  int _selectedIndex = 1;
  String _statusFilter = 'all'; // 'all', 'present', 'absent', 'retard', 'excuse'

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    final routeSeance = ModalRoute.of(context)?.settings.arguments as Seance?;
    final seanceTarget = widget.seance ?? routeSeance ?? DemoData.seanceOuverte;
    final seance = state.seanceById(seanceTarget.id) ?? seanceTarget;

    final classe = state.classById(seance.classeId);
    final students = state.studentsInClass(seance.classeId);
    final presences = state.presencesForSession(seance.id);

    String statusOf(String studentId) {
      for (final p in presences) {
        if (p.etudiantId == studentId) return p.statut;
      }
      return 'absent';
    }

    String methodOf(String studentId) {
      for (final p in presences) {
        if (p.etudiantId == studentId) return p.methodeLibelle;
      }
      return 'Manuel';
    }

    final presentesCount =
        students.where((s) => statusOf(s.id) == 'present').length;
    final absentsCount =
        students.where((s) => statusOf(s.id) == 'absent').length;
    final retardsCount =
        students.where((s) => statusOf(s.id) == 'retard').length;
    final excusesCount =
        students.where((s) => statusOf(s.id) == 'excuse').length;

    final total = students.length;
    final participation = total > 0 ? (presentesCount + excusesCount) / total : 0.0;

    final filteredStudents = students.where((s) {
      final st = statusOf(s.id);
      if (_statusFilter == 'all') return true;
      return st == _statusFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(seance.titre),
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
          // En-tête Navy avec métadonnées de la séance
          Container(
            color: kNavy,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        seance.titre,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: seance.estOuverte
                            ? kGold.withOpacity(0.25)
                            : Colors.white24,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        seance.estOuverte ? 'OUVERTE' : 'FERMÉE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: seance.estOuverte ? kGold : Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Classe : ${classe?.nom ?? seance.classeId}',
                      style: const TextStyle(color: Color(0xFFD6E2F0), fontSize: 12),
                    ),
                    Text(
                      'Début : ${seance.debut.day}/${seance.debut.month} ${seance.debut.hour.toString().padLeft(2, '0')}:${seance.debut.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Color(0xFFD6E2F0), fontSize: 12),
                    ),
                    if (seance.salle != null)
                      Text(
                        'Salle : ${seance.salle}',
                        style: const TextStyle(color: Color(0xFFD6E2F0), fontSize: 12),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Barre d'outils intelligents (Scan Facial IA, STT Vocal, QR Code)
          Container(
            color: kNavy.withOpacity(0.04),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: kNavy,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => _showFaceScanSheet(state, seance, students),
                    icon: const Icon(Icons.face, size: 16, color: kGold),
                    label: const Text(
                      'Scan Facial (IA)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kNavy,
                      side: const BorderSide(color: kNavy),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => _showVoiceRollCallSheet(state, seance, students),
                    icon: const Icon(Icons.mic, size: 16),
                    label: const Text(
                      'Appel Vocal (STT)',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kNavy,
                      side: const BorderSide(color: kNavy),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                    ),
                    onPressed: () => _showQrDialog(state, seance, students),
                    icon: const Icon(Icons.qr_code, size: 16),
                    label: const Text(
                      'Code QR',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // KPI Mini Cards
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: _statMini(
                    'Présents',
                    '$presentesCount',
                    const Color(0xFF2E7D32),
                    Icons.check_circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statMini(
                    'Absents',
                    '$absentsCount',
                    const Color(0xFFC62828),
                    Icons.cancel,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statMini(
                    'Retards',
                    '$retardsCount',
                    const Color(0xFFF57C00),
                    Icons.access_time,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _statMini(
                    'Excusés',
                    '$excusesCount',
                    Colors.purple.shade700,
                    Icons.verified,
                  ),
                ),
              ],
            ),
          ),

          // Taux de participation progress bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Taux de participation',
                      style: TextStyle(fontSize: 12, color: kInkSoft),
                    ),
                    Text(
                      total > 0
                          ? '${(participation * 100).round()}% ($presentesCount/$total)'
                          : '0%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: getInk(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: participation,
                    backgroundColor: kLine,
                    color: kNavy,
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),

          // Chips de filtrage des statuts
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _filterChip('all', 'Tous ($total)'),
                const SizedBox(width: 6),
                _filterChip('present', 'Présents ($presentesCount)'),
                const SizedBox(width: 6),
                _filterChip('absent', 'Absents ($absentsCount)'),
                const SizedBox(width: 6),
                _filterChip('retard', 'Retards ($retardsCount)'),
                const SizedBox(width: 6),
                _filterChip('excuse', 'Excusés ($excusesCount)'),
              ],
            ),
          ),

          const Divider(height: 1),

          // Liste des étudiants avec menu popup de pointage manuel
          Expanded(
            child: filteredStudents.isEmpty
                ? const Center(
                    child: Text(
                      'Aucun étudiant dans cette catégorie.',
                      style: TextStyle(color: kInkSoft),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: filteredStudents.length,
                    itemBuilder: (context, i) {
                      final student = filteredStudents[i];
                      final st = statusOf(student.id);
                      final m = methodOf(student.id);
                      return _etudiantRow(state, seance, student, st, m);
                    },
                  ),
          ),

          // Bouton Fermer la séance (si ouverte)
          if (seance.estOuverte)
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC62828),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    state.closeSession(seance.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Séance fermée. Les étudiants absents ont été notifiés.',
                        ),
                        backgroundColor: kNavy,
                      ),
                    );
                  },
                  icon: const Icon(Icons.stop_circle_outlined),
                  label: const Text(
                    'Fermer la séance & notifier les absents',
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: kNavy,
        unselectedItemColor: kInkSoft,
        onTap: (i) {
          if (i == 0) {
            Navigator.pushReplacementNamed(context, '/teacher-dashboard');
          } else if (i == 1) {
            Navigator.pushNamed(context, '/session-history');
          } else if (i == 2) {
            Navigator.pushReplacementNamed(context, '/teacher-dashboard');
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Accueil'),
          BottomNavigationBarItem(icon: Icon(Icons.event), label: 'Séances'),
          BottomNavigationBarItem(icon: Icon(Icons.group), label: 'Étudiants'),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final active = _statusFilter == key;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: active ? FontWeight.bold : FontWeight.normal,
          color: active ? Colors.white : cInk(context),
        ),
      ),
      selected: active,
      selectedColor: cNavy(context),
      backgroundColor: cSurface(context),
      side: BorderSide(color: active ? cNavy(context) : cLine(context)),
      onSelected: (_) => setState(() => _statusFilter = key),
    );
  }

  Widget _statMini(String titre, String valeur, Color couleur, IconData icone) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: couleur.withOpacity(0.25)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icone, color: couleur, size: 14),
              const SizedBox(width: 4),
              Text(
                valeur,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: couleur,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            titre,
            style: const TextStyle(fontSize: 10, color: kInkSoft),
          ),
        ],
      ),
    );
  }

  Widget _etudiantRow(
    MockAppState state,
    Seance seance,
    User student,
    String statutActuel,
    String methodeLabel,
  ) {
    Color couleurStatut;
    IconData iconeStatut;
    String libelleStatut;

    switch (statutActuel) {
      case 'present':
        couleurStatut = const Color(0xFF2E7D32);
        iconeStatut = Icons.check_circle;
        libelleStatut = 'Présent';
        break;
      case 'absent':
        couleurStatut = const Color(0xFFC62828);
        iconeStatut = Icons.cancel;
        libelleStatut = 'Absent';
        break;
      case 'retard':
        couleurStatut = const Color(0xFFF57C00);
        iconeStatut = Icons.access_time;
        libelleStatut = 'Retard';
        break;
      case 'excuse':
        couleurStatut = Colors.purple.shade700;
        iconeStatut = Icons.verified;
        libelleStatut = 'Excusé';
        break;
      default:
        couleurStatut = const Color(0xFF616161);
        iconeStatut = Icons.help;
        libelleStatut = statutActuel;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        leading: CircleAvatar(
          backgroundColor: couleurStatut.withOpacity(0.14),
          child: Text(
            student.prenom.isNotEmpty ? student.prenom[0] : '?',
            style: TextStyle(color: couleurStatut, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          student.nomComplet,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: cInk(context),
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          children: [
            Text(
              student.matricule ?? student.groupe ?? '',
              style: TextStyle(fontSize: 11, color: cInkSoft(context)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: cNavy(context).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                methodeLabel,
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: getInk(context),
                ),
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (newStatut) {
            state.setPresence(
              seanceId: seance.id,
              etudiantId: student.id,
              statut: newStatut,
              methode: 'manuel',
              checkedByHuman: true,
            );
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'present',
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 18),
                  SizedBox(width: 8),
                  Text('Présent'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'absent',
              child: Row(
                children: [
                  Icon(Icons.cancel, color: Color(0xFFC62828), size: 18),
                  SizedBox(width: 8),
                  Text('Absent'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'retard',
              child: Row(
                children: [
                  Icon(Icons.access_time, color: Color(0xFFF57C00), size: 18),
                  SizedBox(width: 8),
                  Text('Retard'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'excuse',
              child: Row(
                children: [
                  Icon(Icons.verified, color: Colors.purple.shade700, size: 18),
                  const SizedBox(width: 8),
                  const Text('Excusé'),
                ],
              ),
            ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: couleurStatut.withOpacity(0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: couleurStatut.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(iconeStatut, color: couleurStatut, size: 15),
                const SizedBox(width: 5),
                Text(
                  libelleStatut.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: couleurStatut,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.arrow_drop_down, color: couleurStatut, size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Simulation Bottom Sheet — Scan Facial IA
  void _showFaceScanSheet(
    MockAppState state,
    Seance seance,
    List<User> students,
  ) {
    // Étudiants ayant consenti à la biométrie (Loi 09-08)
    final optedInStudents =
        students.where((s) => s.biometricConsent).toList();

    // Map des scores simulés par étudiant
    final Map<String, double> simulatedScores = {
      for (int i = 0; i < optedInStudents.length; i++)
        optedInStudents[i].id: 0.90 + (i % 9) * 0.01,
    };

    final Map<String, bool> selected = {
      for (final s in optedInStudents) s.id: true,
    };

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: cGold(context).withValues(alpha: 0.25),
                      child: Icon(Icons.camera_alt, color: cNavy(context)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Scan Facial (IA) — Simulation',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: cNavy(context),
                            ),
                          ),
                          Text(
                            '${optedInStudents.length} étudiant(s) avec consentement biométrique',
                            style: TextStyle(
                              fontSize: 11,
                              color: cInkSoft(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: cNavy(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: cNavy(context)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Validation enseignante obligatoire (checked_by_human = true). '
                        'Conforme CNDP n° 478-2013.',
                        style: TextStyle(fontSize: 11, color: cNavy(context)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: optedInStudents.isEmpty
                    ? Center(
                        child: Text(
                          'Aucun étudiant n\'a consenti à la biométrie dans cette classe.',
                          style: TextStyle(color: cInkSoft(context)),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: optedInStudents.length,
                        itemBuilder: (context, i) {
                          final s = optedInStudents[i];
                          final score = simulatedScores[s.id] ?? 0.95;
                          final isChecked = selected[s.id] ?? false;
                          return CheckboxListTile(
                            value: isChecked,
                            activeColor: kNavy,
                            onChanged: (v) {
                              setSheetState(
                                () => selected[s.id] = v ?? false,
                              );
                            },
                            title: Text(
                              s.nomComplet,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              'Empreinte 128-D · Score de confiance : ${(score * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 11,
                                color: kInkSoft,
                              ),
                            ),
                            secondary: CircleAvatar(
                              backgroundColor: const Color(0xFF2E7D32)
                                  .withOpacity(0.14),
                              child: const Icon(
                                Icons.face,
                                color: Color(0xFF2E7D32),
                                size: 20,
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: optedInStudents.isEmpty
                        ? null
                        : () {
                            final Map<String, double> validated = {};
                            selected.forEach((id, isSel) {
                              if (isSel) {
                                validated[id] = simulatedScores[id] ?? 0.95;
                              }
                            });
                            state.applyBatchPresences(
                              seanceId: seance.id,
                              validatedStudentScores: validated,
                              methode: 'face',
                              modelVersion: 'face_recognition-v1',
                            );
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${validated.length} étudiant(s) marqués présents via Scan Facial (IA).',
                                ),
                                backgroundColor: const Color(0xFF2E7D32),
                              ),
                            );
                          },
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      'Valider ${selected.values.where((v) => v).length} visage(s) (checked_by_human = true)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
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

  // Simulation Bottom Sheet — Appel Vocal STT
  void _showVoiceRollCallSheet(
    MockAppState state,
    Seance seance,
    List<User> students,
  ) {
    final Map<String, double> simulatedScores = {
      for (int i = 0; i < students.length; i++)
        students[i].id: 0.88 + (i % 8) * 0.01,
    };

    final Map<String, bool> selected = {
      for (final s in students) s.id: true,
    };

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.5,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollCtrl) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: cNavy(context).withValues(alpha: 0.12),
                      child: Icon(Icons.mic, color: cNavy(context)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Appel Vocal (STT) — Simulation',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: cNavy(context),
                            ),
                          ),
                          Text(
                            'Reconnaissance vocale speech_to_text (Français)',
                            style: TextStyle(
                              fontSize: 11,
                              color: cInkSoft(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.graphic_eq, size: 16, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Transcription : « Salmane Elouzi présent », « Mohamed Aniss Hach présent », « Rayane Jaouhari présent »',
                        style: TextStyle(fontSize: 11, color: kInk),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: students.length,
                  itemBuilder: (context, i) {
                    final s = students[i];
                    final score = simulatedScores[s.id] ?? 0.90;
                    final isChecked = selected[s.id] ?? false;
                    return CheckboxListTile(
                      value: isChecked,
                      activeColor: kNavy,
                      onChanged: (v) {
                        setSheetState(() => selected[s.id] = v ?? false);
                      },
                      title: Text(
                        s.nomComplet,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Réponse vocale détectée · Confiance STT : ${(score * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: kInkSoft,
                        ),
                      ),
                      secondary: CircleAvatar(
                        backgroundColor: kNavy.withOpacity(0.08),
                        child: const Icon(Icons.mic, color: kNavy, size: 20),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final Map<String, double> validated = {};
                      selected.forEach((id, isSel) {
                        if (isSel) {
                          validated[id] = simulatedScores[id] ?? 0.90;
                        }
                      });
                      state.applyBatchPresences(
                        seanceId: seance.id,
                        validatedStudentScores: validated,
                        methode: 'voice',
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${validated.length} réponse(s) vocale(s) validée(s).',
                          ),
                          backgroundColor: kNavy,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      'Valider ${selected.values.where((v) => v).length} réponse(s) vocale(s)',
                      style: const TextStyle(fontWeight: FontWeight.bold),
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

  // Dialog Code QR
  void _showQrDialog(
    MockAppState state,
    Seance seance,
    List<User> students,
  ) {
    String? selectedStudentId = students.isNotEmpty ? students.first.id : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Code QR — ${seance.titre}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: cNavy(context), width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.qr_code_2, size: 100, color: cNavy(context)),
                      const SizedBox(height: 4),
                      Text(
                        'SEANCE_QR_S1',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: cInkSoft(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Les étudiants peuvent scanner ce code QR pour valider leur présence.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: cInkSoft(context)),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: selectedStudentId,
                decoration: const InputDecoration(
                  labelText: 'Simuler le scan pour un étudiant',
                  isDense: true,
                ),
                items: students
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.nomComplet),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialogState(() => selectedStudentId = v),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
          if (selectedStudentId != null)
            ElevatedButton.icon(
              onPressed: () {
                state.setPresence(
                  seanceId: seance.id,
                  etudiantId: selectedStudentId!,
                  statut: 'present',
                  methode: 'qr',
                  checkedByHuman: true,
                );
                Navigator.pop(ctx);
                final s = state.userById(selectedStudentId!);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Présence QR enregistrée pour ${s?.nomComplet ?? 'l\'étudiant'}.',
                    ),
                    backgroundColor: const Color(0xFF2E7D32),
                  ),
                );
              },
              icon: const Icon(Icons.qr_code_scanner, size: 18),
              label: const Text('Simuler Scan'),
            ),
        ],
      ),
    ),
    );
  }
}
