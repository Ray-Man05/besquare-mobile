library;

/// Badge de statut de présence (Présent, Absent, Retard, Excusé).
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'ui.dart';

class StatusBadge extends StatelessWidget {
  final String statut; // 'present', 'absent', 'retard', 'excuse'
  final bool isCompact;

  const StatusBadge({super.key, required this.statut, this.isCompact = false});

  @override
  Widget build(BuildContext context) {
    final s = presenceStyle(context, statut);
    return Tag(label: s.label, color: s.color, icon: s.icon, dense: isCompact);
  }
}
