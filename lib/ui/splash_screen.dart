
import 'package:flutter/material.dart';

import 'theme.dart';

/// Branded screen shown while the saved session is restored.
///
/// It matches the native splash (Android launch theme, web `index.html`), so
/// the hand-off to Flutter is seamless. On Linux, where GTK has no native
/// splash, this is the splash.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: BurnerTheme.splashBackground,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PetecaMark(size: 96, color: BurnerTheme.brandMist),
            SizedBox(height: 16),
            Text(
              'Peteca',
              style: TextStyle(
                color: BurnerTheme.brandMist,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            SizedBox(height: 32),
            SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: BurnerTheme.brandMist,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The app's mark: the shuttlecock outline from the launcher icon, on
/// transparent, painted in one colour: the theme's text colour unless
/// [color] is given (screens that are always dark pass
/// [BurnerTheme.brandMist]).
class PetecaMark extends StatelessWidget {
  const PetecaMark({super.key, this.size = 48, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        color ?? BurnerColors.of(context).text,
        BlendMode.srcIn,
      ),
      child: Image.asset(
        size <= 64
            ? 'assets/branding/mark_small.png'
            : 'assets/branding/mark.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    );
  }
}
