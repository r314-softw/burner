import 'package:flutter/material.dart';

import '../../nearby/handshake.dart';
import '../../nearby/nearby_controllers.dart';
import '../../nearby/nearby_radio.dart';
import '../../util/format.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'nearby_widgets.dart';

/// "Be visible nearby" on the Receive page.
class NearbyVisibilityCard extends StatelessWidget {
  const NearbyVisibilityCard({super.key, required this.receiver});

  final NearbyReceiver receiver;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([receiver, receiver.identity]),
      builder: (context, _) => BurnerCard(
        child: AnimatedSize(
          duration: Motion.of(context, Motion.medium),
          curve: Motion.enter,
          alignment: Alignment.topCenter,
          child: _content(context),
        ),
      ),
    );
  }

  Widget _content(BuildContext context) {
    if (!receiver.supported) {
      return const RadioProblem(status: RadioStatus.unsupported);
    }
    final accepted = receiver.accepted;
    if (accepted != null) return _Receiving(handshake: accepted);
    return switch (receiver.state) {
      VisibilityState.visible => _Visible(receiver: receiver),
      VisibilityState.unavailable when receiver.radioStatus != null &&
              receiver.radioStatus != RadioStatus.ready =>
        RadioProblem(
          status: receiver.radioStatus!,
          onTurnOn: receiver.turnOnBluetooth,
          onRetry: receiver.start,
        ),
      _ => _Off(receiver: receiver),
    };
  }
}

class _Off extends StatelessWidget {
  const _Off({required this.receiver});

  final NearbyReceiver receiver;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final starting = receiver.state == VisibilityState.starting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const IconBadge(Icons.wifi_tethering_rounded),
            const SizedBox(width: Space.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Receive from nearby', style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Let Burner devices around you find this one for 10 minutes.',
                    style: t.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (receiver.error != null) ...[
          const SizedBox(height: Space.md),
          Text(receiver.error!, style: t.bodySmall?.copyWith(color: c.danger)),
        ],
        const SizedBox(height: Space.lg),
        Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilledButton.icon(
              onPressed: starting ? null : receiver.start,
              icon: starting
                  ? const SizedBox.square(
                      dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.visibility_rounded),
              label: const Text('Be visible'),
            ),
            _DeviceNameButton(receiver: receiver),
          ],
        ),
      ],
    );
  }
}

class _Visible extends StatelessWidget {
  const _Visible({required this.receiver});

  final NearbyReceiver receiver;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final until = receiver.visibleUntil;
    return LayoutBuilder(builder: (context, box) {
      final radar = PulseRings(
        size: 112,
        child: Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: BurnerColors.emberGradient,
          ),
          child: Icon(platformIcon(receiver.identity.platform),
              color: const Color(0xFF1C0F06), size: 26),
        ),
      );
      final info = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusPill(label: 'Visible', tone: PillTone.success, icon: Icons.circle),
          const SizedBox(height: Space.sm),
          Text('Visible as ${receiver.deviceName}', style: t.titleMedium),
          const SizedBox(height: 2),
          Text(
            'Nearby Burner devices can ask to send you files. '
            'You always choose whether to accept.',
            style: t.bodyMedium?.copyWith(color: c.textMuted),
          ),
          if (until != null) ...[
            const SizedBox(height: Space.sm),
            Countdown(until: until, style: t.bodySmall?.copyWith(color: c.textFaint)),
          ],
          const SizedBox(height: Space.md),
          OutlinedButton.icon(
            onPressed: receiver.stop,
            icon: const Icon(Icons.visibility_off_rounded),
            label: const Text('Stop'),
          ),
        ],
      );
      if (box.maxWidth < 420) {
        return Column(children: [radar, const SizedBox(height: Space.md), info]);
      }
      return Row(children: [radar, const SizedBox(width: Space.xl), Expanded(child: info)]);
    });
  }
}

class _Receiving extends StatelessWidget {
  const _Receiving({required this.handshake});

  final Handshake handshake;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Row(
      children: [
        const SizedBox.square(
            dimension: 44, child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Receiving from ${handshake.fromName}', style: t.titleMedium),
              const SizedBox(height: 2),
              Text(
                'It opens here automatically when the upload finishes.',
                style: t.bodyMedium?.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DeviceNameButton extends StatelessWidget {
  const _DeviceNameButton({required this.receiver});

  final NearbyReceiver receiver;

  Future<void> _rename(BuildContext context) async {
    final controller = TextEditingController(text: receiver.deviceName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Device name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Shown to nearby devices',
            helperText: 'Your account email is shown next to it.',
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save')),
        ],
      ),
    );
    if (name != null && name.trim().isNotEmpty) await receiver.identity.rename(name);
  }

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: () => _rename(context),
      icon: const Icon(Icons.edit_rounded, size: 18),
      label: Text(receiver.deviceName, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Asks the user whether to accept [h]. Returns true to accept.
Future<bool?> showIncomingRequest(BuildContext context, Handshake h) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final t = Theme.of(context).textTheme;
      final c = BurnerColors.of(context);
      final what = [
        if (h.fileCount > 0)
          '${h.fileCount} file${h.fileCount == 1 ? '' : 's'} (${formatBytes(h.totalBytes)})',
        if (h.hasText) 'a text note',
      ].join(' and ');
      return AlertDialog(
        icon: const Center(child: IconBadge(Icons.move_to_inbox_rounded, size: 56)),
        title: Text('${h.fromName} wants to send you $what'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(h.fromEmail,
                style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
            const SizedBox(height: Space.xl),
            VerificationCode(code: h.verificationCode),
            const SizedBox(height: Space.lg),
            Text(
              'Accept only if ${h.fromName} shows this same code.',
              style: t.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Decline')),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.check_rounded),
            label: const Text('Accept'),
          ),
        ],
      );
    },
  );
}
