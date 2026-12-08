library;

/// Carte KPI : grande valeur, titre et sous-titre.
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'ui.dart';

class KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final VoidCallback? onTap;

  /// Ratio 0–1 affiché en anneau à droite de la valeur (couleur selon le seuil de 75 %).
  final double? ring;

  const KpiCard({
    super.key,
    required this.title,
    required this.value,
    required this.subtitle,
    this.onTap,
    this.ring,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w100,
                    letterSpacing: -0.5,
                    height: 1,
                    color: cInk(context),
                  ),
                ),
              ),
              if (ring != null) RingMeter(value: ring!, size: 28, stroke: 3.5),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: cInk(context),
            ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kMonoFont,
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: cInkSoft(context),
            ),
          ),
        ],
      ),
    );
  }
}
