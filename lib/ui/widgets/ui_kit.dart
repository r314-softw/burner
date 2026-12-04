import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../util/file_kind.dart';
import '../theme.dart';

/// Surface card with the design-system border and radius.
class BurnerCard extends StatelessWidget {
  const BurnerCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.xl),
    this.color,
    this.borderColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.lg),
      side: BorderSide(color: borderColor ?? c.border),
    );
    final card = Material(
      color: color ?? c.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}

/// Primary call to action: ember gradient, optional icon and busy state.
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final c = BurnerColors.of(context);
    const onGradient = Color.fromARGB(255, 15, 8, 3);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Pressable(
        enabled: enabled,
        hoverLift: false,
        child: AnimatedOpacity(
          duration: Motion.of(context, Motion.fast),
          opacity: enabled || busy ? 1 : 0.45,
          child: Material(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: BoxDecoration(
                gradient: enabled || busy ? BurnerColors.emberGradient : null,
                color: enabled || busy ? null : c.surfaceRaised,
              ),
              child: InkWell(
                onTap: enabled ? onPressed : null,
                child: SizedBox(
                  height: height,
                  child: Center(
                    child: busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: onGradient,
                            ),
                          )
                        : icon == null
                        ? Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.left,
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(
                                  color: onGradient,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 30),
                            child: Row(
                              mainAxisSize: MainAxisSize.max,
                              // mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Expanded(
                                  flex: 2,
                                  child: Icon(
                                    icon,
                                    size: 25,
                                    color: onGradient,
                                  ),
                                ),
                                Expanded(
                                  flex: 10,
                                  child: Text(
                                    label,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: onGradient,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Page title with a short supporting line and optional trailing action.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.xl),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: t.headlineMedium),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: Space.xs),
                  Text(
                    subtitle!,
                    style: t.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small uppercase label above a group of controls.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm, left: Space.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: c.textFaint,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

enum PillTone { accent, success, danger, neutral }

/// Compact status chip, e.g. "Active", "Burned", "Public".
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = PillTone.neutral,
    this.icon,
  });

  final String label;
  final PillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final (bg, fg) = switch (tone) {
      PillTone.accent => (c.accentSoft, c.accentStrong),
      PillTone.success => (c.successSoft, c.success),
      PillTone.danger => (c.dangerSoft, c.danger),
      PillTone.neutral => (c.surfaceRaised, c.textMuted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Icon in a tinted rounded square, used as a leading visual.
class IconBadge extends StatelessWidget {
  const IconBadge(
    this.icon, {
    super.key,
    this.size = 44,
    this.tone = PillTone.accent,
  });

  final IconData icon;
  final double size;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final (bg, fg) = switch (tone) {
      PillTone.accent => (c.accentSoft, c.accentStrong),
      PillTone.success => (c.successSoft, c.success),
      PillTone.danger => (c.dangerSoft, c.danger),
      PillTone.neutral => (c.surfaceRaised, c.textMuted),
    };
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(size * 0.32),
        ),
        child: Icon(icon, color: fg, size: size * 0.5),
      ),
    );
  }
}

/// Friendly placeholder for empty lists and dead ends.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: Space.xxxl,
        horizontal: Space.xl,
      ),
      child: Column(
        children: [
          IconBadge(icon, size: 64),
          const SizedBox(height: Space.lg),
          Text(title, style: t.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: Space.sm),
          Text(
            message,
            style: t.bodyMedium?.copyWith(color: c.textMuted),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: Space.xl), action!],
        ],
      ),
    );
  }
}

/// A drop code as individual character tiles: `ABC-234`.
class CodeTiles extends StatelessWidget {
  const CodeTiles({
    super.key,
    required this.code,
    this.tileSize = 48,
    this.semanticsLabel,
  });

  final String code;
  final double tileSize;

  /// Screen-reader label, e.g. "Code A B C 2 3 4" (localized by the caller).
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final chars = code.split('');
    Widget tile(String ch) => Container(
      width: tileSize,
      height: tileSize * 1.18,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: c.border),
      ),
      child: Text(
        ch,
        style: BurnerTheme.codeStyle(
          context,
          size: tileSize * 0.58,
        ).copyWith(letterSpacing: 0),
      ),
    );
    final gap = tileSize * 0.12;
    return Semantics(
      label: semanticsLabel ?? chars.join(' '),
      child: ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < chars.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                if (i == chars.length ~/ 2 && chars.length >= 6) ...[
                  Container(
                    width: tileSize * 0.22,
                    height: 3,
                    color: c.borderStrong,
                  ),
                  SizedBox(width: gap),
                ],
                PopIn(
                  delay: Duration(milliseconds: 60 * i),
                  child: tile(chars[i]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Fades and slides its child in once, staggered by [index].
/// Renders immediately when reduced motion is on.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.rise = 24,
    this.delay = const Duration(milliseconds: 300),
  });

  final Widget child;

  /// Position in a staggered group: each step waits a little longer.
  final int index;

  /// How far (logical px) the child travels up while fading in.
  final double rise;
  final Duration delay;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutQuart,
  );
  bool _scheduled = false;
  Timer? _start;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else if (!_scheduled) {
      _scheduled = true;
      final wait =
          widget.delay +
          Duration(milliseconds: 70 * math.min(widget.index, 10));
      _start = Timer(wait, _c.forward);
    }
  }

  @override
  void dispose() {
    _start?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, widget.rise * (1 - _curve.value)),
          child: child,
        ),
      ),
    );
  }
}

/// Fades and slides a list of children in from the bottom, one after the
/// other. The building block for "alive" page entrances.
class StaggeredColumn extends StatelessWidget {
  const StaggeredColumn({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    var i = 0;
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        for (final child in children)
          child is SizedBox || child is Spacer
              ? child
              : FadeSlideIn(index: i++, child: child),
      ],
    );
  }
}

/// Scales down slightly while pressed and lifts on hover (desktop/web), for
/// tappable cards and buttons. No-op under reduced motion.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.enabled = true,
    this.hoverLift = true,
  });

  final Widget child;
  final bool enabled;
  final bool hoverLift;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || Motion.reduced(context)) return widget.child;
    final scale = _down ? 0.97 : (_hover && widget.hoverLift ? 1.012 : 1.0);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (_) => setState(() => _down = true),
        onPointerUp: (_) => setState(() => _down = false),
        onPointerCancel: (_) => setState(() => _down = false),
        child: AnimatedScale(
          scale: scale,
          duration: _down ? const Duration(milliseconds: 90) : Motion.medium,
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Pops a child in (scale + fade) after [delay]; used for code tiles.
class PopIn extends StatefulWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<PopIn> createState() => _PopInState();
}

class _PopInState extends State<PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );
  bool _scheduled = false;
  Timer? _start;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.value = 1;
    } else if (!_scheduled) {
      _scheduled = true;
      _start = Timer(widget.delay, _c.forward);
    }
  }

  @override
  void dispose() {
    _start?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return FadeTransition(
      opacity: CurvedAnimation(parent: _c, curve: Curves.easeOut),
      child: ScaleTransition(
        scale: Tween(begin: 0.6, end: 1.0).animate(scale),
        child: widget.child,
      ),
    );
  }
}

/// Gentle up-and-down float, for hero icons. Static under reduced motion.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.distance = 5});

  final Widget child;
  final double distance;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          -8,
          -widget.distance * Curves.easeInOut.transform(_c.value),
        ),
        child: child,
      ),
    );
  }
}

/// A number that counts up to [value] the first time it appears.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    required this.format,
    this.style,
  });

  final int value;
  final String Function(int) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: Motion.of(context, const Duration(milliseconds: 900)),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(format(v.round()), style: style),
    );
  }
}

/// A check mark that springs in: success moments.
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Motion.of(context, const Duration(milliseconds: 650)),
      curve: Curves.elasticOut,
      builder: (context, v, child) => Transform.scale(scale: v, child: child),
      child: Icon(
        Icons.check_circle_rounded,
        size: size,
        color: color ?? BurnerColors.of(context).success,
      ),
    );
  }
}

/// Keeps every tab alive (like IndexedStack) but slides and fades the
/// incoming tab in from the side it was navigated from.
class AnimatedTabStack extends StatefulWidget {
  const AnimatedTabStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<AnimatedTabStack> createState() => _AnimatedTabStackState();
}

class _AnimatedTabStackState extends State<AnimatedTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  int _direction = 1;

  @override
  void didUpdateWidget(AnimatedTabStack old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _direction = widget.index > old.index ? 1 : -1;
      if (Motion.reduced(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Offstage(
            offstage: i != widget.index,
            child: TickerMode(
              enabled: i == widget.index,
              child: i == widget.index
                  ? AnimatedBuilder(
                      animation: curve,
                      child: widget.children[i],
                      builder: (context, child) => Opacity(
                        opacity: curve.value,
                        child: FractionalTranslation(
                          translation: Offset(
                            0.06 * _direction * (1 - curve.value),
                            0,
                          ),
                          child: child,
                        ),
                      ),
                    )
                  : widget.children[i],
            ),
          ),
      ],
    );
  }
}

/// Animated concentric rings, used for "scanning" and "visible nearby".
/// Static when reduced motion is on.
class PulseRings extends StatefulWidget {
  const PulseRings({
    super.key,
    required this.child,
    this.size = 160,
    this.active = true,
  });

  final Widget child;
  final double size;
  final bool active;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseRings old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final animate = widget.active && !Motion.reduced(context);
    if (animate && !_c.isAnimating) {
      _c.repeat();
    } else if (!animate && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            ExcludeSemantics(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, _) => CustomPaint(
                  size: Size.square(widget.size),
                  painter: _RingsPainter(
                    progress: _c.isAnimating ? _c.value : 0.35,
                    color: c.accent,
                  ),
                ),
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.width / 2;
    for (var i = 0; i < 3; i++) {
      final t = (progress + i / 3) % 1.0;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color.withValues(alpha: (1 - t) * 0.55);
      canvas.drawCircle(center, maxR * (0.3 + 0.7 * t), paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.progress != progress || old.color != color;
}

/// Rounded rectangle with a dashed border (drop zones).
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    super.key,
    required this.child,
    required this.color,
    this.radius = Radii.lg,
    this.strokeWidth = 1.5,
  });

  final Widget child;
  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashPainter(color, radius, strokeWidth),
      child: child,
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.radius, this.strokeWidth);

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + 8), paint);
        d += 14;
      }
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.strokeWidth != strokeWidth;
}

/// Icon for a file, picked from its MIME type / extension.
IconData fileIcon(String name, String contentType) =>
    switch (FileKind.of(name, contentType)) {
      FileKind.image => Icons.image_outlined,
      FileKind.video => Icons.movie_outlined,
      FileKind.audio => Icons.audiotrack_outlined,
      FileKind.pdf => Icons.picture_as_pdf_outlined,
      FileKind.archive => Icons.folder_zip_outlined,
      FileKind.text => Icons.description_outlined,
      FileKind.installer => Icons.install_desktop_outlined,
      FileKind.other => Icons.insert_drive_file_outlined,
    };
