/// Figure 5.1 — Page de login avec sélection de rôle et raccourcis démo.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/mock_app_state.dart';
import '../widgets/app_theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _selectedRole; // 'admin', 'prof', 'etudiant'
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _quickFill(String role, String email) {
    setState(() {
      _selectedRole = role;
      _emailController.text = email;
      _passwordController.text = 'demo1234';
    });
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Réinitialisation du mot de passe'),
        content: const Text(
          'En mode démonstration (Semaine 1), utilisez les puces de remplissage rapide '
          '(Démo Admin, Démo Prof, Démo Étudiant).\n\n'
          'En production (Semaine 2), la réinitialisation passe par Firebase Authentication '
          'ou la scolarité FST Marrakech.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }

  Future<void> _seConnecter() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty ||
        _selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs et choisir un rôle.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    final role = _selectedRole!;
    final user = context.read<MockAppState>().login(
          _emailController.text,
          role,
        );
    setState(() => _isLoading = false);

    switch (role) {
      case 'admin':
        Navigator.pushReplacementNamed(
          context,
          '/admin-dashboard',
          arguments: user,
        );
        break;
      case 'prof':
        Navigator.pushReplacementNamed(
          context,
          '/teacher-dashboard',
          arguments: user,
        );
        break;
      case 'etudiant':
        Navigator.pushReplacementNamed(
          context,
          '/student-home',
          arguments: user,
        );
        break;
    }
  }

  Widget _roleButton(String role, String label, IconData icon) {
    final isSelected = _selectedRole == role;
    final navy = cNavy(context);
    final inkSoft = cInkSoft(context);
    final surface = cSurface(context);
    final line = cLine(context);

    return Expanded(
      child: OutlinedButton(
        onPressed: () => setState(() => _selectedRole = role),
        style: OutlinedButton.styleFrom(
          backgroundColor: isSelected ? navy.withValues(alpha: 0.15) : surface,
          foregroundColor: isSelected ? navy : inkSoft,
          side: BorderSide(
            color: isSelected ? navy : line,
            width: isSelected ? 2 : 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? navy : inkSoft, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? navy : inkSoft,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _demoChip(String label, String role, String email, IconData icon) {
    final selected = _selectedRole == role && _emailController.text == email;
    final navy = cNavy(context);
    final gold = cGold(context);
    return ActionChip(
      avatar: Icon(icon, size: 16, color: selected ? Colors.white : navy),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : navy,
        ),
      ),
      backgroundColor: selected ? navy : gold.withValues(alpha: 0.18),
      side: BorderSide(color: selected ? navy : gold),
      onPressed: () => _quickFill(role, email),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? Theme.of(context).scaffoldBackgroundColor : kNavy,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.school,
                  size: 72,
                  color: kGold,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Système Intelligent\nde Gestion des Absences',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'FST Marrakech · 2026–2027',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9FB3C8),
                  ),
                ),
                const SizedBox(height: 24),
                Card(
                  color: Theme.of(context).cardColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Connexion',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: getInk(context),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _demoChip(
                              'Démo Admin',
                              'admin',
                              'admin@example.ma',
                              Icons.admin_panel_settings,
                            ),
                            _demoChip(
                              'Démo Prof',
                              'prof',
                              'prof@example.ma',
                              Icons.school,
                            ),
                            _demoChip(
                              'Démo Étudiant',
                              'etudiant',
                              'salmane@example.ma',
                              Icons.person,
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          decoration: InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email, color: cNavy(context)),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          decoration: InputDecoration(
                            labelText: 'Mot de passe',
                            prefixIcon: Icon(Icons.lock, color: cNavy(context)),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Afficher le mot de passe'
                                  : 'Masquer le mot de passe',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: cInkSoft(context),
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Rôle',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: kInkSoft,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _roleButton(
                              'admin',
                              'Admin',
                              Icons.admin_panel_settings,
                            ),
                            const SizedBox(width: 8),
                            _roleButton('prof', 'Enseignant', Icons.school),
                            const SizedBox(width: 8),
                            _roleButton('etudiant', 'Étudiant', Icons.person),
                          ],
                        ),
                        const SizedBox(height: 22),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _seConnecter,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Text(
                                    'Se connecter',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed:
                              _isLoading ? null : _showForgotPasswordDialog,
                          child: const Text(
                            'Mot de passe oublié ?',
                            style: TextStyle(
                              color: kInkSoft,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Démo semaine 1 — état interactif en mémoire',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF9FB3C8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
