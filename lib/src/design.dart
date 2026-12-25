/// Kid-friendly theme. Dark mode follows the system (no toggle).
library;

import "package:flutter/material.dart";

const Color kSeed = Color(0xFF7C3AED);

ThemeData kidsTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: kSeed,
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: "NotoSansMyanmar",
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
  );
}

/// Bright, distinct color per block category (Scratch-inspired, own palette).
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

/// Chapter accent colors, cycled by index.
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

/// Parses "#RRGGBB" (engine pen colors); falls back to purple.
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
