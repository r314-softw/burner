import 'package:flutter/material.dart';

import '../../nearby/handshake.dart';
import '../../nearby/nearby_controllers.dart';
import '../../nearby/nearby_radio.dart';
import '../../services/drop_service.dart';
import '../errors.dart';
import '../services_scope.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'nearby_widgets.dart';

/// Opens the "Send to nearby" sheet for [request]. Returns true if delivered.
Future<bool> showNearbySendSheet(
  BuildContext context,
  DropRequest request, {
  String? Function()? ownBeaconId,
}) async {
  final s = ServicesScope.of(context);
  final sender = NearbySender(
    radio: s.radio,
    service: s.nearby,
    drops: s.drops,
    identity: s.identity,
    describe: describeError,
    ownBeaconId: ownBeaconId,
  );
  final delivered = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 560),
    builder: (_) => _NearbySendSheet(sender: sender, request: request),
  );
  sender.dispose();
  return delivered ?? false;
}

class _NearbySendSheet extends StatefulWidget {
  const _NearbySendSheet({required this.sender, required this.request});

  final NearbySender sender;
  final DropRequest request;

  @override
  State<_NearbySendSheet> createState() => _NearbySendSheetState();
}

class _NearbySendSheetState extends State<_NearbySendSheet> {
  NearbySender get sender => widget.sender;

  @override
  void initState() {
    super.initState();
    sender.startScan();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sender,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(
            Space.xl, 0, Space.xl, Space.xl + MediaQuery.viewInsetsOf(context).bottom),
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.medium),
          child: KeyedSubtree(key: ValueKey(sender.stage), child: _body(context)),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final status = sender.radioStatus;
    if (!sender.supported || (status != null && status != RadioStatus.ready)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: Space.lg),
        child: RadioProblem(
          status: sender.supported ? status! : RadioStatus.unsupported,
          onTurnOn: sender.turnOnBluetooth,
          onRetry: sender.startScan,
        ),
      );
    }
    return switch (sender.stage) {
      SendStage.idle || SendStage.scanning => _Scanning(sender: sender, request: widget.request),
      SendStage.waiting => _Waiting(sender: sender),
      SendStage.uploading => _Uploading(sender: sender),
      SendStage.delivered => _Done(
          icon: Icons.check_circle_rounded,
          tone: PillTone.success,
          title: 'Sent to ${sender.target?.deviceName ?? 'device'}',
          message: 'It\'s opening on their screen now.',
          action: GradientButton(
            label: 'Done',
            onPressed: () => Navigator.pop(context, true),
          ),
        ),
      SendStage.declined => _Done(
          icon: Icons.do_not_disturb_on_rounded,
          tone: PillTone.danger,
          title: '${sender.target?.deviceName ?? 'The device'} declined',
          message: 'Nothing was uploaded.',
          action: OutlinedButton(
            onPressed: () {
              sender.reset();
              sender.startScan();
            },
            child: const Text('Choose another device'),
          ),
        ),
      SendStage.failed => _Done(
          icon: Icons.error_outline_rounded,
          tone: PillTone.danger,
          title: 'Couldn\'t send',
          message: sender.error ?? 'Something went wrong.',
          action: OutlinedButton(
            onPressed: () {
              sender.reset();
              sender.startScan();
            },
            child: const Text('Try again'),
          ),
        ),
    };
  }
}

class _Scanning extends StatelessWidget {
  const _Scanning({required this.sender, required this.request});

  final NearbySender sender;
  final DropRequest request;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final devices = sender.devices;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: PulseRings(
            size: 132,
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                  shape: BoxShape.circle, gradient: BurnerColors.emberGradient),
              child: const Icon(Icons.bluetooth_searching_rounded,
                  color: Color(0xFF1C0F06), size: 28),
            ),
          ),
        ),
        Text('Send to a nearby device', style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(
          'Looking for devices with "Be visible" turned on. '
          'Bluetooth only finds them; files go over the internet, encrypted in transit.',
          style: t.bodyMedium?.copyWith(color: c.textMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.xl),
        if (devices.isEmpty)
          Container(
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: BorderRadius.circular(Radii.md),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline_rounded, color: c.textMuted),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Text(
                    'On the other device, open Burner → Receive → Be visible.',
                    style: t.bodyMedium?.copyWith(color: c.textMuted),
                  ),
                ),
              ],
            ),
          )
        else
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.4),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: devices.length,
              separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
              itemBuilder: (context, i) {
                final d = devices[i];
                return FadeSlideIn(
                  index: i,
                  child: BurnerCard(
                    padding: const EdgeInsets.all(Space.lg),
                    onTap: () => sender.sendTo(d, request),
                    child: Row(
                      children: [
                        IconBadge(platformIcon(d.platform)),
                        const SizedBox(width: Space.lg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.deviceName,
                                  style: t.titleMedium, overflow: TextOverflow.ellipsis),
                              Text(d.ownerEmail,
                                  style: t.bodySmall?.copyWith(color: c.textMuted),
                                  overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                        StatusPill(label: d.proximity, tone: PillTone.accent),
                        const SizedBox(width: Space.xs),
                        Icon(Icons.chevron_right_rounded, color: c.textFaint),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        const SizedBox(height: Space.lg),
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
      ],
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.sender});

  final NearbySender sender;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final Handshake? h = sender.handshake;
    final name = sender.target?.deviceName ?? 'the other device';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Space.md),
        Text('Waiting for $name', style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(
          sender.target?.ownerEmail ?? '',
          style: t.bodyMedium?.copyWith(color: c.textMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: Space.xl),
        if (h == null)
          const Padding(
            padding: EdgeInsets.all(Space.xl),
            child: CircularProgressIndicator(),
          )
        else ...[
          VerificationCode(code: h.verificationCode),
          const SizedBox(height: Space.lg),
          Text(
            'Check that $name shows this code, then tap Accept there.',
            style: t.bodyMedium,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: Space.xl),
        const LinearProgressIndicator(),
        const SizedBox(height: Space.lg),
        TextButton(onPressed: sender.cancel, child: const Text('Cancel request')),
      ],
    );
  }
}

class _Uploading extends StatelessWidget {
  const _Uploading({required this.sender});

  final NearbySender sender;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final p = sender.progress;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Space.md),
        const IconBadge(Icons.cloud_upload_rounded, size: 64),
        const SizedBox(height: Space.lg),
        Text('Accepted, sending…', style: t.titleLarge),
        const SizedBox(height: Space.xs),
        Text(
          p == null ? 'Preparing' : '${(p * 100).round()}% uploaded',
          style: t.bodyMedium?.copyWith(color: c.textMuted),
        ),
        const SizedBox(height: Space.xl),
        LinearProgressIndicator(value: p, minHeight: 8),
        const SizedBox(height: Space.xl),
      ],
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final PillTone tone;
  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Space.md),
        Center(child: IconBadge(icon, size: 64, tone: tone)),
        const SizedBox(height: Space.lg),
        Text(title, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(message,
            style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
        const SizedBox(height: Space.xl),
        action,
      ],
    );
  }
}
