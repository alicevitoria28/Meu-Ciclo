import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Identidade visual.
/// Disfarce (app de ciclo): ameixa + rosa + lilás claro, leve e acolhedor.
/// Área secreta: grafite azulado + turquesa, para ela saber na hora onde está.
/// Sem fontes baixadas da internet: abre na hora, sem "piscar" nem atraso.
class AppColors {
  static const plum = Color(0xFF3D1F56);
  static const plumDeep = Color(0xFF2A1240);
  static const rose = Color(0xFFD6336C);
  static const roseSoft = Color(0xFFE8527E);
  static const blush = Color(0xFFFFE3EC);
  static const lilac = Color(0xFFF7F2FB);
  static const mint = Color(0xFF3FB59A);
  static const sun = Color(0xFFF2B84B);

  static const ink = Color(0xFF0F0D1A);
  static const inkSoft = Color(0xFF191629);
  static const inkCard = Color(0xFF232036);
  static const inkLine = Color(0xFF34304D);
  static const teal = Color(0xFF4FD1C5);
  static const alert = Color(0xFFFF5470);
}

ThemeData _base(ColorScheme scheme, Color scaffold, {required Color border}) {
  final dark = scheme.brightness == Brightness.dark;
  final raw = ThemeData(brightness: scheme.brightness).textTheme.apply(
        bodyColor: scheme.onSurface,
        displayColor: scheme.onSurface,
      );
  TextStyle h(double size, FontWeight w) =>
      TextStyle(fontSize: size, fontWeight: w, letterSpacing: -0.6, height: 1.12, color: scheme.onSurface);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scaffold,
    splashFactory: InkSparkle.splashFactory,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    textTheme: raw.copyWith(
      headlineLarge: h(34, FontWeight.w800),
      headlineMedium: h(27, FontWeight.w800),
      titleLarge: h(21, FontWeight.w800),
      titleMedium: raw.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: raw.bodyLarge?.copyWith(height: 1.5, fontSize: 16),
      bodyMedium: raw.bodyMedium?.copyWith(height: 1.5, color: scheme.onSurface.withValues(alpha: dark ? .78 : .72)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: scheme.onSurface,
      titleTextStyle: h(22, FontWeight.w800),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        side: BorderSide(color: border, width: 1.5),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide(color: border),
      labelStyle: TextStyle(fontWeight: FontWeight.w600, color: scheme.onSurface),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? AppColors.inkSoft : const Color(0xFFF1EAF7),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.primary, width: 1.6),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? AppColors.inkLine : AppColors.plum,
      contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dividerTheme: DividerThemeData(color: border, space: 1),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4)),
  );
}

final ThemeData disguiseTheme = _base(
  ColorScheme.fromSeed(seedColor: AppColors.rose, brightness: Brightness.light).copyWith(
    primary: AppColors.rose,
    onPrimary: Colors.white,
    onSurface: AppColors.plum,
    surface: Colors.white,
    secondary: AppColors.mint,
    surfaceContainerHighest: const Color(0xFFF1EAF7),
  ),
  AppColors.lilac,
  border: AppColors.plum.withValues(alpha: .07),
);

final ThemeData secretTheme = _base(
  ColorScheme.fromSeed(seedColor: AppColors.teal, brightness: Brightness.dark).copyWith(
    primary: AppColors.teal,
    onPrimary: AppColors.ink,
    onSurface: const Color(0xFFF2F0FA),
    surface: AppColors.inkCard,
    surfaceContainerHighest: AppColors.inkSoft,
    error: AppColors.alert,
  ),
  AppColors.ink,
  border: AppColors.inkLine,
);

/// Centraliza o conteúdo e limita a largura: boa aparência em celular e tablet.
class Responsive extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  const Responsive({super.key, required this.child, this.maxWidth = 640});
  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxWidth), child: child),
      );
}
