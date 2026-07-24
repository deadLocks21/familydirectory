// Ma Tribu — Tokens de couleur « familial chaleureux » (sauge · terracotta · crème).
//
// FICHIER DE RÉFÉRENCE D'IDENTITÉ. À déplacer dans `lib/ui/theme/` au moment du
// scaffolding de l'app (même pattern que kidflix/motorz : palette brute +
// ThemeExtension `AppColors` + accès via `context.appColors`). Mode clair ET sombre.
//
// Typo : display/titres = Fraunces (serif douce, chaleureuse) ;
//        corps/interface = Inter (sans humaniste, lisible). Via google_fonts.
//
// Pastilles de lien (cf. BRIEF §11) : parent → terracotta, fratrie → sauge,
// famille étendue → beige. Défunt → taupe chaud (jamais un gris froid).

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palette brute (tokens de bas niveau). Ne pas utiliser directement dans l'UI :
/// toujours passer par [AppColors] / `context.appColors`.
abstract final class TribuPalette {
  // Neutres chauds — clair
  static const cream = Color(0xFFF4EFE8); // fond (clair)
  static const linen = Color(0xFFFCFAF6); // surface alt / élevée (clair)
  static const white = Color(0xFFFFFFFF); // surface (clair)
  static const sand = Color(0xFFEBE4D7); // outline (clair)
  static const ink = Color(0xFF2B2B28); // texte principal (clair)
  static const stone = Color(0xFF8C897F); // texte atténué (clair)

  // Neutres chauds — sombre (déclinés de la palette claire, pas de gris froid)
  static const espresso900 = Color(0xFF1E1B17); // fond (sombre)
  static const espresso800 = Color(0xFF272320); // surface (sombre)
  static const espresso700 = Color(0xFF322D28); // surface élevée (sombre)
  static const espresso600 = Color(0xFF3F392F); // outline (sombre)
  static const inkInverse = Color(0xFFF1EBE0); // texte principal (sombre)
  static const stoneInverse = Color(0xFFA39C8E); // texte atténué (sombre)

  // Sauge — couleur primaire (avatars, actions, fratrie)
  static const sage = Color(0xFF5B8267); // primary (clair)
  static const sageDeep = Color(0xFF3E5E49); // pressé / texte sur container (clair)
  static const sageBright = Color(0xFF84AD8F); // primary (sombre)
  static const sageSoft = Color(0xFFE3EBE2); // container (clair)
  static const sageSoftDark = Color(0xFF2E3A30); // container (sombre)
  static const sageOnDark = Color(0xFFA9CDB1); // texte sur container (sombre)
  static const onSageDark = Color(0xFF102016); // texte sur sauge vif (sombre)

  // Terracotta — accent secondaire (pastille « parent »)
  static const terracotta = Color(0xFFCD8A52); // accent (clair)
  static const terracottaBright = Color(0xFFDDA168); // accent (sombre)
  static const terracottaSoft = Color(0xFFF3E4D3); // container (clair)
  static const terracottaDeep = Color(0xFF8A5A2E); // texte sur container (clair)
  static const onTerracottaDark = Color(0xFF2A1A0C); // texte sur terracotta (sombre)

  // Beige — pastille « famille étendue »
  static const beige = Color(0xFFE8DECB); // fond pastille (clair)
  static const beigeInk = Color(0xFF6E6147); // texte pastille (clair)
  static const beigeDark = Color(0xFF3A3326); // fond pastille (sombre)
  static const beigeOnDark = Color(0xFFCDBF9F); // texte pastille (sombre)

  // Mémoire — taupe chaud (défunts). Volontairement PAS un gris froid : on veut
  // une photo qui a passé, pas un élément désactivé.
  static const taupe = Color(0xFF8E8375); // marque discrète (clair)
  static const taupeSoft = Color(0xFFECE7DF); // fond doux (clair)
  static const taupeInk = Color(0xFF6E6559); // texte sur fond doux (clair)
  static const taupeBright = Color(0xFFA79B8B); // marque discrète (sombre)
  static const taupeSoftDark = Color(0xFF332E28); // fond doux (sombre)
  static const taupeOnDark = Color(0xFFBFB3A2); // texte sur fond doux (sombre)
}

/// Tokens sémantiques exposés à l'UI via `context.appColors`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.outline,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.onAccentSoft,
    required this.terracotta,
    required this.onTerracotta,
    required this.extendedBg,
    required this.onExtended,
    required this.deceased,
    required this.deceasedSoft,
    required this.onDeceasedSoft,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color outline;
  final Color textPrimary;
  final Color textMuted;
  final Color accent; // sauge — action principale + pastille « fratrie »
  final Color onAccent;
  final Color accentSoft; // fond doux sauge (containers)
  final Color onAccentSoft;
  final Color terracotta; // accent secondaire — pastille « parent »
  final Color onTerracotta;
  final Color extendedBg; // pastille « famille étendue » (beige)
  final Color onExtended;
  final Color deceased; // marque discrète des défunts (dates, mention)
  final Color deceasedSoft; // fond doux (avatar, chip « en mémoire »)
  final Color onDeceasedSoft; // texte/initiales sur ce fond doux

  static const AppColors light = AppColors(
    background: TribuPalette.cream,
    surface: TribuPalette.white,
    surfaceAlt: TribuPalette.linen,
    outline: TribuPalette.sand,
    textPrimary: TribuPalette.ink,
    textMuted: TribuPalette.stone,
    accent: TribuPalette.sage,
    onAccent: TribuPalette.white,
    accentSoft: TribuPalette.sageSoft,
    onAccentSoft: TribuPalette.sageDeep,
    terracotta: TribuPalette.terracotta,
    onTerracotta: TribuPalette.white,
    extendedBg: TribuPalette.beige,
    onExtended: TribuPalette.beigeInk,
    deceased: TribuPalette.taupe,
    deceasedSoft: TribuPalette.taupeSoft,
    onDeceasedSoft: TribuPalette.taupeInk,
  );

  static const AppColors dark = AppColors(
    background: TribuPalette.espresso900,
    surface: TribuPalette.espresso800,
    surfaceAlt: TribuPalette.espresso700,
    outline: TribuPalette.espresso600,
    textPrimary: TribuPalette.inkInverse,
    textMuted: TribuPalette.stoneInverse,
    accent: TribuPalette.sageBright,
    onAccent: TribuPalette.onSageDark,
    accentSoft: TribuPalette.sageSoftDark,
    onAccentSoft: TribuPalette.sageOnDark,
    terracotta: TribuPalette.terracottaBright,
    onTerracotta: TribuPalette.onTerracottaDark,
    extendedBg: TribuPalette.beigeDark,
    onExtended: TribuPalette.beigeOnDark,
    deceased: TribuPalette.taupeBright,
    deceasedSoft: TribuPalette.taupeSoftDark,
    onDeceasedSoft: TribuPalette.taupeOnDark,
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? outline,
    Color? textPrimary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? onAccentSoft,
    Color? terracotta,
    Color? onTerracotta,
    Color? extendedBg,
    Color? onExtended,
    Color? deceased,
    Color? deceasedSoft,
    Color? onDeceasedSoft,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      outline: outline ?? this.outline,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccentSoft: onAccentSoft ?? this.onAccentSoft,
      terracotta: terracotta ?? this.terracotta,
      onTerracotta: onTerracotta ?? this.onTerracotta,
      extendedBg: extendedBg ?? this.extendedBg,
      onExtended: onExtended ?? this.onExtended,
      deceased: deceased ?? this.deceased,
      deceasedSoft: deceasedSoft ?? this.deceasedSoft,
      onDeceasedSoft: onDeceasedSoft ?? this.onDeceasedSoft,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccentSoft: Color.lerp(onAccentSoft, other.onAccentSoft, t)!,
      terracotta: Color.lerp(terracotta, other.terracotta, t)!,
      onTerracotta: Color.lerp(onTerracotta, other.onTerracotta, t)!,
      extendedBg: Color.lerp(extendedBg, other.extendedBg, t)!,
      onExtended: Color.lerp(onExtended, other.onExtended, t)!,
      deceased: Color.lerp(deceased, other.deceased, t)!,
      deceasedSoft: Color.lerp(deceasedSoft, other.deceasedSoft, t)!,
      onDeceasedSoft: Color.lerp(onDeceasedSoft, other.onDeceasedSoft, t)!,
    );
  }
}

/// Raccourci d'accès : `context.appColors.accent`.
extension AppColorsX on BuildContext {
  AppColors get appColors => Theme.of(this).extension<AppColors>()!;
}

/// Schémas Material 3 — sauge = `primary`, terracotta = `secondary`.
/// (fromSeed pour des tons M3 cohérents, puis overrides des couleurs clés.)
final ColorScheme tribuLightScheme = ColorScheme.fromSeed(
  seedColor: TribuPalette.sage,
  brightness: Brightness.light,
).copyWith(
  primary: TribuPalette.sage,
  onPrimary: TribuPalette.white,
  primaryContainer: TribuPalette.sageSoft,
  onPrimaryContainer: TribuPalette.sageDeep,
  secondary: TribuPalette.terracotta,
  onSecondary: TribuPalette.white,
  secondaryContainer: TribuPalette.terracottaSoft,
  onSecondaryContainer: TribuPalette.terracottaDeep,
  surface: TribuPalette.white,
  onSurface: TribuPalette.ink,
  outline: TribuPalette.sand,
);

final ColorScheme tribuDarkScheme = ColorScheme.fromSeed(
  seedColor: TribuPalette.sage,
  brightness: Brightness.dark,
).copyWith(
  primary: TribuPalette.sageBright,
  onPrimary: TribuPalette.onSageDark,
  primaryContainer: TribuPalette.sageSoftDark,
  onPrimaryContainer: TribuPalette.sageOnDark,
  secondary: TribuPalette.terracottaBright,
  onSecondary: TribuPalette.onTerracottaDark,
  secondaryContainer: TribuPalette.beigeDark,
  onSecondaryContainer: TribuPalette.beigeOnDark,
  surface: TribuPalette.espresso800,
  onSurface: TribuPalette.inkInverse,
  outline: TribuPalette.espresso600,
);

/// Assemble les thèmes (à la `AppThemeData` de kidflix/songbook).
/// `fontFamily` via google_fonts au scaffolding : Fraunces (titres) + Inter (corps).
abstract final class AppThemeData {
  static ThemeData buildLightTheme() => _build(tribuLightScheme, AppColors.light);
  static ThemeData buildDarkTheme() => _build(tribuDarkScheme, AppColors.dark);

  static ThemeData _build(ColorScheme scheme, AppColors colors) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    // Corps = Inter ; titres / display = Fraunces (serif chaleureuse).
    final body = GoogleFonts.interTextTheme(base.textTheme);
    final textTheme = body.copyWith(
      displayLarge: GoogleFonts.fraunces(textStyle: body.displayLarge),
      displayMedium: GoogleFonts.fraunces(textStyle: body.displayMedium),
      displaySmall: GoogleFonts.fraunces(textStyle: body.displaySmall),
      headlineLarge: GoogleFonts.fraunces(textStyle: body.headlineLarge),
      headlineMedium: GoogleFonts.fraunces(textStyle: body.headlineMedium),
      headlineSmall: GoogleFonts.fraunces(textStyle: body.headlineSmall),
      titleLarge: GoogleFonts.fraunces(textStyle: body.titleLarge),
    );
    return base.copyWith(
      scaffoldBackgroundColor: colors.background,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[colors],
    );
  }
}
