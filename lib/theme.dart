import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mwonekano wa app: kufuata simu, mwanga (light), giza (dark) au asili (navy na machungwa ya toleo la kwanza).
enum Look { system, light, dark, classic }

/// Rangi za JamiiLite 5G kwa mwonekano wa sasa.
///
/// Ni getters (si const) ili app yote ibadilike pamoja mmiliki akibadilisha
/// mwonekano. `Brand.dark` inawekwa na [LookController] kabla ya kujenga upya.
class Brand {
  static bool dark = true;

  /// Mwonekano wa asili (navy na machungwa); ni giza pia, kwa hiyo `dark` inabaki true.
  static bool classic = true;

  static Color _p(int night, int day, [int? navy]) => Color(classic ? (navy ?? night) : (dark ? night : day));

  // Misingi
  static Color get bg => _p(0xFF05070C, 0xFFF3F5F9, 0xFF020B1F);
  static Color get card => _p(0xFF0D1118, 0xFFFFFFFF, 0xFF0E2148);
  static Color get card2 => _p(0xFF141A24, 0xFFEDF0F5, 0xFF13295A);
  static Color get well => _p(0xFF0A0E14, 0xFFEEF1F6, 0xFF0B1A36);
  static Color get line => classic
      ? const Color(0x1FFFFFFF)
      : dark
      ? const Color(0x14FFFFFF)
      : const Color(0x14101828);
  static Color get text => _p(0xFFF3F5F9, 0xFF0B0F17, 0xFFEEF2F9);
  static Color get text2 => _p(0xFFC3CAD6, 0xFF3A4352, 0xFFC5CFE2);
  static Color get muted => _p(0xFF7D8696, 0xFF6B7383, 0xFF8A98B3);

  /// Rangi ya "wino": nyeupe gizani, nyeusi mwangani (kwa tabaka nyembamba za kioo).
  static Color get fg => _p(0xFFFFFFFF, 0xFF0B0F17);

  /// Kitufe kikuu (kidonge): cheupe gizani, cheusi mwangani.
  static Color get pill => _p(0xFFFFFFFF, 0xFF0B0F17, 0xFFF5A623);
  static Color get onPill => _p(0xFF0B0F17, 0xFFFFFFFF, 0xFF2A1702);

  // Rangi za maana
  static Color get accent => _p(0xFF4D8DFF, 0xFF2F6FEB, 0xFFF5A623);
  static Color get violet => _p(0xFF8C7BFF, 0xFF6D5DF5, 0xFFFF7A3D);
  static Color get cyan => _p(0xFF3CC8F0, 0xFF0E9AC4, 0xFF22B8E0);
  static Color get green => _p(0xFF35D07F, 0xFF16A34A, 0xFF3CCF7E);
  static Color get red => _p(0xFFFF5D5D, 0xFFE5484D, 0xFFF08B80);
  static Color get gold => _p(0xFFF5B700, 0xFFC99400, 0xFFF6D77A);
  static Color get onAccent => classic ? const Color(0xFF2A1702) : const Color(0xFFFFFFFF);

  static LinearGradient get grad => classic
      ? const LinearGradient(colors: [Color(0xFFFFB627), Color(0xFFF5A623), Color(0xFFFF7A3D)], stops: [0, .4, 1])
      : LinearGradient(colors: [accent, violet]);
  static LinearGradient get goldGrad =>
      const LinearGradient(colors: [Color(0xFF8A6420), Color(0xFFF6D77A), Color(0xFFFFF3C4), Color(0xFFE7B84A), Color(0xFFA77B23)]);

  /// Kadi ya "hero" (salio, mauzo): daima ya giza yenye rangi, maandishi meupe.
  static LinearGradient get hero => classic
      ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF13295A), Color(0xFF0B1A36), Color(0xFF3A2A14)])
      : const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C2A55), Color(0xFF121A33), Color(0xFF2A1F4D)]);

  static LinearGradient get background => classic
      ? const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF01081A), Color(0xFF020B1F), Color(0xFF03153A)],
          stops: [0, .45, 1],
        )
      : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [bg, bg]);

  /// Kioo cha nav na kadi zinazoelea.
  static Color get glass => classic ? const Color(0xF00B1A36) : (dark ? const Color(0xF0121722) : const Color(0xF5FFFFFF));

  /// Kivuli laini cha kadi (mwangani tu; gizani kadi zinatofautishwa na mpaka).
  static List<BoxShadow> get shadow =>
      dark ? const [] : [BoxShadow(color: const Color(0xFF101828).withValues(alpha: .06), blurRadius: 24, offset: const Offset(0, 8), spreadRadius: -6)];
}

/// Inahifadhi chaguo la mwonekano na kujua kama giza linatumika sasa.
class LookController extends ChangeNotifier {
  /// Asili (navy na machungwa) ndiyo ya kuanzia mpaka mmiliki achague nyingine.
  Look look = Look.classic;
  Brightness _platform = Brightness.dark;

  bool get isDark => switch (look) {
    Look.dark || Look.classic => true,
    Look.light => false,
    Look.system => _platform == Brightness.dark,
  };

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      look = Look.values.asNameMap()[prefs.getString('look')] ?? Look.classic;
    } catch (_) {}
    _apply();
  }

  void platformChanged(Brightness value) {
    if (_platform == value) return;
    _platform = value;
    _apply();
  }

  Future<void> set(Look value) async {
    look = value;
    _apply();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('look', value.name);
    } catch (_) {}
  }

  void _apply() {
    Brand.dark = isDark;
    Brand.classic = look == Look.classic;
    notifyListeners();
  }
}

class LookScope extends InheritedNotifier<LookController> {
  const LookScope({super.key, required LookController look, required super.child}) : super(notifier: look);

  static LookController of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LookScope>()!.notifier!;
}

/// Inajenga upya kila kipande (hata vya `const`) mwonekano ukibadilika, bila kupoteza kurasa zilizo wazi.
void rebuildAll(BuildContext context) {
  void visit(Element e) {
    e.markNeedsBuild();
    e.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
}

ThemeData buildTheme() {
  final dark = Brand.dark;
  final scheme = (dark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
    primary: Brand.accent,
    onPrimary: Brand.onAccent,
    secondary: Brand.violet,
    surface: Brand.card,
    onSurface: Brand.text,
    error: Brand.red,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: 'Inter', brightness: dark ? Brightness.dark : Brightness.light);
  return base.copyWith(
    scaffoldBackgroundColor: Brand.bg,
    textTheme: base.textTheme.apply(bodyColor: Brand.text, displayColor: Brand.text),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: Brand.text,
      titleTextStyle: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, fontSize: 20, color: Brand.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.well,
      labelStyle: TextStyle(color: Brand.muted),
      hintStyle: TextStyle(color: Brand.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Brand.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Brand.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Brand.accent, width: 1.5),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Brand.onPill : Brand.muted),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Brand.pill : Brand.card2),
      trackOutlineColor: WidgetStateProperty.all(Brand.line),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Brand.text,
        side: BorderSide(color: Brand.line),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: Brand.accent)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: Brand.accent),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.pill,
      contentTextStyle: TextStyle(color: Brand.onPill, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerColor: Brand.line,
    bottomSheetTheme: BottomSheetThemeData(backgroundColor: Brand.card),
    dialogTheme: DialogThemeData(backgroundColor: Brand.card),
  );
}

const headline = TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w700, letterSpacing: -.4);
