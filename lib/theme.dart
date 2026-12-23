import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const bg = Color(0xFF070A1F);
  static const surface = Color(0xFF0F1228);
  static const card = Color(0xFF151933);

  static const primary = Color(0xFFFFC24A);
  static const secondary = Color(0xFF6FE7FF);
  static const accent = Color(0xFFFF9A3D);
  static const gold = Color(0xFFFFC24A);

  static const ivory = Color(0xFFF5F3FA);
  static const textPrimary = ivory;
  static const textSecondary = Color(0xC7F5F3FA);
  static const muted = textSecondary;
  static const text = ivory;
  static const textDim = textSecondary;
  static const onAcc = Color(0xFF14101E);

  static const glass = Color(0x14FFFFFF);
  static const glassBorder = Color(0x24FFFFFF);
  static const border = Color(0x24FFFFFF);

  static const cyan = secondary;
  static const purple = Color(0xFF8B7CFF);
  static const pink = Color(0xFFFF3D9A);
}

class AppRadius {
  static const card = 28.0;
  static const cardSm = 24.0;
  static const pill = 22.0;
  static const nav = 38.0;
}

TextStyle sora({
  double size = 16,
  FontWeight weight = FontWeight.w600,
  Color? color,
  double spacing = 0,
  double? height,
}) =>
    GoogleFonts.sora(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
      letterSpacing: spacing,
      height: height,
    );

TextStyle inter({
  double size = 14,
  FontWeight weight = FontWeight.w400,
  Color? color,
  double spacing = 0,
  double? height,
}) =>
    GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color ?? AppColors.textPrimary,
      letterSpacing: spacing,
      height: height,
    );

TextStyle label({double size = 11, Color? color, double em = 0.42}) =>
    GoogleFonts.orbitron(
      fontSize: size,
      fontWeight: FontWeight.w600,
      color: color ?? AppColors.textSecondary,
      letterSpacing: size * em,
    );

TextStyle orbitron({
  double size = 16,
  Color? color,
  double spacing = 1.5,
  FontWeight weight = FontWeight.w600,
}) {
  if (size >= 14) {
    return sora(
        size: size,
        weight: FontWeight.w700,
        color: color,
        spacing: spacing * 0.4);
  }
  return GoogleFonts.orbitron(
    fontSize: size,
    fontWeight: weight,
    color: color ?? AppColors.textSecondary,
    letterSpacing: spacing,
  );
}

TextStyle serif({double size = 18, Color? color, bool italic = false}) =>
    sora(size: size, weight: FontWeight.w400, color: color);

ThemeData darkTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary);

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primary,
      onPrimary: AppColors.onAcc,
      secondary: Color(0xFFFF8A3D),
      surface: AppColors.surface,
      secondaryContainer: Color(0x33FFC24A),
      onSecondaryContainer: AppColors.textPrimary,
    ),
    textTheme: text,
    iconTheme: const IconThemeData(color: AppColors.textPrimary),
    dividerColor: const Color(0x22FFFFFF),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      titleTextStyle: sora(size: 16, weight: FontWeight.w700, spacing: 1.2),
    ),
    sliderTheme: base.sliderTheme.copyWith(
      activeTrackColor: AppColors.primary,
      inactiveTrackColor: const Color(0x33FFFFFF),
      thumbColor: Colors.white,
      overlayColor: const Color(0x22FFC24A),
      trackHeight: 3,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Color(0xFF0E1128),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.card,
      contentTextStyle: inter(size: 13.5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0x22FFFFFF)),
      ),
    ),
  );
}
