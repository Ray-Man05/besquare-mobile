library;

/// Paramètres de l'application (apparence claire / sombre).
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../mock_data/mock_app_state.dart';
import '../widgets/ui.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MockAppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Paramètres')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          const SectionHeader(
            title: 'Apparence',
            subtitle: 'Personnalisez l\'affichage de BeSquare.',
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              title: const Text('Mode sombre'),
              subtitle: const Text(
                'Appliquer le thème sombre à l\'application',
              ),
              value: state.isDarkMode,
              onChanged: (_) => state.toggleDarkMode(),
            ),
          ),
        ],
      ),
    );
  }
}
