library;

/// Figure 5.1 — Page de connexion : le rôle est déduit du compte.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../mock_data/mock_app_state.dart';
import '../widgets/app_theme.dart';
import '../widgets/ui.dart';
import '../widgets/app_icons.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _showForgotPasswordDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Réinitialisation du mot de passe'),
        content: const Text(
          'Contactez la scolarité de la FST Marrakech pour réinitialiser '
          'le mot de passe de votre compte universitaire.',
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
    final messenger = ScaffoldMessenger.of(context);
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Veuillez saisir votre email et votre mot de passe.'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    final user = context.read<MockAppState>().login(_emailController.text);
    setState(() => _isLoading = false);
    if (user == null) {
      HapticFeedback.mediumImpact();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Aucun compte ne correspond à cet email.'),
        ),
      );
      return;
    }
    HapticFeedback.lightImpact();

    final route = switch (user.role) {
      'admin' => '/admin-dashboard',
      'prof' => '/teacher-dashboard',
      _ => '/student-home',
    };
    Navigator.pushReplacementNamed(context, route, arguments: user);
  }

  Widget _brandHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: kPrimary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          // Même largeur max que la carte pour aligner le texte sur grand écran.
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 80),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'BeSquare',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w100,
                    letterSpacing: -0.8,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Gestion intelligente des absences',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w300,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'FST Marrakech · 2026–2027',
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final soft = cInkSoft(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // Texte de la barre d'état en blanc sur l'aplat navy.
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              _brandHeader(),
              // Carte remontée sur l'aplat navy ; l'espace réservé est compensé plus bas.
              Transform.translate(
                offset: const Offset(0, -48),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: AppCard(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Connexion',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w300,
                                letterSpacing: -0.6,
                                color: cInk(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Connectez-vous avec votre compte universitaire.',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w300,
                                height: 1.45,
                                color: soft,
                              ),
                            ),
                            const SizedBox(height: 24),
                            TextField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              decoration: const InputDecoration(
                                labelText: 'Email',
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) =>
                                  _isLoading ? null : _seConnecter(),
                              decoration: InputDecoration(
                                labelText: 'Mot de passe',
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? 'Afficher le mot de passe'
                                      : 'Masquer le mot de passe',
                                  icon: Icon(
                                    _obscurePassword
                                        ? AppIcons.eye
                                        : AppIcons.eyeSlash,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: _isLoading ? null : _seConnecter,
                                child: _isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: cPrimary(context),
                                        ),
                                      )
                                    : const Text('Se connecter'),
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _isLoading
                                  ? null
                                  : _showForgotPasswordDialog,
                              style: TextButton.styleFrom(
                                foregroundColor: soft,
                              ),
                              child: const Text('Mot de passe oublié ?'),
                            ),
                          ],
                        ),
                      ),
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
}
