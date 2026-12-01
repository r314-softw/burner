import 'dart:async';

import 'package:flutter/material.dart';

import '../../nearby/nearby_radio.dart';
import '../../util/format.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';

/// Icon for a Nearby device's platform.
IconData platformIcon(String platform) => switch (platform) {
      'android' => Icons.smartphone_rounded,
      'linux' => Icons.laptop_rounded,
      'web' => Icons.language_rounded,
      _ => Icons.devices_rounded,
    };

/// The 4-digit handshake check code, large, as separate tiles.
class VerificationCode extends StatelessWidget {
  const VerificationCode({super.key, required this.code, this.tileSize = 56});

  final String code;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Check code ${code.split('').join(' ')}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, ch) in code.split('').indexed) ...[
              if (i > 0) const SizedBox(width: Space.sm),
              Container(
                width: tileSize,
                height: tileSize * 1.2,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: BurnerColors.emberGradient,
                  borderRadius: BorderRadius.circular(Radii.md),
                ),
                child: Text(
                  ch,
                  style: BurnerTheme.codeStyle(context, size: tileSize * 0.6)
                      .copyWith(color: const Color(0xFF1C0F06), letterSpacing: 0),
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
  const RadioProblem({super.key, required this.status, this.onTurnOn, this.onRetry});

  final RadioStatus status;
  final VoidCallback? onTurnOn;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final (icon, title, body) = switch (status) {
      RadioStatus.off => (
          Icons.bluetooth_disabled_rounded,
          'Bluetooth is off',
          'Turn on Bluetooth so nearby devices can find each other. '
              'Files still travel over the internet.',
        ),
      RadioStatus.denied => (
          Icons.block_rounded,
          'Bluetooth permission needed',
          'Allow "Nearby devices" for Burner in your system settings, then try again.',
        ),
      _ => (
          Icons.bluetooth_disabled_rounded,
          'Nearby isn\'t available here',
          'Nearby uses Bluetooth, which needs the Burner app for Ubuntu or Android. '
              'You can still send with a code or link.',
        ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconBadge(icon, tone: PillTone.neutral),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.titleMedium),
              const SizedBox(height: Space.xs),
              Text(body, style: t.bodyMedium?.copyWith(color: c.textMuted)),
              if (status == RadioStatus.off && onTurnOn != null) ...[
                const SizedBox(height: Space.md),
                FilledButton.tonalIcon(
                  onPressed: onTurnOn,
                  icon: const Icon(Icons.bluetooth_rounded),
                  label: const Text('Turn on Bluetooth'),
                ),
              ] else if (status == RadioStatus.denied && onRetry != null) ...[
                const SizedBox(height: Space.md),
                OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "9 min left", refreshed every few seconds.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.until, this.style});

  final DateTime until;
  final TextStyle? style;

  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late final Timer _timer =
      Timer.periodic(const Duration(seconds: 5), (_) => setState(() {}));

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = formatRemaining(widget.until);
    return Text(left == 'expired' ? 'ending…' : '$left left', style: widget.style);
  }
}
