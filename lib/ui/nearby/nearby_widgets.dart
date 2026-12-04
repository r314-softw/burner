import 'dart:async';

import 'package:flutter/material.dart';

import '../../nearby/handshake.dart';
import '../../nearby/nearby_radio.dart';
import '../../util/format.dart';
import '../locale_controller.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Icon for a Nearby device's platform.
IconData platformIcon(String platform) => switch (platform) {
      'android' => Icons.smartphone_rounded,
      'linux' => Icons.laptop_rounded,
      'web' => Icons.language_rounded,
      _ => Icons.devices_rounded,
    };

/// Localized proximity label.
String proximityLabel(BuildContext context, Proximity p) {
  final l = context.l10n;
  return switch (p) {
    Proximity.veryClose => l.proximityVeryClose,
    Proximity.close => l.proximityClose,
    Proximity.inRange => l.proximityInRange,
    Proximity.yourDevice => l.proximityYourDevice,
  };
}

/// The 4-digit handshake check code, large, as separate tiles that pop in.
class VerificationCode extends StatelessWidget {
  const VerificationCode({super.key, required this.code, this.tileSize = 56});

  final String code;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final digits = code.split('');
    return Semantics(
      label: context.l10n.checkCodeSemantics(digits.join(' ')),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, ch) in digits.indexed) ...[
              if (i > 0) const SizedBox(width: Space.sm),
              PopIn(
                delay: Duration(milliseconds: 90 * i),
                child: Container(
                  width: tileSize,
                  height: tileSize * 1.2,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: BurnerColors.of(context).secondaryGradient,
                    borderRadius: BorderRadius.circular(Radii.md),
                  ),
                  child: Text(
                    ch,
                    style: BurnerTheme.codeStyle(context, size: tileSize * 0.6)
                        .copyWith(color: BurnerColors.of(context).onSecondary, letterSpacing: 0),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Explains why Bluetooth can't be used and offers the fix, if any.
class RadioProblem extends StatelessWidget {
  const RadioProblem({super.key, required this.status, this.onTurnOn, this.onRetry, this.compact = false});

  final RadioStatus status;
  final VoidCallback? onTurnOn;
  final VoidCallback? onRetry;

  /// One-line hint (inside another card) instead of a full explanation.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    final (icon, title, body) = switch (status) {
      RadioStatus.off => (Icons.bluetooth_disabled_rounded, l.btOffTitle, l.btOffBody),
      RadioStatus.denied => (Icons.block_rounded, l.btDeniedTitle, l.btDeniedBody),
      _ => (Icons.bluetooth_disabled_rounded, l.btUnsupportedTitle, l.btUnsupportedBody),
    };
    final action = status == RadioStatus.off && onTurnOn != null
        ? TextButton.icon(
            onPressed: onTurnOn,
            icon: const Icon(Icons.bluetooth_rounded, size: 18),
            label: Text(l.turnOnBluetooth),
          )
        : status == RadioStatus.denied && onRetry != null
            ? TextButton(onPressed: onRetry, child: Text(l.tryAgain))
            : null;
    return Container(
      padding: EdgeInsets.all(compact ? Space.md : Space.lg),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: BorderRadius.circular(Radii.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c.textMuted),
          const SizedBox(width: Space.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: t.titleSmall),
                const SizedBox(height: 2),
                Text(body, style: t.bodySmall?.copyWith(color: c.textMuted)),
                if (action != null) ...[const SizedBox(height: Space.xs), action],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "9m left", refreshed every few seconds.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.until, this.style});

  final DateTime until;
  final TextStyle? style;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 5), (_) => setState(() {}));

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = formatRemaining(widget.until);
    final l = context.l10n;
    return Text(left == 'expired' ? l.ending : l.timeLeft(left), style: widget.style);
  }
}
