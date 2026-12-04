import 'package:flutter/material.dart';

import '../../nearby/handshake.dart';
import '../../nearby/nearby_controllers.dart';
import '../../nearby/nearby_radio.dart';
import '../../services/drop_service.dart';
import '../errors.dart';
import '../locale_controller.dart';
import '../services_scope.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'nearby_widgets.dart';

/// Opens the "Send to nearby" sheet for [request]. Returns true if delivered.
Future<bool> showNearbySendSheet(
  BuildContext context,
  DropRequest request, {
  Set<String> Function()? ownBeaconIds,
}) async {
  final s = ServicesScope.of(context);
  final l = context.l10n;
  final sender = NearbySender(
    radio: s.radio,
    service: s.nearby,
    drops: s.drops,
    identity: s.identity,
    describe: (e) => describeError(e, l),
    ownBeaconIds: ownBeaconIds,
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

  void _restart() {
    sender.reset();
    sender.startScan();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sender,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xl + MediaQuery.viewInsetsOf(context).bottom),
        child: AnimatedSwitcher(
          duration: Motion.of(context, Motion.medium),
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          child: KeyedSubtree(key: ValueKey(sender.stage), child: _body(context)),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final l = context.l10n;
    final name = sender.target?.deviceName ?? l.theOtherDevice;
    return switch (sender.stage) {
      SendStage.idle || SendStage.scanning => _Scanning(sender: sender, request: widget.request),
      SendStage.waiting => _Waiting(sender: sender),
      SendStage.uploading => _Uploading(sender: sender),
      SendStage.delivered => _Done(
          icon: Icons.check_circle_rounded,
          tone: PillTone.success,
          title: l.sentTo(name),
          message: l.openingOnTheirScreen,
          action: GradientButton(label: l.done, onPressed: () => Navigator.pop(context, true)),
        ),
      SendStage.declined => _Done(
          icon: Icons.do_not_disturb_on_rounded,
          tone: PillTone.danger,
          title: l.declinedBy(name),
          message: l.nothingUploaded,
          action: OutlinedButton(onPressed: _restart, child: Text(l.chooseAnother)),
        ),
      SendStage.failed => _Done(
          icon: Icons.error_outline_rounded,
          tone: PillTone.danger,
          title: l.couldntSend,
          message: sender.error ?? l.somethingWrong,
          action: OutlinedButton(onPressed: _restart, child: Text(l.tryAgain)),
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
    final l = context.l10n;
    final devices = sender.devices;
    final mine = devices.where((d) => d.sameAccount).toList();
    final around = devices.where((d) => !d.sameAccount).toList();
    final status = sender.radioStatus;
    final bluetoothProblem = !sender.canPick && status != null && status != RadioStatus.ready;

    Widget tile(NearbyDevice d, int i) => Padding(
          padding: const EdgeInsets.only(bottom: Space.sm),
          child: FadeSlideIn(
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
                        Text(d.deviceName, style: t.titleMedium, overflow: TextOverflow.ellipsis),
                        Text(d.ownerEmail,
                            style: t.bodySmall?.copyWith(color: c.textMuted),
                            overflow: TextOverflow.ellipsis),
                      ],
                    ),
                  ),
                  StatusPill(
                    label: proximityLabel(context, d.proximity),
                    tone: d.sameAccount ? PillTone.success : PillTone.accent,
                  ),
                  const SizedBox(width: Space.xs),
                  Icon(Icons.chevron_right_rounded, color: c.textFaint),
                ],
              ),
            ),
          ),
        );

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
              decoration: BoxDecoration(shape: BoxShape.circle, gradient: BurnerColors.of(context).secondaryGradient),
              child: Icon(Icons.bluetooth_searching_rounded, color: BurnerColors.of(context).onSecondary, size: 28),
            ),
          ),
        ),
        Text(l.nearbySendTitle, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(l.nearbySendBody,
            style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
        const SizedBox(height: Space.xl),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mine.isNotEmpty) ...[
                  SectionLabel(l.sectionYourDevices),
                  for (final (i, d) in mine.indexed) tile(d, i),
                  const SizedBox(height: Space.sm),
                ],
                if (around.isNotEmpty) ...[
                  SectionLabel(l.sectionAround),
                  for (final (i, d) in around.indexed) tile(d, mine.length + i),
                ],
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
                          child: Text(l.nearbyEmptyHint, style: t.bodyMedium?.copyWith(color: c.textMuted)),
                        ),
                      ],
                    ),
                  ),
                if (sender.canPick) ...[
                  const SizedBox(height: Space.md),
                  OutlinedButton.icon(
                    onPressed: sender.picking ? null : sender.pickWithBluetooth,
                    icon: sender.picking
                        ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.bluetooth_searching_rounded),
                    label: Text(l.findWithBluetooth),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(l.findWithBluetoothHint,
                      style: t.bodySmall?.copyWith(color: c.textFaint), textAlign: TextAlign.center),
                ],
                if (bluetoothProblem) ...[
                  const SizedBox(height: Space.md),
                  RadioProblem(
                    status: status,
                    compact: true,
                    onTurnOn: sender.turnOnBluetooth,
                    onRetry: sender.startScan,
                  ),
                ],
                if (sender.error != null) ...[
                  const SizedBox(height: Space.sm),
                  Text(sender.error!, style: t.bodySmall?.copyWith(color: c.danger), textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Space.lg),
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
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
    final l = context.l10n;
    final Handshake? h = sender.handshake;
    final name = sender.target?.deviceName ?? l.theOtherDevice;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Space.md),
        Text(l.waitingFor(name), style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(sender.target?.ownerEmail ?? '',
            style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
        const SizedBox(height: Space.xl),
        if (h == null)
          const Padding(padding: EdgeInsets.all(Space.xl), child: CircularProgressIndicator())
        else ...[
          VerificationCode(code: h.verificationCode),
          const SizedBox(height: Space.lg),
          Text(l.checkThat(name), style: t.bodyMedium, textAlign: TextAlign.center),
        ],
        const SizedBox(height: Space.xl),
        const LinearProgressIndicator(),
        const SizedBox(height: Space.lg),
        TextButton(onPressed: sender.cancel, child: Text(l.cancelRequest)),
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
    final l = context.l10n;
    final p = sender.progress;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: Space.md),
        const Floating(child: IconBadge(Icons.cloud_upload_rounded, size: 64)),
        const SizedBox(height: Space.lg),
        Text(l.acceptedSending, style: t.titleLarge),
        const SizedBox(height: Space.xs),
        Text(p == null ? l.preparing : l.percentUploaded((p * 100).round()),
            style: t.bodyMedium?.copyWith(color: c.textMuted)),
        const SizedBox(height: Space.xl),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: p ?? 0),
          duration: Motion.of(context, Motion.medium),
          builder: (context, v, _) => LinearProgressIndicator(value: p == null ? null : v, minHeight: 8),
        ),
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
        Center(child: PopIn(child: IconBadge(icon, size: 64, tone: tone))),
        const SizedBox(height: Space.lg),
        Text(title, style: t.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: Space.xs),
        Text(message, style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
        const SizedBox(height: Space.xl),
        action,
      ],
    );
  }
}
