import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../nearby/handshake.dart';
import '../../nearby/nearby_controllers.dart';
import '../../nearby/nearby_inbox.dart';
import '../../nearby/nearby_radio.dart';
import '../../nearby/nearby_settings.dart';
import '../locale_controller.dart';
import '../../util/format.dart';
import '../theme.dart';
import '../widgets/ui_kit.dart';
import 'nearby_widgets.dart';

/// "Be visible nearby" on the Receive page. Works everywhere for your own
/// signed-in devices; with Bluetooth (Android/Ubuntu apps) people nearby
/// can find you too.
class NearbyVisibilityCard extends StatelessWidget {
  const NearbyVisibilityCard({super.key, required this.receiver});

  final NearbyReceiver receiver;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([receiver, receiver.identity]),
      builder: (context, _) {
        final accepted = receiver.accepted;
        final Widget content;
        if (accepted != null) {
          content = _Receiving(handshake: accepted);
        } else if (receiver.state == VisibilityState.visible) {
          content = _Visible(receiver: receiver);
        } else {
          content = _Off(receiver: receiver);
        }
        return BurnerCard(
          child: AnimatedSize(
            duration: Motion.of(context, Motion.medium),
            curve: Motion.enter,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: Motion.of(context, Motion.medium),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(a),
                  child: child,
                ),
              ),
              child: KeyedSubtree(key: ValueKey(content.runtimeType), child: content),
            ),
          ),
        );
      },
    );
  }
}

class _Off extends StatelessWidget {
  const _Off({required this.receiver});

  final NearbyReceiver receiver;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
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
                  Text(l.nearbyReceiveTitle, style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text(l.nearbyReceiveBody, style: t.bodyMedium?.copyWith(color: c.textMuted)),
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
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.visibility_rounded),
              label: Text(l.beVisible),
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
    final l = context.l10n;
    final until = receiver.visibleUntil;
    final status = receiver.radioStatus;
    return LayoutBuilder(builder: (context, box) {
      final radar = PulseRings(
        size: 112,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: BurnerColors.of(context).secondaryGradient),
          child: Icon(platformIcon(receiver.identity.platform),
              color: BurnerColors.of(context).onSecondary, size: 26),
        ),
      );
      final info = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusPill(label: l.visible, tone: PillTone.success, icon: Icons.circle),
          const SizedBox(height: Space.sm),
          Text(l.visibleAs(receiver.deviceName), style: t.titleMedium),
          const SizedBox(height: 2),
          Text(
            !receiver.accountOnly
                ? l.visibleBody
                : kIsWeb
                    ? l.visibleWeb
                    : l.visibleAccountOnly,
            style: t.bodyMedium?.copyWith(color: c.textMuted),
          ),
          if (receiver.accountOnly && status == RadioStatus.off) ...[
            const SizedBox(height: Space.sm),
            TextButton.icon(
              onPressed: receiver.turnOnBluetooth,
              icon: const Icon(Icons.bluetooth_rounded, size: 18),
              label: Text(l.turnOnBluetooth),
            ),
          ],
          if (until != null && !(receiver.settings?.stayVisible ?? false)) ...[
            const SizedBox(height: Space.sm),
            Countdown(until: until, style: t.bodySmall?.copyWith(color: c.textFaint)),
          ],
          if (receiver.settings != null) ...[
            const SizedBox(height: Space.sm),
            _VisibilityOptions(receiver: receiver, settings: receiver.settings!),
          ],
          const SizedBox(height: Space.md),
          OutlinedButton.icon(
            onPressed: receiver.stop,
            icon: const Icon(Icons.visibility_off_rounded),
            label: Text(l.stop),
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

/// "Stay visible" and "Visible to people nearby" switches.
class _VisibilityOptions extends StatelessWidget {
  const _VisibilityOptions({required this.receiver, required this.settings});

  final NearbyReceiver receiver;
  final NearbySettings settings;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Column(
        children: [
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(l.stayVisible, style: t.titleSmall),
            subtitle: Text(l.stayVisibleHint, style: t.bodySmall?.copyWith(color: c.textMuted)),
            value: settings.stayVisible,
            onChanged: (v) async {
              await settings.setStayVisible(v);
              await receiver.restart();
            },
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(l.visibleToEveryone, style: t.titleSmall),
            subtitle: Text(l.visibleToEveryoneHint, style: t.bodySmall?.copyWith(color: c.textMuted)),
            value: settings.everyone,
            onChanged: (v) async {
              await settings.setEveryone(v);
              await receiver.restart();
            },
          ),
        ],
      ),
    );
  }
}

class _Receiving extends StatelessWidget {
  const _Receiving({required this.handshake});

  final Handshake handshake;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    return Row(
      children: [
        const SizedBox.square(dimension: 44, child: CircularProgressIndicator(strokeWidth: 3)),
        const SizedBox(width: Space.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.receivingFrom(handshake.fromName), style: t.titleMedium),
              const SizedBox(height: 2),
              Text(l.receivingBody, style: t.bodyMedium?.copyWith(color: c.textMuted)),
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
    final l = context.l10n;
    final controller = TextEditingController(text: receiver.deviceName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deviceName),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(labelText: l.deviceNameLabel, helperText: l.deviceNameHelper),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: Text(l.save)),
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

/// Asks the user whether to accept [h].
Future<RequestAnswer?> showIncomingRequest(BuildContext context, Handshake h) {
  return showGeneralDialog<RequestAnswer>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    transitionDuration: Motion.of(context, const Duration(milliseconds: 320)),
    transitionBuilder: (context, a, _, child) {
      final curve = CurvedAnimation(parent: a, curve: Curves.easeOutBack);
      return FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(curve), child: child),
      );
    },
    pageBuilder: (context, _, _) {
      final t = Theme.of(context).textTheme;
      final c = BurnerColors.of(context);
      final l = context.l10n;
      return AlertDialog(
        icon: const Center(child: IconBadge(Icons.move_to_inbox_rounded, size: 56)),
        title: Text(l.wantsToSend(h.fromName, requestSummary(l, h))),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(h.fromEmail, style: t.bodyMedium?.copyWith(color: c.textMuted), textAlign: TextAlign.center),
            if (h.files.isNotEmpty || h.hasText) ...[
              const SizedBox(height: Space.lg),
              RequestPreview(handshake: h),
            ],
            const SizedBox(height: Space.xl),
            VerificationCode(code: h.verificationCode),
            const SizedBox(height: Space.lg),
            Text(l.acceptOnlyIf(h.fromName), style: t.bodyMedium, textAlign: TextAlign.center),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actionsOverflowAlignment: OverflowBarAlignment.end,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, RequestAnswer.decline),
            child: Text(l.decline),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, RequestAnswer.acceptAndTrust),
            child: Text(l.acceptAlways(h.fromName)),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, RequestAnswer.accept),
            icon: const Icon(Icons.check_rounded),
            label: Text(l.accept),
          ),
        ],
      );
    },
  );
}

/// What a request carries, before accepting: one row per file with its type
/// icon, name and size (the first few), and the text note.
class RequestPreview extends StatelessWidget {
  const RequestPreview({super.key, required this.handshake, this.max = 4});

  final Handshake handshake;
  final int max;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = BurnerColors.of(context);
    final l = context.l10n;
    final files = handshake.files;
    Widget row(IconData icon, String name, String? size) => Padding(
          padding: const EdgeInsets.symmetric(vertical: Space.xs),
          child: Row(
            children: [
              IconBadge(icon, size: 28, tone: PillTone.neutral),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(name, style: t.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
              if (size != null) ...[
                const SizedBox(width: Space.sm),
                Text(size, style: t.bodySmall?.copyWith(color: c.textMuted)),
              ],
            ],
          ),
        );
    return Container(
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: BorderRadius.circular(Radii.md),
        border: Border.all(color: c.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final f in files.take(max)) row(fileIcon(f.name, f.type), f.name, formatBytes(f.size)),
          if (files.length > max)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xs),
              child: Text(l.andMoreFiles(files.length - max), style: t.bodySmall?.copyWith(color: c.textMuted)),
            ),
          if (handshake.hasText) row(Icons.notes_rounded, l.aTextNote, null),
        ],
      ),
    );
  }
}
