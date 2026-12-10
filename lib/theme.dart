import 'package:material_ui/material_ui.dart';

/// Rangi za chapa ya JamiiLite 5G (sawa na website): navy ya usiku na machungwa.
class Brand {
  static const night = Color(0xFF020B1F);
  static const navy = Color(0xFF0B1A36);
  static const surface = Color(0xFF0E2148);
  static const surface2 = Color(0xFF13295A);
  static const line = Color(0x1FFFFFFF);
  static const text = Color(0xFFEEF2F9);
  static const muted = Color(0xFF8A98B3);
  static const orange = Color(0xFFF5A623);
  static const orange2 = Color(0xFFFF7A3D);
  static const yellow = Color(0xFFFFB627);
  static const cyan = Color(0xFF22B8E0);
  static const green = Color(0xFF3CCF7E);
  static const red = Color(0xFFF08B80);
  static const gold = Color(0xFFF6D77A);

  static const grad = LinearGradient(colors: [yellow, orange, orange2], stops: [0, .4, 1]);
  static const goldGrad = LinearGradient(colors: [Color(0xFF8A6420), gold, Color(0xFFFFF3C4), Color(0xFFE7B84A), Color(0xFFA77B23)]);
  static const background = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF01081A), night, Color(0xFF03153A)],
    stops: [0, .45, 1],
  );
}

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: Brand.orange,
    onPrimary: Color(0xFF2A1702),
    secondary: Brand.cyan,
    surface: Brand.surface,
    onSurface: Brand.text,
    error: Brand.red,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Inter', brightness: Brightness.dark);
  return base.copyWith(
    scaffoldBackgroundColor: Brand.night,
    textTheme: base.textTheme.apply(bodyColor: Brand.text, displayColor: Brand.text),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontFamily: 'Sora', fontWeight: FontWeight.w800, fontSize: 20, color: Brand.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white.withValues(alpha: .05),
      labelStyle: const TextStyle(color: Brand.muted),
      hintStyle: const TextStyle(color: Brand.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Brand.orange, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: const Color(0xFF071433),
      indicatorColor: Brand.orange.withValues(alpha: .16),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: s.contains(WidgetState.selected) ? Brand.orange : Brand.muted),
      ),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? Brand.orange : Brand.muted)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.surface2,
      contentTextStyle: TextStyle(color: Brand.text),
    ),
    dividerColor: Brand.line,
  );
}

const headline = TextStyle(fontFamily: 'Sora', fontWeight: FontWeight.w800, letterSpacing: -.3);
