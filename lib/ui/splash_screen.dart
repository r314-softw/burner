
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Branded screen shown while the saved session is restored.
///
/// It matches the native splash (Android launch theme) and the web one in
/// `web/index.html` (same size and place, the same sway, light sweep and
/// dots), so the hand-off to Flutter doesn't jump. On Linux, where GTK has
/// no native splash, this is the splash.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  // One 2.4 s loop drives everything (the dots run twice per loop).
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BurnerTheme.splashBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.16),
            radius: 0.9,
            colors: [Color(0xFF06212F), BurnerTheme.brandInk],
            stops: [0, 0.6],
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _loop,
            builder: (context, _) => _Splash(t: _loop.value),
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({required this.t});

  /// Position in the 2.4 s loop, 0..1.
  final double t;

  @override
  Widget build(BuildContext context) {
    // 0 → 1 → 0 with ease-in-out at both ends, like the CSS keyframes.
    final lift = (1 - math.cos(2 * math.pi * t)) / 2;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 96,
          height: 112,
          child: Stack(
            children: [
              Positioned(
                left: 26,
                bottom: 0,
                child: Opacity(
                  opacity: 1 - 0.5 * lift,
                  child: Transform.scale(
                    scaleX: 1 - 0.3 * lift,
                    child: Container(
                      width: 44,
                      height: 6,
                      decoration: BoxDecoration(
                        color: BurnerTheme.brandMist.withValues(alpha: 0.16),
                        borderRadius: const BorderRadius.all(Radius.elliptical(22, 3)),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                child: Transform.translate(
                  offset: Offset(0, -8 * lift),
                  child: Transform.rotate(
                    angle: (-4 + 8 * lift) * math.pi / 180,
                    alignment: const Alignment(0, -0.76),
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => LinearGradient(
                        begin: const Alignment(-1, -0.2),
                        end: const Alignment(1, 0.2),
                        colors: const [
                          BurnerTheme.brandMist,
                          BurnerTheme.brandMist,
                          Colors.white,
                          BurnerTheme.brandMist,
                          BurnerTheme.brandMist,
                        ],
                        stops: const [0, 0.4, 0.5, 0.6, 1],
                        transform: _Slide((t * 3 - 1.5) * bounds.width),
                      ).createShader(bounds),
                      child: const PetecaMark(size: 96, color: BurnerTheme.brandMist),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Peteca',
          style: TextStyle(
            color: BurnerTheme.brandMist,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          height: 14,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _Dot(phase: (t * 2 - i * 0.125) % 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A loading dot: rises and brightens at 40 % of its 1.2 s cycle.
class _Dot extends StatelessWidget {
  const _Dot({required this.phase});

  final double phase;

  @override
  Widget build(BuildContext context) {
    final up = Curves.easeInOut.transform(
      phase < 0.4 ? phase / 0.4 : (1 - phase) / 0.6,
    );
    return Transform.translate(
      offset: Offset(0, -6 * up),
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: BurnerTheme.brandMist.withValues(alpha: 0.35 + 0.65 * up),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.dx);

  final double dx;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(dx, 0, 0);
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
