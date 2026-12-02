import 'dart:io';

import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../ui/locale_controller.dart';
import '../ui/theme.dart';

Future<void> lockWindowSize(double width, double height) async {
  if (!Platform.isLinux && !Platform.isWindows) return;
  try {
    await windowManager.ensureInitialized();
    final size = Size(width, height);
    await windowManager.setSize(size);
    await windowManager.setMinimumSize(size);
    await windowManager.setMaximumSize(size);
    await windowManager.setResizable(false);
    await windowManager.setMaximizable(false);
  } catch (_) {
    // No window manager channel (tests): nothing to lock.
  }
}

Widget buildWindowFrame(Widget child) =>
    Platform.isLinux ? _WindowFrame(child: child) : child;

/// Corner radius of the window when it is not maximized.
const _radius = 14.0;
const _titleBarHeight = 36.0;

/// The native title bar is removed in `linux/runner/my_application.cc`; this
/// draws a replacement (drag area, window buttons) and rounds the window's
/// corners, which needs the transparent window set up there.
class _WindowFrame extends StatefulWidget {
  const _WindowFrame({required this.child});

  final Widget child;

  @override
  State<_WindowFrame> createState() => _WindowFrameState();
}

class _WindowFrameState extends State<_WindowFrame> with WindowListener {
  bool _maximized = false;
  bool _fullScreen = false;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _sync();
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  Future<void> _sync() async {
    try {
      await windowManager.ensureInitialized();
      final maximized = await windowManager.isMaximized();
      final fullScreen = await windowManager.isFullScreen();
      if (mounted) {
        setState(() {
          _maximized = maximized;
          _fullScreen = fullScreen;
        });
      }
    } catch (_) {}
  }

  @override
  void onWindowMaximize() => setState(() => _maximized = true);

  @override
  void onWindowUnmaximize() => setState(() => _maximized = false);

  @override
  void onWindowEnterFullScreen() => setState(() => _fullScreen = true);

  @override
  void onWindowLeaveFullScreen() => setState(() => _fullScreen = false);

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final square = _maximized || _fullScreen;
    final content = Column(
      children: [
        if (!_fullScreen)
          _TitleBar(
            onMinimize: windowManager.minimize,
            onClose: windowManager.close,
          ),
        Expanded(child: widget.child),
      ],
    );
    final framed = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(square ? 0 : _radius),
        border: square ? null : Border.all(color: c.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(square ? 0 : _radius),
        child: ColoredBox(color: c.background, child: content),
      ),
    );
    return framed;
  }
}

class _TitleBar extends StatelessWidget {
  const _TitleBar({required this.onMinimize, required this.onClose});

  final VoidCallback onMinimize;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final t = Theme.of(context).textTheme;
    final l = context.l10n;
    return SizedBox(
      height: _titleBarHeight,
      child: Material(
        color: BurnerTheme.splashBackground,
        child: Row(
          children: [
            Expanded(
              // Fixed-size window: drag to move, no double-click maximize.
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onPanStart: (_) => windowManager.startDragging(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.md),
                  child: Row(
                    children: [
                      const Icon(Icons.local_fire_department_rounded,
                          size: 16, color: BurnerTheme.flameBottom),
                      const SizedBox(width: Space.sm),
                      Text(l.appTitle,
                          style: t.labelLarge?.copyWith(color: c.textMuted)),
                    ],
                  ),
                ),
              ),
            ),
            _WindowButton(
              icon: Icons.remove_rounded,
              label: l.windowMinimize,
              onPressed: onMinimize,
            ),
            _WindowButton(
              icon: Icons.close_rounded,
              label: l.close,
              onPressed: onClose,
              danger: true,
            ),
            const SizedBox(width: Space.xs),
          ],
        ),
      ),
    );
  }
}

class _WindowButton extends StatefulWidget {
  const _WindowButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool danger;

  @override
  State<_WindowButton> createState() => _WindowButtonState();
}

class _WindowButtonState extends State<_WindowButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = BurnerColors.of(context);
    final hoverColor = widget.danger
        ? const Color(0xFFE5484D)
        : Colors.white.withValues(alpha: 0.10);
    return Semantics(
      button: true,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: Container(
            width: 40,
            height: 26,
            margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 5),
            decoration: BoxDecoration(
              color: _hover ? hoverColor : Colors.transparent,
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: _hover && widget.danger ? Colors.white : c.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
