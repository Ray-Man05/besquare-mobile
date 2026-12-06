import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../mock_data/mock_app_state.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<MockAppState>(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres'),
      ),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Mode sombre'),
            subtitle: const Text('Appliquer le thème sombre à l\'application'),
            value: state.isDarkMode,
            onChanged: (_) => state.toggleDarkMode(),
          ),
          // Add more settings here if needed
        ],
      ),
    );
  }
}
