/// Badge de statut réutilisable (Présent, Absent, Retard, Excusé).
import 'package:flutter/material.dart';

class StatusBadge extends StatelessWidget {
  final String statut; // 'present', 'absent', 'retard', 'excuse'
  final bool isCompact;

  const StatusBadge({
    super.key,
    required this.statut,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;
    String label;

    switch (statut) {
      case 'present':
        bg = const Color(0xFFE8F5E9);
        fg = const Color(0xFF2E7D32);
        icon = Icons.check_circle;
        label = 'Présent';
        break;
      case 'absent':
        bg = const Color(0xFFFFEBEE);
        fg = const Color(0xFFC62828);
        icon = Icons.cancel;
        label = 'Absent';
        break;
      case 'retard':
        bg = const Color(0xFFFFF3E0);
        fg = const Color(0xFFF57C00);
        icon = Icons.access_time;
        label = 'Retard';
        break;
      case 'excuse':
        bg = const Color(0xFFF3E5F5);
        fg = Colors.purple.shade700;
        icon = Icons.verified;
        label = 'Excusé';
        break;
      default:
        bg = const Color(0xFFF5F5F5);
        fg = const Color(0xFF616161);
        icon = Icons.help_outline;
        label = statut;
    }

    if (isCompact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: fg.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 12),
            const SizedBox(width: 3),
            Text(
              label.toUpperCase(),
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: fg.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 15),
          const SizedBox(width: 5),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
