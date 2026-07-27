import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light => _build(
    brightness: Brightness.light,
    bgBase:         AppColorsLight.bgBase,
    bgSurface:      AppColorsLight.bgSurface,
    bgElevated:     AppColorsLight.bgElevated,
    border:         AppColorsLight.border,
    borderSoft:     AppColorsLight.borderSoft,
    textPrimary:    AppColorsLight.textPrimary,
    textSec:        AppColorsLight.textSec,
    textMuted:      AppColorsLight.textMuted,
    accent:         AppColorsLight.accent,
    btnPrimary:     AppColorsLight.btnPrimary,
    btnPrimaryText: AppColorsLight.btnPrimaryText,
    inputBg:        AppColorsLight.inputBg,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
  );

  static ThemeData get dark => _build(
    brightness: Brightness.dark,
    bgBase:         AppColorsDark.bgBase,
    bgSurface:      AppColorsDark.bgSurface,
    bgElevated:     AppColorsDark.bgElevated,
    border:         AppColorsDark.border,
    borderSoft:     AppColorsDark.borderSoft,
    textPrimary:    AppColorsDark.textPrimary,
    textSec:        AppColorsDark.textSec,
    textMuted:      AppColorsDark.textMuted,
    accent:         AppColorsDark.accent,
    btnPrimary:     AppColorsDark.btnPrimary,
    btnPrimaryText: AppColorsDark.btnPrimaryText,
    inputBg:        AppColorsDark.inputBg,
    systemOverlayStyle: SystemUiOverlayStyle.light,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color bgBase,
    required Color bgSurface,
    required Color bgElevated,
    required Color border,
    required Color borderSoft,
    required Color textPrimary,
    required Color textSec,
    required Color textMuted,
    required Color accent,
    required Color btnPrimary,
    required Color btnPrimaryText,
    required Color inputBg,
    required SystemUiOverlayStyle systemOverlayStyle,
  }) {
    final textTheme = _buildTextTheme(textPrimary, textSec, textMuted);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bgBase,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary:          accent,
        onPrimary:        btnPrimaryText,
        secondary:        accent,
        onSecondary:      btnPrimaryText,
        error:            const Color(0xFFDC2626),
        onError:          Colors.white,
        surface:          bgSurface,
        onSurface:        textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: bgSurface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: systemOverlayStyle.copyWith(
          statusBarColor: Colors.transparent,
        ),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          color: textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderSoft),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bgElevated,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderSoft),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: borderSoft),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFDC2626)),
        ),
        hintStyle: GoogleFonts.plusJakartaSans(color: textMuted, fontSize: 13),
        labelStyle: GoogleFonts.plusJakartaSans(color: textSec, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 1,
        space: 0,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return const Color(0xFFA8D170);
          return Colors.transparent;
        }),
        checkColor: WidgetStateProperty.all(const Color(0xFF1E1A15)),
        side: BorderSide(color: textMuted),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent;
          return textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return accent.withValues(alpha: 0.3);
          return borderSoft;
        }),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      splashColor: accent.withValues(alpha: 0.08),
      highlightColor: accent.withValues(alpha: 0.05),
      extensions: [
        JapandiColors(
          bgBase:         bgBase,
          bgSurface:      bgSurface,
          bgElevated:     bgElevated,
          bgHover:        brightness == Brightness.light ? AppColorsLight.bgHover : AppColorsDark.bgHover,
          border:         border,
          borderSoft:     borderSoft,
          textPrimary:    textPrimary,
          textSec:        textSec,
          textMuted:      textMuted,
          textFaint:      brightness == Brightness.light ? AppColorsLight.textFaint : AppColorsDark.textFaint,
          accent:         accent,
          accentDeep:     brightness == Brightness.light ? AppColorsLight.accentDeep : AppColorsDark.accentDeep,
          btnPrimary:     btnPrimary,
          btnPrimaryText: btnPrimaryText,
          inputBg:        inputBg,
        ),
      ],
    );
  }

  static TextTheme _buildTextTheme(Color primary, Color secondary, Color muted) {
    return TextTheme(
      // Display — DM Serif Display
      displayLarge: GoogleFonts.dmSerifDisplay(
        color: primary, fontSize: 36, fontWeight: FontWeight.w400,
      ),
      displayMedium: GoogleFonts.dmSerifDisplay(
        color: primary, fontSize: 28, fontWeight: FontWeight.w400,
      ),
      displaySmall: GoogleFonts.dmSerifDisplay(
        color: primary, fontSize: 22, fontWeight: FontWeight.w400,
      ),
      // Headlines — Plus Jakarta Sans
      headlineLarge: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -0.5,
      ),
      headlineMedium: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 17, fontWeight: FontWeight.w700, letterSpacing: -0.3,
      ),
      headlineSmall: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.2,
      ),
      // Titles
      titleLarge: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 14, fontWeight: FontWeight.w600,
      ),
      titleMedium: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 13, fontWeight: FontWeight.w600,
      ),
      titleSmall: GoogleFonts.plusJakartaSans(
        color: secondary, fontSize: 12, fontWeight: FontWeight.w600,
      ),
      // Body
      bodyLarge: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 14, fontWeight: FontWeight.w400,
      ),
      bodyMedium: GoogleFonts.plusJakartaSans(
        color: primary, fontSize: 13, fontWeight: FontWeight.w400,
      ),
      bodySmall: GoogleFonts.plusJakartaSans(
        color: secondary, fontSize: 12, fontWeight: FontWeight.w400,
      ),
      // Labels — DM Mono
      labelLarge: GoogleFonts.dmMono(
        color: muted, fontSize: 12, letterSpacing: 0.5,
      ),
      labelMedium: GoogleFonts.dmMono(
        color: muted, fontSize: 11, letterSpacing: 0.5,
      ),
      labelSmall: GoogleFonts.dmMono(
        color: muted, fontSize: 10, letterSpacing: 1.0,
      ),
    );
  }
}

// Extension de tema para acceder a colores Japandi desde el contexto
class JapandiColors extends ThemeExtension<JapandiColors> {
  const JapandiColors({
    required this.bgBase,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgHover,
    required this.border,
    required this.borderSoft,
    required this.textPrimary,
    required this.textSec,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentDeep,
    required this.btnPrimary,
    required this.btnPrimaryText,
    required this.inputBg,
  });

  final Color bgBase;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgHover;
  final Color border;
  final Color borderSoft;
  final Color textPrimary;
  final Color textSec;
  final Color textMuted;
  final Color textFaint;
  final Color accent;
  final Color accentDeep;
  final Color btnPrimary;
  final Color btnPrimaryText;
  final Color inputBg;

  @override
  JapandiColors copyWith({
    Color? bgBase, Color? bgSurface, Color? bgElevated, Color? bgHover,
    Color? border, Color? borderSoft, Color? textPrimary, Color? textSec,
    Color? textMuted, Color? textFaint, Color? accent, Color? accentDeep,
    Color? btnPrimary, Color? btnPrimaryText, Color? inputBg,
  }) => JapandiColors(
    bgBase:         bgBase         ?? this.bgBase,
    bgSurface:      bgSurface      ?? this.bgSurface,
    bgElevated:     bgElevated     ?? this.bgElevated,
    bgHover:        bgHover        ?? this.bgHover,
    border:         border         ?? this.border,
    borderSoft:     borderSoft     ?? this.borderSoft,
    textPrimary:    textPrimary    ?? this.textPrimary,
    textSec:        textSec        ?? this.textSec,
    textMuted:      textMuted      ?? this.textMuted,
    textFaint:      textFaint      ?? this.textFaint,
    accent:         accent         ?? this.accent,
    accentDeep:     accentDeep     ?? this.accentDeep,
    btnPrimary:     btnPrimary     ?? this.btnPrimary,
    btnPrimaryText: btnPrimaryText ?? this.btnPrimaryText,
    inputBg:        inputBg        ?? this.inputBg,
  );

  @override
  JapandiColors lerp(JapandiColors? other, double t) {
    if (other == null) return this;
    return JapandiColors(
      bgBase:         Color.lerp(bgBase,         other.bgBase,         t)!,
      bgSurface:      Color.lerp(bgSurface,      other.bgSurface,      t)!,
      bgElevated:     Color.lerp(bgElevated,     other.bgElevated,     t)!,
      bgHover:        Color.lerp(bgHover,        other.bgHover,        t)!,
      border:         Color.lerp(border,         other.border,         t)!,
      borderSoft:     Color.lerp(borderSoft,     other.borderSoft,     t)!,
      textPrimary:    Color.lerp(textPrimary,    other.textPrimary,    t)!,
      textSec:        Color.lerp(textSec,        other.textSec,        t)!,
      textMuted:      Color.lerp(textMuted,      other.textMuted,      t)!,
      textFaint:      Color.lerp(textFaint,      other.textFaint,      t)!,
      accent:         Color.lerp(accent,         other.accent,         t)!,
      accentDeep:     Color.lerp(accentDeep,     other.accentDeep,     t)!,
      btnPrimary:     Color.lerp(btnPrimary,     other.btnPrimary,     t)!,
      btnPrimaryText: Color.lerp(btnPrimaryText, other.btnPrimaryText, t)!,
      inputBg:        Color.lerp(inputBg,        other.inputBg,        t)!,
    );
  }
}

// Helper extension para acceder a JapandiColors desde BuildContext
extension JapandiTheme on BuildContext {
  JapandiColors get jc => Theme.of(this).extension<JapandiColors>()!;
}
