library;

/// Dashboard administrateur — aperçu KPI, utilisateurs, rôles et classes.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../models/classe.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';
import '../widgets/empty_state.dart';
import '../widgets/kpi_card.dart';
import '../widgets/ui.dart';
import 'class_detail.dart';
import 'student_detail.dart';
import '../widgets/app_icons.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  String _searchQuery = '';
  String _roleFilter = 'all'; // 'all', 'admin', 'prof', 'etudiant'

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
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
        children: [_overviewTab(state), _usersTab(state), _classesTab(state)],
      ),
      bottomNavigationBar: AppBottomNav(
        selectedIndex: _selectedIndex,
        onSelected: (i) => setState(() => _selectedIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(AppIcons.squaresFour),
            selectedIcon: Icon(AppIcons.squaresFourFill),
            label: 'Aperçu',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.usersThree),
            selectedIcon: Icon(AppIcons.usersThreeFill),
            label: 'Utilisateurs',
          ),
          NavigationDestination(
            icon: Icon(AppIcons.graduationCap),
            selectedIcon: Icon(AppIcons.graduationCapFill),
            label: 'Classes',
          ),
        ],
      ),
    );
  }

  // --- Aperçu ---

  Widget _overviewTab(AppState state) {
    final rate = state.globalAttendanceRate();
    final totalStudents = state.etudiants.length;
    final consented = state.consentedStudentsCount;
    final consentRatio = totalStudents > 0 ? consented / totalStudents : 0.0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tableau de bord',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w300,
                  letterSpacing: -0.4,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'FST Marrakech · ${pluralCount(state.seances.length, 'séance')} · '
                '${pluralCount(state.classes.length, 'classe active', 'classes actives')}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 20),
              heroRate(
                rate: rate,
                size: 80,
                meta: 'Présents et excusés · seuil 75%',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Sans icône, une case KPI n'a besoin que de la valeur et de deux lignes de texte.
        _grid(112, [
          KpiCard(
            title: 'Utilisateurs',
            value: '${state.users.length}',
            subtitle: '${state.profs.length} profs · $totalStudents étud.',
            onTap: () => setState(() => _selectedIndex = 1),
          ),
          KpiCard(
            title: 'Classes',
            value: '${state.classes.length}',
            subtitle: 'Filières configurées',
            onTap: () => setState(() => _selectedIndex = 2),
          ),
          KpiCard(
            title: 'Présence globale',
            value: '${(rate * 100).round()}%',
            subtitle: '${state.presences.length} pointages',
            ring: rate,
            onTap: () => Navigator.pushNamed(context, '/session-history'),
          ),
          KpiCard(
            title: 'Réclamations',
            value: '${state.pendingReclamationsCount}',
            subtitle: 'En attente',
          ),
        ]),
        const SizedBox(height: 12),
        AppCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Consentement biométrique',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w300,
                              color: cInk(context),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Informations',
                          constraints: const BoxConstraints.tightFor(
                            width: 36,
                            height: 36,
                          ),
                          padding: EdgeInsets.zero,
                          icon: Icon(
                            Icons.info_outline,
                            size: 18,
                            color: cInkSoft(context),
                          ),
                          onPressed: () => showInfoDialog(
                            context,
                            title: 'Consentement biométrique',
                            points: [
                              'Loi 09-08 · reconnaissance faciale.',
                              '$consented/$totalStudents étudiants ont autorisé '
                                  'la reconnaissance faciale.',
                              'Sans consentement, le pointage reste possible '
                                  'manuellement ou par QR code.',
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$consented/$totalStudents autorisés',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: cInkSoft(context),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Pas de seuil réglementaire ici : couleur neutre, sans repère.
              RingMeter(
                value: consentRatio,
                size: 60,
                stroke: 5,
                color: cPrimary(context),
                semanticsLabel: 'Consentement biométrique',
                child: ExcludeSemantics(
                  child: Text(
                    '${(consentRatio * 100).round()}%',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      letterSpacing: -0.3,
                      color: cInk(context),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const SectionHeader(title: 'Actions rapides'),
        const SizedBox(height: 12),
        _grid(76, [
          _actionTile(
            'Utilisateur',
            'Ajouter un compte',
            () => _showUserDialog(state),
          ),
          _actionTile(
            'Classe',
            'Créer une filière',
            () => _showCreateClassDialog(state),
          ),
          _actionTile(
            'Comptes',
            'Gérer les rôles',
            () => setState(() => _selectedIndex = 1),
          ),
          _actionTile(
            'Effectifs',
            'Affecter aux classes',
            () => setState(() => _selectedIndex = 2),
          ),
        ]),
      ],
    );
  }

  /// Grille 2 colonnes à hauteur de case égale. La hauteur suit l'échelle du texte
  /// système pour que les cartes ne débordent pas en corps agrandi (plafonné à 1,3).
  Widget _grid(double extent, List<Widget> children) {
    return GridView(
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: MediaQuery.textScalerOf(context).scale(extent),
      ),
      children: children,
    );
  }

  /// Carte texte d'action rapide : titre + sous-titre, toute la carte est cliquable.
  Widget _actionTile(String title, String subtitle, VoidCallback onTap) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w300,
              color: cInk(context),
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: cInkSoft(context),
            ),
          ),
        ],
      ),
    );
  }

  /// Bouton compact des en-têtes d'onglet.
  Widget _headerButton(String label, VoidCallback onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        minimumSize: const Size(0, 48),
      ),
      icon: const Icon(AppIcons.plus, size: 18),
      label: Text(label),
    );
  }

  /// Méta neutre (rôle, effectif…) en une ligne mono « a · b · c » : la couleur reste aux statuts.
  /// Espaces insécables dans chaque élément : le retour à la ligne ne coupe qu'aux « · ».
  Widget _meta(List<String> parts) => Text(
    parts.map((p) => p.replaceAll(' ', '\u00A0')).join('\u00A0· '),
    style: TextStyle(
      fontFamily: kMonoFont,
      fontSize: 11.5,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.2,
      color: cInkSoft(context),
    ),
  );

  // --- Utilisateurs ---

  String _roleLabel(String role) => switch (role) {
    'admin' => 'Admin',
    'prof' => 'Enseignant',
    _ => 'Étudiant',
  };

  Widget _usersTab(AppState state) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = state.users.where((u) {
      final matchesRole = _roleFilter == 'all' || u.role == _roleFilter;
      final matchesSearch =
          q.isEmpty ||
          u.nomComplet.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          (u.matricule?.toLowerCase().contains(q) ?? false);
      return matchesRole && matchesSearch;
    }).toList();

    // Pas de grand titre ici : la liste doit commencer haut (la nav nomme déjà l'onglet).
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: const InputDecoration(
                    hintText: 'Rechercher',
                    prefixIcon: Icon(AppIcons.magnifyingGlass, size: 20),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _headerButton('Ajouter', () => _showUserDialog(state)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        FilterPills(
          options: [
            ('all', 'Tous · ${state.users.length}'),
            ('admin', 'Admins · ${state.admins.length}'),
            ('prof', 'Enseignants · ${state.profs.length}'),
            ('etudiant', 'Étudiants · ${state.etudiants.length}'),
          ],
          selected: _roleFilter,
          onSelected: (r) => setState(() => _roleFilter = r),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: filtered.isEmpty
                ? const [
                    EmptyStateWidget(
                      title: 'Aucun utilisateur trouvé',
                      description: 'Aucun compte ne correspond à ces critères.',
                    ),
                  ]
                : [for (final u in filtered) _userCard(state, u)],
          ),
        ),
      ],
    );
  }

  Widget _userCard(AppState state, User u) {
    final isSelf = u.id == state.currentUser?.id;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 0, 14),
      onTap: switch (u.role) {
        'etudiant' => () => Navigator.pushNamed(
          context,
          '/student-detail',
          arguments: u,
        ),
        'prof' => () => Navigator.pushNamed(
          context,
          '/teacher-detail',
          arguments: u,
        ),
        _ => () => _showUserDialog(state, existing: u),
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InitialAvatar(name: u.nomComplet),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  u.nomComplet,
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
                  '${u.email}${u.matricule != null ? ' · ${u.matricule}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    letterSpacing: -0.2,
                    color: cInkSoft(context),
                  ),
                ),
                const SizedBox(height: 4),
                _meta([
                  _roleLabel(u.role),
                  ?u.groupe,
                  if (u.role == 'etudiant')
                    u.biometricConsent ? 'Biométrie OK' : 'Manuel / QR',
                  if (isSelf) 'Vous',
                ]),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Modifier / Rôle',
            color: cInkSoft(context),
            icon: const Icon(AppIcons.pencilSimple, size: 20),
            onPressed: () => _showUserDialog(state, existing: u),
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: isSelf
                ? 'Impossible de supprimer votre compte'
                : 'Supprimer',
            color: cInkSoft(context),
            icon: const Icon(AppIcons.trash, size: 20),
            onPressed: isSelf ? null : () => _confirmDeleteUser(state, u),
          ),
        ],
      ),
    );
  }

  // --- Classes ---

  Widget _classesTab(AppState state) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        SectionHeader(
          title: 'Classes & Filières',
          subtitle:
              '${state.classes.length} classes · ${state.etudiants.length} étudiants',
          large: true,
          trailing: _headerButton('Créer', () => _showCreateClassDialog(state)),
        ),
        const SizedBox(height: 16),
        if (state.classes.isEmpty)
          EmptyStateWidget(
            title: 'Aucune classe',
            description: 'Créez une première classe.',
            buttonLabel: 'Nouvelle classe',
            onButtonPressed: () => _showCreateClassDialog(state),
          ),
        for (final c in state.classes) _classCard(state, c),
      ],
    );
  }

  Widget _classCard(AppState state, Classe c) {
    final profNames = c.profIds
        .map((id) => state.userById(id)?.nomComplet)
        .whereType<String>()
        .join(', ');
    final nbStudents = c.studentIds.length;
    final nbProfs = c.profIds.length;

    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      onTap: () => Navigator.pushNamed(context, '/class-detail', arguments: c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${c.nom} (${c.code})',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w300,
              color: cInk(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            profNames.isEmpty ? 'Aucun enseignant affecté' : profNames,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              color: cInkSoft(context),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _meta([
                  '$nbStudents étudiant${nbStudents > 1 ? 's' : ''}',
                  '$nbProfs enseignant${nbProfs > 1 ? 's' : ''}',
                ]),
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () => showClassRosterSheet(context, c),
                child: const Text('Effectif'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- Dialogues & feuilles ---

  void _showUserDialog(AppState state, {User? existing}) {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final prenomCtrl = TextEditingController(text: existing?.prenom ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final passwordCtrl = TextEditingController();
    final matriculeCtrl = TextEditingController(
      text: existing?.matricule ?? '',
    );
    final isSelf = existing != null && existing.id == state.currentUser?.id;
    final classNames = [for (final c in state.classes) c.nom];
    String role = existing?.role ?? 'etudiant';
    // Toujours une classe existante (ou null) : la valeur affichée est celle enregistrée.
    String? groupe = existing == null
        ? classNames.firstOrNull
        : (classNames.contains(existing.groupe) ? existing.groupe : null);
    bool consent = existing?.biometricConsent ?? false;
    String? error;
    bool saving = false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Ajouter un utilisateur'
                : 'Modifier l\'utilisateur',
            overflow: TextOverflow.ellipsis,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: prenomCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Prénom'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  // L'email est l'identifiant Firebase Auth : il ne change pas ici.
                  enabled: existing == null,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                if (existing == null) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordCtrl,
                    autocorrect: false,
                    decoration: const InputDecoration(
                      labelText: 'Mot de passe initial',
                      helperText: '6 caractères minimum',
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: matriculeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Matricule (optionnel)',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: InputDecoration(
                    labelText: 'Rôle',
                    helperText: isSelf
                        ? 'Vous ne pouvez pas modifier votre propre rôle.'
                        : null,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'etudiant',
                      child: Text('Étudiant'),
                    ),
                    DropdownMenuItem(value: 'prof', child: Text('Enseignant')),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Administrateur'),
                    ),
                  ],
                  onChanged: isSelf
                      ? null
                      : (v) {
                          if (v != null) setDialogState(() => role = v);
                        },
                ),
                if (role == 'etudiant') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: groupe,
                    decoration: const InputDecoration(
                      labelText: 'Classe / Groupe',
                      hintText: 'Aucune classe',
                    ),
                    items: [
                      for (final nom in classNames)
                        DropdownMenuItem(value: nom, child: Text(nom)),
                    ],
                    onChanged: (v) => setDialogState(() => groupe = v),
                  ),
                  const SizedBox(height: 4),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Consentement biométrique',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    value: consent,
                    onChanged: (v) => setDialogState(() => consent = v),
                  ),
                ],
                if (error != null) ...[
                  const SizedBox(height: 12),
                  InfoBanner(
                    text: error!,
                    color: cDanger(ctx),
                    background: cDangerSoft(ctx),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final email = emailCtrl.text.trim();
                      final emailTaken = state.users.any(
                        (u) =>
                            u.id != existing?.id &&
                            u.email.toLowerCase() == email.toLowerCase(),
                      );
                      final problem =
                          nomCtrl.text.trim().isEmpty ||
                              prenomCtrl.text.trim().isEmpty
                          ? 'Le prénom et le nom sont obligatoires.'
                          : !email.contains('@')
                          ? 'Saisissez une adresse email valide.'
                          : emailTaken
                          ? 'Cette adresse email est déjà utilisée.'
                          : existing == null && passwordCtrl.text.length < 6
                          ? 'Le mot de passe doit contenir au moins 6 caractères.'
                          : null;
                      if (problem != null) {
                        setDialogState(() => error = problem);
                        return;
                      }
                      HapticFeedback.lightImpact();
                      if (existing != null) {
                        save(
                          context,
                          state.updateUser(
                            existing.copyWith(
                              nom: nomCtrl.text.trim(),
                              prenom: prenomCtrl.text.trim(),
                              role: role,
                              groupe: role == 'etudiant' ? groupe : null,
                              clearGroupe: role != 'etudiant' || groupe == null,
                              matricule: matriculeCtrl.text.trim(),
                              clearMatricule: matriculeCtrl.text.trim().isEmpty,
                              biometricConsent: role == 'etudiant'
                                  ? consent
                                  : false,
                            ),
                          ),
                        );
                        Navigator.pop(ctx);
                        return;
                      }
                      // La création du compte passe par le serveur : le dialogue attend la réponse.
                      setDialogState(() {
                        saving = true;
                        error = null;
                      });
                      try {
                        await state.addUser(
                          nom: nomCtrl.text,
                          prenom: prenomCtrl.text,
                          email: email,
                          password: passwordCtrl.text,
                          role: role,
                          groupe: role == 'etudiant' ? groupe : null,
                          matricule: matriculeCtrl.text,
                          biometricConsent: role == 'etudiant'
                              ? consent
                              : false,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                      } catch (e) {
                        if (!ctx.mounted) return;
                        setDialogState(() {
                          saving = false;
                          error = errorMessage(e);
                        });
                      }
                    },
              child: Text(existing == null ? 'Créer' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(AppState state, User u) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le compte ?'),
        content: Text('Supprimer ${u.nomComplet} ? Action définitive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: cDangerSoft(ctx),
              foregroundColor: cDanger(ctx),
            ),
            onPressed: () {
              save(context, state.deleteUser(u.id));
              if (u.role == 'etudiant') eraseFaceData(context, u.id);
              Navigator.pop(ctx);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showCreateClassDialog(AppState state) {
    final nomCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final selectedProfs = <String>{
      if (state.profs.isNotEmpty) state.profs.first.id,
    };
    String? error;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Créer une classe'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la classe',
                    hintText: 'Ex: Master IA & Data',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Code',
                    hintText: 'Ex: M1-IAD',
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Enseignants affectés',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: cInk(ctx),
                  ),
                ),
                ...state.profs.map(
                  (prof) => CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(prof.nomComplet),
                    value: selectedProfs.contains(prof.id),
                    onChanged: (v) {
                      setDialogState(() {
                        if (v == true) {
                          selectedProfs.add(prof.id);
                        } else {
                          selectedProfs.remove(prof.id);
                        }
                      });
                    },
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 8),
                  InfoBanner(
                    text: error!,
                    color: cDanger(ctx),
                    background: cDangerSoft(ctx),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nomCtrl.text.trim().isEmpty ||
                    codeCtrl.text.trim().isEmpty) {
                  setDialogState(
                    () => error =
                        'Le nom et le code de la classe sont obligatoires.',
                  );
                  return;
                }
                final nom = nomCtrl.text.trim();
                final code = codeCtrl.text.trim().toUpperCase();
                if (state.classes.any((c) => c.nom == nom || c.code == code)) {
                  setDialogState(
                    () => error =
                        'Une classe avec ce nom ou ce code existe déjà.',
                  );
                  return;
                }
                HapticFeedback.lightImpact();
                save(
                  context,
                  state.createClass(
                    nom: nomCtrl.text,
                    code: codeCtrl.text,
                    profIds: selectedProfs.toList(),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }
}
