library;

/// Paramètres de l'application (apparence claire / sombre).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const SectionHeader(title: 'Apparence'),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              title: const Text('Mode sombre'),
              value: state.isDarkMode,
              onChanged: (_) => state.toggleDarkMode(),
            ),
          ),
          const SizedBox(height: 24),
          SectionHeader(
            title: 'Service IA',
            subtitle: 'Adresse du serveur sur votre réseau.',
            trailing: IconButton(
              tooltip: 'Informations',
              icon: const Icon(Icons.info_outline, size: 20),
              onPressed: () => showInfoDialog(
                context,
                title: 'Service IA',
                points: const [
                  'Téléphone et PC doivent être sur le même Wi-Fi.',
                  'Saisissez l\'adresse IP Wi-Fi de l\'ordinateur.',
                  'Émulateur Android : utilisez 10.0.2.2.',
                  'L\'adresse est conservée en mémoire et se réinitialise '
                      'au redémarrage de l\'application.',
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListTile(
              leading: const Icon(Icons.memory),
              title: const Text('Serveur IA'),
              subtitle: Text('http://${state.aiServerHost}:8000'),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editAiServerHost(context, state),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editAiServerHost(BuildContext context, AppState state) async {
    final controller = TextEditingController(text: state.aiServerHost);
    final host = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Serveur IA'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Adresse IP ou hôte',
            hintText: '192.168.1.42',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
    if (host != null && host.trim().isNotEmpty) {
      state.setAiServerHost(host);
    }
  }
}
