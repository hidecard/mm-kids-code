/// Mm Kids Code design system v2 (2026-12-25, Smith: "G12, GED လို Ui").
///
/// Same polished structure as Mm Exam (Grade 12 / GED): designed
/// light/dark surfaces (white panels on soft neutral / blue-tinted navy,
/// never true black), 14px card gaps so cards never touch, chunky 3D
/// buttons, thick pill progress bars, progress rings, medallions, HUD
/// chips, floating pill bottom navigation, designed theme bottom sheet.
/// Kid layer on top: violet primary, bigger type, rounder corners, one
/// bright colour per chapter / block category. Icons only, no emoji.
library;

import "package:flutter/material.dart";

// ---------------------------------------------------------------------------
// Tokens
// ---------------------------------------------------------------------------

abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;

  /// Vertical gap between stacked cards (Mm Exam rule: cards never touch).
  static const listGap = 14.0;
}

abstract final class Radii {
  static const tile = 16.0, card = 20.0, hero = 28.0, pill = 999.0;
}

abstract final class Brand {
  static const primary = Color(0xFF7C3AED); // kid violet
  static const primaryDeep = Color(0xFF5B21B6); // 3D ledge
  static const indigo = Color(0xFF3D5AFE);
  static const indigoDeep = Color(0xFF2B3FBF);
  static const green = Color(0xFF0E9F6E);
  static const greenDeep = Color(0xFF0B7A55);
  static const xp = Color(0xFFF5A623);
  static const streak = Color(0xFFFF7A1A);
  static const danger = Color(0xFFE5484D);
  static const gold = Color(0xFFFFC53D);

  static const lightBg = Color(0xFFF4F7FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFDCE5EE);
  static const lightInk = Color(0xFF14213D);
  static const lightMuted = Color(0xFF5B6B82);

  static const darkBg = Color(0xFF0E1A2B);
  static const darkSurface = Color(0xFF16263C);
  static const darkBorder = Color(0xFF27405E);
  static const darkInk = Color(0xFFF2F6FC);
  static const darkMuted = Color(0xFF9DB2CC);
}

const Color kSeed = Brand.primary;

/// Darker ledge shade for 3D buttons/nodes/blocks.
Color deepOf(Color c) => HSLColor.fromColor(c)
    .withLightness((HSLColor.fromColor(c).lightness - 0.14).clamp(0.0, 1.0))
    .toColor();

/// Bright, distinct color per block category (own palette).
Color categoryColor(String category) {
  switch (category) {
    case "move":
      return const Color(0xFF2563EB);
    case "looks":
      return const Color(0xFF9333EA);
    case "pen":
      return const Color(0xFF059669);
    case "control":
      return const Color(0xFFF59E0B);
    case "variable":
      return const Color(0xFFEA580C);
    default:
      return const Color(0xFF64748B);
  }
}

IconData categoryIcon(String category) {
  switch (category) {
    case "move":
      return Icons.open_with_rounded;
    case "looks":
      return Icons.visibility_rounded;
    case "pen":
      return Icons.draw_rounded;
    case "control":
      return Icons.repeat_rounded;
    case "variable":
      return Icons.data_object_rounded;
    default:
      return Icons.extension_rounded;
  }
}

String categoryOfBlock(String type) {
  switch (type) {
    case "move":
    case "turn_right":
    case "turn_left":
    case "goto_xy":
    case "set_x":
    case "set_y":
    case "glide":
    case "bounce_if_edge":
      return "move";
    case "say":
    case "wait":
    case "show":
    case "hide":
    case "set_size":
    case "next_costume":
    case "beep":
      return "looks";
    case "pen_down":
    case "pen_up":
    case "pen_color":
    case "pen_size":
    case "clear":
      return "pen";
    case "repeat":
    case "forever":
    case "if_touch_edge":
    case "if_x_gt":
      return "control";
    case "set_var":
    case "change_var":
      return "variable";
    default:
      return "move";
  }
}

/// One colour + icon per chapter, keyed by chapter id (index fallback).
const Map<String, Color> kChapterColorById = {
  "move": Color(0xFF2563EB),
  "draw": Color(0xFF059669),
  "loop": Color(0xFFF59E0B),
  "if": Color(0xFFDB2777),
  "variable": Color(0xFFEA580C),
  "animation": Color(0xFF9333EA),
  "game": Color(0xFF0891B2),
  "art_music": Color(0xFF65A30D),
};

const List<Color> kChapterColors = [
  Color(0xFF2563EB),
  Color(0xFF059669),
  Color(0xFFF59E0B),
  Color(0xFFDB2777),
  Color(0xFFEA580C),
  Color(0xFF9333EA),
  Color(0xFF0891B2),
  Color(0xFF65A30D),
];

Color chapterColor(int index) =>
    kChapterColors[index % kChapterColors.length];

Color chapterColorOf(String id, int index) =>
    kChapterColorById[id] ?? chapterColor(index);

IconData chapterIcon(String id) {
  switch (id) {
    case "move":
      return Icons.directions_run_rounded;
    case "draw":
      return Icons.draw_rounded;
    case "loop":
      return Icons.repeat_rounded;
    case "if":
      return Icons.alt_route_rounded;
    case "variable":
      return Icons.stars_rounded;
    case "animation":
      return Icons.movie_rounded;
    case "game":
      return Icons.sports_esports_rounded;
    case "art_music":
      return Icons.palette_rounded;
    default:
      return Icons.extension_rounded;
  }
}

/// Parses "#RRGGBB" (engine pen colors); falls back to violet.
Color parseHexColor(String? raw) {
  if (raw == null) return kSeed;
  var value = raw.trim().replaceFirst("#", "");
  if (value.length == 6) value = "FF$value";
  final parsed = int.tryParse(value, radix: 16);
  return parsed == null ? kSeed : Color(parsed);
}

String formatMmk(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(",");
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

// ---------------------------------------------------------------------------
// Theme (Mm Exam surfaces, kid type scale)
// ---------------------------------------------------------------------------

ThemeData kidsTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: Brand.primary,
    onPrimary: Colors.white,
    primaryContainer: dark ? const Color(0xFF2E1065) : const Color(0xFFEDE9FE),
    onPrimaryContainer:
        dark ? const Color(0xFFDDD6FE) : const Color(0xFF4C1D95),
    secondary: Brand.indigo,
    onSecondary: Colors.white,
    secondaryContainer:
        dark ? const Color(0xFF1D2A6B) : const Color(0xFFDEE5FF),
    onSecondaryContainer:
        dark ? const Color(0xFFC9D4FF) : const Color(0xFF16236B),
    tertiary: Brand.xp,
    onTertiary: const Color(0xFF3A2400),
    tertiaryContainer: dark ? const Color(0xFF4A3205) : const Color(0xFFFFEBC2),
    onTertiaryContainer:
        dark ? const Color(0xFFFFD98A) : const Color(0xFF5C3D00),
    error: Brand.danger,
    onError: Colors.white,
    errorContainer: dark ? const Color(0xFF4A1719) : const Color(0xFFFFDEDF),
    onErrorContainer: dark ? const Color(0xFFFFC2C4) : const Color(0xFF6B1114),
    surface: dark ? Brand.darkSurface : Brand.lightSurface,
    onSurface: dark ? Brand.darkInk : Brand.lightInk,
    onSurfaceVariant: dark ? Brand.darkMuted : Brand.lightMuted,
    surfaceContainerLowest: dark ? Brand.darkBg : Brand.lightBg,
    surfaceContainerLow:
        dark ? const Color(0xFF122136) : const Color(0xFFEDF2F7),
    surfaceContainer: dark ? Brand.darkSurface : Brand.lightSurface,
    surfaceContainerHigh:
        dark ? const Color(0xFF1C3049) : const Color(0xFFE6EDF5),
    outline: dark ? Brand.darkBorder : Brand.lightBorder,
    outlineVariant: dark ? Brand.darkBorder : Brand.lightBorder,
  );
  final ink = scheme.onSurface;
  TextStyle t(double size, FontWeight w, {double h = 1.35}) =>
      TextStyle(fontSize: size, fontWeight: w, height: h, color: ink);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: "NotoSansMyanmar",
    scaffoldBackgroundColor: dark ? Brand.darkBg : Brand.lightBg,
    textTheme: TextTheme(
      headlineMedium: t(29, FontWeight.w900, h: 1.25),
      headlineSmall: t(24, FontWeight.w900, h: 1.3),
      titleLarge: t(21, FontWeight.w800),
      titleMedium: t(17.5, FontWeight.w700),
      titleSmall: t(15, FontWeight.w700),
      bodyLarge: t(17, FontWeight.w500, h: 1.55),
      bodyMedium: t(15.5, FontWeight.w500, h: 1.5),
      bodySmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: t(16, FontWeight.w800),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Brand.darkBg : Brand.lightBg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: "NotoSansMyanmar",
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 54),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.tile),
        ),
        textStyle: const TextStyle(
          fontFamily: "NotoSansMyanmar",
          fontSize: 16.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 54),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: scheme.outline, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.tile),
        ),
        textStyle: const TextStyle(
          fontFamily: "NotoSansMyanmar",
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      labelStyle: TextStyle(
        fontFamily: "NotoSansMyanmar",
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: BorderSide(color: scheme.outline, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: BorderSide(color: scheme.outline, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: const BorderSide(color: Brand.primary, width: 2),
      ),
    ),
    dialogTheme: DialogThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.hero),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: Brand.primary,
      linearTrackColor: scheme.surfaceContainerHigh,
      linearMinHeight: 12,
    ),
    dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1.5),
  );
}

// ---------------------------------------------------------------------------
// Components (Mm Exam patterns, kid sizing)
// ---------------------------------------------------------------------------

/// Chunky 3D button: coloured face on a darker ledge, compresses on press.
class ChunkyButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color color;
  final Color foreground;
  final bool expand;
  const ChunkyButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.color = Brand.primary,
    this.foreground = Colors.white,
    this.expand = false,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final face = enabled ? widget.color : Theme.of(context).colorScheme.outline;
    final ledge = enabled ? deepOf(widget.color) : face;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onPressed!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        margin: EdgeInsets.only(top: _down ? 4 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        width: widget.expand ? double.infinity : null,
        constraints: const BoxConstraints(minHeight: 56),
        decoration: BoxDecoration(
          color: face,
          borderRadius: BorderRadius.circular(Radii.tile),
          boxShadow: [
            BoxShadow(color: ledge, offset: Offset(0, _down ? 0 : 4)),
          ],
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: widget.foreground, size: 23),
              const SizedBox(width: Space.sm),
            ],
            Flexible(
              child: Text(
                widget.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: "NotoSansMyanmar",
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: widget.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thick pill progress bar with gloss highlight.
class ThickBar extends StatelessWidget {
  final double value;
  final Color color;
  final double height;
  const ThickBar({
    super.key,
    required this.value,
    this.color = Brand.primary,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHigh;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Stack(
        children: [
          Container(height: height, color: track),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: height * 0.38,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(Radii.pill),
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

/// Progress ring with centre label.
class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  final Color trackColor;
  final Widget child;
  const ProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 92,
    this.color = Brand.gold,
    this.trackColor = Colors.white24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: size * 0.11,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: trackColor,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Saturated disc medallion: white icon, gradient, ledge shadow.
class Medallion extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const Medallion({
    super.key,
    required this.icon,
    required this.color,
    this.size = 58,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromColor(color)
                .withLightness(
                  (HSLColor.fromColor(color).lightness + 0.10).clamp(0, 1),
                )
                .toColor(),
            color,
          ],
        ),
        boxShadow: [
          BoxShadow(color: deepOf(color), offset: const Offset(0, 4)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.52),
    );
  }
}

/// HUD stat pill (streak / lessons / PRO).
class HudChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  const HudChip({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: scheme.outline, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

/// Small FREE / PRO pill.
class TierPill extends StatelessWidget {
  final bool free;
  final String label;
  const TierPill({super.key, required this.free, required this.label});

  @override
  Widget build(BuildContext context) {
    final color = free ? Brand.green : Brand.xp;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: color.withValues(alpha: 0.55), width: 1.2),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
          color: free ? Brand.greenDeep : const Color(0xFF92600A),
        ),
      ),
    );
  }
}

/// Floating rounded pill bottom navigation: selected = filled pill.
class FloatingNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  const FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });
}

class FloatingNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<FloatingNavItem> items;
  const FloatingNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: scheme.outline, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.45 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _item(context, i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int i) {
    final scheme = Theme.of(context).colorScheme;
    final item = items[i];
    final selected = i == selectedIndex;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? Brand.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.pill),
          boxShadow: selected
              ? const [
                  BoxShadow(color: Brand.primaryDeep, offset: Offset(0, 3)),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected ? item.selectedIcon : item.icon,
              size: 25,
              color: selected ? Colors.white : scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: "NotoSansMyanmar",
                fontSize: selected ? 12.5 : 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Designed theme selector bottom sheet (System / Light / Dark), same
/// pattern as Mm Exam: medallions, mini preview swatches, filled selected.
Future<void> showThemeSheet(
  BuildContext context, {
  required String current,
  required String title,
  required String systemLabel,
  required String lightLabel,
  required String darkLabel,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      Widget option(
        String value,
        String label,
        IconData icon,
        Color color,
        Color bg,
        Color surface,
        Color ink,
      ) {
        final selected = value == current;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            onSelected(value);
            Navigator.pop(sheetContext);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: Space.listGap),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                color: selected ? Brand.primary : scheme.outline,
                width: selected ? 2.5 : 1.5,
              ),
            ),
            child: Row(
              children: [
                Medallion(icon: icon, color: color, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(sheetContext).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 26,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: scheme.outline),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Container(
                            width: 44,
                            height: 6,
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Brand.primary,
                    size: 30,
                  )
                else
                  Icon(
                    Icons.circle_outlined,
                    color: scheme.onSurfaceVariant,
                    size: 30,
                  ),
              ],
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(Radii.hero),
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  option(
                    "system",
                    systemLabel,
                    Icons.brightness_auto_rounded,
                    Brand.indigo,
                    Brand.lightBg,
                    Brand.darkSurface,
                    Brand.gold,
                  ),
                  option(
                    "light",
                    lightLabel,
                    Icons.light_mode_rounded,
                    Brand.xp,
                    Brand.lightBg,
                    Brand.lightSurface,
                    Brand.lightInk,
                  ),
                  option(
                    "dark",
                    darkLabel,
                    Icons.dark_mode_rounded,
                    Brand.primary,
                    Brand.darkBg,
                    Brand.darkSurface,
                    Brand.darkInk,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
