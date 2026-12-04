import 'package:flutter/material.dart';

/// Peteca's design system: one blue-black hue, from the shuttlecock icon's
/// ink (#000C12) to its mist (#DFF4FF), Material 3, light + dark, Inter for
/// UI text and JetBrains Mono for codes. Red is the only other colour, kept
/// for errors and "burn".
///
/// Components read colours from [Theme.of] / [BurnerColors.of], never from
/// raw hex values, so both modes stay consistent.
class BurnerTheme {
  const BurnerTheme._();

  /// Brand colours, taken from the icon (assets/branding/icon-dark.png and
  /// icon-light.png). Keep in sync with tool/generate_icons.py,
  /// android/app/src/main/res/values/colors.xml, web/index.html,
  /// web/share.html, web/manifest.json, linux/runner/my_application.cc and
  /// the Kotlin notifications' setColor.
  static const brandInk = Color(0xFF000C12); // dark background, light text
  static const brandMist = Color(0xFFDFF4FF); // light background, dark text
  static const brandBlue = Color(0xFF0A5A80); // the hue at mid strength

  static const seed = brandBlue;
  static const splashBackground = brandInk;

  static const fontFamily = 'Inter';
  static const monoFamily = 'JetBrainsMono';

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final tokens = dark ? BurnerColors.dark : BurnerColors.light;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: tokens.onAccent,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accentStrong,
      secondary: tokens.secondary,
      onSecondary: tokens.onSecondary,
      secondaryContainer: tokens.surfaceRaised,
      onSecondaryContainer: tokens.text,
      tertiary: tokens.success,
      onTertiary: tokens.onAccent,
      error: tokens.danger,
      onError: dark ? BurnerTheme.brandInk : Colors.white,
      errorContainer: tokens.dangerSoft,
      onErrorContainer: tokens.danger,
      surface: tokens.background,
      onSurface: tokens.text,
      onSurfaceVariant: tokens.textMuted,
      surfaceContainerLowest: tokens.background,
      surfaceContainerLow: tokens.surface,
      surfaceContainer: tokens.surface,
      surfaceContainerHigh: tokens.surfaceRaised,
      surfaceContainerHighest: tokens.surfaceRaised,
      outline: tokens.borderStrong,
      outlineVariant: tokens.border,
      inverseSurface: tokens.text,
      onInverseSurface: tokens.background,
      inversePrimary: tokens.accentStrong,
      shadow: Colors.black,
      scrim: BurnerTheme.brandInk,
    );

    final base = ThemeData(
      colorScheme: scheme,
      brightness: brightness,
      useMaterial3: true,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: tokens.background,
      visualDensity: VisualDensity.standard,
      extensions: [tokens],
    );
    // Compact type scale: deliberately the smallest that stays legible.
    final text = base.textTheme.copyWith(
      displaySmall: base.textTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 30,
        letterSpacing: -1.2,
      ),
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 27,
        letterSpacing: -0.4,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 18,
        letterSpacing: -0.3,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        fontSize: 25,
        letterSpacing: -0.2,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
      titleSmall: base.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w500,
        fontSize: 14,
      ),
      bodyLarge: base.textTheme.bodyLarge?.copyWith(height: 1.45, fontSize: 13),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(
        height: 1.4,
        fontSize: 12,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(height: 1.35, fontSize: 11),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      labelMedium: base.textTheme.labelMedium?.copyWith(fontSize: 10.5),
      labelSmall: base.textTheme.labelSmall?.copyWith(fontSize: 10),
    );

    final radius = BorderRadius.circular(Radii.md);
    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge?.copyWith(color: tokens.text),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.lg),
          side: BorderSide(color: tokens.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceSunken,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: tokens.danger, width: 2),
        ),
        labelStyle: TextStyle(color: tokens.textMuted),
        hintStyle: TextStyle(color: tokens.textFaint),
        prefixIconColor: tokens.textMuted,
        suffixIconColor: tokens.textMuted,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: radius),
          side: BorderSide(color: tokens.borderStrong),
          foregroundColor: tokens.text,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: text.labelLarge,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
          side: WidgetStatePropertyAll(BorderSide(color: tokens.border)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: radius),
          ),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? tokens.accentSoft
                : tokens.surfaceSunken,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? tokens.accentStrong
                : tokens.textMuted,
          ),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.onAccent
              : tokens.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.accent
              : tokens.surfaceRaised,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : tokens.borderStrong,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.accentSoft,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? tokens.text
                : tokens.textMuted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? tokens.accentStrong
                : tokens.textMuted,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accentSoft,
        selectedIconTheme: IconThemeData(color: tokens.accentStrong),
        unselectedIconTheme: IconThemeData(color: tokens.textMuted),
        selectedLabelTextStyle: text.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: tokens.text,
        ),
        unselectedLabelTextStyle: text.labelMedium?.copyWith(
          color: tokens.textMuted,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: tokens.textMuted,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: tokens.borderStrong,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.surfaceRaised,
        contentTextStyle: text.bodyMedium?.copyWith(color: tokens.text),
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: tokens.borderStrong),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: tokens.accent,
        linearTrackColor: tokens.surfaceRaised,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: tokens.text,
          borderRadius: BorderRadius.circular(Radii.sm),
        ),
        textStyle: text.bodySmall?.copyWith(color: tokens.background),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: SlideFadePageTransitionsBuilder(),
          TargetPlatform.linux: SlideFadePageTransitionsBuilder(),
          TargetPlatform.windows: SlideFadePageTransitionsBuilder(),
          TargetPlatform.macOS: SlideFadePageTransitionsBuilder(),
          TargetPlatform.iOS: SlideFadePageTransitionsBuilder(),
          TargetPlatform.fuchsia: SlideFadePageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Monospace style for drop codes.
  static TextStyle codeStyle(BuildContext context, {double size = 40}) =>
      TextStyle(
        fontFamily: monoFamily,
        fontFamilyFallback: const [
          'Ubuntu Mono',
          'DejaVu Sans Mono',
          'monospace',
        ],
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: size * 0.08,
        color: BurnerColors.of(context).accentStrong,
      );
}

/// Shows [child] in the dark theme whatever the system mode: for screens
/// drawn on the ink backdrop ([BurnerColors.nightGradient]).
class AlwaysDark extends StatelessWidget {
  const AlwaysDark({super.key, required this.child});

  final Widget child;

  static final _theme = BurnerTheme.dark();

  @override
  Widget build(BuildContext context) => Theme(data: _theme, child: child);
}

/// New pages slide in from the side while fading in; the page underneath
/// drifts the other way. Plain fade under reduced motion.
class SlideFadePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlideFadePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final enter = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (Motion.reduced(context))
      return FadeTransition(opacity: enter, child: child);
    final under = CurvedAnimation(
      parent: secondaryAnimation,
      curve: Curves.easeOutCubic,
    );
    return SlideTransition(
      position: Tween(
        begin: Offset.zero,
        end: const Offset(-0.06, 0),
      ).animate(under),
      child: FadeTransition(
        opacity: enter,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.12, 0),
            end: Offset.zero,
          ).animate(enter),
          child: child,
        ),
      ),
    );
  }
}

/// Semantic colour tokens beyond [ColorScheme] (surface tiers, gradients,
/// status colours). Read with `BurnerColors.of(context)`.
///
/// The palette is monochrome: in dark mode the accent is the light mist on
/// ink, in light mode it is the ink on mist, so gradients and the text on
/// them ([onAccent], [onSecondary]) belong to each mode.
@immutable
class BurnerColors extends ThemeExtension<BurnerColors> {
  const BurnerColors({
    required this.background,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.border,
    required this.borderStrong,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.accent,
    required this.accentStrong,
    required this.accentSoft,
    required this.onAccent,
    required this.accentGradient,
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
    required this.secondary,
    required this.secondarySoft,
    required this.onSecondary,
    required this.secondaryGradient,
  });

  final Color background;
  final Color surface;
  final Color surfaceRaised;
  final Color surfaceSunken;
  final Color border;
  final Color borderStrong;
  final Color text;
  final Color textMuted;
  final Color textFaint;
  final Color accent;
  final Color accentStrong;
  final Color accentSoft;

  /// Text and icons on [accent] and [accentGradient].
  final Color onAccent;

  /// Primary actions, the avatar and the drop zone: the accent with a soft
  /// sheen.
  final LinearGradient accentGradient;
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;

  /// Nearby and secondary highlights: the same hue at mid strength.
  final Color secondary;
  final Color secondarySoft;

  /// Text and icons on [secondary] and [secondaryGradient].
  final Color onSecondary;
  final LinearGradient secondaryGradient;

  /// Ink backdrop of the always-dark screens (sign-in, splash, closed beta).
  static const nightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF06212F), BurnerTheme.brandInk, Color(0xFF001620)],
  );

  // Contrast (WCAG): text on background 17.4:1 in both modes; muted >= 7:1,
  // faint >= 4:1; accent, secondary, success and danger >= 4.5:1 on every
  // surface, and their "on" colours >= 4.5:1 on the gradients.
  static const dark = BurnerColors(
    background: BurnerTheme.brandInk,
    surface: Color(0xFF04151E),
    surfaceRaised: Color(0xFF0A202C),
    surfaceSunken: Color(0xFF00070B),
    border: Color(0xFF12293A),
    borderStrong: Color(0xFF22414F),
    text: BurnerTheme.brandMist,
    textMuted: Color(0xFF93AEBD),
    textFaint: Color(0xFF66808E),
    accent: BurnerTheme.brandMist,
    accentStrong: Color(0xFFF4FBFF),
    accentSoft: Color(0xFF16313F),
    onAccent: BurnerTheme.brandInk,
    accentGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFFFFF), BurnerTheme.brandMist, Color(0xFFC6E8FA)],
    ),
    success: Color(0xFF8FD2F2),
    successSoft: Color(0xFF0D2A38),
    danger: Color(0xFFFF8A80),
    dangerSoft: Color(0xFF3A1517),
    secondary: Color(0xFF8FD2F2),
    secondarySoft: Color(0xFF0D2A38),
    onSecondary: BurnerTheme.brandInk,
    secondaryGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFB5E5FB), Color(0xFF7CC8EE)],
    ),
  );

  static const light = BurnerColors(
    background: BurnerTheme.brandMist,
    surface: Color(0xFFF3FAFF),
    surfaceRaised: Color(0xFFCDE8F7),
    surfaceSunken: Color(0xFFD3EDFA),
    border: Color(0xFFBCD9E8),
    borderStrong: Color(0xFF94B8CB),
    text: BurnerTheme.brandInk,
    textMuted: Color(0xFF33505F),
    textFaint: Color(0xFF56717F),
    accent: BurnerTheme.brandInk,
    accentStrong: BurnerTheme.brandInk,
    accentSoft: Color(0xFFC2E3F5),
    onAccent: BurnerTheme.brandMist,
    accentGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF123444), BurnerTheme.brandInk],
    ),
    success: BurnerTheme.brandBlue,
    successSoft: Color(0xFFC8E8FA),
    danger: Color(0xFFB3261E),
    dangerSoft: Color(0xFFFADDDB),
    secondary: BurnerTheme.brandBlue,
    secondarySoft: Color(0xFFC8E8FA),
    onSecondary: Color(0xFFEAF7FF),
    secondaryGradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF14729E), Color(0xFF0A5275)],
    ),
  );

  static BurnerColors of(BuildContext context) =>
      Theme.of(context).extension<BurnerColors>() ?? dark;

  @override
  BurnerColors copyWith() => this;

  @override
  BurnerColors lerp(BurnerColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BurnerColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceRaised: l(surfaceRaised, other.surfaceRaised),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      text: l(text, other.text),
      textMuted: l(textMuted, other.textMuted),
      textFaint: l(textFaint, other.textFaint),
      accent: l(accent, other.accent),
      accentStrong: l(accentStrong, other.accentStrong),
      accentSoft: l(accentSoft, other.accentSoft),
      onAccent: l(onAccent, other.onAccent),
      accentGradient: LinearGradient.lerp(accentGradient, other.accentGradient, t)!,
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      danger: l(danger, other.danger),
      secondary: l(secondary, other.secondary),
      secondarySoft: l(secondarySoft, other.secondarySoft),
      onSecondary: l(onSecondary, other.onSecondary),
      secondaryGradient:
          LinearGradient.lerp(secondaryGradient, other.secondaryGradient, t)!,
      dangerSoft: l(dangerSoft, other.dangerSoft),
    );
  }
}

/// Corner radii tokens.
class Radii {
  const Radii._();
  static const sm = 8.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;
  static const button = 16.0;
  static const pill = 999.0;
}

/// Spacing scale (4-pt grid).
class Space {
  const Space._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

/// Motion tokens. Durations collapse to zero when the platform asks for
/// reduced motion (see [Motion.of]).
class Motion {
  const Motion._();
  static const fast = Duration(milliseconds: 150);
  static const medium = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 420);
  static const enter = Curves.easeOutCubic;
  static const exit = Curves.easeInCubic;

  /// True when animations should be skipped (accessibility setting).
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}

/// Breakpoints shared by all screens.
class Breakpoints {
  const Breakpoints._();

  /// At or above this width the app uses a side navigation rail.
  static const wide = 840.0;

  /// Content never grows wider than this.
  static const maxContent = 760.0;
}

/// Shows a floating message.
void showMessage(
  BuildContext context,
  String text, {
  bool error = false,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  final colors = BurnerColors.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        action: actionLabel == null || onAction == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              size: 20,
              color: error ? colors.danger : colors.success,
            ),
            const SizedBox(width: Space.md),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
}

/// Centers [child] and caps its width, with padding that suits phones.
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child, this.maxWidth});

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? Breakpoints.maxContent,
        ),
        child: child,
      ),
    );
  }
}
