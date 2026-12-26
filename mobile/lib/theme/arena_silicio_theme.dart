import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/color_engine.dart';

/// BRUSAN Arena & Silicio v1.2 canonical color palette (dark-only).
class ArenaColors {
  ArenaColors._();

  /// Primary graphite background (Negro Grafito).
  static const Color bg = Color(0xFF121110);

  /// Elevated card / sheet / rail surface.
  static const Color surface = Color(0xFF1E1B17);

  /// Secondary warm dark surface (Gris Arena Oscura).
  static const Color surfaceAlt = Color(0xFF24201B);

  /// Crisp 1px structural divider / border.
  static const Color hairline = Color(0xFF2E2A24);

  /// Subtle translucent border over fills.
  static final Color hairlineAlpha = Colors.white.withValues(alpha: 0.12);

  /// Primary ink (Blanco Humo).
  static const Color text = Color(0xFFF4F1EA);

  /// Secondary body / metadata ink.
  static const Color textDim = Color(0xFFB8B2A6);

  /// Tertiary hint / disabled ink.
  static const Color textMuted = Color(0xFF8C867B);

  /// Primary accent (Dorado Silíceo — contrast ink is [bg]).
  static const Color gold = Color(0xFFD4A359);

  /// Pressed / active gold shade.
  static const Color goldPressed = Color(0xFFBD8D46);

  /// Secondary accent (Cobalto Industrial).
  static const Color cobalt = Color(0xFF2589BD);

  /// Soft matte rose error ink.
  static const Color error = Color(0xFFE8A0A0);

  /// Subtle sage pass state ink.
  static const Color success = Color(0xFF7BB888);

  /// Parses a `#RRGGBB` / `#RGB` string into a Flutter [Color].
  static Color fromHex(String? hex, [Color fallback = gold]) {
    final rgb = ColorEngine.parseHexColor(hex);
    if (rgb == null) return fallback;
    return Color.fromARGB(255, rgb[0], rgb[1], rgb[2]);
  }

  /// Returns high-contrast Arena & Silicio ink (`#121110` or `#F4F1EA`) for [hex].
  static Color inkFor(String? hex) {
    return fromHex(ColorEngine.contrastInk(hex), text);
  }
}

/// Shared Arena & Silicio structural tokens (typography, radii, system chrome).
class ArenaTokens {
  ArenaTokens._();

  static const String fontHeading = 'Outfit';
  static const String fontBody = 'PlusJakartaSans';

  /// Strict 0px edge radius for cards, swatches, dialogs, sheets, inputs, bars.
  static const BorderRadius sharpRadius = BorderRadius.zero;

  /// Strict 9999px pill radius exclusively for action pills, chips, circles.
  static const BorderRadius pillRadius = BorderRadius.all(Radius.circular(9999));

  static const RoundedRectangleBorder sharpShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.zero,
  );

  static const StadiumBorder pillShape = StadiumBorder();

  /// Edge-to-edge dark system chrome with light status & navigation icons.
  static const SystemUiOverlayStyle overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarIconBrightness: Brightness.light,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );
}

/// Builds the official BRUSAN Arena & Silicio v1.2 dark [ThemeData].
class ArenaSilicioTheme {
  ArenaSilicioTheme._();

  static TextTheme _buildTextTheme() {
    return const TextTheme(
      displayLarge: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w900,
        fontSize: 36,
        height: 1.05,
        letterSpacing: -0.8,
        color: ArenaColors.text,
      ),
      displayMedium: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w900,
        fontSize: 28,
        height: 1.1,
        letterSpacing: -0.5,
        color: ArenaColors.text,
      ),
      headlineLarge: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w800,
        fontSize: 24,
        height: 1.15,
        letterSpacing: -0.3,
        color: ArenaColors.text,
      ),
      headlineMedium: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w800,
        fontSize: 20,
        height: 1.2,
        letterSpacing: -0.2,
        color: ArenaColors.text,
      ),
      titleLarge: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w700,
        fontSize: 18,
        height: 1.25,
        color: ArenaColors.text,
      ),
      titleMedium: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w700,
        fontSize: 15,
        height: 1.3,
        color: ArenaColors.text,
      ),
      titleSmall: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w700,
        fontSize: 13,
        height: 1.3,
        letterSpacing: 0.2,
        color: ArenaColors.text,
      ),
      bodyLarge: TextStyle(
        fontFamily: ArenaTokens.fontBody,
        fontWeight: FontWeight.w400,
        fontSize: 15,
        height: 1.45,
        color: ArenaColors.text,
      ),
      bodyMedium: TextStyle(
        fontFamily: ArenaTokens.fontBody,
        fontWeight: FontWeight.w400,
        fontSize: 13,
        height: 1.45,
        color: ArenaColors.text,
      ),
      bodySmall: TextStyle(
        fontFamily: ArenaTokens.fontBody,
        fontWeight: FontWeight.w500,
        fontSize: 11.5,
        height: 1.35,
        color: ArenaColors.textDim,
      ),
      labelLarge: TextStyle(
        fontFamily: ArenaTokens.fontHeading,
        fontWeight: FontWeight.w700,
        fontSize: 13,
        letterSpacing: 0.6,
        color: ArenaColors.text,
      ),
      labelMedium: TextStyle(
        fontFamily: ArenaTokens.fontBody,
        fontWeight: FontWeight.w600,
        fontSize: 11.5,
        letterSpacing: 0.5,
        color: ArenaColors.textDim,
      ),
      labelSmall: TextStyle(
        fontFamily: ArenaTokens.fontBody,
        fontWeight: FontWeight.w600,
        fontSize: 10,
        letterSpacing: 1.2,
        color: ArenaColors.textDim,
      ),
    );
  }

  static ThemeData dark() {
    final textTheme = _buildTextTheme();
    const colorScheme = ColorScheme.dark(
      primary: ArenaColors.gold,
      onPrimary: ArenaColors.bg,
      primaryContainer: ArenaColors.surfaceAlt,
      onPrimaryContainer: ArenaColors.gold,
      secondary: ArenaColors.cobalt,
      onSecondary: ArenaColors.text,
      secondaryContainer: Color(0xFF152A36),
      onSecondaryContainer: ArenaColors.text,
      error: ArenaColors.error,
      onError: ArenaColors.bg,
      surface: ArenaColors.surface,
      onSurface: ArenaColors.text,
      onSurfaceVariant: ArenaColors.textDim,
      surfaceContainerLowest: ArenaColors.bg,
      surfaceContainerLow: ArenaColors.surface,
      surfaceContainer: ArenaColors.surfaceAlt,
      surfaceContainerHigh: Color(0xFF2B2620),
      surfaceContainerHighest: Color(0xFF342E27),
      outline: ArenaColors.hairline,
      outlineVariant: Color(0xFF26221D),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ArenaColors.bg,
      canvasColor: ArenaColors.surface,
      fontFamily: ArenaTokens.fontBody,
      textTheme: textTheme,
      dividerColor: ArenaColors.hairline,
      splashColor: ArenaColors.gold.withValues(alpha: 0.14),
      highlightColor: ArenaColors.gold.withValues(alpha: 0.08),
      appBarTheme: const AppBarTheme(
        backgroundColor: ArenaColors.bg,
        foregroundColor: ArenaColors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: ArenaTokens.overlayStyle,
        shape: Border(bottom: BorderSide(color: ArenaColors.hairline, width: 1)),
      ),
      cardTheme: const CardThemeData(
        color: ArenaColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: ArenaColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
        titleTextStyle: TextStyle(
          fontFamily: ArenaTokens.fontHeading,
          fontWeight: FontWeight.w800,
          fontSize: 19,
          color: ArenaColors.text,
        ),
        contentTextStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          fontSize: 13.5,
          color: ArenaColors.textDim,
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: ArenaColors.surface,
        modalBackgroundColor: ArenaColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        modalElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
        clipBehavior: Clip.hardEdge,
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: ArenaColors.surfaceAlt,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
        textStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: ArenaColors.text,
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: ArenaColors.surfaceAlt,
        contentTextStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          fontWeight: FontWeight.w600,
          fontSize: 13,
          color: ArenaColors.text,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: ArenaColors.gold, width: 1),
        ),
        behavior: SnackBarBehavior.floating,
        elevation: 0,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: ArenaColors.bg,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        labelStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          color: ArenaColors.textDim,
          fontSize: 13,
        ),
        hintStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          color: ArenaColors.textMuted,
          fontSize: 13,
        ),
        errorStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          color: ArenaColors.error,
          fontSize: 11.5,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ArenaColors.hairline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ArenaColors.gold, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ArenaColors.error, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: ArenaColors.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ArenaColors.gold,
          foregroundColor: ArenaColors.bg,
          shape: ArenaTokens.pillShape,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: ArenaTokens.fontHeading,
            fontWeight: FontWeight.w800,
            fontSize: 13,
            letterSpacing: 0.5,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          minimumSize: const Size(0, 42),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ArenaColors.text,
          side: const BorderSide(color: ArenaColors.hairline, width: 1),
          shape: ArenaTokens.pillShape,
          textStyle: const TextStyle(
            fontFamily: ArenaTokens.fontHeading,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            letterSpacing: 0.3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          minimumSize: const Size(0, 42),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ArenaColors.gold,
          shape: ArenaTokens.pillShape,
          textStyle: const TextStyle(
            fontFamily: ArenaTokens.fontHeading,
            fontWeight: FontWeight.w700,
            fontSize: 13,
            letterSpacing: 0.3,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: ArenaColors.text,
          shape: const CircleBorder(),
          minimumSize: const Size(40, 40),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 4,
        activeTrackColor: ArenaColors.gold,
        inactiveTrackColor: ArenaColors.hairline,
        thumbColor: ArenaColors.text,
        overlayColor: ArenaColors.gold.withValues(alpha: 0.18),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
        trackShape: const RectangularSliderTrackShape(),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return ArenaColors.bg;
          return ArenaColors.textDim;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return ArenaColors.gold;
          return ArenaColors.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return ArenaColors.gold;
          return ArenaColors.hairline;
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: ArenaColors.hairline,
        thickness: 1,
        space: 1,
      ),
      navigationRailTheme: const NavigationRailThemeData(
        backgroundColor: ArenaColors.surface,
        elevation: 0,
        indicatorColor: Color(0x26D4A359),
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        selectedIconTheme: IconThemeData(color: ArenaColors.gold, size: 22),
        unselectedIconTheme: IconThemeData(color: ArenaColors.textDim, size: 22),
        selectedLabelTextStyle: TextStyle(
          fontFamily: ArenaTokens.fontHeading,
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0.4,
          color: ArenaColors.gold,
        ),
        unselectedLabelTextStyle: TextStyle(
          fontFamily: ArenaTokens.fontBody,
          fontWeight: FontWeight.w500,
          fontSize: 10.5,
          color: ArenaColors.textDim,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: ArenaColors.gold,
        selectionColor: ArenaColors.gold.withValues(alpha: 0.30),
        selectionHandleColor: ArenaColors.gold,
      ),
    );
  }
}
