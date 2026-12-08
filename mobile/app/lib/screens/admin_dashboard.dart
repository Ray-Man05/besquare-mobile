/// Dashboard administrateur — aperçu KPI, utilisateurs, rôles et classes.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/mock_app_state.dart';
import '../models/classe.dart';
import '../models/user.dart';
import '../widgets/app_theme.dart';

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
    final state = context.watch<MockAppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            tooltip: 'Déconnexion',
            icon: const Icon(Icons.logout),
            onPressed: () {
              state.logout();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
          IconButton(
            tooltip: 'Paramètres',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _overviewTab(state),
          _usersTab(state),
          _classesTab(state),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        selectedItemColor: kNavy,
        unselectedItemColor: kInkSoft,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Aperçu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Utilisateurs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.class_),
            label: 'Classes',
          ),
        ],
      ),
    );
  }

  Widget _overviewTab(MockAppState state) {
    final ratePercent = (state.globalAttendanceRate() * 100).round();
    final totalStudents = state.etudiants.length;
    final consented = state.consentedStudentsCount;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header navy
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: kNavy,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tableau de bord Administrateur',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'FST Marrakech · ${state.seances.length} séances · ${state.classes.length} classes actives',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9FB3C8),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // KPI Grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _kpiCard(
                'Utilisateurs',
                '${state.users.length}',
                '${state.profs.length} profs · $totalStudents étud.',
                Icons.people,
                kNavy,
              ),
              _kpiCard(
                'Classes',
                '${state.classes.length}',
                'Filières configurées',
                Icons.class_,
                kGold,
              ),
              _kpiCard(
                'Présence globale',
                '$ratePercent%',
                '${state.presences.length} pointages',
                Icons.check_circle,
                const Color(0xFF2E7D32),
              ),
              _kpiCard(
                'Réclamations',
                '${state.pendingReclamationsCount}',
                'En attente de validation',
                Icons.chat_bubble_outline,
                Colors.orange.shade700,
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Consentement biométrique
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: cNavy(context).withValues(alpha: 0.15),
                child: Icon(Icons.verified_user, color: cNavy(context)),
              ),
              title: Text(
                'Consentement biométrique (Loi 09-08)',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: cInk(context),
                ),
              ),
              subtitle: Text(
                '$consented / $totalStudents étudiants ont autorisé la reconnaissance faciale.',
                style: TextStyle(fontSize: 12, color: cInkSoft(context)),
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                totalStudents > 0
                    ? '${(consented / totalStudents * 100).round()}%'
                    : '0%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: cNavy(context),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Actions rapides
          Text(
            'Actions rapides',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: getInk(context),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _showUserDialog(state),
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text(
                    'Ajouter utilisateur',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showCreateClassDialog(state),
                  icon: const Icon(Icons.add_business, size: 18),
                  label: const Text(
                    'Créer classe',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedIndex = 1),
                  icon: const Icon(Icons.manage_accounts, size: 18),
                  label: const Text(
                    'Gérer comptes',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _selectedIndex = 2),
                  icon: const Icon(Icons.groups, size: 18),
                  label: const Text(
                    'Effectifs classes',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kpiCard(
    String title,
    String value,
    String subtitle,
    IconData icon,
    Color color,
  ) {
    final effectiveColor = (color == kNavy) ? cNavy(context) : color;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, color: effectiveColor, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: cInkSoft(context),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: effectiveColor,
              ),
            ),
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: cInkSoft(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _usersTab(MockAppState state) {
    final filtered = state.users.where((u) {
      final matchesRole = _roleFilter == 'all' || u.role == _roleFilter;
      final q = _searchQuery.trim().toLowerCase();
      final matchesSearch = q.isEmpty ||
          u.nomComplet.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q) ||
          (u.matricule?.toLowerCase().contains(q) ?? false);
      return matchesRole && matchesSearch;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Utilisateurs',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: cInk(context),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showUserDialog(state),
                icon: const Icon(Icons.person_add, size: 18),
                label: const Text(
                  'Ajouter',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Rechercher par nom, email ou matricule...',
              prefixIcon: Icon(Icons.search, color: cNavy(context)),
              isDense: true,
            ),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _roleFilterChip('all', 'Tous (${state.users.length})'),
              const SizedBox(width: 8),
              _roleFilterChip('admin', 'Admin (${state.admins.length})'),
              const SizedBox(width: 8),
              _roleFilterChip('prof', 'Enseignants (${state.profs.length})'),
              const SizedBox(width: 8),
              _roleFilterChip(
                'etudiant',
                'Étudiants (${state.etudiants.length})',
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Aucun utilisateur trouvé.',
                    style: TextStyle(color: kInkSoft),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filtered.length,
                  itemBuilder: (context, i) {
                    final u = filtered[i];
                    return _userCard(state, u);
                  },
                ),
        ),
      ],
    );
  }

  Widget _roleFilterChip(String role, String label) {
    final selected = _roleFilter == role;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: selected ? Colors.white : cInk(context),
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
        overflow: TextOverflow.ellipsis,
      ),
      selected: selected,
      selectedColor: cNavy(context),
      backgroundColor: cSurface(context),
      side: BorderSide(color: selected ? cNavy(context) : cLine(context)),
      onSelected: (_) => setState(() => _roleFilter = role),
    );
  }

  Widget _userCard(MockAppState state, User u) {
    Color roleColor;
    IconData roleIcon;
    switch (u.role) {
      case 'admin':
        roleColor = cNavy(context);
        roleIcon = Icons.admin_panel_settings;
        break;
      case 'prof':
        roleColor = const Color(0xFF2E7D32);
        roleIcon = Icons.school;
        break;
      default:
        roleColor = isDarkMode(context) ? const Color(0xFF60A5FA) : Colors.blue.shade700;
        roleIcon = Icons.person;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: roleColor.withValues(alpha: 0.18),
          child: Icon(roleIcon, color: roleColor, size: 20),
        ),
        title: Text(
          u.nomComplet,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: cInk(context),
          ),
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${u.email}${u.matricule != null ? ' · ${u.matricule}' : ''}',
              style: TextStyle(fontSize: 12, color: cInkSoft(context)),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    u.role.toUpperCase() +
                        (u.groupe != null ? ' · ${u.groupe}' : ''),
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: roleColor,
                    ),
                  ),
                ),
                if (u.role == 'etudiant')
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: (u.biometricConsent ? Colors.green : Colors.grey)
                          .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      u.biometricConsent ? 'BIOMÉTRIE OK' : 'MANUEL/QR',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: u.biometricConsent
                            ? const Color(0xFF2E7D32)
                            : cInkSoft(context),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Modifier / Rôle',
              icon: Icon(Icons.edit, size: 18, color: cNavy(context)),
              onPressed: () => _showUserDialog(state, existing: u),
            ),
            IconButton(
              tooltip: 'Supprimer',
              icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
              onPressed: () => _confirmDeleteUser(state, u),
            ),
          ],
        ),
      ),
    );
  }

  Widget _classesTab(MockAppState state) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                'Classes & Filières',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: cInk(context),
                ),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showCreateClassDialog(state),
                icon: const Icon(Icons.add, size: 18),
                label: const Text(
                  'Nouvelle classe',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: state.classes.length,
            itemBuilder: (context, i) {
              final c = state.classes[i];
              final profNames = c.profIds
                  .map((id) => state.userById(id)?.nomComplet)
                  .whereType<String>()
                  .join(', ');
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: cNavy(context).withValues(alpha: 0.15),
                    child: Icon(Icons.class_, color: cNavy(context)),
                  ),
                  title: Text(
                    '${c.nom} (${c.code})',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: cInk(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    '${c.studentIds.length} étudiants · ${c.profIds.length} enseignant(s)'
                    '${profNames.isNotEmpty ? '\n$profNames' : ''}',
                    style: TextStyle(fontSize: 12, color: cInkSoft(context)),
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: profNames.isNotEmpty,
                  trailing: TextButton(
                    onPressed: () => _showClassRosterSheet(state, c),
                    child: const Text(
                      'Effectif',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  onTap: () => _showClassRosterSheet(state, c),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showUserDialog(MockAppState state, {User? existing}) {
    final nomCtrl = TextEditingController(text: existing?.nom ?? '');
    final prenomCtrl = TextEditingController(text: existing?.prenom ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final matriculeCtrl =
        TextEditingController(text: existing?.matricule ?? '');
    String role = existing?.role ?? 'etudiant';
    String? groupe = existing?.groupe ??
        (state.classes.isNotEmpty ? state.classes.first.nom : 'L3 Informatique');
    bool consent = existing?.biometricConsent ?? false;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Ajouter un utilisateur' : 'Modifier l\'utilisateur',
            overflow: TextOverflow.ellipsis,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: prenomCtrl,
                  decoration: const InputDecoration(labelText: 'Prénom'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nomCtrl,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: matriculeCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Matricule (optionnel)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Rôle'),
                  items: const [
                    DropdownMenuItem(value: 'etudiant', child: Text('Étudiant')),
                    DropdownMenuItem(value: 'prof', child: Text('Enseignant')),
                    DropdownMenuItem(
                      value: 'admin',
                      child: Text('Administrateur'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setDialogState(() => role = v);
                  },
                ),
                if (role == 'etudiant') ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: state.classes.any((c) => c.nom == groupe)
                        ? groupe
                        : (state.classes.isNotEmpty
                            ? state.classes.first.nom
                            : null),
                    decoration: const InputDecoration(labelText: 'Classe / Groupe'),
                    items: state.classes
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.nom,
                            child: Text(c.nom),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setDialogState(() => groupe = v),
                  ),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Consentement biométrique (Loi 09-08)',
                      style: TextStyle(fontSize: 13),
                    ),
                    value: consent,
                    onChanged: (v) => setDialogState(() => consent = v),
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
                    prenomCtrl.text.trim().isEmpty ||
                    emailCtrl.text.trim().isEmpty) {
                  return;
                }
                if (existing == null) {
                  state.addUser(
                    nom: nomCtrl.text,
                    prenom: prenomCtrl.text,
                    email: emailCtrl.text,
                    role: role,
                    groupe: role == 'etudiant' ? groupe : null,
                    matricule: matriculeCtrl.text,
                    biometricConsent: role == 'etudiant' ? consent : false,
                  );
                } else {
                  state.updateUser(
                    existing.copyWith(
                      nom: nomCtrl.text.trim(),
                      prenom: prenomCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      role: role,
                      groupe: role == 'etudiant' ? groupe : null,
                      clearGroupe: role != 'etudiant',
                      matricule: matriculeCtrl.text.trim(),
                      clearMatricule: matriculeCtrl.text.trim().isEmpty,
                      biometricConsent: role == 'etudiant' ? consent : false,
                    ),
                  );
                }
                Navigator.pop(ctx);
              },
              child: Text(existing == null ? 'Créer' : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteUser(MockAppState state, User u) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le compte ?'),
        content: Text('Voulez-vous supprimer ${u.nomComplet} (${u.email}) ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              state.deleteUser(u.id);
              Navigator.pop(ctx);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showCreateClassDialog(MockAppState state) {
    final nomCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final selectedProfs = <String>{
      if (state.profs.isNotEmpty) state.profs.first.id,
    };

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
                const SizedBox(height: 10),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Code',
                    hintText: 'Ex: M1-IAD',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Enseignants affectés',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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
                  return;
                }
                state.createClass(
                  nom: nomCtrl.text,
                  code: codeCtrl.text,
                  profIds: selectedProfs.toList(),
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

  void _showClassRosterSheet(MockAppState state, Classe classe) {
    final selectedStudents = Set<String>.from(classe.studentIds);
    final selectedProfs = Set<String>.from(classe.profIds);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => DraggableScrollableSheet(
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          expand: false,
          builder: (ctx, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Effectif — ${classe.nom}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: getInk(context),
                            ),
                          ),
                          Text(
                            '${selectedStudents.length} étudiant(s) · ${selectedProfs.length} enseignant(s)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: kInkSoft,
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
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  children: [
                    Text(
                      'Enseignants responsables',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: getInk(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...state.profs.map(
                      (prof) => CheckboxListTile(
                        dense: true,
                        title: Text(prof.nomComplet),
                        subtitle: Text(prof.email),
                        value: selectedProfs.contains(prof.id),
                        onChanged: (v) {
                          setSheetState(() {
                            if (v == true) {
                              selectedProfs.add(prof.id);
                            } else {
                              selectedProfs.remove(prof.id);
                            }
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Étudiants inscrits',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: getInk(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    ...state.etudiants.map(
                      (student) => CheckboxListTile(
                        dense: true,
                        title: Text(student.nomComplet),
                        subtitle: Text(
                          '${student.matricule ?? student.id} · ${student.groupe ?? ''}',
                          overflow: TextOverflow.ellipsis,
                        ),
                        value: selectedStudents.contains(student.id),
                        onChanged: (v) {
                          setSheetState(() {
                            if (v == true) {
                              selectedStudents.add(student.id);
                            } else {
                              selectedStudents.remove(student.id);
                            }
                          });
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      state.updateClassRoster(
                        classe.id,
                        studentIds: selectedStudents.toList(),
                        profIds: selectedProfs.toList(),
                      );
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Effectif mis à jour pour ${classe.nom}'),
                          backgroundColor: kNavy,
                        ),
                      );
                    },
                    child: const Text('Enregistrer l\'effectif'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}