library;

/// Briques UI partagées : cartes, pastilles, en-têtes, navigation, formats de date.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../state/app_state.dart';
import 'app_theme.dart';
import 'app_icons.dart';

/// Attend une écriture Firestore ; en cas d'échec, l'erreur s'affiche en bas de
/// l'écran et le résultat vaut null. Inutile d'attendre pour mettre l'écran à
/// jour : l'écoute locale reçoit l'écriture tout de suite.
Future<T?> save<T>(BuildContext context, Future<T> write) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    return await write;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(errorMessage(e))));
    return null;
  }
}

// --- Formats de date (sans dépendance à la locale intl) ---
const _mois = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

String _two(int n) => n.toString().padLeft(2, '0');

/// « 08:30 »
String fmtTime(DateTime d) => '${_two(d.hour)}:${_two(d.minute)}';

/// « 7 déc. » ou « 7 déc. 2026 »
String fmtDate(DateTime d, {bool year = false}) =>
    '${d.day} ${_mois[d.month - 1]}${year ? ' ${d.year}' : ''}';

/// « 7 déc. · 08:30 »
String fmtDateTime(DateTime d) => '${fmtDate(d)} · ${fmtTime(d)}';

/// « 0 séance », « 1 séance », « 2 séances ».
String pluralCount(int n, String singular, [String? plural]) =>
    '$n ${n > 1 ? (plural ?? '${singular}s') : singular}';

/// Carte de base : surface, coins 16, bordure fine, tap optionnel.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.color,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Material(
        color: color ?? cSurface(context),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor ?? cLine(context)),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Carte « héro » : aplat navy (--primary), texte blanc. Une seule par écran.
class HeroCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;

  const HeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(color: kPrimary, borderRadius: borderRadius),
      child: IconTheme.merge(
        data: const IconThemeData(color: Colors.white),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: child,
        ),
      ),
    );
  }
}

/// Titre de section (ou de page avec [large]) + sous-titre et action optionnels.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool large;

  const SectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: large ? 26 : 18,
                  fontWeight: FontWeight.w300,
                  letterSpacing: large ? -0.4 : -0.2,
                  color: cInk(context),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: kMonoFont,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: cInkSoft(context),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    );
  }
}

/// Étiquette sans fond : icône Phosphor optionnelle teintée [color] + texte mono.
/// Avec icône, le texte reste en encre atténuée (la couleur est portée par l'icône).
class Tag extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final bool dense;
  final Color? textColor;

  const Tag({
    super.key,
    required this.label,
    this.color,
    this.icon,
    this.dense = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? cInkSoft(context);
    final fg = textColor ?? (icon == null ? tint : cInkSoft(context));
    final size = dense ? 10.5 : 11.5;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: size + 3.5, color: tint),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: kMonoFont,
              fontSize: size,
              fontWeight: FontWeight.w400,
              height: 1.2,
              letterSpacing: -0.2,
              color: fg,
            ),
          ),
        ),
      ],
    );
  }
}

/// Avatar neutre avec initiales (« Salmane Elouzi » → « SE »).
class InitialAvatar extends StatelessWidget {
  final String name;
  final double size;

  /// Variante blanche translucide pour les cartes héro.
  final bool onGradient;

  const InitialAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.onGradient = false,
  });

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final initials = parts.take(2).map((w) => w[0].toUpperCase()).join();
    return initials.isEmpty ? '?' : initials;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: onGradient
            ? Colors.white.withValues(alpha: 0.14)
            : cSurfaceMuted(context),
        shape: BoxShape.circle,
      ),
      child: Text(
        initialsOf(name),
        style: TextStyle(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w400,
          color: onGradient ? Colors.white : cInk(context),
        ),
      ),
    );
  }
}

/// Barre de progression arrondie.
class AppProgressBar extends StatelessWidget {
  final double value;
  final Color? color;
  final Color? trackColor;
  final double height;

  const AppProgressBar({
    super.key,
    required this.value,
    this.color,
    this.trackColor,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        minHeight: height,
        color: color ?? cPrimary(context),
        backgroundColor: trackColor ?? cSurfaceMuted(context),
      ),
    );
  }
}

/// Rangée horizontale de filtres en pastilles. [options] = (clé, libellé).
class FilterPills extends StatelessWidget {
  final List<(String, String)> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final EdgeInsetsGeometry padding;

  const FilterPills({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.padding = const EdgeInsets.symmetric(horizontal: 20),
  });

  @override
  Widget build(BuildContext context) {
    final primary = isDarkMode(context) ? kPrimaryButtonDark : kPrimary;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (final (key, label) in options)
            // Pastille visuelle de 40dp ; la marge transparente porte la zone tactile à 48dp.
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(key),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 4, 8, 4),
                child: Semantics(
                  button: true,
                  selected: key == selected,
                  child: Material(
                    color: key == selected ? primary : cSurface(context),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: key == selected ? primary : cLine(context),
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => onSelected(key),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 40),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: key == selected
                                ? FontWeight.w500
                                : FontWeight.w400,
                            color: key == selected
                                ? Colors.white
                                : cInkSoft(context),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Barre de navigation inférieure (NavigationBar M3 + filet supérieur).
class AppBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<NavigationDestination> destinations;

  const AppBottomNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cLine(context))),
      ),
      child: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onSelected,
        destinations: destinations,
      ),
    );
  }
}

/// Bouton icône discret pour les barres d'en-tête (avec badge optionnel).
class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final int badgeCount;

  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Badge(
        isLabelVisible: badgeCount > 0,
        label: Text('$badgeCount'),
        child: Icon(icon, size: 22, color: cInk(context)),
      ),
    );
  }
}

/// En-tête de bottom sheet : titre, sous-titre, bouton fermer.
class SheetHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback? onClose;
  final VoidCallback? onInfo;
  final String infoTooltip;

  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onClose,
    this.onInfo,
    this.infoTooltip = 'Informations',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -0.2,
                    color: cInk(context),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontFamily: kMonoFont,
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: cInkSoft(context),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onInfo != null)
            IconButton(
              tooltip: infoTooltip,
              icon: Icon(Icons.info_outline, size: 22, color: cInkSoft(context)),
              onPressed: onInfo,
            ),
          if (onClose != null)
            IconButton(
              tooltip: 'Fermer',
              icon: const Icon(AppIcons.x),
              onPressed: onClose,
            ),
        ],
      ),
    );
  }
}

/// Encadré d'information : fond teinté (ou pastel via [background]), texte seul.
class InfoBanner extends StatelessWidget {
  final String text;
  final Color? color;
  final Color? background;

  const InfoBanner({
    super.key,
    required this.text,
    this.color,
    this.background,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? cPrimary(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background ?? c.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w300,
          height: 1.45,
          color: color == null ? cInk(context) : c,
        ),
      ),
    );
  }
}

/// Dialog compact d'informations (règles, confidentialité, aide) : garde les
/// textes longs hors des écrans principaux.
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required List<String> points,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final point in points)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cPrimary(ctx),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      point,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w300,
                        height: 1.4,
                        color: cInk(ctx),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Fermer'),
        ),
      ],
    ),
  );
}

/// Couleur d'un taux face au seuil (75 % par défaut) : primaire, ou danger en dessous.
Color meterColor(
  BuildContext context,
  double value, {
  double threshold = 0.75,
}) => value < threshold ? cDanger(context) : cPrimary(context);

/// Anneau de progression pour un ratio : arc [value] (0–1) sur une piste du même ton,
/// repère optionnel [threshold], contenu centré [child]. Animé à l'apparition.
class RingMeter extends StatelessWidget {
  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Color? trackColor;
  final Color? tickColor;
  final double? threshold;
  final Widget? child;
  final String? semanticsLabel;

  const RingMeter({
    super.key,
    required this.value,
    this.size = 64,
    this.stroke = 6,
    this.color,
    this.trackColor,
    this.tickColor,
    this.threshold,
    this.child,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final c = color ?? meterColor(context, v);
    final track = trackColor ?? c.withValues(alpha: 0.14);
    final tick = tickColor ?? cInkSoft(context);
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: semanticsLabel,
      value: '${(v * 100).round()} %',
      child: SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: v),
          duration: animate ? const Duration(milliseconds: 700) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, t, inner) => CustomPaint(
            painter: _RingPainter(t, stroke, c, track, threshold, tick),
            child: inner,
          ),
          child: child == null ? null : Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;
  final double stroke;
  final Color color;
  final Color track;
  final double? threshold;
  final Color tick;

  _RingPainter(
    this.value,
    this.stroke,
    this.color,
    this.track,
    this.threshold,
    this.tick,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * value,
        false,
        paint..color = color,
      );
    }
    final th = threshold;
    if (th != null) {
      final a = -math.pi / 2 + 2 * math.pi * th;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        center + dir * (radius - stroke * 0.9),
        center + dir * (radius + stroke * 0.9),
        Paint()
          ..color = tick
          ..strokeWidth = 1.5
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.track != track ||
      old.stroke != stroke ||
      old.threshold != threshold ||
      old.tick != tick;
}

/// Barre segmentée fine : répartition d'un tout (ex. présents / absents / retards),
/// 2px d'écart entre segments, extrémités arrondies. Segments à 0 non dessinés.
class SegmentBar extends StatelessWidget {
  final List<(int, Color)> segments;
  final double height;
  final Color? trackColor;

  const SegmentBar({
    super.key,
    required this.segments,
    this.height = 8,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final parts = segments.where((s) => s.$1 > 0).toList();
    final radius = BorderRadius.circular(height);
    if (parts.isEmpty) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: trackColor ?? cSurfaceMuted(context),
          borderRadius: radius,
        ),
      );
    }
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            if (i > 0) const SizedBox(width: 2),
            Expanded(
              flex: parts[i].$1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: parts[i].$2,
                  borderRadius: radius,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Élément de légende : pastille de couleur, valeur, libellé mono.
class LegendItem extends StatelessWidget {
  final Color color;
  final String value;
  final String label;
  final Color? textColor;

  const LegendItem({
    super.key,
    required this.color,
    required this.value,
    required this.label,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: textColor ?? cInk(context),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: kMonoFont,
            fontSize: 11,
            color: (textColor ?? cInkSoft(context)).withValues(
              alpha: textColor == null ? 1 : 0.75,
            ),
          ),
        ),
      ],
    );
  }
}

/// Taux d'une ligne de liste : pourcentage mono à l'encre + mini-anneau (rouge sous 75 %).
Widget rateMeter(BuildContext context, double rate) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(
      '${(rate * 100).round()}%',
      style: TextStyle(
        fontFamily: kMonoFont,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.3,
        color: cInk(context),
      ),
    ),
    const SizedBox(width: 8),
    RingMeter(
      value: rate,
      size: 28,
      stroke: 3,
      semanticsLabel: 'Taux de présence',
    ),
  ],
);

/// Tag de statut sans fond : pastille pleine optionnelle [dot] (séance en cours) + libellé mono.
Widget dotTag(String label, {Color? dot, Color? color}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    if (dot != null) ...[
      Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
      ),
      const SizedBox(width: 6),
    ],
    Flexible(
      child: Tag(label: label, color: color, dense: true),
    ),
  ],
);

/// Taux sur une carte héro navy : anneau avec seuil de 75 % (crème, rouge clair en dessous),
/// pourcentage, libellé et méta à droite.
Widget heroRate({
  required double rate,
  String? label,
  required String meta,
  double size = 72,
}) {
  return Row(
    children: [
      RingMeter(
        value: rate,
        size: size,
        stroke: size / 12,
        color: rate < 0.75 ? kDangerDark : kAccent,
        trackColor: Colors.white.withValues(alpha: 0.16),
        tickColor: Colors.white.withValues(alpha: 0.6),
        threshold: 0.75,
        semanticsLabel: label ?? 'Taux d\'assiduité',
      ),
      const SizedBox(width: 20),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // À côté et non au centre : le repère de seuil (à 9 h) s'y lirait comme un signe moins.
            ExcludeSemantics(
              child: Text(
                '${(rate * 100).round()}%',
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w100,
                  letterSpacing: -1,
                  height: 1,
                  color: Colors.white,
                ),
              ),
            ),
            if (label != null) ...[
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w300,
                  color: Colors.white,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: kMonoFont,
                fontSize: 12,
                fontWeight: FontWeight.w400,
                letterSpacing: -0.2,
                color: Colors.white.withValues(alpha: 0.78),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Répartition d'un appel : barre segmentée fine + légende (pastille, nombre, libellé).
/// Les excusés n'apparaissent que s'il y en a. [labels] donne le singulier par statut
/// (par défaut le libellé du statut) ; un « s » est ajouté au-delà de 1.
class PresenceBreakdown extends StatelessWidget {
  final Map<String, int> counts;
  final Map<String, String>? labels;
  final double height;

  const PresenceBreakdown({
    super.key,
    required this.counts,
    this.labels,
    this.height = 8,
  });

  /// Compte les statuts (un par fiche de présence).
  static Map<String, int> count(Iterable<String> statuts) {
    final counts = <String, int>{};
    for (final s in statuts) {
      counts.update(s, (n) => n + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final parts = [
      for (final s in const ['present', 'absent', 'retard', 'excuse'])
        if (s != 'excuse' || (counts[s] ?? 0) > 0)
          (s, counts[s] ?? 0, presenceStyle(context, s)),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentBar(
          height: height,
          segments: [for (final (_, n, st) in parts) (n, st.color)],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            for (final (s, n, st) in parts)
              LegendItem(
                color: st.color,
                value: '$n',
                label:
                    '${labels?[s] ?? st.label.toLowerCase()}${n > 1 ? 's' : ''}',
              ),
          ],
        ),
      ],
    );
  }
}
