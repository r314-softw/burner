import 'package:flutter/material.dart';

/// Peteca's design system: ember brand on warm neutrals, Material 3,
/// light + dark, Inter for UI text and JetBrains Mono for codes.
///
/// Components read colours from [Theme.of] / [BurnerColors.of], never from
/// raw hex values, so both modes stay consistent.
class BurnerTheme {
  const BurnerTheme._();

  static const seed = Color(0xFFE8590C);

  /// Splash/icon colours. Keep in sync with tool/generate_icons.py,
  /// android/app/src/main/res/values/colors.xml, web/index.html and
  /// linux/runner/my_application.cc.
  static const splashBackground = Color.fromARGB(255, 5, 5, 5);
  static const flameBottom = Color(0xFFFFB04D);

  static const flamePallet0 = Color.fromARGB(255, 37, 68, 141);
  static const flamePallet1 = Color(0xFF8E1523);
  static const flamePallet2 = Color(0xFF86396E);
  static const flamePallet3 = Color(0xFFC23E73);
  static const flamePallet4 = Color(0xFFCE4F2F);

  /// Accent for Bluetooth / Nearby actions.
  static const nearby = Colors.blueAccent;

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
      onPrimary: dark ? const Color(0xFF1C0F06) : Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accentStrong,
      secondary: tokens.accentStrong,
      onSecondary: dark ? const Color(0xFF1C0F06) : Colors.white,
      secondaryContainer: tokens.surfaceRaised,
      onSecondaryContainer: tokens.text,
      tertiary: tokens.success,
      onTertiary: Colors.white,
      error: tokens.danger,
      onError: Colors.white,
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
      scrim: const Color.fromARGB(255, 14, 13, 13),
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
              ? Colors.white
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

/// Semantic colour tokens beyond [ColorScheme] (surface tiers, gradient,
/// status colours). Read with `BurnerColors.of(context)`.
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
    required this.success,
    required this.successSoft,
    required this.danger,
    required this.dangerSoft,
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
  final Color success;
  final Color successSoft;
  final Color danger;
  final Color dangerSoft;

  /// The brand ember gradient (flame, primary actions, highlights).
  static const emberGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Colors.yellowAccent,
      BurnerTheme.flameBottom,
      BurnerTheme.seed,
      // BurnerTheme.flamePallet4,
      // BurnerTheme.flamePallet4.withAlpha(150),
    ],
  );

  /// Dark ember backdrop of the sign-in screen.
  static const nightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF2A1A11),
      BurnerTheme.splashBackground,
      Color(0xFF14100E),
    ],
  );

  static const dark = BurnerColors(
    background: Color(0xFF14100E),
    surface: Color(0xFF1C1714),
    surfaceRaised: Color(0xFF27201C),
    surfaceSunken: Color(0xFF110D0B),
    border: Color(0xFF2E2622),
    borderStrong: Color(0xFF4A3E37),
    text: Color(0xFFF7F1EC),
    textMuted: Color(0xFFB9ABA1),
    textFaint: Color(0xFF7D6F66),
    accent: Color(0xFFFF8A3D),
    accentStrong: Color(0xFFFFB27A),
    accentSoft: Color(0xFF3A2416),
    success: Color(0xFF4ADE80),
    successSoft: Color(0xFF163322),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0xFF3B1A1A),
  );

  static const light = BurnerColors(
    background: Color(0xFFFAF6F3),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF3ECE6),
    surfaceSunken: Color(0xFFF6F0EB),
    border: Color(0xFFEADFD6),
    borderStrong: Color(0xFFD4C4B8),
    text: Color(0xFF1F1915),
    textMuted: Color(0xFF6B5D53),
    textFaint: Color(0xFF9A8B80),
    accent: Color(0xFFC2410C),
    accentStrong: Color(0xFFA2360A),
    accentSoft: Color(0xFFFFE8D9),
    success: Color(0xFF15803D),
    successSoft: Color(0xFFDCFCE7),
    danger: Color(0xFFB91C1C),
    dangerSoft: Color(0xFFFEE2E2),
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
      success: l(success, other.success),
      successSoft: l(successSoft, other.successSoft),
      danger: l(danger, other.danger),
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
