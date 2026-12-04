import 'package:flutter/material.dart';

/// Peteca's design system: the shuttlecock's gold, teal, lime and coral on
/// olive-tinted neutrals, Material 3,
/// light + dark, Inter for UI text and JetBrains Mono for codes.
///
/// Components read colours from [Theme.of] / [BurnerColors.of], never from
/// raw hex values, so both modes stay consistent.
class BurnerTheme {
  const BurnerTheme._();

  /// Brand colours, taken from the shuttlecock icon
  /// (assets/branding/icon-source.png). Keep in sync with
  /// tool/generate_icons.py, android/app/src/main/res/values/colors.xml,
  /// web/index.html, web/share.html, web/manifest.json and
  /// linux/runner/my_application.cc.
  static const brandGold = Color(0xFFFFCC00); // outline: primary
  static const brandTeal = Color(0xFF00BFA8); // feather: secondary, Nearby
  static const brandTealDeep = Color(0xFF006058);
  static const brandLime = Color(0xFFC5CF13); // band: success, premium
  static const brandCoral = Color(0xFFFF393C); // tip: danger, burn
  static const brandOlive = Color(0xFF453A0C); // icon background
  static const brandOliveLight = Color(0xFF7A6418);

  static const seed = brandGold;
  static const splashBackground = Color(0xFF12100A);

  /// Accent for Bluetooth / Nearby actions.
  static const nearby = brandTeal;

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
      onPrimary: dark ? BurnerColors.onGold : Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accentStrong,
      secondary: tokens.secondary,
      onSecondary: dark ? const Color(0xFF04201C) : Colors.white,
      secondaryContainer: tokens.surfaceRaised,
      onSecondaryContainer: tokens.text,
      tertiary: tokens.success,
      onTertiary: dark ? BurnerColors.onGold : Colors.white,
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
    required this.secondary,
    required this.secondarySoft,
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
  final Color secondary;
  final Color secondarySoft;

  /// Text and icons on [brandGradient] / gold surfaces.
  static const onGold = Color(0xFF1F1A05);

  /// The shuttlecock's gold (primary actions, avatar, highlights). Text on
  /// it uses [onGold].
  static const brandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE45C), BurnerTheme.brandGold, Color(0xFFF2B300)],
  );

  /// The teal feather (Nearby, secondary highlights), kept to its light
  /// half so [onTeal] text stays readable. Text on it uses [onTeal].
  static const tealGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF2BD4BE), Color(0xFF00A796)],
  );

  /// Text and icons on [tealGradient].
  static const onTeal = Color(0xFF04201C);

  /// Dark olive backdrop of the sign-in screen (the icon's background,
  /// darkened for text).
  static const nightGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF3A300C),
      BurnerTheme.splashBackground,
      Color(0xFF1C180C),
    ],
  );

  // Contrast (WCAG): text on background 16.8:1 dark / 15.7:1 light; every
  // accent, success, danger and secondary colour is >= 4.5:1 on its
  // surface in both modes.
  static const dark = BurnerColors(
    background: Color(0xFF12100A),
    surface: Color(0xFF1B1810),
    surfaceRaised: Color(0xFF252114),
    surfaceSunken: Color(0xFF0D0B07),
    border: Color(0xFF2E2915),
    borderStrong: Color(0xFF4A4222),
    text: Color(0xFFF6F1DE),
    textMuted: Color(0xFFC2B994),
    textFaint: Color(0xFF8C8463),
    accent: BurnerTheme.brandGold,
    accentStrong: Color(0xFFFFE066),
    accentSoft: Color(0xFF3A3008),
    success: BurnerTheme.brandLime,
    successSoft: Color(0xFF2A2C08),
    danger: Color(0xFFFF6B6E),
    dangerSoft: Color(0xFF3D1617),
    secondary: Color(0xFF2BD4BE),
    secondarySoft: Color(0xFF0B2C28),
  );

  static const light = BurnerColors(
    background: Color(0xFFFBF8EE),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF3EEDC),
    surfaceSunken: Color(0xFFF6F2E4),
    border: Color(0xFFE8E0C6),
    borderStrong: Color(0xFFD2C69E),
    text: Color(0xFF231E0C),
    textMuted: Color(0xFF6B6342),
    textFaint: Color(0xFF978E6A),
    accent: Color(0xFF7A5F00),
    accentStrong: Color(0xFF5E4900),
    accentSoft: Color(0xFFFFF3C2),
    success: Color(0xFF5B6B00),
    successSoft: Color(0xFFF1F5C8),
    danger: Color(0xFFC62828),
    dangerSoft: Color(0xFFFDE3E3),
    secondary: Color(0xFF00796B),
    secondarySoft: Color(0xFFD5F3EE),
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
      secondary: l(secondary, other.secondary),
      secondarySoft: l(secondarySoft, other.secondarySoft),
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
