import 'package:flutter/material.dart';

/// Les couleurs d'un mode. Les noms viennent du mode sombre, le premier né.
class Palette {
  final Brightness luminosite;
  final Color neonGreen, neonCyan, neonPink, neonYellow;
  final Color darkBg, surfaceBg, raisedSurface, border, muted, ink, error;
  final Color chaine, commentaire, lumiere;
  const Palette({
    required this.luminosite,
    required this.neonGreen, required this.neonCyan, required this.neonPink, required this.neonYellow,
    required this.darkBg, required this.surfaceBg, required this.raisedSurface, required this.border,
    required this.muted, required this.ink, required this.error,
    required this.chaine, required this.commentaire, required this.lumiere,
  });

  static const sombre = Palette(
    luminosite: Brightness.dark,
    neonGreen: Color(0xFF88E5BE), neonCyan: Color(0xFF8ABEFF),
    neonPink: Color(0xFFC5A5F5), neonYellow: Color(0xFFF0CE8A),
    darkBg: Color(0xFF0B1220), surfaceBg: Color(0xFF111C2E),
    raisedSurface: Color(0xFF19263B), border: Color(0xFF26354B),
    muted: Color(0xFF93A4BA), ink: Color(0xFFE8EFF8), error: Color(0xFFFF9B9B),
    chaine: Color(0xFFFFAB40), commentaire: Color(0xFF9E9E9E), lumiere: Color(0xFF1B2B45),
  );

  static const claire = Palette(
    luminosite: Brightness.light,
    neonGreen: Color(0xFF08774F), neonCyan: Color(0xFF1B5FC4),
    neonPink: Color(0xFF7A3FC0), neonYellow: Color(0xFF8A5A00),
    darkBg: Color(0xFFF3F6FB), surfaceBg: Color(0xFFFFFFFF),
    raisedSurface: Color(0xFFE9EFF7), border: Color(0xFFCBD6E4),
    muted: Color(0xFF52637A), ink: Color(0xFF122033), error: Color(0xFFB3261E),
    chaine: Color(0xFFA8480A), commentaire: Color(0xFF66717F), lumiere: Color(0xFFFFFFFF),
  );
}

class SenAlgoTheme {
  /// La palette en cours. Se change par le fournisseur de thème seulement.
  static Palette palette = Palette.sombre;

  static bool get clair => palette.luminosite == Brightness.light;
  static Color get neonGreen => palette.neonGreen;
  static Color get neonCyan => palette.neonCyan;
  static Color get neonPink => palette.neonPink;
  static Color get neonYellow => palette.neonYellow;

  /// Le fond de l'application, et l'encre posée sur une couleur vive.
  static Color get darkBg => palette.darkBg;
  static Color get surfaceBg => palette.surfaceBg;
  static Color get raisedSurface => palette.raisedSurface;
  static Color get border => palette.border;
  static Color get muted => palette.muted;
  static Color get ink => palette.ink;
  static Color get error => palette.error;
  static Color get chaine => palette.chaine;
  static Color get commentaire => palette.commentaire;

  /// Le centre éclairé des scènes 3D.
  static Color get lumiere => palette.lumiere;

  /// Style du code, avec la police embarquée dans l'application.
  static TextStyle code({double fontSize = 14, double? height, Color? color}) =>
      TextStyle(fontFamily: 'FiraCode', fontSize: fontSize, height: height, color: color);

  static ThemeData get theme {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    return ThemeData(
      useMaterial3: true,
      brightness: palette.luminosite,
      colorScheme: ColorScheme.fromSeed(
        seedColor: neonGreen,
        brightness: palette.luminosite,
        surface: surfaceBg,
        primary: neonGreen,
        onPrimary: darkBg,
        secondary: neonCyan,
        onSurface: ink,
      ),
      scaffoldBackgroundColor: darkBg,
      fontFamily: 'Inter',
      textTheme: ThemeData(brightness: palette.luminosite).textTheme.apply(
        fontFamily: 'Inter', bodyColor: ink, displayColor: ink,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: darkBg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: muted, minimumSize: const Size(48, 48)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: neonGreen, foregroundColor: darkBg,
          disabledBackgroundColor: raisedSurface, disabledForegroundColor: muted,
          elevation: 0, minimumSize: const Size(48, 48), shape: shape,
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink, side: BorderSide(color: border),
          minimumSize: const Size(48, 48), shape: shape,
          textStyle: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: raisedSurface,
        hintStyle: TextStyle(color: muted),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating, backgroundColor: raisedSurface,
        contentTextStyle: TextStyle(fontFamily: 'Inter', color: ink), shape: shape,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surfaceBg, surfaceTintColor: Colors.transparent,
        showDragHandle: true, dragHandleColor: muted,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: darkBg,
        selectedIconTheme: IconThemeData(color: neonGreen),
        unselectedIconTheme: IconThemeData(color: muted),
        selectedLabelTextStyle: TextStyle(color: neonGreen, fontWeight: FontWeight.w700, fontSize: 12),
        unselectedLabelTextStyle: TextStyle(color: muted, fontSize: 12),
        indicatorColor: neonGreen.withValues(alpha: 0.14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68, backgroundColor: darkBg, surfaceTintColor: Colors.transparent,
        indicatorColor: neonGreen.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 12, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? neonGreen : muted,
        )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          size: 22, color: states.contains(WidgetState.selected) ? neonGreen : muted,
        )),
      ),
    );
  }
}
